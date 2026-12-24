<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"><cfabort></cfif>
<cfscript>
// The Business and portal services share a Linux host. Use a smaller batch if the signal is unavailable.
function focoPublicLoad() {
    try {
        var handle=fileOpen("/proc/loadavg","read");
        try {
            var average=listFirst(fileReadLine(handle)," ");
            var processors=createObject("java","java.lang.Runtime").getRuntime().availableProcessors();
            if (isNumeric(average) && processors>0) return val(average)/processors;
        } finally {
            fileClose(handle);
        }
    } catch(any unavailable) {}
    return -1;
}

function focoPublicCapacity(required numeric maximum,required numeric loadPerCpu) {
    if (loadPerCpu>=0.85) return 0;
    return min(maximum,(loadPerCpu<0 || loadPerCpu>=0.55) ? 6 : 12);
}

function focoPublicPauseUntil(required struct history,required boolean batch) {
    var untilTime=0;
    for (var key in history) {
        var item=history[key];
        if (batch) untilTime=max(untilTime,item.checked+90);
        if (structKeyExists(item,"pause_until")) untilTime=max(untilTime,item.pause_until);
    }
    return untilTime;
}

// Also shorten the interval for successful pages saved by the previous seven-day schedule.
function focoPublicDue(required struct item) {
    return item.failures ? item.due : min(item.due,item.checked+216000);
}

// Keep the check queue independent from candidate selection and manual review.
// Interleave changed/new links, retries and the oldest pages. Never advance unvisited rows.
function focoPublicQueue(required numeric eventId,required numeric maximum,required struct history) {
    // Bind only the timestamps and flags needed for sorting, not the HTML or report details.
    var progress=[];
    for (var key in history) {
        var item=history[key];
        arrayAppend(progress,[val(key),item.checked,focoPublicDue(item),item.failures,item.reason=="hidden" ? 1 : 0]);
    }
    return queryExecute("WITH audit AS (
          SELECT cast(cast(t->>0 as numeric) as integer) id_evento,to_timestamp(cast(t->>1 as double precision)) checked_at,
                 to_timestamp(cast(t->>2 as double precision)) next_check_at,cast(t->>3 as numeric) failures,cast(t->>4 as numeric) hidden
          FROM jsonb_array_elements(cast(:progress AS jsonb)) t
        ), links AS (
          SELECT id_evento, max(data_atualizacao) changed, bool_or(competition_id='0') has_zero
          FROM tb_evento_foco_vinculos WHERE status='active' AND (:id=0 OR id_evento=:id)
          GROUP BY id_evento
        ), due AS (
          SELECT e.id_evento,a.checked_at,l.changed,coalesce(e.data_final,e.data_inicial) last_day,
            CASE WHEN a.failures>0 THEN 1
                 WHEN l.has_zero OR right(e.tag,1) IN (chr(13),chr(10))
                   OR l.changed>=localtimestamp-interval '24 hours'
                   OR l.changed>a.checked_at OR e.data_ultima_alteracao>a.checked_at
                   OR (a.hidden=1 AND e.data_final=cast(now() AT TIME ZONE 'America/Sao_Paulo' as date)-1)
                 THEN 0 ELSE 2 END AS priority
          FROM links l JOIN tb_evento_corridas e USING(id_evento)
          LEFT JOIN audit a USING(id_evento)
          WHERE :id>0 OR a.checked_at IS NULL OR a.next_check_at<=now()
             OR greatest(l.changed,e.data_ultima_alteracao)>a.checked_at
        )
        SELECT id_evento FROM due
        ORDER BY row_number() OVER (PARTITION BY priority ORDER BY checked_at NULLS FIRST,
                    CASE WHEN priority=0 THEN changed END DESC, last_day DESC, id_evento),
                 priority, id_evento
        LIMIT :maximum", {progress={value=serializeJSON(progress),cfsqltype="cf_sql_longvarchar"},
         id={value=eventId,cfsqltype="cf_sql_integer"},maximum={value=maximum,cfsqltype="cf_sql_integer"}},{timeout=3});
}

function focoPublicSnapshot(required numeric id) {
    var rows=queryExecute("SELECT e.tag, e.id_evento, e.ativo, coalesce(e.tag_301,'') redirect,
            coalesce(d.id_evento,e.id_evento) page_id, coalesce(d.tag,'') dest_tag,
            coalesce(d.data_final,d.data_inicial,e.data_final,e.data_inicial) last_day,
            lower(trim(coalesce(CASE WHEN d.id_evento IS NULL THEN e.status_evento ELSE d.status_evento END,'')))
                IN ('cancelado','adiado') suspended,
            cast(now() AT TIME ZONE 'America/Sao_Paulo' as date) today,
            extract(epoch from (cast(coalesce(d.data_final,d.data_inicial,e.data_final,e.data_inicial)+1 as timestamp) AT TIME ZONE 'America/Sao_Paulo')) AS release_time,
            v.id_evento owner_id, v.id_evento_foco_vinculo link_id,trim(v.competition_id) gallery,
            cast(v.data_atualizacao AS text) last_update,
            coalesce(nullif(trim(v.competition_path),''),nullif(trim(v.payload->>'competition_path'),''),
                     CASE WHEN lower(trim(v.identification_type))<>'numero' THEN trim(v.identification_type) ELSE '' END) path,
            md5(cast(to_jsonb(v) AS text)) link_version, md5(cast(to_jsonb(e) AS text)) event_version
        FROM tb_evento_corridas e
        LEFT JOIN tb_evento_corridas d ON d.tag=trim(e.tag_301) AND d.ativo AND d.id_evento<>e.id_evento
            AND d.tag ~ '^[a-z0-9][a-z0-9-]{1,255}$' AND nullif(trim(d.tag_301),'') IS NULL
        JOIN tb_evento_corridas f ON f.id_evento=coalesce(d.id_evento,e.id_evento)
        -- Require the original links. Include only additional owners allowed by backend_evento.cfm.
        JOIN LATERAL (
            SELECT e.id_evento AS owner_id
            UNION SELECT f.id_evento
            UNION SELECT a.id_evento FROM tb_evento_corridas a
              WHERE f.ativo AND nullif(trim(f.tag_301),'') IS NULL AND f.tag ~ '^[a-z0-9][a-z0-9-]{1,255}$'
                AND NOT a.ativo AND trim(a.tag_301)=f.tag AND nullif(trim(a.tag),'') IS NOT NULL
                AND a.data_inicial=f.data_inicial AND a.data_final=f.data_final AND a.cidade=f.cidade
                AND a.estado=f.estado AND a.pais=f.pais AND a.tipo_corrida=f.tipo_corrida
                AND trim(f.url_hotsite) ~ '^https?://[^/]+/[^/?]+' AND trim(a.url_hotsite)=trim(f.url_hotsite)
                AND lower(trim(coalesce(a.status_evento,''))) NOT IN ('cancelado','adiado')
        ) owners ON true
        JOIN tb_evento_foco_vinculos v ON v.id_evento=owners.owner_id AND v.status='active'
        WHERE e.id_evento=:id AND EXISTS (SELECT 1 FROM tb_evento_foco_vinculos own WHERE own.id_evento=:id AND own.status='active')
          AND (v.id_evento IN (e.id_evento,f.id_evento) OR (
            v.competition_date BETWEEN f.data_inicial AND f.data_final
            AND NOT EXISTS (SELECT 1 FROM tb_evento_foco_vinculos gone WHERE gone.id_evento=f.id_evento
                AND gone.competition_id=v.competition_id AND gone.status='unlinked')
            AND NOT EXISTS (SELECT 1 FROM tb_foco_event_match_candidates ignored WHERE ignored.id_evento=f.id_evento
                AND ignored.competition_id=v.competition_id AND ignored.status='ignored')
          )) ORDER BY v.id_evento_foco_vinculo",
        {id={value=id,cfsqltype="cf_sql_integer"}},{timeout=2});
    if (!rows.recordCount) return {};
    var event={id=id,tag=rows.tag[1] & "",redirectTag=rows.dest_tag[1] & "",pageId=rows.page_id[1],
        direct=rows.ativo[1] && !len(trim(rows.redirect[1] & "")),
        visible=!rows.suspended[1] && isDate(rows.last_day[1]) && dateCompare(rows.last_day[1],rows.today[1],"d")<0,
        releaseTime=val(rows.release_time[1]),revision=rows.event_version[1],links=[]};
    for (var row in rows) {
        if (row.owner_id!=id) event.direct=false;
        arrayAppend(event.links,{linkId=row.link_id,gallery=row.gallery & "",path=row.path & "",updated=row.last_update & ""});
        event.revision &= row.link_version;
    }
    return event;
}

// Called inside a short transaction after the network response. No writes to match state or badges.
function focoPublicRepair(required struct event,required string reason,required string root) {
    if (!event.direct || !event.visible || !listFind("not_found,missing_button,wrong_gallery,invalid_path,invalid_id",reason)) return "";
    var p={id={value=event.id,cfsqltype="cf_sql_integer"}};
    var action="";
    var sql="";
    if (reason=="not_found" && reFind("^[a-z0-9][a-z0-9-]{1,254}[\r\n]+$",event.tag)) {
        action="tag";
        p.clean={value=trim(event.tag),cfsqltype="cf_sql_varchar"};
        sql="UPDATE tb_evento_corridas SET tag=:clean WHERE id_evento=:id AND ativo AND tag_301 IS NULL
            AND tag=:oldtag AND btrim(tag,chr(13)||chr(10))=:clean AND tag<>:clean
            AND NOT EXISTS (SELECT 1 FROM tb_evento_corridas x WHERE x.id_evento<>:id
                AND lower(btrim(x.tag,chr(13)||chr(10)||chr(9)||' '))=:clean)
            AND NOT EXISTS (SELECT 1 FROM tb_evento_corridas x
                WHERE lower(btrim(x.tag_301,chr(13)||chr(10)||chr(9)||' '))=:clean)
            RETURNING jsonb_build_object('kind','tag','before',CAST(:oldtag AS text),'after',tag) AS item";
        p.oldtag={value=event.tag,cfsqltype="cf_sql_varchar"};
    } else if (reason=="invalid_id" && arrayLen(event.links)==2) {
        // An empty legacy placeholder can coexist with a real, independently confirmed gallery.
        action="placeholder";
        sql="UPDATE tb_evento_foco_vinculos z SET status='unlinked', data_atualizacao=now()
            WHERE z.id_evento=:id AND z.competition_id='0' AND z.status='active' AND z.match_mode='legacy_badge'
              AND z.payload='{}' AND z.identification_type='numero' AND z.created_by IS NULL
              AND z.reviewed_by IS NULL AND z.reviewed_at IS NULL AND z.review_note IS NULL
              AND z.competition_date IS NULL AND z.competition_name IS NULL AND z.competition_path IS NULL
              AND z.place IS NULL AND z.uf IS NULL
              AND EXISTS (
                SELECT 1 FROM tb_evento_foco_vinculos v
                JOIN tb_evento_corridas e USING(id_evento)
                JOIN tb_foco_event_match_state s USING(id_evento)
                JOIN tb_badges b USING(id_evento)
                WHERE v.id_evento=:id AND v.status='active' AND v.competition_id ~ '^[1-9][0-9]*$'
                  AND v.competition_id=v.payload->>'id' AND v.competition_path=v.payload->>'competition_path'
                  AND v.competition_path ~ '^[a-z0-9-]+$' AND v.competition_date BETWEEN e.data_inicial AND e.data_final
                  AND v.place=e.cidade AND v.uf=e.estado AND b.badge='foco' AND b.percurso=0
                  AND b.valor_badge=v.competition_id AND s.matched_competition_id=v.competition_id
                  AND s.status='linked' AND s.reviewed_by IS NULL AND s.review_note IS NULL
              ) AND NOT EXISTS (SELECT 1 FROM tb_badges b WHERE b.id_evento=:id AND b.badge='foco' AND trim(b.valor_badge)='0')
            RETURNING jsonb_build_object('kind','placeholder','link',id_evento_foco_vinculo,'before','active','after',status) AS item";
    } else if (listFind("missing_button,wrong_gallery,invalid_path",reason)) {
        // Normalize only an exact Foco /evento/ URL when the original API payload confirms both ID and slug.
        action="path";
        sql="WITH eligible AS (
                SELECT v.id_evento_foco_vinculo, v.competition_path original, v.payload->>'competition_path' slug
                FROM tb_evento_foco_vinculos v JOIN tb_evento_corridas e USING(id_evento)
                WHERE v.id_evento=:id AND v.status='active' AND v.created_by IS NULL
                  AND v.reviewed_by IS NULL AND v.review_note IS NULL AND v.match_mode LIKE 'auto%'
                  AND v.competition_id ~ '^[1-9][0-9]*$' AND v.competition_id=v.payload->>'id'
                  AND v.payload->>'competition_path' ~ '^[a-z0-9-]+$'
                  AND v.competition_date BETWEEN e.data_inicial AND e.data_final AND v.place=e.cidade AND v.uf=e.estado
                  AND v.competition_path IN ('https://www.focoradical.com.br/evento/'||(v.payload->>'competition_path'),
                      'https://focoradical.com.br/evento/'||(v.payload->>'competition_path'),'/evento/'||(v.payload->>'competition_path'),
                      'evento/'||(v.payload->>'competition_path'))
                  AND NOT EXISTS(SELECT 1 FROM tb_foco_event_match_state s WHERE s.id_evento=:id
                      AND (s.reviewed_by IS NOT NULL OR s.review_note IS NOT NULL OR s.status<>'linked'))
            )
            UPDATE tb_evento_foco_vinculos v SET competition_path=x.slug,data_atualizacao=now()
            FROM eligible x WHERE v.id_evento_foco_vinculo=x.id_evento_foco_vinculo AND (SELECT count(*) FROM eligible)=1
            RETURNING jsonb_build_object('kind','path','link',v.id_evento_foco_vinculo,'before',x.original,'after',x.slug) AS item";
    } else return "";

    queryExecute("SET LOCAL lock_timeout='1500ms'");
    queryExecute("SELECT pg_advisory_xact_lock(hashtext('foco:' || g)) FROM
        (SELECT DISTINCT trim(competition_id) g FROM tb_evento_foco_vinculos
         WHERE id_evento=:id AND status='active' ORDER BY g) locks",p,{timeout=2});
    queryExecute("SELECT id_evento FROM tb_foco_event_match_state WHERE id_evento=:id FOR UPDATE",p,{timeout=2});
    queryExecute("SELECT id_evento FROM tb_evento_corridas WHERE id_evento=:id FOR UPDATE",p,{timeout=2});
    queryExecute("SELECT id_evento FROM tb_evento_foco_vinculos WHERE id_evento=:id ORDER BY id_evento_foco_vinculo FOR UPDATE",p,{timeout=2});
    if (action=="placeholder") queryExecute("SELECT id_evento FROM tb_badges WHERE id_evento=:id AND badge='foco' FOR UPDATE",p,{timeout=2});
    var current=focoPublicSnapshot(event.id);
    if (structIsEmpty(current) || !current.direct || !current.visible || compare(current.revision,event.revision)) return "";
    var changed=queryExecute("WITH changed AS (" & sql & ") SELECT cast(item AS text) AS repair FROM changed",p,{timeout=3});
    if (!changed.recordCount) return "";
    if (changed.recordCount!=1) throw(type="Foco.RepairCount",message="Alteração ambígua.");
    // Persist the exact before-image before allowing the database transaction to commit.
    var receipt={event_id=event.id,revision=event.revision,reason=reason,change=deserializeJSON(changed.repair[1]),
                 at=dateTimeFormat(now(),"yyyy-mm-dd HH:nn:ss")};
    if (structKeyExists(receipt.change,"link")) {
        for (var link in current.links) if (link.linkId==receipt.change.link) receipt.previous_update=link.updated;
    }
    focoPublicWrite(root & "/repair-" & event.id & "-" & createUUID() & ".json",receipt);
    return action;
}

function focoPublicWrite(required string path,required struct data) {
    var fileClass=createObject("java","java.io.File");
    var target=fileClass.init(path);
    var tmp=fileClass.createTempFile("foco-",".tmp",target.getParentFile());
    var stream=0;
    try {
        stream=createObject("java","java.io.RandomAccessFile").init(tmp,"rw");
        stream.write(charsetDecode(serializeJSON(data),"utf-8"));
        stream.getFD().sync();
        stream.close();
        stream=0;
        if (!tmp.renameTo(target)) throw(type="Foco.State",message="Falha ao salvar auditoria.");
    } finally {
        if (isObject(stream)) stream.close();
        if (tmp.exists()) tmp.delete();
    }
}

function focoPublicSave(required struct event,required string reason,required numeric code,required struct history) {
    var stamp=int(createObject("java","java.lang.System").currentTimeMillis()/1000);
    var failures=0;
    if (!listFind("ok,hidden",reason)) {
        failures=1;
        if (structKeyExists(history,event.id) && history[event.id].reason==reason) failures+=history[event.id].failures;
    }
    var outcome=failures==0 ? reason : (failures>=3 ? "review" : "retry");
    var due=stamp+(failures==0 ? 216000 : (failures>=3 ? 86400 : 3600));
    if (reason=="hidden" && event.releaseTime>stamp) due=min(due,event.releaseTime);
    history[event.id]={checked=stamp,due=due,outcome=outcome,failures=failures,reason=reason,http=code};
    return outcome;
}

function focoPublicCheck(required numeric id,required numeric deadline,required boolean writable,
                         required string root,required struct history,required struct traffic) {
    var result={event_id=id,http=0,reason="check_error",action="",status="retry"};
    var event={id=id,releaseTime=0};
    try {
        var snapshot=focoPublicSnapshot(id);
        if (structIsEmpty(snapshot)) return {status="skipped"};
        event=snapshot;
        var page=focoPublicRead(event,deadline,traffic);
        if (page.code==-3) return {status="deferred"};
        result.http=page.code;
        result.reason=focoPublicInspect(event,page);
        if (writable && !traffic.pause && event.direct && event.visible && getTickCount()+12000<deadline
            && listFind("not_found,missing_button,wrong_gallery,invalid_path,invalid_id",result.reason)) {
            transaction {
                result.action=focoPublicRepair(event,result.reason,root);
            }
            // Only a fresh public response after commit can confirm a repair.
            if (len(result.action)) {
                result.reason="unconfirmed";
                if (getTickCount()+5000<deadline) {
                    var after=focoPublicSnapshot(id);
                    if (!structIsEmpty(after) && after.direct && after.visible) {
                        page=focoPublicRead(after,deadline,traffic);
                        if (page.code!=-3) {
                            result.http=page.code;
                            result.reason=focoPublicInspect(after,page);
                        }
                    }
                }
            }
        }
    } catch(any failed) {
        result.reason="check_error";
    }
    result.status=focoPublicSave(event,result.reason,result.http,history);
    if (len(result.action) && result.status=="ok") result.status="repaired";
    return result;
}

function focoPublicRun(required numeric eventId,required numeric maximum,required boolean writable,required numeric started) {
    var root="/var/lib/runnerhub-business/foco-public-audit";
    var path=root & "/state.json";
    var deadline=min(started+105000,getTickCount()+25000);
    var traffic={lastStart=0,calls=0,slow=0,spent=0,pause=0};
    var report={checked=0,ok=0,hidden=0,repaired=0,retry=0,review=0,errors=0,deferred=false,
                writable=writable,results=[],samples=[],requests=0,average_ms=0,stop_reason=""};
    if (getTickCount()+9000>deadline) {
        report.deferred=true;
        report.stop_reason="tempo";
        return report;
    }
    report.capacity=focoPublicCapacity(maximum,focoPublicLoad());
    if (!report.capacity) {
        report.deferred=true;
        report.stop_reason="carga do servidor";
        return report;
    }
    // Both schedules share this lock. Leave the entire queue untouched if the other job is running.
    report.deferred=true;
    report.stop_reason="lote em execução";
    lock name="business-foco-public-audit" type="exclusive" timeout="1" throwOnTimeout=false {
        var history={};
        if (writable && !directoryExists(root)) throw(type="Foco.State",message="Diretório de auditoria indisponível.");
        if (fileExists(path)) {
            if (getFileInfo(path).size>16777216) throw(type="Foco.State",message="Histórico de auditoria excedido.");
            history=deserializeJSON(fileRead(path,"utf-8"),true);
            if (!isStruct(history)) throw(type="Foco.State",message="Histórico de auditoria inválido.");
        }
        var stamp=int(createObject("java","java.lang.System").currentTimeMillis()/1000);
        if (focoPublicPauseUntil(history,eventId==0)>stamp) {
            report.stop_reason="intervalo de proteção";
            return report;
        }
        report.deferred=false;
        report.stop_reason="";
        var queue=focoPublicQueue(eventId,report.capacity,history);
        var outages=0;
        for (var row in queue) {
            if (getTickCount()+6000>deadline) {
                report.deferred=true;
                report.stop_reason="tempo";
                break;
            }
            var item=focoPublicCheck(row.id_evento,deadline,writable,root,history,traffic);
            if (item.status=="deferred") {
                report.deferred=true;
                report.stop_reason="tempo ou lentidão";
                break;
            }
            if (item.status=="skipped") continue;
            report.checked++;
            report[item.status]++;
            arrayAppend(report.results,item);
            if (item.reason=="check_error") report.errors++;
            if (listFind("http_error,check_error,invalid_html",item.reason)) outages++;
            if (!listFind("ok,hidden",item.status))
                arrayAppend(report.samples,item.event_id & " " & item.status & "/" &
                    (item.status=="repaired" ? item.action : item.reason) & (item.reason=="http_error" ? " HTTP " & item.http : ""));
            if (traffic.pause || outages>=2) {
                report.deferred=true;
                report.stop_reason="lentidão ou indisponibilidade do portal";
                history[item.event_id].pause_until=history[item.event_id].checked+max(300,traffic.pause);
                break;
            }
        }
        report.requests=traffic.calls;
        if (traffic.calls) report.average_ms=round(traffic.spent/traffic.calls);
        if (writable && report.checked) focoPublicWrite(path,history);
    }
    return report;
}
</cfscript>

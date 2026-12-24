<cfprocessingdirective pageencoding="utf-8" />
<cfscript>
function agregaReviewDisplayName(value) {
    var text = trim(toString(value));
    var words = [];
    var formattedWords = [];
    var word = "";
    var lowerWord = "";

    text = agregaReviewStripEdition(agregaReviewReplace(text, "\b(?:19|20)[0-9]{2}\b", " "));
    text = trim(agregaReviewReplace(text, "\s+", " "));
    text = agregaReviewReplace(text, "^[ .–-]+|[ .–-]+$", "");

    words = listToArray(lCase(text), " ");

    for (word in words) {
        lowerWord = lCase(trim(word));
        if (!len(lowerWord)) {
            continue;
        }

        if (listFindNoCase("de,da,do,das,dos,e,em,no,na,nos,nas,ao,aos", lowerWord)) {
            arrayAppend(formattedWords, lowerWord);
        } else {
            arrayAppend(formattedWords, uCase(left(lowerWord, 1)) & mid(lowerWord, 2, len(lowerWord)));
        }
    }

    return arrayToList(formattedWords, " ");
}


function agregaReviewCalendar(firstYear,secondYear,linkedOnly=false) {
    var sql = "
        SELECT e.id_evento, coalesce(e.nome_evento, '') AS nome_evento,
               coalesce(e.cidade, '') AS cidade, coalesce(e.estado, '') AS estado,
               coalesce(e.pais, '') AS pais, coalesce(e.tag, '') AS tag,
               e.data_inicial, coalesce(e.data_final, e.data_inicial) AS data_comparacao,
               coalesce(e.id_agrega_evento, 0) AS id_agrega_evento,
               coalesce(a.tipo_agregacao, '') AS tipo_agregacao,
               coalesce(a.nome_evento_agregado, '') AS nome_evento_agregado,
               coalesce(e.ativo, false) AS ativo, coalesce(e.tipo_corrida, '') AS tipo_corrida
        FROM tb_evento_corridas e
        LEFT JOIN tb_agrega_eventos a ON a.id_agrega_evento=e.id_agrega_evento
        WHERE coalesce(e.data_final,e.data_inicial) >= :startDate AND coalesce(e.data_final,e.data_inicial) < :endDate";
    if (linkedOnly) sql &= " AND e.ativo AND e.id_agrega_evento > 0 AND lower(trim(a.tipo_agregacao)) IS DISTINCT FROM 'circuito'";
    return queryExecute(sql & " ORDER BY e.id_evento",{
        startDate={value=createDate(firstYear,1,1),cfsqltype="cf_sql_date"},
        endDate={value=createDate(secondYear+1,1,1),cfsqltype="cf_sql_date"}
    },{timeout=25});
}

// Aggregate finish records before joining anything else. No personal results leave PostgreSQL.
function agregaReviewMetrics(ids,cacheAudit=false) {
    var metrics={};
    if (!len(ids)) return metrics;
    var opts={timeout=80};
    var cacheKey="";
    if (cacheAudit) {
        cacheKey="business.agrega.metrics.v1." & hash(ids,"SHA-256");
        var cachedMetrics=cacheGet(cacheKey);
        if (!isNull(cachedMetrics)) return cachedMetrics;
    }
    var data=queryExecute("
        WITH selected AS MATERIALIZED (
            SELECT DISTINCT unnest(CAST(string_to_array(:ids, ',') AS integer[])) AS id_evento
        ), finish AS (
            SELECT s.id_evento, f.km, f.total, f.female
            FROM selected s
            CROSS JOIN LATERAL (
                SELECT r.percurso AS km, count(*) AS total, count(*) FILTER (WHERE r.sexo='F') AS female
                FROM tb_resultados r
                WHERE r.id_evento=s.id_evento AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE
                GROUP BY r.percurso
            ) f
        ), courses AS (
            SELECT DISTINCT p.id_evento,
                CASE WHEN lower(trim(p.unidade_de_medida)) IN ('m','metro','metros') THEN p.percurso_evento/1000.0
                     WHEN lower(trim(p.unidade_de_medida)) IN ('mi','milha','milhas') THEN p.percurso_evento*1.609344
                     ELSE p.percurso_evento END AS km
            FROM tb_evento_corridas_percursos p JOIN selected s USING (id_evento)
            WHERE p.percurso_evento>0
        )
        SELECT id_evento, CAST(trim_scale(CAST(km AS numeric)) AS text) AS distance, total, female FROM finish
        UNION ALL
        SELECT id_evento, CAST(trim_scale(round(CAST(km AS numeric),3)) AS text), 0, 0 FROM courses ORDER BY 1",
        {ids={value=ids,cfsqltype="cf_sql_varchar"}},opts);
    var row=0;
    var id="";
    var km="";
    for (row=1;row LTE data.recordCount;row++) {
        id=toString(data.id_evento[row]);
        km=toString(data.distance[row]);
        if (!structKeyExists(metrics,id)) metrics[id]={total=0,female=0,distances={},courses={}};
        if (!data.total[row]) {
            if (val(km) GT 0) metrics[id].courses[km]=true;
            continue;
        }
        metrics[id].total+=data.total[row];
        metrics[id].female+=data.female[row];
        if (val(km) GT 0) metrics[id].distances[km]=data.total[row];
    }
    if (cacheAudit) cachePut(cacheKey,metrics,createTimeSpan(0,0,15,0));
    return metrics;
}

function agregaReviewMetric(metrics,id) {
    if (structKeyExists(metrics,id)) return metrics[id];
    return {total=0,female=0,distances={},courses={}};
}

function agregaReviewPlan(matches,metrics,history) {
    var reserved={};
    var reviewed={};
    var alternatives={};
    var plan={rows=[],focus=0,both=0,blocked=0,conflicts=0};
    var row=0;
    var p={};
    var events=[];
    var a={};
    var b={};
    var key="";
    var info="";
    var other="";
    var cmp={};
    var score=0;
    var groupKey="";
    var alerts=[];
    for (row=1;row LTE history.recordCount;row++) {
        if (history.pending[row]) reserved[history.id_evento[row]]=true;
        if (val(history.peer[row])) reviewed[history.id_evento[row] & ":" & history.peer[row]]=true;
    }
    // Indicate other seasons as leads only. They never become members by transitivity.
    for (p in matches.pairs) {
        events=matches.groups[p.groupId];
        a=events[1]; b=events[2];
        if (structKeyExists(reviewed,a.idEvento & ":" & b.idEvento)) continue;
        for (var member in events) {
            other=member.idEvento EQ a.idEvento ? b : a;
            if (!structKeyExists(alternatives,member.idEvento)) alternatives[member.idEvento]={};
            alternatives[member.idEvento][other.idEvento]=other.yr;
        }
    }
    for (p in matches.pairs) {
        events=matches.groups[p.groupId];
        a=events[1]; b=events[2];
        key=a.idEvento & ":" & b.idEvento;
        if (structKeyExists(reviewed,key) OR structKeyExists(reserved,a.idEvento) OR structKeyExists(reserved,b.idEvento)) {
            plan.blocked++;
            continue;
        }
        cmp=agregaReviewCompareResults(agregaReviewMetric(metrics,a.idEvento),agregaReviewMetric(metrics,b.idEvento));
        score=max(1,p.score-min(20,cmp.risk*4));
        // Preserve quick acceptance only for exact consecutive pairs with no result alert.
        groupKey=(cmp.risk GT 0 OR structKeyExists(cmp,"checkSource") OR arrayLen(cmp.reasons) GT 1) ? "edicoes-v2:" & key : p.groupId;
        info="Edições " & a.yr & "–" & b.yr & " · " & (cmp.both ? "Chegadas nas duas provas" : "Coleta incompleta ou futura") & " · " &
            (p.nameScore EQ 100 ? "Nome normalizado idêntico" : (p.nameScore EQ 96 ? "Nome curto idêntico" : "Nomes semelhantes")) &
            " · " & p.days & (p.days EQ 1 ? " dia" : " dias") & " de diferença na época do ano.";
        if (a.ordinal OR b.ordinal) {
            info &= " Edições indicadas no nome (" & (a.ordinal ? a.ordinal : "–") & " e " & (b.ordinal ? b.ordinal : "–") & ").";
            if (p.sequence) info &= " Numeração compatível com o intervalo.";
            else if ((a.ordinal AND b.ordinal) OR b.ordinal EQ 1) info &= " Confira a numeração.";
        }
        if (p.gap GT 1) info &= " Confira se há edições intermediárias.";
        alerts=[];
        for (var item in events) {
            for (other in alternatives[item.idEvento]) {
                if (other EQ a.idEvento OR other EQ b.idEvento) continue;
                var lead=alternatives[item.idEvento][other] & " (ID " & other & ")";
                if (!arrayFind(alerts,lead)) arrayAppend(alerts,lead);
            }
        }
        if (arrayLen(alerts)) {
            arraySort(alerts,"text");
            info &= " Outras pistas para buscar no detalhe: " & arrayToList(alerts,", ") & ".";
        }
        // Do not create two disconnected aggregates for a four-year series.
        if (!a.idAgregaEvento AND !b.idAgregaEvento AND p.gap GT 1 AND arrayLen(alerts)) {
            var deferred=false;
            for (var source in events) {
                for (other in alternatives[source.idEvento]) if (structKeyExists(reserved,other)) deferred=true;
            }
            if (deferred) {plan.blocked++;continue;}
        }
        if (p.focus) {
            plan.focus++;
            if (cmp.both) plan.both++;
        }
        if (a.idAgregaEvento AND b.idAgregaEvento) plan.conflicts++;
        reserved[a.idEvento]=true;
        reserved[b.idEvento]=true;
        arrayAppend(plan.rows,{
            "pair_key"=groupKey,"old_id"=a.idEvento,"new_id"=b.idEvento,"old_link"=a.idAgregaEvento,"new_link"=b.idAgregaEvento,
            "old_norm"=a.normalizedName,"new_norm"=b.normalizedName,"title"=agregaReviewDisplayName(a.nomeEvento),
            "points"=score,"similarity"=p.nameScore,"note"=info
        });
    }
    return plan;
}

function agregaReviewHistory() {
    return queryExecute("
        SELECT a.id_evento, (g.status='review' AND a.status='active') AS pending, b.id_evento AS peer
        FROM tb_evento_agrega_review_candidates a
        JOIN tb_evento_agrega_review_groups g USING (id_evento_agrega_review_group)
        LEFT JOIN tb_evento_agrega_review_candidates b ON b.id_evento_agrega_review_group=g.id_evento_agrega_review_group
            AND b.id_evento<>a.id_evento
        WHERE NOT EXISTS (SELECT 1 FROM tb_agregadores c
            WHERE g.status='applied' AND c.id_agrega_evento_legado=g.suggested_id_agrega_evento)",{}, {timeout=15});
}

// One transaction writes only the review queue. Never refresh a previous decision by upsert.
function agregaReviewEnqueue(matches,metrics,creator,hasDisplayName) {
    var plan={};
    var locked=queryNew("acquired");
    var added=queryNew("groups_added");
    var titleField=hasDisplayName ? ", display_name" : "";
    var titleValue=hasDisplayName ? ", p.title" : "";
    transaction {
        locked=queryExecute("SELECT pg_try_advisory_xact_lock(hashtext('business.agrega-review.edicoes-v1')) AS acquired");
        if (!locked.acquired) throw(type="AgregaReview.Validation",message="Já existe uma geração em andamento. Aguarde a conclusão.");
        plan=agregaReviewPlan(matches,metrics,agregaReviewHistory());
        plan.inserted=0;
        if (arrayLen(plan.rows)) {
            added=queryExecute("
                WITH proposals AS MATERIALIZED (
                    SELECT t.pair_key,CAST(t.old_id AS int) AS old_id,CAST(t.new_id AS int) AS new_id,
                           CAST(t.old_link AS int) AS old_link,CAST(t.new_link AS int) AS new_link,
                           t.old_norm,t.new_norm,t.title,t.points,t.similarity,t.note
                    FROM jsonb_to_recordset(CAST(:rows AS jsonb)) AS t(
                        pair_key text, old_id numeric, new_id numeric, old_link numeric, new_link numeric, old_norm text,
                        new_norm text, title text, points numeric, similarity numeric, note text)
                ), created AS (
                    INSERT INTO tb_evento_agrega_review_groups
                        (group_key,normalized_name,cidade,estado,candidate_count,max_score,
                         suggested_id_agrega_evento,status,created_by,review_note" & titleField & ")
                    SELECT p.pair_key, p.old_norm, a.cidade, a.estado, 2, p.points,
                           CASE WHEN p.old_link=0 OR p.new_link=0 THEN nullif(greatest(p.old_link,p.new_link),0) END,
                           'review', :author, p.note" & titleValue & "
                    FROM proposals p JOIN tb_evento_corridas a ON a.id_evento=p.old_id
                    JOIN tb_evento_corridas b ON b.id_evento=p.new_id
                    WHERE a.ativo AND b.ativo AND coalesce(a.id_agrega_evento,0)=p.old_link
                      AND coalesce(b.id_agrega_evento,0)=p.new_link
                    ON CONFLICT (group_key) DO NOTHING
                    RETURNING id_evento_agrega_review_group,group_key
                ), members AS (
                    INSERT INTO tb_evento_agrega_review_candidates
                        (id_evento_agrega_review_group,id_evento,id_agrega_evento_atual,nome_evento,normalized_name,
                         cidade,estado,tag,data_inicial,score,name_score,city_score,status)
                    SELECT g.id_evento_agrega_review_group,e.id_evento,e.id_agrega_evento,e.nome_evento,
                           CASE WHEN e.id_evento=p.old_id THEN p.old_norm ELSE p.new_norm END,
                           e.cidade,e.estado,e.tag,e.data_inicial,p.points,p.similarity,100,'active'
                    FROM created g JOIN proposals p ON p.pair_key=g.group_key
                    JOIN tb_evento_corridas e ON e.id_evento IN (p.old_id,p.new_id)
                    ORDER BY g.id_evento_agrega_review_group,coalesce(e.data_final,e.data_inicial)
                    RETURNING id_evento_agrega_review_group
                )
                SELECT (SELECT count(*) FROM created) AS groups_added, count(*) AS members_added FROM members",
                {rows={value=serializeJSON(plan.rows),cfsqltype="cf_sql_longvarchar"},
                 author={value=creator,cfsqltype="cf_sql_bigint",null=creator LTE 0}},{timeout=40});
            plan.inserted=val(added.groups_added);
            if (plan.inserted NEQ arrayLen(plan.rows) OR val(added.members_added) NEQ 2*plan.inserted)
                throw(type="AgregaReview.Validation",message="O cadastro ou a fila mudou durante a geração. Gere novamente.");
        }
    }
    return plan;
}

function agregaReviewRun(firstYear,secondYear) {
    var calendar=agregaReviewCalendar(firstYear,secondYear);
    var matches=agregaReviewMatchEditions(calendar,firstYear,secondYear);
    var ids={};
    for (var pair in matches.pairs) {
        ids[pair.leftId]=true;
        ids[pair.rightId]=true;
    }
    return {matches=matches,metrics=agregaReviewMetrics(structKeyList(ids))};
}

function agregaReviewAnalysis(tab,search,level,period,page,perPage) {
    var audit=tab EQ "auditoria";
    var calendar=agregaReviewCalendar(2024,2027,audit);
    var events={};
    var data={items=[],total=0,groups=0,page=page,counts={alta=0,atencao=0,dados=0,regular=0},metrics={},events={}};
    var pairs=[];
    var included={};
    var term=agregaReviewPlainText(search);
    var i=0;
    var id=0;
    var item={};
    var a={};
    var b={};
    var start=0;
    var yr=0;
    var ids=[];
    var result=[];
    if (audit) {
        data.metrics=agregaReviewMetrics(valueList(calendar.id_evento),true);
        pairs=agregaReviewAudit(calendar,data.metrics);
    } else {
        // Cache only IDs and inferred years. The current event name and link are read on each visit.
        var cacheId="business.agrega.clues.v2." & hash(valueList(calendar.id_agrega_evento),"SHA-256");
        var cachedClues=cacheGet(cacheId);
        if (isNull(cachedClues)) {
            cachedClues=agregaReviewMatchEditions(calendar,2024,2027).clues;
            cachePut(cacheId,cachedClues,createTimeSpan(0,0,15,0));
        }
        for (item in cachedClues) {
            for (yr in item.years) arrayAppend(pairs,{leftId=item.eventId,missing=yr,ordinal=item.ordinal});
        }
    }
    for (i=1;i LTE calendar.recordCount;i++) {
        if (!calendar.ativo[i]) continue;
        id=calendar.id_evento[i];
        events[id]={id=id,name=calendar.nome_evento[i],city=calendar.cidade[i],uf=calendar.estado[i],kind=calendar.tipo_corrida[i],
            day=calendar.data_comparacao[i],yr=year(calendar.data_comparacao[i]),tag=calendar.tag[i],
            aggregateId=calendar.id_agrega_evento[i],aggregateName=calendar.nome_evento_agregado[i]};
    }
    for (item in pairs) {
        if (!structKeyExists(events,item.leftId)) continue;
        a=events[item.leftId];
        b=audit ? events[item.rightId] : a;
        if (len(period) AND period NEQ ((audit ? a.yr : item.missing) & "-" & b.yr)) continue;
        if (len(term) AND term NEQ a.id AND term NEQ b.id AND term NEQ a.aggregateId
            AND !find(term,agregaReviewPlainText(a.name & " " & b.name & " " & a.city & " " & b.city & " " & a.aggregateName))) continue;
        if (audit) {
            data.counts[item.level]++;
            if (len(level) AND level NEQ item.level) continue;
            included[item.aggregateId]=true;
        } else {
            item.focus=item.missing EQ 2025 AND b.yr EQ 2026;
            item.sourceYear=b.yr;
        }
        arrayAppend(result,item);
    }
    if (!audit) {
        arraySort(result,function(x,y){
            if (x.focus NEQ y.focus) return x.focus ? -1 : 1;
            if (x.sourceYear NEQ y.sourceYear) return y.sourceYear-x.sourceYear;
            if (x.leftId NEQ y.leftId) return x.leftId-y.leftId;
            return y.missing-x.missing;
        });
    }
    data.groups=structCount(included);
    data.total=arrayLen(result);
    data.pages=max(1,ceiling(data.total/perPage));
    if (page GT data.pages) data.page=1;
    start=(data.page-1)*perPage+1;
    for (i=start;i LTE min(start+perPage-1,data.total);i++) {
        item=result[i];
        arrayAppend(data.items,item);
        data.events[item.leftId]=events[item.leftId];
        if (audit) data.events[item.rightId]=events[item.rightId];
        else arrayAppend(ids,item.leftId);
    }
    if (!audit) data.metrics=agregaReviewMetrics(arrayToList(ids));
    return data;
}

function agregaReviewKm(metric) {
    var parts=[];
    var km="";
    for (km in listToArray(listSort(structKeyList(metric.distances),"numeric"))) {
        arrayAppend(parts,replace(km,".",",") & " km (" & metric.distances[km] & ")");
    }
    return arrayToList(parts," · ");
}

function agregaReviewCourses(metric) {
    var parts=[];
    for (var km in listToArray(listSort(structKeyList(metric.courses),"numeric"))) arrayAppend(parts,replace(km,".",",") & " km");
    return arrayToList(parts," · ");
}

// A second catalogue record may carry the results while its counterpart carries the link.
// Show both IDs for inspection, without combining their arrivals or changing the audit unit.
function agregaReviewSameDay(ids) {
    var hints={};
    if (!len(ids)) return hints;
    var q=queryExecute("
        SELECT x.id_evento AS anchor,x.nome_evento AS original,x.cidade,x.estado,
               y.id_evento,y.nome_evento,y.id_agrega_evento,y.tag
        FROM tb_evento_corridas x JOIN tb_evento_corridas y
          ON y.id_evento<>x.id_evento AND y.ativo AND y.pais=x.pais AND y.tipo_corrida=x.tipo_corrida
         AND coalesce(y.data_final,y.data_inicial)=coalesce(x.data_final,x.data_inicial)
         AND upper(trim(y.estado))=upper(trim(x.estado))
         AND unaccent(lower(trim(y.cidade)))=unaccent(lower(trim(x.cidade)))
        WHERE x.id_evento=ANY(CAST(string_to_array(:ids,',') AS integer[]))
        ORDER BY x.id_evento,y.id_evento",
        {ids={value=ids,cfsqltype="cf_sql_varchar"}},{timeout=10});
    var others={};
    for (var row=1;row LTE q.recordCount;row++) {
        var id=q.anchor[row];
        var peer=q.id_evento[row];
        var a=agregaReviewNormalizeText(q.original[row]);
        var b=agregaReviewNormalizeText(q.nome_evento[row]);
        var city=agregaReviewPlainText(q.cidade[row]);
        var uf=agregaReviewPlainText(q.estado[row]);
        if (a NEQ b) {
            var x=agregaReviewSignature(a,city,uf);
            var y=agregaReviewSignature(b,city,uf);
            if (!structCount(x) OR listSort(structKeyList(x),"text") NEQ listSort(structKeyList(y),"text")) continue;
        }
        if (!structKeyExists(hints,id)) hints[id]=[];
        arrayAppend(hints[id],{id=peer,name=q.nome_evento[row],tag=q.tag[row],link=val(q.id_agrega_evento[row])});
        others[peer]=true;
    }
    var metrics=agregaReviewMetrics(structKeyList(others));
    for (var anchor in hints) {
        for (var hint in hints[anchor]) hint.total=agregaReviewMetric(metrics,hint.id).total;
    }
    return hints;
}
</cfscript>

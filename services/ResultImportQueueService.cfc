component output="false" {
    variables.sqlRoot = getDirectoryFromPath(getCurrentTemplatePath()) & "queries/";
    variables.contextSql = fileRead(variables.sqlRoot & "result_import_context.sql", "utf-8");
    variables.partnerClients = loadPartnerClients();
    // The reviewed batch is server-side input, never a list supplied by the browser.
    variables.reviewedFile=variables.sqlRoot & "racetag_triage.cfm";
    variables.reviewedJson=fileExists(variables.reviewedFile)
        ? trim(replace(fileRead(variables.reviewedFile,"utf-8"),"<cfabort/>","")) : "[]";

    public struct function scopeParams(required boolean unscoped, required numeric accountId) {
        return {unscoped={value=arguments.unscoped,cfsqltype="cf_sql_bit"},
                reviewed_sources={value=variables.reviewedJson,cfsqltype="cf_sql_varchar"},
                partner_clients={value=arrayToList(variables.partnerClients),cfsqltype="cf_sql_varchar"},
                account_id={value=arguments.accountId,cfsqltype="cf_sql_bigint"}};
    }

    public boolean function sameSource(required struct submission, required string inputUrl, required string eventId, string eventSlug="") {
        // Queue completion must describe its original source. Other events belong
        // in their own submissions (or in the internal-admin standalone importer).
        if(compare(trim(arguments.submission.url_resultado),trim(arguments.inputUrl)) NEQ 0) return false;
        var uri=createObject("java","java.net.URI").init(trim(arguments.submission.url_resultado));
        var path=uri.getPath();
        if(reFindNoCase("/data/[^/]+/event\.json$",path)) {
            return compare(reReplaceNoCase(path,"^.*/data/([^/]+)/event\.json$","\1"),trim(arguments.eventId)) EQ 0;
        }
        if(len(trim(arguments.submission.external_event_id))) return compare(trim(arguments.submission.external_event_id),trim(arguments.eventId)) EQ 0;
        var publicUri=createObject("java","java.net.URI").init(trim(arguments.submission.url_resultado_publica));
        var fragment=isNull(publicUri.getFragment()) ? "" : reReplace(publicUri.getFragment(),"^/|/$","","all");
        if(len(fragment)) return compare(fragment,trim(arguments.eventSlug)) EQ 0;
        // A source with no event identifier starts as an isolated submission.
        return true;
    }

    public query function submission(required string submissionId, required boolean unscoped, required numeric accountId) {
        var params=scopeParams(arguments.unscoped,arguments.accountId);
        params.submission_id={value=arguments.submissionId,cfsqltype="cf_sql_varchar"};
        return queryExecute(variables.contextSql & " SELECT item.*,
            CASE WHEN item.paired_number IS NOT NULL THEN item.paired_target ELSE
              (SELECT target FROM reviewed_sources WHERE kind='probable' AND n=item.id_resultado_importacao
                AND event_group=item.event_group AND item.triage_status='pendente' AND item.suggested_event_id IS NULL) END AS review_target,
            " & catalogueDiscoverySql("item")
            & " AS catalogue_discovery FROM result_import_context item WHERE public_id=CAST(:submission_id AS uuid)",params);
    }

    private string function catalogueDiscoverySql(required string rowAlias) {
        // The internal audit, not an external client's idempotency header, is the source of truth.
        return "EXISTS (SELECT 1 FROM public.tb_log provenance WHERE provenance.log_item='result_import_catalog'
            AND provenance.site='RH' AND provenance.log_item_id=CAST(" & arguments.rowAlias & ".public_id AS text))";
    }

    // Only the internal-admin, CSRF-protected POST handler calls this method.
    public boolean function setAwaitingData(required string submissionId, required numeric actorId, required boolean awaiting) {
        if (!reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.submissionId)
            OR arguments.actorId LTE 0 OR arguments.actorId NEQ int(arguments.actorId)) return false;

        var expectedStatus=arguments.awaiting ? "pendente" : "aguardando_dados";
        var initial=submission(arguments.submissionId,true,0);
        if (!initial.recordcount OR initial.queue_status[1] NEQ expectedStatus OR initial.paired_older[1]
            OR compareNoCase(trim(initial.cod_timer[1]),"racezone") NEQ 0) return false;

        // Holding or resuming does not import anything. Use only the already
        // verified group, and refuse changes to its membership under the lock.
        var snapshot=initial.paired_members[1] ?: "";
        var members=len(snapshot) ? deserializeJSON(snapshot) : [{g=initial.event_group[1]}];
        var params=scopeParams(true,0);
        params.snapshot={value=snapshot,cfsqltype="cf_sql_varchar"};
        params.event_group={value=initial.event_group[1],cfsqltype="cf_sql_varchar"};
        params.submission_id={value=arguments.submissionId,cfsqltype="cf_sql_varchar"};
        params.expected_status={value=expectedStatus,cfsqltype="cf_sql_varchar"};
        params.awaiting={value=arguments.awaiting,cfsqltype="cf_sql_bit"};
        params.log_item={value=arguments.awaiting ? "result_import_awaiting_data" : "result_import_resume_data",cfsqltype="cf_sql_varchar"};
        params.actor={value="actor_id:" & arguments.actorId,cfsqltype="cf_sql_varchar"};
        var changed=false;
        transaction isolation="read_committed" {
            queryExecute("SET LOCAL lock_timeout='3s'");
            lockGroups(members);
            // Recheck the latest visible submission and its state after locking.
            // Concurrent link, import and discard actions use the same lock.
            var decision=queryExecute(representativeSql() & " INSERT INTO public.tb_log (log_item,log_item_id,log_user,site)
                SELECT :log_item,m.g,:actor,'RH' FROM representatives r
                CROSS JOIN LATERAL jsonb_to_recordset(coalesce(CAST(r.paired_members AS jsonb),
                    jsonb_build_array(jsonb_build_object('g',r.event_group)))) m(g text)
                WHERE event_group=:event_group AND public_id=CAST(:submission_id AS uuid)
                    AND coalesce(r.paired_members,'')=:snapshot
                    AND queue_status=:expected_status AND lower(trim(cod_timer))='racezone'
                    AND (NOT :awaiting OR (NOT event_active AND saved_link_event_id IS NULL AND suggested_event_id IS NULL))
                RETURNING id_log",params,{timeout=10});
            changed=decision.recordcount EQ arrayLen(members);
        }
        return changed;
    }

    // This method is only called by the internal-admin, CSRF-protected POST handlers.
    // Only a server-derived snapshot can extend one operator action to
    // multiple groups. Recheck both the remote evidence and the database.
    private array function verifiedMembers(required query item) {
        if (arguments.item.paired_older[1]) return [];
        var members=arguments.item.paired_members[1] ?: "";
        if (!len(members)) return [{"g"=arguments.item.event_group[1],"n"=arguments.item.id_resultado_importacao[1]}];
        var entries=deserializeJSON(members);
        var engine=new services.RaceTagQueueProcessor();
        for (var member in entries) {
            if (member.g EQ arguments.item.event_group[1]) continue;
            if (!engine.confirmSourcePair(arguments.item.url_resultado[1],member.url,
                    arguments.item.paired_code[1],arguments.item.client_id[1],true)) return [];
        }
        return entries;
    }

    private void function lockGroups(required array members) {
        var groups=[];
        for (var member in arguments.members) arrayAppend(groups,member.g);
        arraySort(groups,"text");
        for (var groupKey in groups) {
            queryExecute("SELECT pg_advisory_xact_lock(20260914, hashtext(:event_group))",
                {event_group={value=groupKey,cfsqltype="cf_sql_varchar"}});
        }
    }

    public struct function saveManualLink(required string submissionId, required numeric eventId, required numeric previousEventId, required numeric actorId,
        boolean batchReview=false,numeric pairedNumber=0) {
        if (!reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.submissionId)
            OR arguments.actorId LTE 0 OR arguments.actorId NEQ int(arguments.actorId)) return {status="unavailable"};
        if (arguments.eventId LTE 0 OR arguments.eventId GT 2147483647 OR arguments.eventId NEQ int(arguments.eventId)
            OR arguments.previousEventId LT 0 OR arguments.previousEventId GT 2147483647 OR arguments.previousEventId NEQ int(arguments.previousEventId)) {
            return {status="invalid_event"};
        }
        var original=submission(arguments.submissionId,true,0);
        if (!original.recordcount OR original.queue_status[1] NEQ "pendente" OR compareNoCase(trim(original.cod_timer[1]),"racezone") NEQ 0) {
            return {status="unavailable"};
        }
        var paired=arguments.pairedNumber GT 0;
        if (!paired AND val(original.paired_number[1] ?: 0)) return {status="changed"};
        if (paired AND (!arguments.batchReview OR arguments.pairedNumber NEQ val(original.paired_number[1] ?: 0)
            OR arguments.eventId NEQ val(original.paired_target[1] ?: 0))) return {status="changed"};
        var members=verifiedMembers(original);
        if (!arrayLen(members)) return {status="pair_mismatch"};
        var snapshot=original.paired_members[1] ?: "";
        var params=scopeParams(true,0);
        params.event_group={value=original.event_group[1],cfsqltype="cf_sql_varchar"};
        var eventParam={value=arguments.eventId,cfsqltype="cf_sql_integer"};
        var outcome={status="unavailable"};
        transaction isolation="read_committed" {
            queryExecute("SET LOCAL lock_timeout = '3s'");
            lockGroups(members);
            queryExecute("SELECT pg_advisory_xact_lock(20260806, :event_id)", {event_id=eventParam});
            var currentEventId=0;
            var canSave=arguments.batchReview;
            if (!arguments.batchReview) {
                var latest=queryExecute(representativeSql() & " SELECT submission_id, queue_status, cod_timer, saved_link_event_id,paired_members,paired_number
                    FROM representatives WHERE event_group=:event_group",params,{timeout=10});
                canSave=latest.recordcount AND compareNoCase(latest.submission_id[1],arguments.submissionId) EQ 0
                    AND !val(latest.paired_number[1] ?: 0) AND compare(latest.paired_members[1] ?: "",snapshot) EQ 0
                    AND latest.queue_status[1] EQ "pendente" AND compareNoCase(trim(latest.cod_timer[1]),"racezone") EQ 0;
                if (canSave) currentEventId=val(latest.saved_link_event_id[1] ?: "");
            }
            if (canSave) {
                var rowParam={value=original.id_resultado_importacao[1],cfsqltype="cf_sql_bigint"};
                var peerParam={value=arguments.pairedNumber,cfsqltype="cf_sql_bigint"};
                var memberParam={value=len(snapshot) ? snapshot : '[{"g":"' & original.event_group[1] & '","n":' & original.id_resultado_importacao[1] & '}]',cfsqltype="cf_sql_varchar"};
                var pending=queryExecute("SELECT 1 FROM public.tb_resultados_importacoes
                    WHERE id_resultado_importacao IN (SELECT n FROM jsonb_to_recordset(CAST(:members AS jsonb)) m(n bigint))
                    AND status_processamento IN ('pendente','falhou') ORDER BY id_resultado_importacao FOR UPDATE",{members=memberParam});
                var active=queryExecute("SELECT id_evento FROM public.tb_evento_corridas WHERE id_evento=:event_id AND ativo FOR NO KEY UPDATE",{event_id=eventParam});
                if (pending.recordcount NEQ arrayLen(members)) {
                    outcome.status="unavailable";
                } else if (!active.recordcount) {
                    outcome.status="invalid_event";
                } else if (arguments.batchReview) {
                    params.event_id=eventParam;
                    params.submission_number=rowParam;
                    params.paired_number=peerParam;
                    params.snapshot={value=snapshot,cfsqltype="cf_sql_varchar"};
                    params.submission_id={value=arguments.submissionId,cfsqltype="cf_sql_varchar"};
                    params.actor_id={value=arguments.actorId,cfsqltype="cf_sql_bigint"};
                    outcome=insertReviewedLink(params);
                } else if (currentEventId EQ arguments.eventId) {
                    outcome.status="unchanged";
                } else if (currentEventId NEQ arguments.previousEventId) {
                    outcome.status="changed";
                } else {
                    queryExecute("INSERT INTO public.tb_resultados_importacoes_vinculos (event_group,id_evento,id_resultado_importacao,vinculado_por)
                        SELECT g,:event_id,n,:actor_id FROM jsonb_to_recordset(CAST(:members AS jsonb)) m(g text,n bigint)
                        ON CONFLICT (event_group) DO UPDATE SET id_evento=excluded.id_evento,
                            id_resultado_importacao=excluded.id_resultado_importacao,vinculado_por=excluded.vinculado_por,data_vinculo=now()", {
                        members=memberParam,event_id=eventParam,
                        actor_id={value=arguments.actorId,cfsqltype="cf_sql_bigint"}
                    });
                    outcome.status="saved";
                }
            }
        }
        return outcome;
    }

    // Shared by the administrator preview and the locked write. Include durable
    // decisions outside the current page, but never a superseded test mirror.
    private string function conflictSourcesSql() {
        return ", competing_sources AS (
            SELECT DISTINCT ON (event_id,event_group) * FROM (
                SELECT suggested_event_id AS event_id,event_group,id_resultado_importacao,
                       url_resultado,url_resultado_publica,queue_status AS reason
                FROM representatives WHERE event_group<>:event_group AND queue_status IN ('pendente','processando')
                  AND suggested_event_id IS NOT NULL
                UNION ALL
                SELECT l.id_evento,l.event_group,l.id_resultado_importacao,i.url_resultado,i.url_resultado_publica,'saved'
                FROM public.tb_resultados_importacoes_vinculos l
                LEFT JOIN identified_imports i ON i.id_resultado_importacao=l.id_resultado_importacao AND i.event_group=l.event_group
                WHERE l.event_group<>:event_group AND NOT EXISTS (
                    SELECT 1 FROM ignored_tests t WHERE t.event_group=l.event_group)
            ) sources ORDER BY event_id,event_group,(reason='saved'),id_resultado_importacao DESC
        )";
    }

    private array function conflictDetails(required query rows,required numeric eventId) {
        var matcher=new services.RaceTagCatalogMatcher();
        var details=[];
        for (var item in arguments.rows) {
            if (val(item.event_id ?: 0) NEQ arguments.eventId) continue;
            var technical=matcher.reviewUrl(reReplace(trim(item.url_resultado ?: ""),"[/##]+$",""),true);
            arrayAppend(details,{number=item.id_resultado_importacao,reason=item.reason,
                code=len(technical) ? listGetAt(technical,listLen(technical,"/")-1,"/") : "",
                url=technical,publicUrl=matcher.reviewUrl(item.url_resultado_publica ?: "")});
        }
        return details;
    }

    // One scoped-to-the-review query for all proposed destinations, not one per option.
    public void function addReviewConflicts(required string eventGroup,required array events) {
        if (!arrayLen(arguments.events)) return;
        var params=scopeParams(true,0);
        var ids=[];
        for (var choice in arguments.events) arrayAppend(ids,int(choice.eventId));
        params.event_group={value=arguments.eventGroup,cfsqltype="cf_sql_varchar"};
        params.targets={value=arrayToList(ids),list=true,cfsqltype="cf_sql_integer"};
        var rows=queryExecute(representativeSql() & conflictSourcesSql() & "
            SELECT * FROM competing_sources WHERE event_id IN (:targets) ORDER BY id_resultado_importacao DESC",params,{timeout=10});
        for (var candidate in arguments.events) candidate.conflicts=conflictDetails(rows,candidate.eventId);
    }

    // Called under both advisory locks and the submission/event row locks.
    // Approving a suggestion can only add a link, never replace a decision
    // made in another tab. Recheck the whole queue, not just the visible page.
    private struct function insertReviewedLink(required struct params) {
        var result=queryExecute(representativeSql() & conflictSourcesSql() & ", reviewed AS (
            SELECT r.event_group,r.id_resultado_importacao,r.paired_members,
                CASE WHEN r.saved_link_event_id=:event_id THEN 'unchanged'
                     WHEN r.saved_link_event_id IS NOT NULL OR r.suggested_event_id IS NOT NULL
                          OR r.event_active OR r.link_source='ambiguous' THEN 'changed'
                     WHEN EXISTS (SELECT 1 FROM competing_sources WHERE event_id=:event_id)
                     THEN 'conflict' ELSE 'available' END AS decision
            FROM representatives r
            WHERE r.event_group=:event_group AND r.id_resultado_importacao=:submission_number
              AND r.public_id=CAST(:submission_id AS uuid)
              AND r.triage_status='pendente' AND lower(trim(r.cod_timer))='racezone'
              AND coalesce(r.paired_number,0)=:paired_number
              AND coalesce(r.paired_members,'')=:snapshot
              AND (:paired_number=0 OR r.paired_target=:event_id)
        ), inserted AS (
            INSERT INTO public.tb_resultados_importacoes_vinculos (event_group,id_evento,id_resultado_importacao,vinculado_por)
            SELECT m.g,:event_id,m.n,:actor_id FROM reviewed r
            CROSS JOIN LATERAL jsonb_to_recordset(coalesce(CAST(r.paired_members AS jsonb),
                jsonb_build_array(jsonb_build_object('g',r.event_group,'n',r.id_resultado_importacao)))) m(g text,n bigint)
            WHERE decision='available'
            " & (len(arguments.params.snapshot.value) ? "" : "ON CONFLICT (event_group) DO NOTHING") & "
            RETURNING event_group
        )
        SELECT CASE WHEN i.event_group IS NOT NULL THEN 'saved'
                    WHEN r.decision='available' THEN 'changed' ELSE r.decision END AS outcome,
               s.event_id,s.id_resultado_importacao,s.reason,s.url_resultado,s.url_resultado_publica
        FROM reviewed r LEFT JOIN inserted i USING(event_group)
        LEFT JOIN competing_sources s ON r.decision='conflict' AND s.event_id=:event_id
        ORDER BY s.id_resultado_importacao DESC",arguments.params,{timeout=10});
        var response={status=result.recordcount ? result.outcome[1] : "unavailable"};
        if (response.status EQ "conflict") response.conflicts=conflictDetails(result,arguments.params.event_id.value);
        return response;
    }

    public array function searchManualLinkEvents(required string search) {
        var term=left(trim(arguments.search),120);
        var numericSearch=reFind("^[0-9]+$",term) GT 0;
        if (!len(term) OR (numericSearch AND (len(term) GT 10 OR val(term) LT 1 OR val(term) GT 2147483647))
            OR (!numericSearch AND len(term) LT 2)) return [];
        var selected=queryNew("");
        if (numericSearch) {
            selected=queryExecute("SELECT id_evento,nome_evento,cidade,estado,data_inicial FROM public.tb_evento_corridas
                WHERE ativo AND id_evento=:id",{id={value=val(term),cfsqltype="cf_sql_integer"}},{timeout=5});
        } else {
            selected=queryExecute("WITH needle AS (SELECT lower(public.unaccent(CAST(:term AS text))) AS name)
                SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.data_inicial
                FROM public.tb_evento_corridas e CROSS JOIN needle n
                WHERE e.ativo AND position(n.name IN lower(public.unaccent(e.nome_evento)))>0
                ORDER BY lower(public.unaccent(e.nome_evento))=n.name DESC, abs(CAST(e.data_inicial AS date)-current_date),e.nome_evento,e.id_evento LIMIT 20",
                {term={value=term,cfsqltype="cf_sql_varchar"}},{timeout=5});
        }
        var choices=[];
        for (var item in selected) {
            var location=reReplace(trim((item.cidade ?: "") & "/" & (item.estado ?: "")),"^/|/$","","all");
            var label=(isDate(item.data_inicial ?: "") ? dateFormat(item.data_inicial,"dd/mm/yyyy") & " · " : "") & item.nome_evento;
            if (len(location)) label &= " · " & location;
            arrayAppend(choices,{eventId=item.id_evento,label=label & " · ID " & item.id_evento});
        }
        return choices;
    }

    public array function expressCityChoices(required string uf, required string search) {
        var state=uCase(trim(arguments.uf));
        var term=trim(arguments.search);
        if (!listFind("AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SE,SP,TO",state)
            OR len(term) LT 2 OR len(term) GT 100) return [];
        var matches=queryExecute("WITH needle AS (
            SELECT regexp_replace(lower(public.unaccent(CAST(:term AS text))),'[^a-z0-9]','','g') AS search_key
        ), candidates AS (
            SELECT DISTINCT cod_cidade,nome_cidade,
                regexp_replace(lower(public.unaccent(nome_cidade)),'[^a-z0-9]','','g') AS city_key
            FROM public.tb_cidades WHERE uf=:uf AND cod_cidade>0
        ), ranked AS MATERIALIZED (
            SELECT c.cod_cidade,c.nome_cidade,n.search_key,c.city_key,
                CASE WHEN c.city_key=n.search_key THEN 0 WHEN strpos(c.city_key,n.search_key)=1 THEN 1
                     WHEN strpos(c.city_key,n.search_key)>1 THEN 2 ELSE 3 END AS rank_order,
                CASE WHEN length(n.search_key)>=5 AND abs(length(c.city_key)-length(n.search_key))<=2
                     THEN public.similarity(c.city_key,n.search_key) ELSE 0 END AS similarity_score
            FROM candidates c CROSS JOIN needle n WHERE length(n.search_key)>=2
        ) SELECT cod_cidade,nome_cidade FROM ranked
          WHERE rank_order<3 OR (similarity_score>=0.70 AND NOT EXISTS (SELECT 1 FROM ranked WHERE rank_order<3))
          ORDER BY rank_order,similarity_score DESC,nome_cidade,cod_cidade LIMIT 20",{
            uf={value=state,cfsqltype="cf_sql_varchar"},term={value=term,cfsqltype="cf_sql_varchar"}
        },{timeout=5});
        var choices=[];
        for (var item in matches) arrayAppend(choices,{cityId=item.cod_cidade,label=item.nome_cidade & "/" & state});
        return choices;
    }

    // Preview the reviewed cohort, independent of page and filter. Neither
    // provider calls nor the original data alone can authorize a catalogue write.
    public array function reviewedBatch(required string kind) {
        if (!listFind("probable,express",arguments.kind)) return [];
        var params=scopeParams(true,0);
        params.kind={value=arguments.kind,cfsqltype="cf_sql_varchar"};
        var rows=queryExecute(representativeSql() & "
            SELECT r.submission_id,r.id_resultado_importacao,r.event_group,r.url_resultado,r.url_resultado_publica,
                   r.external_event_id,r.client_id,r.cod_timer,t.target,e.nome_evento,
                   r.paired_number,r.paired_timer_url,r.paired_public_url,r.paired_members
            FROM representatives r JOIN reviewed_sources t ON t.event_group=r.event_group AND t.n=r.id_resultado_importacao
            LEFT JOIN public.tb_evento_corridas e ON e.id_evento=t.target AND e.ativo
            WHERE t.kind=:kind AND r.triage_status='pendente' AND r.saved_link_event_id IS NULL
              AND r.suggested_event_id IS NULL AND r.link_source=''
              AND (t.kind='express' OR e.id_evento IS NOT NULL)
            ORDER BY t.n",params,{timeout=10});
        var items=[];
        var proposals={};
        for (var entry in deserializeJSON(variables.reviewedJson)) proposals[toString(entry.n)]=entry;
        for (var rec in rows) {
            var item={submissionId=rec.submission_id,number=rec.id_resultado_importacao,name=rec.nome_evento ?: ""};
            if (val(rec.paired_number ?: 0)) {
                item.pairedNumber=rec.paired_number;
                item.timerUrl=rec.paired_timer_url;
                item.timerPublicUrl=rec.paired_public_url ?: "";
            }
            if (arguments.kind EQ "express") {
                var draft=proposals[toString(rec.id_resultado_importacao)];
                var refs=expressSourceReferences(rec.url_resultado,rec.url_resultado_publica ?: "",
                    rec.external_event_id ?: "",rec.client_id,rec.cod_timer);
                if (len(rec.paired_members ?: "")) {
                    refs=expressSourceReferences(rec.paired_timer_url,rec.paired_public_url ?: "",
                        rec.external_event_id ?: "",rec.client_id,rec.cod_timer);
                }
                item.name=draft.name;
                item.startDate=draft.start;
                item.endDate=draft.finish;
                item.place=draft.place;
                item.city=draft.city;
                item.uf=draft.uf;
                item.cityId=0;
                item.type=draft.type;
                item.distances=draft.distances;
                item.blocked=draft.blocked;
                item.warning=draft.warning;
                item.url=refs.technicalUrl ?: "";
                item.publicUrl=new services.RaceTagCatalogMatcher().reviewUrl(refs.publicUrl ?: "");
                item.stamp=expressReviewStamp(draft,rec.submission_id,rec.url_resultado,rec.url_resultado_publica ?: "",rec.paired_members ?: "");
                if (structIsEmpty(refs)) {
                    item.blocked=true;
                    item.warning="Confira a URL da origem no cadastro individual.";
                }
            }
            arrayAppend(items,item);
        }
        if (arguments.kind EQ "express" AND arrayLen(items)) fillReviewedCities(items);
        return items;
    }

    private void function fillReviewedCities(required array items) {
        var cities=queryExecute("WITH requested AS (
            SELECT n,uf,city FROM jsonb_to_recordset(CAST(:drafts AS jsonb)) AS d(n bigint,kind text,uf text,city text)
            WHERE kind='express'
        ) SELECT r.n,min(c.cod_cidade) AS city_id FROM requested r
          JOIN public.tb_cidades c ON c.uf=r.uf AND c.cod_cidade>0
            AND regexp_replace(lower(public.unaccent(c.nome_cidade)),'[^a-z0-9]','','g')=
                regexp_replace(lower(public.unaccent(r.city)),'[^a-z0-9]','','g')
          GROUP BY r.n HAVING count(DISTINCT c.cod_cidade)=1",
            {drafts={value=variables.reviewedJson,cfsqltype="cf_sql_varchar"}},{timeout=5});
        var matched={};
        for (var city in cities) matched[toString(city.n)]=city.city_id;
        for (var item in arguments.items) item.cityId=matched[toString(item.number)] ?: 0;
    }

    private string function expressReviewStamp(required struct draft,required string submissionId,required string url,required string publicUrl,required string members) {
        var row=arguments.draft;
        return hash(serializeJSON([row.n,row.g,row.code,row.name,row.start,row.finish,row.place,row.city,row.uf,
            row.type,row.distances,row.blocked,row.warning,lCase(arguments.submissionId),arguments.url,arguments.publicUrl,arguments.members]),"SHA-256");
    }

    private boolean function currentExpressReview(required query latest,required query pending,required string stamp) {
        if (!reFindNoCase("^[a-f0-9]{64}$",arguments.stamp) OR arguments.latest.triage_status[1] NEQ "pendente"
            OR len(arguments.latest.link_source[1]) OR arguments.latest.review_kind[1] NEQ "express") return false;
        for (var draft in deserializeJSON(variables.reviewedJson)) {
            if (draft.kind EQ "express" AND !draft.blocked AND draft.n EQ arguments.latest.id_resultado_importacao[1]
                AND compare(draft.g,arguments.latest.event_group[1]) EQ 0) {
                return compare(arguments.stamp,expressReviewStamp(draft,arguments.latest.submission_id[1],
                    arguments.pending.url_resultado[1],arguments.pending.url_resultado_publica[1] ?: "",arguments.latest.paired_members[1] ?: "")) EQ 0;
            }
        }
        return false;
    }

    private any function expressDay(required string value) {
        if (!reFind("^20[0-9]{2}-[0-9]{2}-[0-9]{2}$",arguments.value)) return "";
        try {
            var parsed=createDate(val(left(arguments.value,4)),val(mid(arguments.value,6,2)),val(right(arguments.value,2)));
            return dateFormat(parsed,"yyyy-mm-dd") EQ arguments.value ? parsed : "";
        } catch (any invalidDay) { return ""; }
    }

    // These are catalogue references, not permission to import or publish results.
    public struct function expressSourceReferences(required string technicalUrl, required string publicUrl,
            required string externalEventId, required string clientId, required string timerCode) {
        if (compareNoCase(trim(arguments.timerCode),"racezone") NEQ 0) return {};
        var source=new services.RaceTagQueueProcessor().automaticSource(arguments.technicalUrl,arguments.externalEventId,
            arguments.clientId,arguments.timerCode);
        if (structIsEmpty(source)) return {};
        var references={technicalUrl=source.eventUrl,publicUrl=""};
        var candidate=trim(arguments.publicUrl);
        if (!len(candidate) OR len(candidate) GT 2048 OR reFind("[[:cntrl:]]",candidate)) return references;
        try {
            var uri=createObject("java","java.net.URI").init(candidate);
            var domain=reReplace(uri.getHost() ?: "","\.$","");
            if (compareNoCase(uri.getScheme() ?: "","https") EQ 0 AND isNull(uri.getUserInfo())
                AND reFindNoCase("^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z](?:[a-z0-9-]{0,61}[a-z0-9])?$",domain)
                AND NOT reFindNoCase("(^|\.)(roadrunners|openresults|runnerhub)\.run$",domain)
                AND NOT reFindNoCase("\.json/?$",uri.getPath() ?: "")) {
                references.publicUrl=candidate;
            }
        } catch (any invalidUrl) {}
        return references;
    }

    // Catalog-only creation: the event and verified source link commit together.
    // There is no provider I/O, result authorization override or queue claim here.
    public struct function createExpressEvent(required string submissionId, required struct eventData, required numeric actorId, required string remoteAddress,
        string reviewStamp) {
        if (arguments.actorId LTE 0 OR arguments.actorId NEQ int(arguments.actorId)
            OR !reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.submissionId)) return {status="unavailable"};
        var invalid={status="invalid",message="Confira o nome, as datas, o município e a modalidade da prova."};
        for (var field in ["name","startDate","endDate","cityId","uf","type"]) {
            if (!structKeyExists(arguments.eventData,field) OR isNull(arguments.eventData[field]) OR !isSimpleValue(arguments.eventData[field])) return invalid;
        }
        var title=trim(reReplace(arguments.eventData.name & "","[[:space:]]+"," ","all"));
        var start=expressDay(trim(arguments.eventData.startDate));
        var finish=expressDay(trim(arguments.eventData.endDate));
        var state=uCase(trim(arguments.eventData.uf));
        var eventType=lCase(trim(arguments.eventData.type));
        var municipality=trim(arguments.eventData.cityId & "");
        if (len(title) LT 3 OR len(title) GT 180 OR reFind("[<>[:cntrl:]]",title) OR !isDate(start) OR !isDate(finish)
            OR dateDiff("d",start,finish) LT 0 OR dateDiff("d",start,finish) GT 14
            OR !listFind("rua,trail,treino",eventType) OR !reFind("^[1-9][0-9]{0,9}$",municipality) OR val(municipality) GT 2147483647) return invalid;
        var location={};
        try {
            location=new services.EventLocationPolicy().resolve({pais="BR",cidade=municipality,estado=state},{});
        } catch (BusinessDelegation.Validation invalidLocation) {
            return {status="invalid",message="Selecione um município válido da UF escolhida."};
        }
        var original=submission(arguments.submissionId,true,0);
        if (!original.recordcount OR original.queue_status[1] NEQ "pendente" OR original.event_active[1]
            OR val(original.saved_link_event_id[1] ?: 0) GT 0 OR compareNoCase(trim(original.cod_timer[1]),"racezone") NEQ 0) {
            return {status="unavailable"};
        }
        var members=verifiedMembers(original);
        if (!arrayLen(members)) return {status="unavailable",message="Confira as origens antes de cadastrar a prova."};
        var snapshot=original.paired_members[1] ?: "";
        var scopeParamsForLink=scopeParams(true,0);
        var groupParam={value=original.event_group[1],cfsqltype="cf_sql_varchar"};
        scopeParamsForLink.event_group=groupParam;
        var eventParams={
            title={value=title,cfsqltype="cf_sql_varchar"},city={value=location.cidade,cfsqltype="cf_sql_varchar"},
            city_id={value=location.cod_cidade,cfsqltype="cf_sql_integer"},uf={value=location.estado,cfsqltype="cf_sql_varchar"},
            start_day={value=start,cfsqltype="cf_sql_date"},end_day={value=finish,cfsqltype="cf_sql_date"},
            event_type={value=eventType,cfsqltype="cf_sql_varchar"}
        };
        var result={status="unavailable"};
        transaction isolation="read_committed" {
            queryExecute("SET LOCAL lock_timeout='3s'");
            lockGroups(members);
            // Serialize duplicate checking for the same municipality across different source groups.
            queryExecute("SELECT pg_advisory_xact_lock(20261128,:city_id)",{city_id=eventParams.city_id});
            var latest=queryExecute(representativeSql() & " SELECT r.submission_id,r.id_resultado_importacao,r.queue_status,r.event_active,
                r.saved_link_event_id,r.triage_status,r.event_group,r.link_source,t.kind AS review_kind,r.paired_members
                FROM representatives r LEFT JOIN reviewed_sources t ON t.n=r.id_resultado_importacao AND t.event_group=r.event_group
                WHERE r.event_group=:event_group",scopeParamsForLink,{timeout=10});
            if (latest.recordcount AND compareNoCase(latest.submission_id[1],arguments.submissionId) EQ 0
                AND compare(latest.paired_members[1] ?: "",snapshot) EQ 0
                AND latest.queue_status[1] EQ "pendente" AND !latest.event_active[1] AND val(latest.saved_link_event_id[1] ?: 0) EQ 0) {
                var numberParam={value=latest.id_resultado_importacao[1],cfsqltype="cf_sql_bigint"};
                var pending=queryExecute("SELECT url_resultado,url_resultado_publica,external_event_id,client_id,cod_timer
                    FROM public.tb_resultados_importacoes WHERE id_resultado_importacao=:number
                    AND status_processamento='pendente' FOR UPDATE",{number=numberParam});
                if (pending.recordcount AND (!structKeyExists(arguments,"reviewStamp")
                    OR currentExpressReview(latest,pending,arguments.reviewStamp))) {
                    var sourceRefs=expressSourceReferences(pending.url_resultado[1],pending.url_resultado_publica[1] ?: "",
                        pending.external_event_id[1] ?: "",pending.client_id[1],pending.cod_timer[1]);
                    if (len(snapshot)) {
                        sourceRefs=expressSourceReferences(original.paired_timer_url[1],original.paired_public_url[1] ?: "",
                            original.paired_code[1],pending.client_id[1],pending.cod_timer[1]);
                    }
                    if (!structIsEmpty(sourceRefs)) {
                        eventParams.technical_url={value=sourceRefs.technicalUrl,cfsqltype="cf_sql_varchar"};
                        eventParams.public_url={value=sourceRefs.publicUrl,cfsqltype="cf_sql_varchar",null=!len(sourceRefs.publicUrl)};
                        result=insertExpressCatalogEvent(eventParams,finish,groupParam,numberParam,arguments.actorId,arguments.remoteAddress,
                            structKeyExists(arguments,"reviewStamp"));
                        if (result.status EQ "created" AND len(snapshot)) {
                            queryExecute("INSERT INTO public.tb_resultados_importacoes_vinculos
                                (event_group,id_evento,id_resultado_importacao,vinculado_por)
                                SELECT g,:target,n,:actor FROM jsonb_to_recordset(CAST(:members AS jsonb)) m(g text,n bigint)
                                WHERE g<>:primary_group",{
                                primary_group=groupParam,members={value=snapshot,cfsqltype="cf_sql_varchar"},
                                actor={value=arguments.actorId,cfsqltype="cf_sql_bigint"},
                                target={value=result.eventId,cfsqltype="cf_sql_integer"}});
                        }
                    }
                }
            }
        }
        return result;
    }

    private struct function insertExpressCatalogEvent(required struct params, required date finish, required struct groupParam, required struct numberParam,
            required numeric actorId, required string remoteAddress, required boolean batch) {
        var p=arguments.params;
        // Also catch exact inactive records, which are hidden from the suggestion matcher.
        var existing=queryExecute("SELECT id_evento,ativo FROM public.tb_evento_corridas
            WHERE estado=:uf AND data_inicial<=CAST(:end_day AS date)+:radius
              AND coalesce(data_final,data_inicial)>=CAST(:start_day AS date)-:radius
              AND (cod_cidade=:city_id OR regexp_replace(lower(public.unaccent(coalesce(cidade,''))),'[^a-z0-9]','','g')=
                  regexp_replace(lower(public.unaccent(CAST(:city AS text))),'[^a-z0-9]','','g'))
              AND regexp_replace(lower(public.unaccent(nome_evento)),'[^a-z0-9]','','g')=
                  regexp_replace(lower(public.unaccent(CAST(:title AS text))),'[^a-z0-9]','','g')
            ORDER BY ativo DESC,id_evento LIMIT 1",{uf=p.uf,end_day=p.end_day,start_day=p.start_day,city_id=p.city_id,city=p.city,title=p.title,
                radius={value=arguments.batch ? 7 : 0,cfsqltype="cf_sql_integer"}},{timeout=5});
        if (existing.recordcount AND !existing.ativo[1]) return {status="duplicate",events=[],
            message="Já existe um cadastro inativo com os mesmos dados (ID " & existing.id_evento[1] & "). Confira no cadastro completo."};
        var suggestion=new services.RaceTagCatalogMatcher().match(p.title.value,p.city.value,p.uf.value,p.start_day.value,p.end_day.value);
        if (arguments.batch AND suggestion.status EQ "no_match") {
            suggestion=new services.RaceTagCatalogMatcher().match(p.title.value,p.city.value,p.uf.value,p.start_day.value,p.end_day.value,true);
        }
        if (existing.recordcount OR listFind("probable,review",suggestion.status)) {
            return {status="duplicate",events=suggestion.events,message="Há uma prova parecida no catálogo. Confira antes de criar outra."};
        }
        if (suggestion.status NEQ "no_match") return {status="invalid",message="Informe um nome mais específico para conferir possíveis duplicatas."};

        var slug=queryExecute("SELECT btrim(regexp_replace(lower(public.unaccent(CAST(:title AS text))), '[^a-z0-9]+', '-', 'g'),'-') AS tag",
            {title=p.title},{timeout=5});
        var baseTag=year(arguments.finish) & "-" & left(slug.tag[1],180);
        for (var attempt=1;attempt LTE 8;attempt++) {
            var suffix=attempt EQ 1 ? "" : "-" & lCase(p.uf.value) & "-" & p.city_id.value & (attempt GT 2 ? "-" & attempt : "");
            p.tag={value=baseTag & suffix,cfsqltype="cf_sql_varchar"};
            var created=queryExecute("INSERT INTO public.tb_evento_corridas
                (nome_evento,cidade,cod_cidade,estado,pais,localizacoes,data_inicial,data_final,tag,tipo_corrida,ativo,url_wiclax,url_resultado)
                VALUES (:title,:city,:city_id,:uf,'BR',CAST('{}' AS jsonb),:start_day,:end_day,:tag,:event_type,true,:technical_url,:public_url)
                ON CONFLICT (tag) DO NOTHING RETURNING id_evento",p);
            if (!created.recordcount) continue;
            var eventId=created.id_evento[1];
            queryExecute("INSERT INTO public.tb_resultados_importacoes_vinculos (event_group,id_evento,id_resultado_importacao,vinculado_por)
                VALUES (:event_group,:event_id,:submission_number,:actor_id)",{
                event_group=arguments.groupParam,event_id={value=eventId,cfsqltype="cf_sql_integer"},
                submission_number=arguments.numberParam,actor_id={value=arguments.actorId,cfsqltype="cf_sql_bigint"}
            });
            queryExecute("INSERT INTO public.tb_log (log_item,log_item_id,log_user,site)
                VALUES ('criar_evento_expresso',:audit_id,:remote_address,'RH')",{
                audit_id={value=arguments.actorId & "," & eventId & "," & arguments.numberParam.value,cfsqltype="cf_sql_varchar"},
                remote_address={value=left(arguments.remoteAddress,128),cfsqltype="cf_sql_varchar"}
            });
            return {status="created",eventId=eventId};
        }
        return {status="duplicate",events=[],message="Já existem cadastros com esse nome. Confira o catálogo antes de criar."};
    }

    // Call inside the successful import transaction. GETs only derive the archive state.
    public numeric function archivePrevious(required string submissionId, required boolean unscoped, required numeric accountId) {
        var params=scopeParams(arguments.unscoped,arguments.accountId);
        params.submission_id={value=arguments.submissionId,cfsqltype="cf_sql_varchar"};
        var archived=queryExecute(variables.contextSql & fileRead(variables.sqlRoot & "result_import_archive.sql","utf-8"),params);
        return archived.recordcount;
    }

    public numeric function discardSubmissions(required string submissionId, required boolean unscoped, required numeric accountId, boolean grouped=false) {
        if (!reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.submissionId)) return 0;
        var initial=submission(arguments.submissionId,arguments.unscoped,arguments.accountId);
        if (!initial.recordcount OR !listFind("pendente,falhou",initial.queue_status[1])) return 0;
        var params=scopeParams(arguments.unscoped,arguments.accountId);
        params.submission_id={value=arguments.submissionId,cfsqltype="cf_sql_varchar"};
        params.event_group={value=initial.event_group[1],cfsqltype="cf_sql_varchar"};
        params.grouped={value=arguments.grouped,cfsqltype="cf_sql_bit"};
        var total=0;
        transaction isolation="read_committed" {
            queryExecute("SET LOCAL lock_timeout='3s'");
            queryExecute("SELECT pg_advisory_xact_lock(20260914,hashtext(:event_group))",{event_group=params.event_group});
            var pending=queryExecute("SELECT 1 FROM public.tb_resultados_importacoes
                WHERE public_id=CAST(:submission_id AS uuid) AND status_processamento IN ('pendente','falhou') FOR UPDATE",
                {submission_id=params.submission_id});
            if (pending.recordcount) {
                // The selected call is the cutoff. Never include a newer webhook or widen the account scope.
                var canceled=queryExecute(variables.contextSql & ", cutoff AS (
                    SELECT public_id,event_group,data_recebimento,id_resultado_importacao
                    FROM result_import_context
                    WHERE public_id=CAST(:submission_id AS uuid) AND event_group=:event_group
                      AND queue_status IN ('pendente','falhou')
                ) UPDATE public.tb_resultados_importacoes AS target
                  SET status_processamento='cancelado',data_atualizacao=now()
                  FROM result_import_context AS candidate JOIN cutoff USING (event_group)
                  WHERE target.public_id=candidate.public_id AND target.status_processamento IN ('pendente','falhou')
                    AND candidate.queue_status IN ('pendente','falhou') AND (
                        candidate.public_id=cutoff.public_id OR (:grouped AND
                        (candidate.data_recebimento,candidate.id_resultado_importacao) < (cutoff.data_recebimento,cutoff.id_resultado_importacao))
                    ) RETURNING target.public_id",params,{timeout=10});
                total=canceled.recordcount;
            }
        }
        return total;
    }

    private string function representativeSql() {
        // Only verified peers may share an operational row. Never infer
        // equivalence from a shared RR event or a MyCrono path alone.
        return variables.contextSql & ", representatives AS (
            SELECT DISTINCT ON (event_group) r.*,paired_timer_url AS timer_event_url,paired_public_url AS timer_public_url
            FROM result_import_context r WHERE queue_status NOT IN ('cancelado','arquivado') AND paired_older=0
            ORDER BY event_group, data_recebimento DESC, id_resultado_importacao DESC
        )";
    }

    private string function automaticCandidatesCte() {
        return ", automatic_candidates AS (
            SELECT r.* FROM representatives r
            WHERE (r.queue_status='pendente' OR (r.queue_status='falhou' AND r.erro_codigo='ProcedureError'))
              AND r.event_active AND lower(trim(r.cod_timer))='racezone'
              AND NOT r.test_source AND r.reviewed_block='' AND r.mirror_block='' AND NOT coalesce(r.paired_busy,false)
              AND NOT EXISTS (
                  SELECT 1 FROM representatives competing
                  WHERE competing.suggested_event_id=r.suggested_event_id AND competing.event_group<>r.event_group
                    AND (competing.queue_status IN ('pendente','processando')
                         OR (r.queue_status='falhou' AND competing.queue_status='falhou' AND competing.erro_codigo='ProcedureError'))
              )
              AND NOT r.has_newer_event_import
        )";
    }

    public query function processingCandidate(required string submissionId, required boolean unscoped, required numeric accountId, string queueStatus="pendente") {
        var params=scopeParams(arguments.unscoped,arguments.accountId);
        params.submission_id={value=arguments.submissionId,cfsqltype="cf_sql_varchar"};
        params.queue_status={value=arguments.queueStatus,cfsqltype="cf_sql_varchar"};
        return queryExecute(representativeSql() & automaticCandidatesCte() & " SELECT * FROM automatic_candidates
            WHERE public_id=CAST(:submission_id AS uuid) AND queue_status=:queue_status",params);
    }

    public array function batchCandidates(required struct filters, required boolean unscoped, required numeric accountId) {
        var params=scopeParams(arguments.unscoped,arguments.accountId);
        var filtersSql=queueWhere(arguments.filters,params);
        bindSourceParams(params);
        var retry=arguments.filters.status EQ "falhou";
        var candidatesSql=retry ? automaticCandidatesCte() & retryBatchCte(filtersSql) & " SELECT submission_id FROM batch_ready"
            : ", filtered_representatives AS (SELECT * FROM representatives" & filtersSql & ")" & reviewCtes()
                & " SELECT submission_id FROM queue_review WHERE event_active AND manual_review_reason=''";
        var candidates=queryExecute(representativeSql() & candidatesSql & "
            ORDER BY CASE WHEN split_part(erro_codigo,':',1)='queue_check_deferred' OR erro_codigo='ProcedureError' THEN data_atualizacao END NULLS FIRST,
                data_recebimento DESC, id_resultado_importacao DESC LIMIT 10",params,{timeout=10});
        return listToArray(valueList(candidates.submission_id));
    }

    public string function automaticSourcePattern(boolean allowPartnerDomains=false) {
        var host="resultados\.racetag\.com\.br";
        if (arguments.allowPartnerDomains) {
            var platformDomains="(?:[a-z0-9-]+\.)*(?:runnerhub\.run|roadrunners\.run|openresults\.run)/";
            host="(?!" & platformDomains & ")(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z](?:[a-z0-9-]{0,61}[a-z0-9])?";
        }
        // Sole capture is the technical event ID, shared by PostgreSQL and CFML.
        return "^https://" & host & "/(?:[A-Za-z0-9_-]+/)*data/([A-Za-z0-9_-]{1,128})/event\.json$";
    }

    public boolean function partnerDomainsAllowed(required string clientId, required string timerCode) {
        return compareNoCase(trim(arguments.timerCode),"racezone") EQ 0
            AND arrayFind(variables.partnerClients,lCase(trim(arguments.clientId))) GT 0;
    }

    private array function loadPartnerClients() {
        var clients=[];
        var registry=variables.sqlRoot & "racetag_automatic_origins.json";
        if (fileExists(registry)) {
            var config=deserializeJSON(fileRead(registry,"utf-8"));
            if (isStruct(config) AND structKeyExists(config,"partnerClients") AND isArray(config.partnerClients)) {
                for (var partnerClient in config.partnerClients) {
                    if (isSimpleValue(partnerClient) AND reFind("^[a-z0-9_.-]{1,128}$",partnerClient)) arrayAppend(clients,partnerClient);
                }
            }
        }
        return clients;
    }

    private void function bindSourceParams(required struct params) {
        arguments.params.official_pattern={value=automaticSourcePattern(),cfsqltype="cf_sql_varchar"};
        arguments.params.partner_pattern={value=automaticSourcePattern(true),cfsqltype="cf_sql_varchar"};
        arguments.params.partner_clients={value=arrayToList(variables.partnerClients),cfsqltype="cf_sql_varchar"};
    }

    private string function sourceEventIdSql() {
        return "CASE WHEN length(btrim(url_resultado))<=2048 THEN substring(btrim(url_resultado) from CASE
            WHEN lower(btrim(client_id))=ANY(string_to_array(:partner_clients,',')) THEN :partner_pattern
            ELSE :official_pattern END) END";
    }

    private string function validSourceSql() {
        return "source_event_id IS NOT NULL AND (nullif(btrim(external_event_id),'') IS NULL
            OR btrim(external_event_id) COLLATE ""C"" = source_event_id)";
    }

    private string function deferredCooldownSql() {
        return "(split_part(erro_codigo,':',1) IS DISTINCT FROM 'queue_check_deferred'
                 OR data_atualizacao <= now()-interval '1 hour')";
    }

    private string function retryBatchCte(required string whereSql) {
        return ", batch_checked AS (
            SELECT c.*, " & sourceEventIdSql() & " AS source_event_id
            FROM automatic_candidates c" & arguments.whereSql & " AND queue_status='falhou'
        ), batch_ready AS (
            SELECT * FROM batch_checked WHERE " & validSourceSql() & "
        )";
    }

    private string function originCheckSql() {
        return representativeSql() & ", origin_checks AS (
            SELECT r.event_group,r.id_resultado_importacao,r.client_id,r.data_url_key,r.data_recebimento,
                   p.id_evento,p.peer_url,p.race_code,p.proof_key
            FROM representatives r JOIN origin_pairs p USING(event_group)
            WHERE r.queue_status='pendente' AND r.confirmed_peer IS NULL AND r.link_source<>'ambiguous'
              AND r.mirror_block='' AND r.paired_members IS NULL
              AND (r.suggested_event_id IS NULL OR r.suggested_event_id=p.id_evento)
              AND trim(r.url_resultado)=r.data_url_key
        )";
    }

    private string function pendingMirrorsSql(boolean recheck=false) {
        // Explicit operator rechecks use the original proof keys, never URLs
        // supplied by a caller. Exclude split races and live import vetoes.
        if (arguments.recheck) return variables.contextSql & ", pending_mirrors AS (
            SELECT c.*,d.proposal FROM mirror_checks c JOIN mirror_decisions d USING(leader)
            JOIN mirror_targets t USING(leader)
            WHERE d.blocked='origin_mismatch' AND NOT t.invalidated AND NOT d.busy AND NOT d.published
              AND c.proof_key=ANY(string_to_array(:review_proofs,','))
        )";
        return variables.contextSql & ", pending_mirrors AS (
            SELECT c.*,d.proposal FROM mirror_checks c JOIN mirror_decisions d USING(leader)
            WHERE d.blocked='origin_pending' AND NOT d.busy AND NOT d.published
              AND (c.verdict IS NULL OR c.verdict='result_import_mirror_retry')
        )";
    }

    // The proof includes both source groups and their current submission IDs.
    // A new webhook invalidates it even if it reuses exactly the same URLs.
    public boolean function confirmPendingMirror(struct attempt={},array reviewProofs=[]) {
        var recheck=arrayLen(arguments.reviewProofs) GT 0;
        var sql=pendingMirrorsSql(recheck);
        var params=scopeParams(true,0);
        if (recheck) {
            if (arrayLen(arguments.reviewProofs) GT 10) return false;
            for (var proof in arguments.reviewProofs) {
                if (!reFind("^[a-f0-9]{32}$",proof)) return false;
            }
            params.review_proofs={value=arrayToList(arguments.reviewProofs),cfsqltype="cf_sql_varchar"};
        }
        var checks=queryExecute(sql & " SELECT * FROM pending_mirrors
            ORDER BY verdict NULLS FIRST,proposal IS NULL,leader,proof_key",params,{timeout=10});
        if (!checks.recordCount) return false;
        var engine=new services.RaceTagQueueProcessor();
        var decisions=[];
        var attempts=0;
        var started=getTickCount();
        for (var item in checks) {
            // Leave room in the 105s job for the final SQL check and one import.
            // Slow sources, mismatches and retries all consume a slot.
            if (attempts GTE 10 OR getTickCount()-started GTE 20000) break;
            var key="business-racetag-mirror-" & item.proof_key;
            if (!recheck AND len(item.verdict ?: "")) {
                try { if (!isNull(cacheGet(key))) continue; } catch (any noCache) {}
            }
            arguments.attempt.checked=true;
            attempts++;
            var verdict=engine.checkMirror(item.first_url,item.second_url,item.race_code,item.api_client);
            var decision="result_import_mirror_ok";
            if (verdict EQ "mismatch") decision="result_import_mirror_mismatch";
            else if (verdict NEQ "confirmed") {
                if (recheck) continue;
                try { cachePut(key,true,createTimeSpan(0,1,0,0)); } catch (any noCache) {}
                if (len(item.verdict ?: "")) continue;
                decision="result_import_mirror_retry";
            }
            arrayAppend(decisions,[item.proof_key,decision]);
        }
        if (!arrayLen(decisions)) return false;
        // Recheck the live queue once, after all HTTP calls. A newer webhook,
        // conflicting link or concurrent import invalidates only its own pair.
        params.decisions={value=serializeJSON(decisions),cfsqltype="cf_sql_varchar"};
        // A reviewed triple must be rechecked in full. Never release it using
        // a stale positive verdict if the other provider file is unavailable.
        var completeReview=recheck ? "
            WHERE NOT EXISTS (
                SELECT 1 FROM mirror_checks peer WHERE peer.leader=p.leader
                  AND NOT EXISTS (SELECT 1 FROM checked v WHERE v.proof_key=peer.proof_key)
            )" : "";
        var saved=queryExecute(sql & ", checked AS (
            SELECT entry->>0 AS proof_key,entry->>1 AS decision
            FROM jsonb_array_elements(CAST(:decisions AS jsonb)) AS batch(entry)
        )
            INSERT INTO public.tb_log (log_item,log_item_id,log_user,site)
            SELECT v.decision,p.proof_key,'system/racetag-cron','RH'
            FROM pending_mirrors p JOIN checked v USING(proof_key)" & completeReview & "
            RETURNING log_item",params,{timeout=10});
        return listFind(valueList(saved.log_item),"result_import_mirror_ok") GT 0;
    }

    // Only fall back to a catalogue check when no mirror used the HTTP budget.
    public boolean function confirmPendingOrigin() {
        var attempt={checked=false};
        var confirmed=confirmPendingMirror(attempt);
        if (attempt.checked) return confirmed;
        var params=scopeParams(true,0);
        var sql=originCheckSql();
        var pairs=queryExecute(sql & " SELECT * FROM origin_checks ORDER BY data_recebimento,id_resultado_importacao",params,{timeout=10});
        for (var item in pairs) {
            var key="business-racetag-check-" & item.proof_key;
            try {
                if (!isNull(cacheGet(key))) continue;
                cachePut(key,true,createTimeSpan(0,1,0,0));
            } catch (any noCache) {
                // A cache outage cannot attest to the origin.
            }
            var engine=new services.RaceTagQueueProcessor();
            if (!engine.confirmSourcePair(item.data_url_key,item.peer_url,item.race_code,item.client_id)) return false;

            params.proof={value=item.proof_key,cfsqltype="cf_sql_varchar"};
            params.submission_number={value=item.id_resultado_importacao,cfsqltype="cf_sql_bigint"};
            // Derive the link from the scoped proof, not a fabricated manual
            // decision. Changing the URL, event, account or code invalidates it.
            var saved=queryExecute(sql & "
                INSERT INTO public.tb_log (log_item,log_item_id,log_user,site)
                SELECT 'result_import_origin_confirmed',proof_key,'system/racetag-cron','RH'
                FROM origin_checks WHERE proof_key=:proof AND id_resultado_importacao=:submission_number
                RETURNING id_log",params,{timeout=10});
            if (saved.recordcount) writeLog(file="business_result_imports",type="information",
                text="action=origin_confirmed submission_number=#item.id_resultado_importacao# road_event_id=#item.id_evento#");
            return saved.recordcount GT 0;
        }
        return false;
    }

    public string function scheduledCandidate() {
        var params=scopeParams(true,0);
        bindSourceParams(params);
        // A cron pass attempts at most one latest, linked submission. The payload's
        // stored flag is informational; the processor must check live authorization.
        var candidates=queryExecute(representativeSql() & automaticCandidatesCte() & ", technical_candidates AS (
            SELECT c.*, " & sourceEventIdSql() & " AS source_event_id
            FROM automatic_candidates c
            WHERE queue_status='pendente' AND " & deferredCooldownSql() & "
        ) SELECT submission_id FROM technical_candidates
            WHERE " & validSourceSql() & "
            ORDER BY greatest(data_recebimento,CASE WHEN split_part(erro_codigo,':',1)='queue_check_deferred' THEN data_atualizacao END),
                data_recebimento,id_resultado_importacao LIMIT 1",params,{timeout=10});
        return candidates.recordcount ? candidates.submission_id[1] : "";
    }

    public string function invalidEventMessage() {
        return "O arquivo do evento não corresponde à fonte ou não contém percursos válidos.";
    }

    public boolean function failInvalidEvent(required string submissionId, required boolean unscoped,
            required numeric accountId, required numeric previousAttempts, boolean retryProcedureError=false, string detail="") {
        if (!reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.submissionId)) return false;
        var initial=submission(arguments.submissionId,arguments.unscoped,arguments.accountId);
        var expectedStatus=arguments.retryProcedureError ? "falhou" : "pendente";
        if (!initial.recordcount OR initial.queue_status[1] NEQ expectedStatus
            OR initial.tentativas[1] NEQ arguments.previousAttempts) return false;

        var applied=false;
        transaction isolation="read_committed" {
            queryExecute("SET LOCAL lock_timeout='3s'");
            queryExecute("SELECT pg_advisory_xact_lock(20260914,hashtext(:event_group))",
                {event_group={value=initial.event_group[1],cfsqltype="cf_sql_varchar"}});
            // The provider fetch precedes the lock. Recheck scope, newest call,
            // and attempts so the validation cannot overwrite a concurrent import.
            var fresh=processingCandidate(arguments.submissionId,arguments.unscoped,arguments.accountId,expectedStatus);
            if (fresh.recordcount AND fresh.tentativas[1] EQ arguments.previousAttempts
                AND compare(fresh.event_group[1],initial.event_group[1]) EQ 0) {
                var changed=queryExecute("UPDATE public.tb_resultados_importacoes
                    SET status_processamento='falhou', erro_codigo='invalid_event', erro_detalhe=:message,
                        tentativas=tentativas+1, data_inicio=now(), data_processamento=now(), data_atualizacao=now()
                    WHERE public_id=CAST(:submission_id AS uuid) AND status_processamento=:expected_status
                      AND tentativas=:attempts AND (:expected_status='pendente' OR erro_codigo='ProcedureError')
                    RETURNING id_resultado_importacao",{
                        message={value=len(trim(arguments.detail)) ? left(trim(arguments.detail),1024) : invalidEventMessage(),cfsqltype="cf_sql_varchar"},
                        submission_id={value=arguments.submissionId,cfsqltype="cf_sql_varchar"},
                        expected_status={value=expectedStatus,cfsqltype="cf_sql_varchar"},
                        attempts={value=arguments.previousAttempts,cfsqltype="cf_sql_integer"}
                    },{timeout=10});
                applied=changed.recordcount GT 0;
            }
        }
        return applied;
    }

    public void function deferProcessing(required string submissionId, required boolean unscoped, required numeric accountId, required string message, boolean retryProcedureError=false, string reason="") {
        var params=scopeParams(arguments.unscoped,arguments.accountId);
        params.submission_id={value=arguments.submissionId,cfsqltype="cf_sql_varchar"};
        if (arguments.retryProcedureError) {
            // Rotate skipped retries without replacing the original failure record.
            queryExecute(variables.contextSql & " UPDATE public.tb_resultados_importacoes AS target
                SET data_atualizacao=now() FROM result_import_context AS visible
                WHERE target.public_id=CAST(:submission_id AS uuid) AND visible.public_id=target.public_id
                  AND visible.queue_status='falhou' AND target.status_processamento='falhou' AND target.erro_codigo='ProcedureError'",params);
            return;
        }
        params.message={value=left(arguments.message,1024),cfsqltype="cf_sql_varchar"};
        var code="queue_check_deferred";
        if (listFind("invalid_source,origin_mismatch,provider_unavailable,authorization_denied,authorization_unconfirmed,invalid_public_url,results_unavailable,import_error",arguments.reason)) {
            code &= ":" & arguments.reason;
        }
        params.code={value=code,cfsqltype="cf_sql_varchar"};
        // An unavailable file or missing Boolean is not a new decision by the provider.
        params.authorization_unknown={value=listFind("provider_unavailable,authorization_unconfirmed",arguments.reason) GT 0,cfsqltype="cf_sql_bit"};
        queryExecute(variables.contextSql & " UPDATE public.tb_resultados_importacoes AS target
            SET erro_codigo=CASE WHEN :authorization_unknown AND visible.import_hold_reason='provider_denied' THEN target.erro_codigo ELSE :code END,
                erro_detalhe=CASE WHEN :authorization_unknown AND visible.import_hold_reason='provider_denied' THEN target.erro_detalhe ELSE :message END,
                data_atualizacao=now()
            FROM result_import_context AS visible
            WHERE target.public_id=CAST(:submission_id AS uuid) AND visible.public_id=target.public_id
              AND visible.queue_status='pendente' AND target.status_processamento='pendente'",params);
    }

    private string function missingLinkReasonSql() {
        return "CASE WHEN mirror_block<>'' THEN mirror_block WHEN link_source='ambiguous' THEN 'ambiguous_link'
            WHEN suggested_event_id IS NULL THEN 'no_link' ELSE 'inactive_event' END";
    }

    private string function reviewCtes() {
        // One classification for the pending tabs and the batch plan. Recompute
        // structural blockers; keep stored checks that require an upstream fetch.
        // The cron still rechecks authorization after its usual cooldown.
        return ", competing_pending AS (
            SELECT suggested_event_id FROM representatives
            WHERE queue_status IN ('pendente','processando') AND suggested_event_id IS NOT NULL
            GROUP BY suggested_event_id HAVING count(*)>1
        ), review_sources AS (
            SELECT r.*, " & sourceEventIdSql() & " AS source_event_id
            FROM filtered_representatives r WHERE triage_status='pendente'
        ), queue_review AS (
            SELECT r.public_id, r.submission_id, r.event_active, r.erro_codigo,
                   r.data_atualizacao, r.data_recebimento, r.id_resultado_importacao, CASE
                WHEN r.mirror_block='origin_mismatch' THEN r.mirror_block
                WHEN NOT event_active THEN " & missingLinkReasonSql() & "
                WHEN lower(btrim(cod_timer)) IS DISTINCT FROM 'racezone' THEN 'unsupported_timer'
                WHEN competing_pending.suggested_event_id IS NOT NULL OR r.paired_busy THEN 'source_conflict'
                WHEN r.mirror_block<>'' THEN r.mirror_block
                WHEN reviewed_block<>'' THEN reviewed_block
                WHEN NOT (" & validSourceSql() & ") THEN 'invalid_source'
                WHEN confirmed_peer IS NOT NULL AND recorded_check_reason='invalid_source' THEN 'origin_mismatch'
                WHEN recorded_check_reason IN ('authorization_unconfirmed','invalid_event','invalid_public_url') THEN recorded_check_reason
                WHEN NOT coalesce(" & deferredCooldownSql() & ",false) THEN 'deferred_check'
                ELSE '' END AS manual_review_reason
            FROM review_sources r LEFT JOIN competing_pending USING(suggested_event_id)
        )";
    }

    private string function queueSearchSql(required string term) {
        // Only an explicit address may match a host or the timer's directory.
        if (reFindNoCase("^(https?://|([a-z0-9-]+\.)+[a-z]{2,63}/)\S+$",arguments.term)) {
            return "(position(lower(:search) IN lower(url_resultado))>0
                OR position(lower(:search) IN lower(url_resultado_publica))>0)";
        }

        // Without a link, the public RaceTag slug is the title shown in the grid.
        var titles="concat_ws(chr(10),nome_evento,event_tag,tag_evento_informada,
            CASE WHEN suggested_event_id IS NULL
                AND nullif(trim(tag_evento_informada),'') IS NULL AND nullif(trim(external_event_id),'') IS NULL
                THEN substring(public_url_key FROM '##/?([^/?##]+)$') END)";
        var titleTerm=":search";
        if (find(" ",arguments.term)) {
            titleTerm="translate(:search,'-_','  ')";
            titles="translate(" & titles & ",'-_','  ')";
        }
        var predicate="position(lower(" & titleTerm & ") IN lower(" & titles & "))>0
            OR lower(:search) IN (submission_id,CAST(id_resultado_importacao AS text),
                CAST(suggested_event_id AS text),CAST(id_evento_informado AS text),lower(trim(external_event_id)))";
        // RaceTag IDs can be all letters or all digits. Match the full segment only.
        if (reFind("^[A-Za-z0-9_-]{1,128}$",arguments.term)) {
            predicate &= " OR lower(substring(data_url_key FROM '/data/([^/]+)/event\.json$'))=lower(:search)";
        }
        return "(" & predicate & ")";
    }

    private string function queueWhere(required struct filters, required struct params) {
        var f=arguments.filters;
        var bindings=arguments.params;
        var whereSql=" WHERE 1=1";
        var key="";
        if(f.days>0) { bindings.days={value=f.days,cfsqltype="cf_sql_integer"}; whereSql &= " AND data_recebimento >= now()-(:days*interval '1 day')"; }
        for(key in ["status_publicacao","cod_timer","client_id","event_group"]) {
            if(len(f[key])) { bindings[key]={value=f[key],cfsqltype="cf_sql_varchar"}; whereSql &= " AND " & key & "=:" & key; }
        }
        if(len(f.search)) {
            bindings.search={value=f.search,cfsqltype="cf_sql_varchar"};
            whereSql &= " AND " & queueSearchSql(f.search);
        }
        return whereSql;
    }

    private query function filterChoices(required string columnName, required string encodedValues) {
        var values=queryNew(arguments.columnName,"varchar");
        for (var entry in deserializeJSON(arguments.encodedValues)) {
            queryAddRow(values,1);
            if (!isNull(entry)) querySetCell(values,arguments.columnName,entry);
        }
        return values;
    }

    public struct function queue(required struct filters, required boolean unscoped, required numeric accountId, boolean sortSuggestions=false) {
        var f=arguments.filters;
        var params=scopeParams(arguments.unscoped,arguments.accountId);
        var whereSql=queueWhere(f,params);
        var history=len(f.event_group)>0 OR listFindNoCase("cancelado,arquivado",f.status)>0;
        var showRetry=NOT history AND f.status EQ "falhou";
        var showReview=NOT history AND f.status EQ "pendente";
        var linkFilter=structKeyExists(f,"link") ? f.link : "";
        var rankSuggestions=showReview AND linkFilter EQ "sem" AND arguments.unscoped AND arguments.sortSuggestions;
        // Choose the latest globally before filtering. A publication/search filter
        // must never make an older submission look like the newest update.
        var base=representativeSql() & (showRetry ? automaticCandidatesCte() & retryBatchCte(whereSql) : "")
            & ", filtered AS (SELECT * FROM result_import_context" & whereSql & "), filtered_representatives AS (SELECT * FROM representatives" & whereSql & ")";
        if (showReview OR showRetry) bindSourceParams(params);
        // The dropdowns are all-time and account-scoped, independent of this view's filters.
        // Reuse the already scoped inputs, not the matching/grouping pipeline.
        var summaryBase=base & (showReview ? reviewCtes() : "") & ", filter_options AS (
            SELECT coalesce(CAST(jsonb_agg(DISTINCT cod_timer ORDER BY cod_timer) AS text),'[]') AS timer_options,
                   coalesce(CAST(jsonb_agg(DISTINCT client_id ORDER BY client_id) AS text),'[]') AS client_options
            FROM scoped_imports
        )";
        var statusSql="";
        if(len(f.status)) {params.status={value=f.status,cfsqltype="cf_sql_varchar"};statusSql=" WHERE triage_status=:status";}
        var visibleCountSql=showReview ? "0" : (history ? "(SELECT count(*) FROM filtered" & statusSql & ")"
            : (len(f.status) ? "count(*) FILTER(WHERE triage_status=:status)" : "count(*)"));
        var retryCountSql = showRetry ? "(SELECT count(*) FROM batch_ready)" : "0";
        var pendingBatchCountSql = showReview ? "(SELECT count(*) FROM queue_review WHERE event_active AND manual_review_reason='')" : "0";
        var reviewCountSql = showReview ? "(SELECT count(*) FROM queue_review WHERE manual_review_reason<>'')" : "0";
        var blockedCountSql = showReview ? "(SELECT count(*) FROM queue_review WHERE event_active AND manual_review_reason<>'')" : "0";
        var includeReviewReasons=showReview AND linkFilter NEQ "sem";
        var reviewReasonsSql=includeReviewReasons ? ", (SELECT coalesce(CAST(jsonb_object_agg(submission_id,manual_review_reason) AS text),'{}')
            FROM queue_review) AS review_reasons" : "";
        var suggestionGroupsSql = rankSuggestions ? ", coalesce(CAST(jsonb_agg(event_group) FILTER(WHERE triage_status='pendente' AND NOT event_active) AS text),'[]') AS suggestion_groups" : "";
        var result={};
        result.summary=queryExecute(summaryBase & " SELECT count(*) AS total, count(*) FILTER(WHERE triage_status='pendente') AS pendentes,
            count(*) FILTER(WHERE queue_status='aguardando_dados') AS aguardando_dados,
            count(*) FILTER(WHERE triage_status='testes') AS testes,
            count(*) FILTER(WHERE triage_status='nao_importar') AS nao_importar,
            count(*) FILTER(WHERE triage_status='pendente' AND event_active) AS pendentes_com_vinculo, " & retryCountSql & " AS falhas_reprocessaveis,
            " & pendingBatchCountSql & " AS pendentes_para_lote, " & reviewCountSql & " AS pendentes_revisao, " & blockedCountSql & " AS pendentes_bloqueados,
            " & visibleCountSql & " AS visible_total, (SELECT timer_options FROM filter_options) AS timer_options,
            (SELECT client_options FROM filter_options) AS client_options,
            count(*) FILTER(WHERE triage_status='pendente' AND data_recebimento<now()-interval '15 minutes') AS pendentes_atrasadas,
            count(*) FILTER(WHERE queue_status='processando') AS processando, count(*) FILTER(WHERE queue_status='processado') AS processados, count(*) FILTER(WHERE queue_status='falhou') AS falhas, (SELECT count(*) FROM filtered WHERE queue_status='cancelado') AS cancelados, (SELECT count(*) FROM filtered WHERE queue_status='arquivado') AS arquivados, count(*) FILTER(WHERE status_publicacao='extraoficial') AS extraoficiais, count(*) FILTER(WHERE status_publicacao='final') AS finais, count(*) FILTER(WHERE status_publicacao='atualizacao') AS atualizacoes, coalesce(sum(total_resultados) FILTER(WHERE queue_status='processado'),0) AS total_resultados"
            & suggestionGroupsSql & reviewReasonsSql & " FROM filtered_representatives",params);
        var selection="SELECT *, CAST('' AS text) AS manual_review_reason FROM " & (history ? "filtered" : "filtered_representatives");
        if (showReview AND linkFilter EQ "sem") selection="SELECT r.*, " & missingLinkReasonSql() & " AS manual_review_reason,
            false AS can_batch FROM filtered_representatives r WHERE r.triage_status='pendente' AND NOT r.event_active";
        else if (includeReviewReasons) {
            // Use the same decisions as the tab counts, without classifying this page a second time.
            params.review_reasons={value=result.summary.review_reasons[1],cfsqltype="cf_sql_varchar"};
            var cachedReason="(CAST(:review_reasons AS jsonb)->>r.submission_id)";
            selection="SELECT r.*, " & cachedReason & " AS manual_review_reason,
                r.event_active AND " & cachedReason & "='' AS can_batch
                FROM filtered_representatives r WHERE r.triage_status='pendente' AND " & cachedReason & " IS NOT NULL";
        }
        base &= ", selected AS (" & selection & ")";
        if (!history AND f.status EQ 'pendente' AND structKeyExists(f, 'link')) {
            if (f.link EQ 'com') statusSql &= " AND can_batch";
            if (f.link EQ 'sem') statusSql &= " AND NOT event_active";
            if (f.link EQ 'revisao') statusSql &= " AND manual_review_reason<>''";
            if (f.link EQ 'bloqueios') statusSql &= " AND event_active AND NOT can_batch";
        }
        if (showReview) {
            // The pending counters above already applied this page's shared filters.
            // Reuse them instead of classifying the whole queue again for pagination.
            switch (linkFilter) {
                case "com": result.total=result.summary.pendentes_para_lote[1]; break;
                case "sem": result.total=result.summary.pendentes[1]-result.summary.pendentes_com_vinculo[1]; break;
                case "revisao": result.total=result.summary.pendentes_revisao[1]; break;
                case "bloqueios": result.total=result.summary.pendentes_bloqueados[1]; break;
                default: result.total=result.summary.pendentes[1];
            }
        } else {
            result.total=result.summary.visible_total[1];
        }
        result.pages=max(1,ceiling(result.total/25));
        result.page=min(max(1,f.page),result.pages);
        params.offset={value=(result.page-1)*25,cfsqltype="cf_sql_integer"};
        var rankJoin="";
        var rankOrder="";
        var rankProjection="";
        if (rankSuggestions AND result.total GT 0) {
            var ranks=new services.RaceTagReviewSuggestionService().queuePriorities(deserializeJSON(result.summary.suggestion_groups[1]));
            if (arrayLen(ranks)) {
                params.suggestion_ranks={value=serializeJSON(ranks),cfsqltype="cf_sql_varchar"};
                rankJoin=" LEFT JOIN (SELECT value->>0 AS group_id, CAST(value->>1 AS integer) AS priority
                    FROM jsonb_array_elements(CAST(:suggestion_ranks AS jsonb))) AS suggestions ON suggestions.group_id=selected.event_group";
                rankProjection=", coalesce(suggestions.priority,0) AS triage_priority";
                rankOrder="triage_priority,";
            }
        }
        var sortSql=" ORDER BY " & rankOrder & "data_recebimento DESC,id_resultado_importacao DESC";
        var retryColumn = showRetry ? "EXISTS (SELECT 1 FROM batch_ready allowed WHERE allowed.public_id=page_rows.public_id)" : "false";
        result.rows=queryExecute(base & ", page_rows AS MATERIALIZED (SELECT selected.*" & rankProjection & " FROM selected" & rankJoin
            & statusSql & sortSql & " LIMIT 25 OFFSET :offset)
            SELECT page_rows.*, CASE WHEN last_processed_at IS NOT NULL THEN true WHEN suggested_event_id IS NULL THEN false
                ELSE (SELECT 1 FROM public.tb_resultados published WHERE published.id_evento=page_rows.suggested_event_id LIMIT 1) IS NOT NULL
            END AS has_event_results, " & retryColumn & " AS can_retry_procedure_error, " & catalogueDiscoverySql("page_rows")
            & " AS catalogue_discovery FROM page_rows" & sortSql,params);
        result.timers=filterChoices("cod_timer",result.summary.timer_options[1]);
        result.clients=filterChoices("client_id",result.summary.client_options[1]);
        return result;
    }
}

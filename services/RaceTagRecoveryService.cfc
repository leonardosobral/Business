component output="false" {
    variables.provider=new services.RaceTagRecoverySource();

    // Reserve one turn in three when the pending queue stays busy. Use a
    // persisted cursor so restarts and unreachable providers cannot starve peers.
    public numeric function nextEvent(required boolean busy) {
        if (arguments.busy) {
            var recent=queryExecute("SELECT 1 FROM public.tb_log WHERE site='RH'
                AND log_item='racezone_recovery' AND log_timestamp>now()-interval '14 minutes' LIMIT 1",{}, {timeout=2});
            if (recent.recordCount) return 0;
        }
        var candidate=queryExecute("WITH checks AS (
                SELECT split_part(log_item_id,',',1) AS event_number,max(log_timestamp) AS checked
                FROM public.tb_log WHERE log_item='racezone_recovery' AND site='RH'
                    AND log_timestamp>now()-interval '30 days' GROUP BY 1
            ), totals AS (
                SELECT id_evento,sum(concluintes) AS finish,sum(inscritos) AS entries
                FROM public.tb_resultados_resumo GROUP BY 1
            )
            SELECT e.id_evento FROM public.tb_evento_corridas e
            LEFT JOIN totals s ON e.id_evento=s.id_evento
            LEFT JOIN checks c ON c.event_number=e.id_evento::text
            WHERE e.ativo AND e.data_final<=current_date AND coalesce(trim(e.obs_resultado),'') IN ('','Sem Resultado','Importação')
              AND e.url_wiclax ~ '^https://[^/]+/.*/data/[A-Za-z0-9_-]{1,128}/event[.]json$'
              AND e.url_wiclax !~* '(^|[./_-])test(es?)?([./_-]|$)'
              AND (c.checked IS NULL OR c.checked<=now()-interval '6 hours')
              AND coalesce(s.finish,0)=0 AND (s.entries>0 OR EXISTS (
                  SELECT 1 FROM public.tb_resultados_temp t WHERE t.id_evento=e.id_evento::varchar LIMIT 1 OFFSET 0))
              AND NOT EXISTS (SELECT 1 FROM public.tb_log l WHERE l.log_item='excluir_resultados'
                  AND split_part(l.log_item_id,',',2)=e.id_evento::text)
            ORDER BY c.checked NULLS FIRST,e.data_final DESC,e.id_evento LIMIT 1",{}, {timeout=5});
        return candidate.recordCount ? candidate.id_evento[1] : 0;
    }

    private struct function bind(required numeric eventId) {
        return {event_id={value=arguments.eventId,cfsqltype="cf_sql_integer"}};
    }

    private struct function stop(required string reason, string status="review") {
        return {status=arguments.status,reason=arguments.reason};
    }

    // No arbitrary alias taken from a catalogue or from user input. For partner
    // domains recover the actual credential from a successful, linked submission.
    private struct function race(required numeric eventId, string pendingUrl="", string client="") {
        var args=bind(arguments.eventId);
        var e=queryExecute("SELECT e.id_evento, e.cidade, e.estado, trim(e.url_wiclax) AS tech,
                trim(e.url_resultado) AS public_url,to_char(e.data_inicial,'YYYY-MM-DD') AS first_day,
                to_char(e.data_final,'YYYY-MM-DD') AS last_day,
                proof.client_id AS credential, proof.url_resultado AS submitted
            FROM public.tb_evento_corridas e LEFT JOIN LATERAL (
                SELECT i.client_id,i.url_resultado FROM public.tb_resultados_importacoes i
                WHERE i.cod_timer='racezone' AND i.id_evento=e.id_evento AND i.status_processamento='processado'
                  AND (i.url_resultado=trim(e.url_wiclax) OR
                    (i.external_event_id=substring(e.url_wiclax from '/data/([A-Za-z0-9_-]+)/event[.]json$')
                     AND i.url_resultado ~ '^https://resultados[.]racetag[.]com[.]br/[A-Za-z0-9_-]+/data/'))
                ORDER BY (i.url_resultado=trim(e.url_wiclax)) DESC,i.id_resultado_importacao DESC LIMIT 1
            ) proof ON true WHERE e.id_evento=:event_id AND e.ativo AND e.data_final<=current_date
              AND coalesce(trim(e.obs_resultado),'') IN ('','Sem Resultado','Importação')
              AND NOT EXISTS (SELECT 1 FROM public.tb_log l WHERE l.log_item='excluir_resultados'
                   AND split_part(l.log_item_id,',',2)=CAST(:event_id AS varchar))",args,{timeout=4});
        if (!e.recordCount) return {};
        var technique=len(arguments.pendingUrl) ? arguments.pendingUrl : (e.tech[1] ?: "");
        if (listLen(technique,"/")<5) return {};
        var code=listGetAt(technique,listLen(technique,"/")-1,"/");
        if (!reFind("^[A-Za-z0-9_-]{1,128}$",code)) return {};
        var slug=listLast(e.public_url[1] ?: "","/");
        if (!find("##/",e.public_url[1] ?: "")) slug="";
        return {eventId=arguments.eventId,tech=technique,saved=e.tech[1] ?: "",code=code,
            client=len(arguments.pendingUrl) ? arguments.client : (e.credential[1] ?: ""),
            evidence=len(arguments.pendingUrl) ? (e.tech[1] ?: "") : (e.submitted[1] ?: ""),
            firstDay=e.first_day[1],lastDay=e.last_day[1],city=e.cidade[1],uf=e.estado[1],
            slug=slug,requireSlug=false,publicUrl=e.public_url[1] ?: "",pending=len(arguments.pendingUrl)>0};
    }

    private boolean function conflict(required struct race) {
        var args=bind(arguments.race.eventId);
        args.path={value="%/data/" & arguments.race.code & "/event.json",cfsqltype="cf_sql_varchar"};
        args.code={value=arguments.race.code,cfsqltype="cf_sql_varchar"};
        args.public_url={value=arguments.race.publicUrl,cfsqltype="cf_sql_varchar"};
        args.history={value=!arguments.race.pending,cfsqltype="cf_sql_bit"};
        var other=queryExecute("SELECT 1 FROM public.tb_evento_corridas e
            WHERE e.ativo AND e.id_evento<>:event_id AND (
                split_part(e.url_wiclax,'?',1) LIKE :path OR split_part(e.url_resultado,'?',1) LIKE :path
                OR (:public_url<>'' AND e.url_resultado=:public_url)
                OR EXISTS(SELECT 1 FROM public.tb_evento_corridas original WHERE original.id_evento=:event_id
                    AND original.data_inicial=e.data_inicial AND original.estado=e.estado
                    AND lower(original.cidade)=lower(e.cidade) AND lower(original.nome_evento)=lower(e.nome_evento)))
            UNION ALL SELECT 1 FROM public.tb_resultados_importacoes i
              LEFT JOIN public.tb_resultados_importacoes_vinculos v USING(id_resultado_importacao)
            WHERE i.cod_timer='racezone' AND i.status_processamento<>'cancelado' AND
                ((i.external_event_id=:code OR i.url_resultado LIKE :path) AND
                   (coalesce(v.id_evento,i.id_evento,:event_id)<>:event_id OR
                    (:history AND i.status_processamento IN ('pendente','processando','falhou')))
                 OR (:history AND coalesce(v.id_evento,i.id_evento)=:event_id AND i.status_processamento IN ('pendente','processando','falhou')))
            LIMIT 1",args,{timeout=4});
        return other.recordCount>0;
    }

    private string function counterpart(required struct race, string peer="") {
        if (len(arguments.peer) && compare(arguments.peer,arguments.race.tech)) return arguments.peer;
        if (!find("/mycrono/",arguments.race.tech)) return "";
        if (len(arguments.race.saved) && !find("/mycrono/",arguments.race.saved)) return arguments.race.saved;
        var args=bind(arguments.race.eventId);
        args.code={value=arguments.race.code,cfsqltype="cf_sql_varchar"};
        args.client={value=arguments.race.client,cfsqltype="cf_sql_varchar"};
        var matches=queryExecute("SELECT DISTINCT url_resultado FROM public.tb_resultados_importacoes
            WHERE cod_timer='racezone' AND client_id=:client AND external_event_id=:code AND id_evento=:event_id
              AND status_processamento='processado' AND url_resultado NOT LIKE '%/mycrono/%' LIMIT 2",args);
        return matches.recordCount==1 ? matches.url_resultado[1] : "";
    }

    // A new submission with ordinary results keeps using the normal path.
    // A roster is deferred BEFORE claiming the submission, never marked failed.
    public struct function pending(required any processor, required query item, required struct source,
        required struct meta, required struct response, string peer="") {
        var entries=deserializeJSON(arguments.response.fileContent);
        if (!isArray(entries)) return stop("invalid_file");
        var eventId=arguments.item.suggested_event_id[1];
        var args=bind(eventId);
        var blank=variables.provider.waiting(entries);
        var old=queryExecute("SELECT count(*) AS total, count(*) FILTER (WHERE status_final=4) AS empty_rows
            FROM public.tb_resultados WHERE id_evento=:event_id",args);
        if (!blank && old.total[1]!=old.empty_rows[1]) return {status="normal"};
        if (!blank && !old.total[1]) {
            var staged=queryExecute("SELECT 1 FROM public.tb_resultados_temp
                WHERE id_evento=CAST(:event_id AS varchar) LIMIT 1",args);
            if (!staged.recordCount) return {status="normal"};
        }
        if (blank && old.total[1]!=old.empty_rows[1]) return stop("existing_results");
        var target=race(eventId,arguments.source.eventUrl,arguments.item.client_id[1]);
        if (structIsEmpty(target)) return stop("not_due","waiting");
        if (len(target.saved) && !find("/data/" & target.code & "/event.json",target.saved)) return stop("changed_source");
        if (!len(target.saved) && !len(target.slug)) return stop("unconfirmed_link");
        target.requireSlug=!len(target.saved);
        if (conflict(target)) return stop("conflicting_link");
        var other=arguments.peer;
        if (!len(other) && listFindNoCase(arguments.item.columnList,"timer_event_url")) other=arguments.item.timer_event_url[1] ?: "";
        try {
            arguments.response.parsedRows=entries;
            var choice=variables.provider.resolve(arguments.processor,target,arguments.source,arguments.meta,arguments.response,counterpart(target,other));
        } catch (RaceTag.ProviderUnavailable offline) {
            // An unavailable mirror must not turn a waiting roster into a failed import.
            return stop("provider_unavailable","waiting");
        }
        if (choice.status=="ready") choice.target=target;
        return choice;
    }

    public struct function process(required numeric eventId) {
        try {
            var outcome=recover(arguments.eventId);
        } catch (RaceTag.RecoveryBusy busy) {
            var outcome=stop("capacity_retry","waiting");
        } catch (RaceTag.ProviderUnavailable unavailable) {
            var outcome=stop("provider_unavailable","waiting");
        } catch (RaceTag.RecoveryMismatch mismatch) {
            var outcome=stop("batch_mismatch");
        } catch (RaceTag.QueueConflict changed) {
            var outcome=stop("changed");
        } catch (any failure) {
            writeLog(file="business_result_imports",type="error",text="action=racezone_recovery event=#arguments.eventId# type=" &
                left(reReplace(failure.type,"[^A-Za-z0-9_.-]","","all"),80) & " line=" & failure.tagContext[1].line);
            var outcome=stop("recovery_error","error");
        }
        outcome.eventId=arguments.eventId;
        queryExecute("INSERT INTO public.tb_log(site,log_user,log_item,log_item_id)
            VALUES ('RH','system/racetag-cron','racezone_recovery',:receipt)",
            {receipt={value=arguments.eventId & "," & outcome.status & "," & outcome.reason,cfsqltype="cf_sql_varchar"}});
        return outcome;
    }

    private struct function recover(required numeric eventId) {
        var target=race(arguments.eventId);
        if (structIsEmpty(target)) return stop("changed");
        var processor=new services.RaceTagQueueProcessor();
        var source=processor.automaticSource(target.tech,target.code,target.client,"racezone");
        if (structIsEmpty(source)) return stop("unconfirmed_source");
        if (conflict(target)) return stop("conflicting_link");
        var choice=variables.provider.resolve(processor,target,source,{}, {},counterpart(target));
        if (choice.status!="ready") return choice;
        var imported=processor.publish(eventId=arguments.eventId,eventPayload=choice.meta,resultsResponse=choice.response,
            sourceEvent={id=target.code,endDate=target.lastDay},eventUrl=target.tech,publicUrl=target.publicUrl,recovery=target);
        return {status="processed",reason=choice.reason,total=imported.total,finish=imported.finish};
    }

    // Called after the queue/group and event locks, before the parser replaces
    // any staging row. Roll back on a changed link, partial or protected roster.
    public struct function lockBatch(required struct target, required struct meta, required struct response) {
        var id=arguments.target.eventId;
        var args=bind(id);
        var fresh=race(id,arguments.target.pending ? arguments.target.tech : "",arguments.target.client);
        if (structIsEmpty(fresh) || conflict(fresh))
            throw(type="RaceTag.QueueConflict",message="A prova ou o vínculo mudou durante a conferência.");
        for (var field in ["saved","tech","client","evidence","city","uf","firstDay","lastDay","publicUrl"]) {
            if (compare(fresh[field],arguments.target[field]))
                throw(type="RaceTag.QueueConflict",message="O cadastro mudou durante a conferência.");
        }
        var validator=new services.RaceTagRecoveryBatch();
        var large=structKeyExists(arguments.response,"recoveryPlan");
        var batch=large ? arguments.response.recoveryPlan :
            validator.prepare(arguments.meta,deserializeJSON(arguments.response.fileContent),queryNew("num_peito"));
        if (!batch.valid) throw(type="RaceTag.RecoveryMismatch",message="Lote não confirmado pela cronometragem.",detail=batch.reason);
        if (batch.total>1500 && !large) throw(type="RaceTag.RecoveryBusy",message="Aguardar processamento em blocos.");
        // Fetch one sentinel beyond the full incoming roster. A larger existing
        // set is a partial replacement and must fail before any staging change.
        args.row_limit={value=batch.total+1,cfsqltype="cf_sql_integer"};
        if (large) new services.RaceTagRecoveryBulk().limitStatement(8000,20000);
        else queryExecute("SET LOCAL statement_timeout='25s'");
        var prior=queryExecute("SELECT r.id_resultado,r.num_peito,r.nome,r.sexo,r.modalidade,r.percurso,
                (r.status_final=4 AND NOT r.concluinte AND r.tempo_total IS NULL AND r.tempo_bruto IS NULL
                 AND r.origem_resultado='oficial' AND r.id_usuario IS NULL AND r.homologado
                 AND NOT EXISTS(SELECT 1 FROM public.tb_resultados_vinculo v WHERE v.id_resultado=r.id_resultado)
                 AND NOT EXISTS(SELECT 1 FROM public.tb_resultados_desvincular v WHERE v.id_resultado=r.id_resultado)) AS eligible
            FROM public.tb_resultados r WHERE r.id_evento=:event_id LIMIT :row_limit FOR UPDATE",args);
        for (var previous in prior) {
            if (!previous.eligible) throw(type="RaceTag.RecoveryMismatch",message="A prova já possui tempos, vínculos ou resultados protegidos.");
        }
        var temp=queryExecute("SELECT id_resultado,num_peito,percurso,modalidade,sexo,nome,
                (id_usuario IS NULL AND auditoria IS NULL AND NOT homologado_auditoria AND data_auditoria IS NULL
                 AND nullif(trim(tempo_total),'') IS NULL AND nullif(trim(tempo_bruto),'') IS NULL
                 AND coalesce(trim(status_final),'') IN ('','4')) AS eligible
            FROM public.tb_resultados_temp WHERE id_evento=CAST(:event_id AS varchar) LIMIT :row_limit FOR UPDATE",args);
        for (var staging in temp) {
            if (!staging.eligible) throw(type="RaceTag.RecoveryMismatch",message="Temporários já têm tempos ou intervenções manuais.");
        }
        if ((!fresh.pending && !prior.recordCount && !temp.recordCount) || (prior.recordCount && temp.recordCount && temp.recordCount!=prior.recordCount))
            throw(type="RaceTag.RecoveryMismatch",message="A lista preliminar mudou ou está incompleta.");
        var issue=validator.compareRoster(batch,prior,true);
        if (!len(issue)) issue=validator.compareRoster(batch,temp);
        if (len(issue)) throw(type="RaceTag.RecoveryMismatch",message="A lista anterior diverge da publicação.",detail=issue);
        batch.priorTempCount=temp.recordCount;
        structDelete(args,"row_limit");
        // The shared procedure also fills missing sport types globally. Never
        // allow a repair to change the values of another race's summaries.
        if (queryExecute("SELECT 1 FROM public.tb_resultados_resumo s
            JOIN public.tb_evento_corridas_percursos p ON p.id_evento=s.id_evento AND p.percurso_evento=s.percurso
            WHERE s.id_evento<>:event_id AND s.tipo_corrida IS NULL AND p.tipo_corrida IS NOT NULL LIMIT 1",args).recordCount)
            throw(type="RaceTag.QueueConflict",message="Há resumos de outras provas a atualizar.");
        if (arrayLen(batch.moves)) new services.RaceTagRecoveryBulk().moveCourses(id,batch.moves);
        return batch;
    }
}

component output="false" {
    // Runs inside the import transaction. Any discrepancy rolls back the entire batch.
    public void function verify(required numeric eventId, required struct batch, required string runKey) {
        var params = {
            event_id={value=arguments.eventId, cfsqltype="cf_sql_integer"},
            run_key={value=arguments.runKey, cfsqltype="cf_sql_varchar"}
        };
        var expected = arguments.batch.expected;
        var total = arguments.batch.total;
        var counts = queryExecute("SELECT
            (SELECT count(*) FROM public.tb_resultados WHERE id_evento=:event_id) AS published,
            (SELECT count(*) FROM public.tb_resultados_temp WHERE id_evento=CAST(:event_id AS varchar)) AS staged,
            (SELECT count(*) FROM public.tb_resultados_processa WHERE id_evento=:event_id
                AND chave_processamento=CAST(:run_key AS uuid)
                AND data_processamento_final IS NOT NULL AND NOT erro_execucao) AS completed", params);
        if (arguments.batch.finish LTE 0 OR structCount(expected) NEQ total OR counts.completed[1] NEQ 1
            OR counts.published[1] NEQ total OR counts.staged[1] NEQ total) {
            throw(type="RaceTag.RecoveryMismatch", message="O processamento não confirmou o lote completo da prova.");
        }

        // gera_resultados may leave a non-finisher with status 0. Require DNF in
        // both the verified source and the staging row for the same run.
        var withdrawn = [];
        for (var bib in expected) {
            if (expected[bib].flag EQ 1) arrayAppend(withdrawn,bib);
        }
        if (arrayLen(withdrawn)) {
            var dnfParams = duplicate(params);
            dnfParams.bibs = {value=serializeJSON(withdrawn), cfsqltype="cf_sql_longvarchar"};
            queryExecute("UPDATE public.tb_resultados r SET status_final=1
                FROM public.tb_resultados_temp t
                WHERE r.id_evento=:event_id AND t.id_evento=CAST(:event_id AS varchar)
                    AND r.chave_processamento=CAST(:run_key AS uuid) AND t.chave_processamento=r.chave_processamento
                    AND r.num_peito IN (SELECT value::integer FROM jsonb_array_elements_text(CAST(:bibs AS jsonb)))
                    AND t.num_peito=CAST(r.num_peito AS varchar)
                    AND t.percurso::numeric=r.percurso AND t.modalidade=r.modalidade AND t.sexo=r.sexo
                    AND upper(t.status_final)='DNF' AND r.status_final=0 AND NOT r.concluinte
                    AND r.tempo_total IS NULL", dnfParams);
        }

        var rows = queryExecute("SELECT r.num_peito, r.percurso, r.modalidade, r.sexo, r.status_final,
                coalesce(to_char(r.tempo_total,'HH24:MI:SS.MS'),'') AS net,
                coalesce(to_char(r.tempo_bruto,'HH24:MI:SS.MS'),'') AS gross,
                r.status_final<>0 OR coalesce(r.classificacao_sexo=row_number() OVER places
                    AND r.tempo_total>=lag(r.tempo_total,1,time '00:00:00') OVER places
                    AND r.tempo_total>time '00:00:00' AND r.pace>time '00:00:00',false) AS ranked
            FROM public.tb_resultados r JOIN public.tb_resultados_temp t
                ON t.id_evento=CAST(:event_id AS varchar) AND t.chave_processamento=r.chave_processamento
                AND t.num_peito=CAST(r.num_peito AS varchar) AND t.percurso::numeric=r.percurso
                AND t.modalidade=r.modalidade AND t.sexo=r.sexo
            WHERE r.id_evento=:event_id AND r.chave_processamento=CAST(:run_key AS uuid)
                AND r.homologado AND r.concluinte=(r.status_final=0)
                AND r.tempo_bruto IS NOT DISTINCT FROM nullif(t.tempo_bruto,'')::time
                AND CASE r.status_final
                    WHEN 0 THEN coalesce(t.status_final,'')='' AND r.tempo_total=t.tempo_total::time
                    WHEN 1 THEN upper(t.status_final)='DNF'
                    WHEN 2 THEN upper(t.status_final) IN ('DQ','DSQ')
                    WHEN 4 THEN coalesce(upper(t.status_final),'') IN ('','DNS') AND t.tempo_total IS NULL
                    ELSE false END
            WINDOW places AS (PARTITION BY r.modalidade,r.sexo,r.status_final ORDER BY r.classificacao_sexo)", params);
        var seen = {};
        var finish = 0;
        for (var row in rows) {
            if (structKeyExists(seen,row.num_peito) OR NOT structKeyExists(expected,row.num_peito)) {
                throw(type="RaceTag.RecoveryMismatch", message="Há números de peito repetidos ou inesperados.");
            }
            seen[row.num_peito] = true;
            var source = expected[row.num_peito];
            if (row.percurso NEQ source.km OR compare(row.modalidade,source.mode) OR compare(row.sexo,source.gender)
                OR row.status_final NEQ source.flag OR compare(row.net,source.net) OR compare(row.gross,source.gross)
                OR NOT row.ranked) {
                throw(type="RaceTag.RecoveryMismatch", message="Os resultados ou as classificações divergiram da cronometragem.");
            }
            if (row.status_final EQ 0) finish++;
        }
        if (rows.recordCount NEQ total OR finish NEQ arguments.batch.finish) {
            throw(type="RaceTag.RecoveryMismatch", message="As chegadas e os registros temporários não conferem com a fonte.");
        }
        verifySummaries(params);
    }

    private void function verifySummaries(required struct params) {
        // The legacy summary stores whole kilometres. The current one retains
        // the source precision and contains both overall and gender subtotals.
        var differences = queryExecute("WITH actual AS (
                SELECT percurso, modalidade, sexo, count(*) AS inscritos, count(*) FILTER (WHERE concluinte) AS concluintes
                FROM public.tb_resultados WHERE id_evento=:event_id AND chave_processamento=CAST(:run_key AS uuid)
                GROUP BY percurso, modalidade, GROUPING SETS ((sexo),())
            ), required_rows AS (
                SELECT 'current' AS kind, * FROM actual
                UNION ALL SELECT 'legacy', percurso::integer, modalidade, sexo, inscritos, concluintes FROM actual WHERE sexo IS NULL
            ), stored AS (
                SELECT 'current' AS kind, percurso, modalidade, sexo, inscritos, concluintes
                FROM public.tb_resultados_resumo_2025 WHERE id_evento=:event_id
                UNION ALL SELECT 'legacy', percurso, modalidade, NULL, inscritos, concluintes
                FROM public.tb_resultados_resumo WHERE id_evento=:event_id
            )
            (SELECT * FROM required_rows EXCEPT ALL SELECT * FROM stored)
            UNION ALL (SELECT * FROM stored EXCEPT ALL SELECT * FROM required_rows) LIMIT 1", arguments.params);
        if (differences.recordCount) {
            throw(type="RaceTag.RecoveryMismatch", message="Os resumos por percurso, modalidade ou sexo não conferem.");
        }
    }
}

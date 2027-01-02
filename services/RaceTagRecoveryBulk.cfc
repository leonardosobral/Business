component output="false" {
    variables.blockSize=500;

    private numeric function remainingMs() {
        if (!structKeyExists(request,"raceTagRecoveryDeadline")) return 90000;
        return request.raceTagRecoveryDeadline-getTickCount();
    }

    public void function reserve(required numeric minimumMs) {
        if (remainingMs()<arguments.minimumMs)
            throw(type="RaceTag.RecoveryBusy",message="Tempo insuficiente para confirmar o lote completo.");
    }

    // Called before building the blocks and again before acquiring locks.
    public void function checkCapacity() {
        reserve(30000);
        var load=queryExecute("SELECT count(*) FILTER (WHERE state='active') AS active_count,
                count(*) FILTER (WHERE wait_event_type='Lock') AS blocked_count,
                count(*) AS connections, current_setting('max_connections')::int AS capacity
            FROM pg_stat_activity WHERE datname=current_database() AND pid<>pg_backend_pid()");
        if (load.blocked_count[1] || load.active_count[1]>=12 || load.connections[1]>=load.capacity[1]*0.8)
            throw(type="RaceTag.RecoveryBusy",message="Aguardando disponibilidade no banco para reprocessar a prova.");
    }

    // Use positional JSON arrays so that CF's key casing cannot change the
    // projection. All metadata lookups come from the validated bib index.
    public array function pack(required struct batch, required array rows, required numeric referenceYear) {
        var blocks=[];
        var chunk=[];
        for (var athlete in arguments.rows) {
            var entry=arguments.batch.expected[athlete.n];
            var birth="";
            if (structKeyExists(athlete,"a") && isNumeric(athlete.a) && val(athlete.a)>=0 && val(athlete.a)<=120)
                birth=(arguments.referenceYear-val(athlete.a)) & "-12-31";
            var startTime="";
            if (len(trim(athlete.start ?: ""))) startTime=left(athlete.start,12);
            else if (find("T",athlete.st ?: "")) startTime=left(listLast(athlete.st,"T"),12);
            var net=entry.net;
            if (entry.flag==1) net="NÃO TERMINOU";
            if (entry.flag==2) net="DESCLASSIFICADO";
            arrayAppend(chunk,[toString(athlete.n),athlete.nm,entry.category,entry.mode,toString(entry.km),
                entry.gender,entry.team,birth,athlete.na ?: "",startTime,athlete.pace ?: "",
                entry.gross,net,uCase(trim(athlete.s ?: ""))]);
            if (arrayLen(chunk)==variables.blockSize) {
                reserve(30000);
                arrayAppend(blocks,serializeJSON(chunk));
                chunk=[];
            }
        }
        if (arrayLen(chunk)) arrayAppend(blocks,serializeJSON(chunk));
        return blocks;
    }

    // Only within the caller's transaction, after the two rosters have passed
    // validation. No updates to a row that acquired a time or a user link.
    public void function moveCourses(required numeric eventId, required array moves) {
        var chunk=[];
        var processed=0;
        for (var move in arguments.moves) {
            arrayAppend(chunk,[move.id,move.bib,toString(move.km)]);
            processed++;
            if (arrayLen(chunk)<variables.blockSize && processed<arrayLen(arguments.moves)) continue;
            reserve(15000);
            var updated=queryExecute("UPDATE public.tb_resultados r SET percurso=CAST(m.row_data->>2 AS numeric)
                FROM jsonb_array_elements(CAST(:changes AS jsonb)) AS m(row_data)
                WHERE r.id_evento=:event_id AND r.id_resultado=CAST(m.row_data->>0 AS integer)
                    AND r.num_peito=CAST(m.row_data->>1 AS integer) AND r.tempo_total IS NULL
                    AND r.status_final=4 AND r.id_usuario IS NULL RETURNING r.id_resultado",
                {event_id={value=arguments.eventId,cfsqltype="cf_sql_integer"},
                 changes={value=serializeJSON(chunk),cfsqltype="cf_sql_longvarchar"}});
            if (updated.recordCount!=arrayLen(chunk))
                throw(type="RaceTag.RecoveryMismatch",message="O percurso mudou durante a conferência.");
            chunk=[];
        }
    }

    // Leave time for the following phase or rollback. Settings are scoped to
    // this transaction and cannot leak into portal requests on a pooled connection.
    public void function limitStatement(required numeric capMs, required numeric reserveMs) {
        var budget=min(arguments.capMs,remainingMs()-arguments.reserveMs);
        if (budget<1000) throw(type="RaceTag.RecoveryBusy",message="Prazo de reprocessamento insuficiente.");
        queryExecute("SELECT set_config('statement_timeout',CAST(:ms AS text),true)",
            {ms={value=budget,cfsqltype="cf_sql_integer"}});
    }

    // The event lock, staging, both routines and the final audit share one
    // transaction. Never generate rankings from a partially staged event.
    public void function importBatch(required numeric eventId, required struct batch) {
        var params={event_id={value=arguments.eventId,cfsqltype="cf_sql_integer"}};
        limitStatement(8000,20000);
        var removed=queryExecute("WITH cleared AS (
                DELETE FROM public.tb_resultados_temp WHERE id_evento=CAST(:event_id AS varchar) RETURNING 1)
            SELECT count(*) AS previous_count FROM cleared",params);
        if (removed.previous_count[1]!=arguments.batch.priorTempCount)
            throw(type="RaceTag.QueueConflict",message="Os temporários mudaram durante a conferência.");
        var inserted=0;
        for (var part in arguments.batch.blocks) {
            reserve(20000);
            var counts=queryExecute("WITH staged AS (
                INSERT INTO public.tb_resultados_temp
                    (num_peito,nome,categoria,id_evento,modalidade,percurso,sexo,equipe,data_nascimento,
                     nacionalidade,hora_largada,pace,tempo_bruto,tempo_total,status_final)
                SELECT CAST(d->>0 AS integer),d->>1,coalesce(d->>2,''),CAST(:event_id AS varchar),d->>3,d->>4,d->>5,
                    d->>6,CAST(nullif(d->>7,'') AS date),d->>8,d->>9,nullif(d->>10,''),nullif(d->>11,''),
                    nullif(d->>12,''),d->>13
                FROM jsonb_array_elements(CAST(:payload AS jsonb)) AS source(d)
                RETURNING 1)
                SELECT count(*) AS added FROM staged",
                {event_id=params.event_id,payload={value=part,cfsqltype="cf_sql_longvarchar"}});
            inserted+=counts.added[1];
        }
        if (inserted!=arguments.batch.total)
            throw(type="RaceTag.RecoveryMismatch",message="Número de temporários diferente do lote confirmado.");
        limitStatement(40000,15000);
        queryExecute("CALL public.gera_resultados(CAST(:event_id AS varchar))",params);
        limitStatement(25000,8000);
        queryExecute("CALL public.atualiza_classific_f1(:event_id)",params);
        limitStatement(8000,3000);
    }
}

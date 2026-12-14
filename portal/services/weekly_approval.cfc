component output="false" {
    // One historical edition only. Neither the date nor the schedule comes from the browser.
    public boolean function approveRetro(required string selection, required numeric reviewer) {
        if (!reFind("^3199:[0-9]{1,10}$", selection) OR reviewer LTE 0) return false;
        var receipt = queryExecute("
            WITH published AS (
                UPDATE news.tb_content c
                   SET editorial_status='published', published=true,
                       published_at=timezone('America/Sao_Paulo',r.period_end+interval '2 hours'),
                       updated_at=timezone('America/Sao_Paulo',statement_timestamp())
                  FROM news.tb_weekly_digest_runs r
                 WHERE c.id=3199 AND CAST(c.xmin AS text)=:revision
                   AND c.editorial_status='review' AND NOT c.published AND c.published_at IS NULL
                   AND r.id=36 AND r.content_id=c.id AND NOT r.is_test AND r.status='draft'
                   AND r.source_ids->>'schedule'='friday_retro_v1' AND r.edition='50/2026'
                   AND r.period_start=TIMESTAMPTZ '2026-12-04 18:00:00-03'
                   AND r.period_end=TIMESTAMPTZ '2026-12-11 18:00:00-03'
                   AND statement_timestamp()>=r.period_end+interval '2 hours'
                   AND r.source_ids->>'cover_id'=CAST(c.featured_media_id AS text)
                   AND r.source_ids->>'approved_revision' IS NULL
                RETURNING r.id AS run_id, CAST(c.xmin AS text) AS revision
            )
            UPDATE news.tb_weekly_digest_runs r
               SET status='published',source_ids=r.source_ids || jsonb_build_object(
                   'business_user',CAST(:reviewer AS integer),'approved_at',statement_timestamp(),
                   'reviewed_revision',CAST(:revision AS text),'approved_revision',p.revision,
                   'published_at_actual',statement_timestamp())
              FROM published p WHERE r.id=p.run_id RETURNING r.id", {
            revision={value=listLast(selection,":"),cfsqltype="cf_sql_varchar"},
            reviewer={value=reviewer,cfsqltype="cf_sql_integer"}
        });
        return receipt.recordCount EQ 1;
    }

    // The approval and its receipt must refer to the exact same PostgreSQL row version.
    public boolean function approve(required string selection, required numeric reviewer) {
        if (!reFind("^[1-9][0-9]{0,8}:[0-9]{1,10}$", selection) OR reviewer LTE 0) return false;
        var receipt = queryExecute("
            WITH approved AS (
                UPDATE news.tb_content c
                   SET editorial_status='approved', published_at=NULL,
                       updated_at=timezone('America/Sao_Paulo',statement_timestamp())
                  FROM news.tb_weekly_digest_runs r
                 WHERE c.id=:id AND CAST(c.xmin AS text)=:revision
                   AND c.editorial_status='review' AND NOT c.published
                   AND r.content_id=c.id AND NOT r.is_test AND r.status='draft'
                   AND r.source_ids->>'schedule'='friday_v1'
                   AND statement_timestamp()>=r.period_end+interval '5 minutes'
                   AND statement_timestamp()<r.period_end+interval '2 hours'
                RETURNING r.id AS run_id,CAST(c.xmin AS text) AS revision
            )
            UPDATE news.tb_weekly_digest_runs r
               SET source_ids=r.source_ids || jsonb_build_object(
                   'business_user',CAST(:reviewer AS integer),'approved_at',statement_timestamp(),
                   'approved_revision',a.revision)
              FROM approved a WHERE r.id=a.run_id RETURNING r.id", {
            id={value=listFirst(selection,":"),cfsqltype="cf_sql_integer"},
            revision={value=listLast(selection,":"),cfsqltype="cf_sql_varchar"},
            reviewer={value=reviewer,cfsqltype="cf_sql_integer"}
        });
        return receipt.recordCount EQ 1;
    }
}

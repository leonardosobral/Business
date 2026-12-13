component output="false" {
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

component output="false" {
    // Keep the same exact windows as the News clock, including the two year-end exceptions.
    public string function scheduledSql() {
        return "(r.edition=CASE WHEN r.period_end>=timestamptz '2027-01-08 00:00-03' THEN
          CAST(54 + (CAST(timezone('America/Sao_Paulo',r.period_end) AS date) - date '2027-01-08') / 7 AS text)
            || to_char(timezone('America/Sao_Paulo',r.period_end),'/YYYY')
          ELSE to_char(timezone('America/Sao_Paulo',r.period_end),'IW/IYYY') END AND
          ((r.source_ids->>'schedule'='friday_v1'
            AND r.period_end<timestamptz '2026-12-25 18:00-03'
            AND to_char(timezone('America/Sao_Paulo',r.period_end),'ID HH24:MI:SS.US')='5 18:00:00.000000'
            AND r.period_start=r.period_end-interval '7 days')
          OR (r.source_ids->>'schedule'='friday_v2'
            AND CASE r.period_end
              WHEN timestamptz '2026-12-25 19:50-03' THEN r.period_start=timestamptz '2026-12-18 18:00-03'
              WHEN timestamptz '2026-12-31 19:50-03' THEN r.period_start=timestamptz '2026-12-25 19:50-03'
              WHEN timestamptz '2027-01-08 19:50-03' THEN r.period_start=timestamptz '2026-12-31 19:50-03'
              ELSE r.period_end>timestamptz '2027-01-08 19:50-03'
                AND to_char(timezone('America/Sao_Paulo',r.period_end),'ID HH24:MI:SS.US')='5 19:50:00.000000'
                AND r.period_start=r.period_end-interval '7 days' END)))";
    }

    public string function dueSql() {
        return "(r.period_end+CASE r.source_ids->>'schedule' WHEN 'friday_v2' THEN interval '10 minutes'
            WHEN 'sunday_v1' THEN interval '3 hours' ELSE interval '2 hours' END)";
    }

    public string function reviewStartSql() {
        return "(r.period_end+CASE WHEN r.source_ids->>'schedule'='friday_v2' THEN interval '0' ELSE interval '5 minutes' END)";
    }

    // Dates are derived from the stored cutoff, never from the browser.
    public boolean function approveRetro(required string selection, required numeric reviewer) {
        return publishReviewed(selection,reviewer,false);
    }

    public boolean function approveLate(required string selection, required numeric reviewer) {
        return publishReviewed(selection,reviewer,true);
    }

    private boolean function publishReviewed(required string selection, required numeric reviewer, required boolean late) {
        if (!reFind("^[1-9][0-9]{0,8}:[0-9]{1,10}$", selection) OR reviewer LTE 0) return false;
        var eligibility = late
            ? scheduledSql() & " AND c.featured_media_id>0"
            : "((c.id=3199 AND r.id=36 AND r.source_ids->>'schedule'='friday_retro_v1' AND r.edition='50/2026'
                AND r.period_start=TIMESTAMPTZ '2026-12-04 18:00:00-03'
                AND r.period_end=TIMESTAMPTZ '2026-12-11 18:00:00-03')
                OR (r.source_ids->>'schedule'='friday_archive_2026_v1'
                AND r.period_end BETWEEN TIMESTAMPTZ '2026-01-02 18:00-03' AND TIMESTAMPTZ '2026-12-04 18:00-03'
                AND to_char(timezone('America/Sao_Paulo',r.period_end),'ID HH24:MI:SS.US')='5 18:00:00.000000'
                AND r.period_start=r.period_end-interval '7 days'
                AND r.edition=to_char(timezone('America/Sao_Paulo',r.period_end),'IW/IYYY')))
                AND r.source_ids->>'approved_revision' IS NULL
                AND (r.source_ids->>'cover_id'=CAST(c.featured_media_id AS text)
                     OR r.source_ids->'cover_id'=to_jsonb(c.featured_media_id))";
        var receipt = queryExecute("
            WITH published AS (
                UPDATE news.tb_content c
                   SET editorial_status='published', published=true,
                       published_at=timezone('America/Sao_Paulo'," & dueSql() & "),
                       updated_at=timezone('America/Sao_Paulo',statement_timestamp())
                  FROM news.tb_weekly_digest_runs r
                 WHERE c.id=:id AND CAST(c.xmin AS text)=:revision
                   AND c.editorial_status='review' AND NOT c.published AND c.published_at IS NULL
                   AND r.content_id=c.id AND NOT r.is_test AND r.status='draft'
                   AND statement_timestamp()>=" & dueSql() & "
                   AND (" & eligibility & ")
                RETURNING r.id AS run_id, CAST(c.xmin AS text) AS revision,c.featured_media_id
            )
            UPDATE news.tb_weekly_digest_runs r
               SET status='published',source_ids=r.source_ids || jsonb_build_object(
                   'business_user',CAST(:reviewer AS integer),'approved_at',statement_timestamp(),
                   'reviewed_revision',CAST(:revision AS text),'approved_revision',p.revision,
                   'cover_id',p.featured_media_id,'approval_mode',CAST(:mode AS text),
                   'published_at_actual',statement_timestamp())
              FROM published p WHERE r.id=p.run_id RETURNING r.id", {
            id={value=listFirst(selection,":"),cfsqltype="cf_sql_integer"},
            mode={value=late ? "late" : "retro",cfsqltype="cf_sql_varchar"},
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
                   AND " & scheduledSql() & "
                   AND statement_timestamp()>=" & reviewStartSql() & "
                   AND statement_timestamp()<" & dueSql() & "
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

<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()>
    <cfheader statuscode="404"/>
    <cfabort/>
</cfif>

<cfsavecontent variable="VARIABLES.businessStravaStatusSql">
    CASE
        WHEN coalesce(usr.strava_id, 0) <= 0 THEN 'sem_vinculo'
        WHEN nullif(btrim(usr.strava_scope), '') IS NOT NULL
            AND NOT (regexp_split_to_array(lower(usr.strava_scope), '[[:space:],]+')
                && ARRAY['activity:read', 'activity:read_all'])
            THEN 'sem_permissao'
        WHEN nullif(btrim(usr.strava_access_token), '') IS NULL
            OR nullif(btrim(usr.strava_refresh_token), '') IS NULL THEN 'reconectar'
        <cfif VARIABLES.businessStravaHasBatchTable>
            WHEN EXISTS (
                SELECT 1 FROM public.tb_strava_batch_attempts attempt
                WHERE attempt.id_usuario = usr.id
                  AND attempt.last_error IN (
                      'Falha ao consultar atividades Strava (HTTP 401).',
                      'Falha ao consultar atividades Strava (HTTP 403).',
                      'strava_reconnect_required: invalid_refresh_token'
                  )
            ) THEN 'reconectar'
        </cfif>
        ELSE 'ativo'
    END
</cfsavecontent>

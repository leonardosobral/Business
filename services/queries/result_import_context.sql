WITH scoped_imports AS MATERIALIZED (
    SELECT imp.*,
           nullif(regexp_replace(trim(imp.url_resultado), '[/#]+$', ''), '') AS data_url_key,
           nullif(regexp_replace(trim(imp.url_resultado_publica), '[/#]+$', ''), '') AS public_url_key
    FROM public.tb_resultados_importacoes imp
    WHERE :unscoped OR EXISTS (
        SELECT 1 FROM public.tb_conta_integracoes_resultados integration
        WHERE integration.id_conta = :account_id AND integration.ativo = true
          AND lower(trim(integration.client_id)) = lower(trim(imp.client_id))
          AND lower(trim(integration.cod_timer)) = lower(trim(imp.cod_timer))
          AND (integration.abrange_contas_externas = true OR
               nullif(trim(integration.external_account_id), '') IS NOT DISTINCT FROM nullif(trim(imp.external_account_id), ''))
    )
), identified_imports AS MATERIALIZED (
    SELECT s.*, md5(CAST(jsonb_build_array(lower(trim(client_id)), lower(trim(cod_timer)),
        nullif(trim(external_account_id), ''),
        -- Prefer immutable source URLs: the importer fills external_event_id later.
        CASE WHEN data_url_key ~ '^https://[^/]+/.*/data/[^/]+/event\.json$'
                   OR data_url_key ~ '^https://[^/]+/data/[^/]+/event\.json$' THEN 'data:' || data_url_key
             WHEN public_url_key ~ '^https://[^/]+/(.*/)?#/?[^/?#]+$' THEN 'public:' || public_url_key
             WHEN nullif(trim(external_event_id), '') IS NOT NULL THEN 'external:' || coalesce(data_url_key, '') || ':' || trim(external_event_id)
             ELSE 'submission:' || CAST(public_id AS text) END) AS text)) AS event_group
    FROM scoped_imports s
), completed_imports AS (
    SELECT DISTINCT ON (event_group) event_group, id_resultado_importacao AS superseding_id,
           CAST(public_id AS text) AS superseding_submission_id, data_recebimento AS superseding_received,
           data_processamento AS last_processed_at
    FROM identified_imports WHERE status_processamento = 'processado'
    ORDER BY event_group, data_recebimento DESC, id_resultado_importacao DESC
), historical_links AS (
    SELECT event_group, count(DISTINCT i.id_evento) AS matches, min(i.id_evento) AS id_evento
    FROM identified_imports i JOIN public.tb_evento_corridas e ON e.id_evento=i.id_evento AND e.ativo=true
    WHERE i.status_processamento='processado' GROUP BY event_group
), source_urls AS (
    SELECT DISTINCT event_group, data_url_key AS url_key FROM identified_imports
    WHERE data_url_key ~ '^https://[^/]+/(.*/)?data/[^/]+/event\.json$'
    UNION SELECT DISTINCT event_group, public_url_key FROM identified_imports
    WHERE public_url_key ~ '^https://[^/]+/(.*/)?#/?[^/?#]+$'
), catalog_urls AS (
    SELECT id_evento, nullif(regexp_replace(trim(url_resultado), '[/#]+$', ''), '') AS url_key
    FROM public.tb_evento_corridas WHERE ativo=true AND nullif(trim(url_resultado), '') IS NOT NULL
    UNION ALL
    SELECT id_evento, nullif(regexp_replace(trim(url_wiclax), '[/#]+$', ''), '')
    FROM public.tb_evento_corridas WHERE ativo=true AND nullif(trim(url_wiclax), '') IS NOT NULL
), url_links AS (
    SELECT s.event_group, count(DISTINCT c.id_evento) AS matches, min(c.id_evento) AS id_evento
    FROM source_urls s JOIN catalog_urls c ON c.url_key=s.url_key GROUP BY s.event_group
), group_counts AS (
    SELECT event_group, count(*) AS group_total FROM identified_imports GROUP BY event_group
), group_data_review AS (
    -- Operator decisions apply across webhooks from the same origin. They do
    -- not change the persisted processing status exposed by the submit API.
    SELECT DISTINCT ON (l.log_item_id) l.log_item_id AS event_group,
           l.log_item='result_import_awaiting_data' AS awaiting_data
    FROM public.tb_log l
    WHERE l.site='RH' AND l.log_item IN ('result_import_awaiting_data','result_import_resume_data')
      AND l.log_item_id ~ '^[0-9a-f]{32}$'
    ORDER BY l.log_item_id, l.id_log DESC
), resolved_imports AS (
    SELECT i.*, CAST(i.public_id AS text) AS submission_id, c.superseding_id, c.superseding_submission_id,
           c.last_processed_at, c.superseding_received, g.group_total, saved.id_evento AS saved_link_event_id,
           coalesce((i.data_recebimento,i.id_resultado_importacao) < (c.superseding_received,c.superseding_id),false) AS is_source_superseded,
           CASE WHEN i.erro_codigo='queue_check_deferred' THEN CASE i.erro_detalhe
                    WHEN 'O provedor desautorizou o envio dos resultados.' THEN 'authorization_denied'
                    WHEN 'O provedor não confirmou a autorização no arquivo do evento.' THEN 'authorization_unconfirmed'
                    WHEN 'O arquivo do evento não corresponde à fonte ou não contém percursos válidos.' THEN 'invalid_event'
                    WHEN 'A URL pública precisa de conferência no importador detalhado.' THEN 'invalid_public_url'
                    ELSE '' END
                WHEN split_part(i.erro_codigo,':',1)='queue_check_deferred' THEN split_part(i.erro_codigo,':',2)
                ELSE '' END AS recorded_check_reason,
           CASE WHEN i.status_processamento='cancelado' AND i.erro_codigo='superseded' THEN 'arquivado'
                WHEN i.status_processamento IN ('pendente','falhou')
                     AND (i.data_recebimento,i.id_resultado_importacao) < (c.superseding_received,c.superseding_id)
                     THEN 'arquivado'
                WHEN i.status_processamento='pendente' AND review.awaiting_data THEN 'aguardando_dados'
                ELSE i.status_processamento END AS base_queue_status,
           CASE WHEN saved.id_evento IS NOT NULL AND i.status_processamento IN ('pendente','falhou')
                    AND NOT coalesce((i.data_recebimento,i.id_resultado_importacao) < (c.superseding_received,c.superseding_id),false)
                    THEN saved.id_evento
                WHEN i.id_evento IS NOT NULL THEN i.id_evento
                WHEN h.matches=1 THEN h.id_evento
                WHEN coalesce(h.matches,0)=0 AND u.matches=1 THEN u.id_evento END AS suggested_event_id,
           CASE WHEN saved.id_evento IS NOT NULL AND i.status_processamento IN ('pendente','falhou')
                    AND NOT coalesce((i.data_recebimento,i.id_resultado_importacao) < (c.superseding_received,c.superseding_id),false)
                    THEN 'manual'
                WHEN i.id_evento IS NOT NULL THEN 'submission'
                WHEN h.matches=1 THEN 'history'
                WHEN coalesce(h.matches,0)=0 AND u.matches=1 THEN 'url'
                WHEN h.matches>1 OR u.matches>1 THEN 'ambiguous' ELSE '' END AS link_source
    FROM identified_imports i
    LEFT JOIN completed_imports c USING(event_group)
    LEFT JOIN historical_links h USING(event_group)
    LEFT JOIN url_links u USING(event_group)
    LEFT JOIN public.tb_resultados_importacoes_vinculos saved USING(event_group)
    LEFT JOIN group_data_review review USING(event_group)
    JOIN group_counts g USING(event_group)
), queue_context AS (
    SELECT r.*, e.nome_evento, e.tag AS event_tag, e.cidade AS event_city,
           e.estado AS event_state, e.data_inicial AS event_date, coalesce(e.ativo, false) AS event_active,
           published.id_resultado_importacao IS NOT NULL AS has_newer_event_import,
           CASE WHEN :unscoped THEN published.id_resultado_importacao END AS newer_event_import_id,
           r.is_source_superseded OR (r.base_queue_status='pendente' AND published.id_resultado_importacao IS NOT NULL) AS is_superseded,
           CASE WHEN r.base_queue_status='pendente' AND published.id_resultado_importacao IS NOT NULL
                THEN 'arquivado' ELSE r.base_queue_status END AS queue_status
    FROM resolved_imports r LEFT JOIN public.tb_evento_corridas e ON e.id_evento=r.suggested_event_id
    -- The last publication replaces older pending calls for the same linked
    -- event, even across source groups. It may belong to another account:
    -- the status is shared, but its submission ID is not exposed to that account.
    -- Pick the latest publication once per event. If that row is not newer
    -- than the submission, none of the older publications can supersede it.
    LEFT JOIN (
        SELECT DISTINCT ON (p.id_evento) p.id_evento, p.id_resultado_importacao, p.data_recebimento
        FROM public.tb_resultados_importacoes p
        WHERE p.status_processamento='processado' AND p.id_evento IS NOT NULL
        ORDER BY p.id_evento, p.data_recebimento DESC, p.id_resultado_importacao DESC
    ) published ON published.id_evento=r.suggested_event_id
        AND e.ativo AND lower(trim(r.cod_timer))='racezone'
        AND (r.base_queue_status='pendente' OR (r.base_queue_status='falhou' AND r.erro_codigo='ProcedureError'))
        AND (published.data_recebimento,published.id_resultado_importacao) > (r.data_recebimento,r.id_resultado_importacao)
), import_triage AS (
    SELECT q.*, CASE
        WHEN q.queue_status<>'pendente' THEN ''
        WHEN q.recorded_check_reason='authorization_denied' THEN 'provider_denied'
        -- These outcomes are recorded only after the current event.json authorizes the import.
        WHEN q.open_results_enabled IS FALSE
          AND q.recorded_check_reason NOT IN ('invalid_public_url','results_unavailable','import_error') THEN 'payload_disabled'
        ELSE '' END AS import_hold_reason
    FROM queue_context q
), result_import_context AS (
    -- Triage state does not change processing, manual review or the submission API status.
    SELECT t.*, CASE WHEN t.import_hold_reason<>'' THEN 'nao_importar' ELSE t.queue_status END AS triage_status
    FROM import_triage t
)

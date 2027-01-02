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
), technical_sources AS (
    SELECT event_group, data_url_key, lower(trim(cod_timer))='racezone' AS racetag,
           lower(trim(client_id)) AS api_client, nullif(trim(external_account_id),'') AS account_key,
           bool_or(status_processamento IN ('pendente','processando','processado','falhou')) AS live_source,
           bool_and(nullif(trim(external_event_id),'') IS NULL
               OR trim(external_event_id) COLLATE "C" = substring(data_url_key FROM '/data/([^/]+)/event\.json$')) AS consistent_id
    FROM identified_imports
    WHERE data_url_key ~ '^https://[^/]+/(.*/)?data/[^/]+/event\.json$'
    GROUP BY event_group, data_url_key, lower(trim(cod_timer)),lower(trim(client_id)),nullif(trim(external_account_id),'')
), source_urls AS (
    SELECT event_group, data_url_key AS url_key, true AS technical FROM technical_sources
    UNION ALL
    -- Expand only the host for catalogue lookup. Keep the original URL for
    -- fetching, account-scoped group keys, manual decisions and supersession.
    SELECT event_group, CASE
        WHEN data_url_key LIKE 'https://resultados.racetag.com.br/%'
            THEN replace(data_url_key,'https://resultados.racetag.com.br/','https://result.racetag.com.br/')
        WHEN data_url_key LIKE 'https://result.racetag.com.br/%'
            THEN replace(data_url_key,'https://result.racetag.com.br/','https://resultados.racetag.com.br/')
        WHEN data_url_key LIKE 'https://www.%' THEN replace(data_url_key,'https://www.','https://')
        ELSE replace(data_url_key,'https://','https://www.')
    END, true
    FROM technical_sources
    WHERE racetag AND consistent_id AND length(data_url_key)<=2048
      AND data_url_key ~ '^https://([a-z0-9-]+\.)+[a-z]+/([A-Za-z0-9_-]+/)*data/[A-Za-z0-9_-]{1,128}/event\.json$'
      AND data_url_key !~* '(^|[./_-])test(e)?([./_-]|$)'
    UNION ALL
    SELECT DISTINCT event_group, public_url_key, false FROM identified_imports
    WHERE public_url_key ~ '^https://[^/]+/(.*/)?#/?[^/?#]+$'
), catalog_urls AS (
    SELECT id_evento, nullif(regexp_replace(trim(url_resultado), '[/#]+$', ''), '') AS url_key,
           coalesce(trim(url_wiclax) ~ '^https://[^/]+/(.*/)?data/[^/]+/event\.json[/#]*$',false) AS has_technical
    FROM public.tb_evento_corridas WHERE ativo=true AND nullif(trim(url_resultado), '') IS NOT NULL
    UNION ALL
    SELECT id_evento, nullif(regexp_replace(trim(url_wiclax), '[/#]+$', ''), ''), false
    FROM public.tb_evento_corridas WHERE ativo=true AND nullif(trim(url_wiclax), '') IS NOT NULL
), racetag_paths AS MATERIALIZED (
    SELECT paths.*, substring(url_key FROM '/data/([^/]+)/event\.json$') COLLATE "C" AS race_code,
           CASE WHEN url_key ~ '^https://result(ados)?\.racetag\.com\.br/[A-Za-z0-9_-]+/data/[^/]+/event\.json$'
                THEN split_part(url_key,'/',4) COLLATE "C" END AS timer_folder,
           split_part(url_key,'/data/',1) ~* '(^|[./_-])test(es?)?([./_-]|$)' AS is_test
    FROM (
        SELECT event_group, NULL AS id_evento, data_url_key AS url_key, api_client, account_key, live_source
        FROM technical_sources WHERE racetag AND consistent_id
        UNION ALL
        SELECT NULL, id_evento, url_key, NULL, NULL, false FROM catalog_urls WHERE NOT has_technical
    ) paths
    WHERE right(url_key,11)='/event.json' AND length(url_key)<=2048
      AND url_key ~ '^https://([a-z0-9-]+\.)+[a-z]+/([A-Za-z0-9_-]+/)*data/[A-Za-z0-9_-]{1,128}/event\.json$'
), official_racetag_paths AS MATERIALIZED (
    SELECT * FROM racetag_paths WHERE timer_folder IS NOT NULL AND NOT is_test
), ignored_tests AS (
    -- Keep the original webhook and history. A test is not a replacement
    -- for a real timer, even if received later than the official call.
    SELECT t.event_group
    FROM racetag_paths t JOIN official_racetag_paths real_source USING (race_code)
    WHERE t.event_group IS NOT NULL AND t.is_test AND t.timer_folder IS NOT NULL
      AND t.api_client=ANY(string_to_array(:partner_clients,',')) AND real_source.timer_folder<>'mycrono'
      AND (real_source.id_evento IS NOT NULL OR (real_source.live_source AND real_source.api_client=t.api_client
           AND real_source.account_key IS NOT DISTINCT FROM t.account_key))
    GROUP BY t.event_group
    HAVING count(DISTINCT real_source.timer_folder)=1 AND count(DISTINCT real_source.id_evento)<=1
), unique_catalog_code AS (
    SELECT race_code, min(id_evento) AS id_evento, min(url_key) AS peer_url, min(timer_folder) AS peer_timer
    FROM racetag_paths WHERE id_evento IS NOT NULL AND NOT is_test
    GROUP BY race_code HAVING count(DISTINCT id_evento)=1 AND count(DISTINCT url_key)=1
), origin_pairs AS (
    -- A common code only nominates a pair for a server-side check. The
    -- authenticated cron verifies both event files before recording proof.
    SELECT s.event_group, c.id_evento, c.peer_url, s.race_code,
           md5(CAST(jsonb_build_array(s.event_group,c.id_evento,c.peer_url) AS text)) AS proof_key
    FROM racetag_paths s JOIN unique_catalog_code c USING (race_code)
    WHERE s.event_group IS NOT NULL AND NOT s.is_test AND s.live_source
      AND s.api_client=ANY(string_to_array(:partner_clients,','))
      AND (s.timer_folder IS NOT NULL) <> (c.peer_timer IS NOT NULL)
      AND coalesce(s.timer_folder,c.peer_timer)<>'mycrono'
      AND (CASE WHEN s.timer_folder IS NULL THEN s.url_key ELSE c.peer_url END)
          !~* '(^https://([a-z0-9-]+\.)*racetag\.com\.br/|/mycrono/)'
), reviewed_sources AS MATERIALIZED (
    -- Bind decisions to the original scoped group and immutable provider code.
    -- A new webhook can inherit a strong link, never an old creation proposal.
    SELECT s.event_group, batch.*
    FROM jsonb_to_recordset(CAST(:reviewed_sources AS jsonb))
        AS batch(n bigint,g text,code text,kind text,target integer,ref text,guard text)
    JOIN technical_sources s ON s.event_group=batch.g AND s.racetag AND s.consistent_id
        AND s.api_client=ANY(string_to_array(:partner_clients,','))
        AND substring(s.data_url_key FROM '/data/([^/]+)/event\.json$') COLLATE "C"=batch.code
    JOIN identified_imports original ON original.event_group=s.event_group AND original.id_resultado_importacao=batch.n
    WHERE split_part(s.data_url_key,'/data/',1) !~* '(^|[./_-])test(e)?([./_-]|$)'
), mirror_heads AS MATERIALIZED (
    -- Rank before filtering. A failed, held or in-flight head must never
    -- make an older copy eligible. Keep the winner during the archive UPDATE.
    SELECT head.*, row_number() OVER (PARTITION BY api_client,account_key,race_code
        ORDER BY data_recebimento DESC,n DESC) AS pos
    FROM (
        SELECT DISTINCT ON (p.event_group) p.event_group AS g,p.api_client,p.account_key,p.race_code,
            p.url_key AS url,i.id_resultado_importacao AS n,i.data_recebimento,i.status_processamento AS state,
            CASE WHEN left(i.public_url_key,length(split_part(p.url_key,'/data/',1))+2)
                      =split_part(p.url_key,'/data/',1)||'/#' AND i.public_url_key ~ '/#/?[^/?#]+$'
                 THEN i.public_url_key END AS pub,
            CASE WHEN p.timer_folder IS NULL THEN 0 WHEN lower(p.timer_folder)='mycrono' THEN 3
                 WHEN lower(p.timer_folder)='racezone' THEN 2 ELSE 1 END AS priority
        FROM racetag_paths p JOIN identified_imports i USING(event_group)
        WHERE NOT p.is_test AND p.api_client=ANY(string_to_array(:partner_clients,','))
          AND split_part(p.url_key,'/data/',1) !~* '(^|[./_-])test(es?)?([./_-]|$)'
          -- Keep a successful timer or its superseded copy as a reference
          -- for the next webhook. Never revive a manually discarded source.
          AND (i.status_processamento IN ('pendente','falhou','processando','processado')
               OR (i.status_processamento='cancelado' AND i.erro_codigo='superseded'))
        ORDER BY p.event_group,i.data_recebimento DESC,i.id_resultado_importacao DESC
    ) head
), mirror_sets AS MATERIALIZED (
    SELECT api_client,race_code, (array_agg(n ORDER BY pos))[1] AS leader,
           array_agg(g ORDER BY pos) AS groups, array_agg(n ORDER BY pos) AS numbers,
           array_agg(url ORDER BY pos) AS urls,
           (array_agg(url ORDER BY priority,pos))[1] AS timer_url,
           (array_agg(pub ORDER BY priority,pos))[1] AS timer_public,
           bool_or(state='processando') AS busy,bool_or(state='processado' AND pos=1) AS published,
           CAST(jsonb_agg(jsonb_build_object('g',g,'n',n,'url',url) ORDER BY pos) AS text) AS members
    FROM mirror_heads
    GROUP BY api_client,account_key,race_code
    HAVING count(*)>1 AND bool_or(state IN ('pendente','processando','falhou'))
      AND NOT bool_or(pos=1 AND state='cancelado')
), mirror_edges AS MATERIALIZED (
    SELECT s.leader,s.api_client,s.race_code,s.urls[1] AS first_url,s.urls[k] AS second_url,
        md5(CAST(jsonb_build_array(s.groups[1],s.numbers[1],s.groups[k],s.numbers[k]) AS text)) AS proof_key
    FROM mirror_sets s CROSS JOIN LATERAL generate_subscripts(s.numbers,1) k
    WHERE k>1 AND cardinality(s.groups)<=3
), mirror_checks AS MATERIALIZED (
    SELECT edge.*, proof.log_item AS verdict
    FROM mirror_edges edge LEFT JOIN (
        SELECT DISTINCT ON (log_item_id) log_item_id,log_item FROM public.tb_log
        WHERE site='RH' AND log_user='system/racetag-cron'
          AND log_item IN ('result_import_mirror_ok','result_import_mirror_mismatch','result_import_mirror_retry')
        ORDER BY log_item_id,id_log DESC
    ) proof ON proof.log_item_id=edge.proof_key
), reviewed_origins AS (
    SELECT r.event_group,r.target AS id_evento,r.guard
    FROM reviewed_sources r JOIN public.tb_evento_corridas e ON e.id_evento=r.target AND e.ativo
    WHERE r.kind='strong' AND r.ref=md5(CAST(jsonb_build_array(
        trim(e.url_wiclax),trim(e.url_resultado),e.data_inicial,e.nome_evento) AS text))
      AND NOT EXISTS (SELECT 1 FROM racetag_paths other WHERE other.race_code=r.code
          AND other.id_evento<>r.target AND NOT other.is_test)
), confirmed_origins AS (
    SELECT p.* FROM origin_pairs p WHERE EXISTS (
        SELECT 1 FROM public.tb_log proof WHERE proof.site='RH' AND proof.log_item='result_import_origin_confirmed'
        AND proof.log_user='system/racetag-cron' AND proof.log_item_id=p.proof_key
    )
), url_matches AS (
    SELECT s.event_group, c.id_evento, s.technical, c.has_technical
    FROM source_urls s JOIN catalog_urls c ON c.url_key COLLATE "C" = s.url_key
    UNION ALL
    SELECT s.event_group, c.id_evento, true, false
    FROM official_racetag_paths s JOIN official_racetag_paths c USING (race_code)
    WHERE s.event_group IS NOT NULL AND c.id_evento IS NOT NULL
      AND (s.timer_folder='mycrono') <> (c.timer_folder='mycrono')
    UNION ALL
    SELECT event_group,id_evento,true,false FROM confirmed_origins
    UNION ALL
    SELECT event_group,id_evento,true,false FROM reviewed_origins
), url_links AS (
    SELECT s.event_group, count(DISTINCT s.id_evento) AS matches, min(s.id_evento) AS id_evento
    FROM url_matches s
    LEFT JOIN technical_sources t ON t.event_group=s.event_group AND t.racetag
    GROUP BY s.event_group
    -- A matching display slug cannot override a different timer, folder or
    -- technical code. Distinct targets from the two references remain ambiguous.
    HAVING bool_or(s.technical) OR NOT bool_or(t.event_group IS NOT NULL AND s.has_technical)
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
), raw_resolved AS MATERIALIZED (
    SELECT i.*, CAST(i.public_id AS text) AS submission_id, c.superseding_id, c.superseding_submission_id,
           ignored.event_group IS NOT NULL AS ignored_test, origin.peer_url AS confirmed_peer,
           coalesce(test_source.is_test,false) AS test_source,
           CASE WHEN approved.guard='split' THEN 'split_distances'
                WHEN approved.guard='mirror' THEN 'source_conflict'
                WHEN approved.guard='pair' AND origin.event_group IS NULL THEN 'origin_pending'
                ELSE '' END AS local_block,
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
                WHEN ignored.event_group IS NOT NULL AND i.status_processamento IN ('pendente','falhou') THEN 'arquivado'
                WHEN i.status_processamento IN ('pendente','falhou')
                     AND (i.data_recebimento,i.id_resultado_importacao) < (c.superseding_received,c.superseding_id)
                     THEN 'arquivado'
                WHEN i.status_processamento='pendente' AND (review.awaiting_data OR
                    (review.event_group IS NULL AND incomplete.n IS NOT NULL AND saved.id_evento IS NULL
                     AND i.id_evento IS NULL AND h.matches IS NULL AND u.matches IS NULL)) THEN 'aguardando_dados'
                ELSE i.status_processamento END AS base_queue_status,
           CASE WHEN saved.id_evento IS NOT NULL AND i.status_processamento IN ('pendente','falhou')
                    AND NOT coalesce((i.data_recebimento,i.id_resultado_importacao) < (c.superseding_received,c.superseding_id),false)
                    THEN saved.id_evento
                WHEN i.id_evento IS NOT NULL THEN i.id_evento
                WHEN h.matches=1 THEN h.id_evento
                WHEN coalesce(h.matches,0)=0 AND u.matches=1 THEN u.id_evento END AS local_target,
           CASE WHEN saved.id_evento IS NOT NULL AND i.status_processamento IN ('pendente','falhou')
                    AND NOT coalesce((i.data_recebimento,i.id_resultado_importacao) < (c.superseding_received,c.superseding_id),false)
                    THEN 'manual'
                WHEN i.id_evento IS NOT NULL THEN 'submission'
                WHEN h.matches=1 THEN 'history'
                WHEN coalesce(h.matches,0)=0 AND u.matches=1 AND origin.event_group IS NOT NULL THEN 'confirmed_origin'
                WHEN coalesce(h.matches,0)=0 AND u.matches=1 AND approved.event_group IS NOT NULL THEN 'reviewed_origin'
                WHEN coalesce(h.matches,0)=0 AND u.matches=1 THEN 'url'
                WHEN h.matches>1 OR u.matches>1 THEN 'ambiguous' ELSE '' END AS local_source
    FROM identified_imports i
    LEFT JOIN completed_imports c USING(event_group)
    LEFT JOIN historical_links h USING(event_group)
    LEFT JOIN url_links u USING(event_group)
    LEFT JOIN ignored_tests ignored USING(event_group)
    LEFT JOIN public.tb_resultados_importacoes_vinculos saved USING(event_group)
    LEFT JOIN group_data_review review USING(event_group)
    JOIN group_counts g USING(event_group)
    LEFT JOIN racetag_paths test_source ON test_source.event_group=i.event_group AND test_source.is_test
    LEFT JOIN reviewed_sources incomplete ON incomplete.event_group=i.event_group
        AND incomplete.kind='await' AND incomplete.n=i.id_resultado_importacao
    LEFT JOIN reviewed_origins approved ON approved.event_group=i.event_group
        AND approved.id_evento=coalesce(saved.id_evento,i.id_evento,h.id_evento,u.id_evento)
    LEFT JOIN confirmed_origins origin ON origin.event_group=i.event_group
        AND origin.id_evento=coalesce(saved.id_evento,i.id_evento,h.id_evento,u.id_evento)
), mirror_outcomes AS (
    SELECT leader,
        bool_and(coalesce(verdict='result_import_mirror_ok',false)) AS verified,
        bool_or(verdict='result_import_mirror_mismatch') AS mismatch
    FROM mirror_checks GROUP BY leader
), mirror_targets AS (
    SELECT s.leader, min(coalesce(r.local_target,r.saved_link_event_id)) AS target, min(t.target) AS proposal,
        bool_or(r.base_queue_status='aguardando_dados') AS held,
        bool_or(r.id_resultado_importacao=s.leader AND r.status_processamento='pendente') AS pending_leader,
        count(DISTINCT coalesce(r.local_target,r.saved_link_event_id,t.target))>1
            OR bool_or(r.local_source='ambiguous'
                OR r.local_block='split_distances' OR (r.local_target IS NOT NULL AND NOT coalesce(e.ativo,false))
                OR (nullif(trim(e.url_wiclax),'') IS NOT NULL
                    AND split_part(trim(e.url_wiclax),'/data/',1) !~* '(^|[./_-])test(es?)?([./_-]|$)'
                    AND NOT EXISTS (SELECT 1 FROM source_urls alias_url WHERE alias_url.technical
                        AND alias_url.event_group=ANY(s.groups)
                        AND alias_url.url_key COLLATE "C"=regexp_replace(trim(e.url_wiclax),'[/#]+$','')))
                OR (r.saved_link_event_id IS NOT NULL AND (r.saved_link_event_id<>r.local_target OR NOT coalesce(e.ativo,false)))) AS conflict,
        bool_or(r.id_resultado_importacao=s.leader AND r.recorded_check_reason='origin_mismatch') AS invalidated
    FROM mirror_sets s CROSS JOIN LATERAL unnest(s.numbers) n
    JOIN raw_resolved r ON r.id_resultado_importacao=n
    LEFT JOIN public.tb_evento_corridas e ON e.id_evento=coalesce(r.local_target,r.saved_link_event_id)
    LEFT JOIN reviewed_sources t ON t.n=r.id_resultado_importacao AND t.kind='probable'
    GROUP BY s.leader
), mirror_decisions AS MATERIALIZED (
    SELECT s.*, t.target,t.proposal,t.held,
        CASE WHEN t.conflict OR cardinality(s.groups)>3 OR (t.held AND NOT t.pending_leader) THEN 'source_conflict'
             WHEN o.mismatch OR t.invalidated THEN 'origin_mismatch'
             WHEN o.verified THEN '' ELSE 'origin_pending' END AS blocked
    FROM mirror_sets s JOIN mirror_targets t USING(leader) LEFT JOIN mirror_outcomes o USING(leader)
    WHERE NOT s.published OR o.verified
), mirror_members AS (
    SELECT d.*,g AS member_group, CASE WHEN g=d.groups[1] THEN 2 ELSE 1 END AS peer
    FROM mirror_decisions d CROSS JOIN LATERAL unnest(d.groups) g
), resolved_imports AS (
    SELECT raw.*,coalesce(m.blocked,'') AS mirror_block,
        -- A verified copy must never bypass a hold on another origin.
        coalesce(m.blocked='' AND m.held,false) AS paired_held,
        CASE WHEN m.blocked='' THEN m.groups[m.peer] END AS paired_group,
        CASE WHEN m.blocked='' THEN m.members END AS paired_members,
        CASE WHEN m.blocked='' THEN coalesce(m.target,m.proposal) END AS paired_target,
        CASE WHEN m.blocked='' THEN m.race_code END AS paired_code,
        CASE WHEN m.blocked='' THEN m.urls[m.peer] END AS paired_peer_url,
        CASE WHEN m.blocked='' THEN m.timer_url END AS paired_timer_url,
        CASE WHEN m.blocked='' THEN m.timer_public END AS paired_public_url,
        m.blocked='' AND m.target IS NOT NULL AS paired_linked, m.busy AS paired_busy,
        CASE WHEN m.blocked='' AND m.target IS NULL AND m.proposal IS NOT NULL
                 AND raw.id_resultado_importacao=m.leader AND cardinality(m.groups)=2 THEN m.numbers[2] END AS paired_number,
        CASE WHEN m.blocked='' AND raw.id_resultado_importacao<>m.leader THEN 1 ELSE 0 END AS paired_older,
        CASE WHEN m.blocked='' AND raw.local_block IN ('source_conflict','origin_pending') THEN '' ELSE raw.local_block END AS reviewed_block,
        coalesce(raw.local_target,CASE WHEN m.blocked='' AND raw.status_processamento IN ('pendente','falhou')
                 THEN m.target END) AS suggested_event_id,
        CASE WHEN m.blocked='' AND raw.local_target IS NULL AND m.target IS NOT NULL
               AND raw.status_processamento IN ('pendente','falhou') THEN 'confirmed_mirror' ELSE raw.local_source END AS link_source
    FROM raw_resolved raw LEFT JOIN mirror_members m ON m.member_group=raw.event_group
), queue_context AS (
    SELECT r.*, e.nome_evento, e.tag AS event_tag, e.cidade AS event_city,
           e.estado AS event_state, e.data_inicial AS event_date, coalesce(e.ativo, false) AS event_active,
           published.id_resultado_importacao IS NOT NULL AS has_newer_event_import,
           CASE WHEN :unscoped THEN published.id_resultado_importacao END AS newer_event_import_id,
           r.is_source_superseded OR (r.ignored_test AND r.base_queue_status='arquivado')
               OR (r.base_queue_status='pendente' AND NOT r.paired_held AND published.id_resultado_importacao IS NOT NULL) AS is_superseded,
           CASE WHEN r.base_queue_status='pendente' AND r.paired_held THEN 'aguardando_dados'
                WHEN r.base_queue_status='pendente' AND published.id_resultado_importacao IS NOT NULL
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
), import_triage AS NOT MATERIALIZED (
    SELECT q.*, CASE
        WHEN q.queue_status<>'pendente' THEN ''
        WHEN q.recorded_check_reason='authorization_denied' THEN 'provider_denied'
        -- These outcomes are recorded only after the current event.json authorizes the import.
        WHEN q.open_results_enabled IS FALSE
          AND q.recorded_check_reason NOT IN ('invalid_public_url','results_unavailable','import_error') THEN 'payload_disabled'
        ELSE '' END AS import_hold_reason
    FROM queue_context q
), result_import_context AS (
    SELECT t.*, CASE WHEN t.import_hold_reason<>'' THEN 'nao_importar'
        WHEN t.queue_status='pendente' AND t.test_source THEN 'testes'
        ELSE t.queue_status END AS triage_status
    FROM import_triage t
)

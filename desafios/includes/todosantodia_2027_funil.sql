WITH dates AS (
    SELECT CAST(now() AT TIME ZONE 'America/Sao_Paulo' AS date) AS today
), bounds AS (
    SELECT today - (CAST(:days AS integer) - 1) AS from_day,
           (today - (CAST(:days AS integer) - 1))::timestamp AT TIME ZONE 'America/Sao_Paulo' AS from_at,
           now() AS until_at
    FROM dates
), measured_events AS MATERIALIZED (
    SELECT visitor_id, session_id, page_view_id, page_path, event_kind, content_id, occurred_at,
           CASE WHEN source = 'referral' THEN coalesce(nullif(referrer_host,''),'referral')
                ELSE coalesce(nullif(source,''),'unknown') END AS channel,
           coalesce(campaign,'') AS campaign
    FROM audience.events e CROSS JOIN bounds b
    WHERE e.environment = 'prod' AND NOT e.is_internal AND e.visitor_id IS NOT NULL
      AND e.page_family = 'tsd_funnel'
      -- Enumerating the complete UF domain lets the audience scope index seek by family.
      AND e.market_uf IN ('','AC','AL','AP','AM','BA','CE','DF','ES','GO','MA','MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN','RS','RO','RR','SC','SP','SE','TO')
      AND e.page_path IN ('/desafio/todosantodia/','/desafio/todosantodia/inscricao/','/login/')
      AND e.content_type = 'tsd_2027' AND e.received_at >= b.from_at AND e.received_at <= b.until_at
      AND (e.event_kind = 'page_view'
        OR (e.event_kind = 'content_open' AND (e.event_key IN (
            'content_open:tsd_2027:interest','content_open:tsd_2027:enroll',
            'content_open:tsd_2027:google_click','content_open:tsd_2027:payment_click','content_open:tsd_2027:handoff_copy',
            'content_open:tsd_2027:handoff_offer','content_open:tsd_2027:handoff_open'
        ) OR starts_with(e.event_key,'content_open:tsd_2027:handoff_resume.')
        )))
), events AS MATERIALIZED (
    -- Per-browser metrics keep their historical definition. A handoff is counted separately per origin page.
    SELECT * FROM measured_events
    WHERE content_id NOT IN ('handoff_offer','handoff_open') AND NOT starts_with(content_id,'handoff_resume.')
), first_visit AS (
    SELECT DISTINCT ON (visitor_id) visitor_id, content_id, occurred_at, channel, campaign
    FROM events WHERE event_kind = 'page_view' AND content_id IN ('visit_logged','visit_guest')
    ORDER BY visitor_id, occurred_at, page_view_id
), handoff_sources AS (
    SELECT page_view_id, visitor_id, min(occurred_at) FILTER (WHERE content_id = 'handoff_offer') AS offered_at,
           min(occurred_at) FILTER (WHERE content_id IN ('handoff_open','handoff_copy')) AS first_action_at,
           bool_or(content_id = 'handoff_open') AS opened, bool_or(content_id = 'handoff_copy') AS copied
    FROM measured_events
    WHERE page_path = '/login/' AND event_kind = 'content_open'
      AND content_id IN ('handoff_offer','handoff_open','handoff_copy')
    GROUP BY page_view_id, visitor_id
    HAVING bool_or(content_id = 'handoff_offer')
), handoff_matches AS (
    SELECT s.page_view_id, s.first_action_at, s.opened, s.copied,
           count(r.occurred_at) > 0 AS resumed, bool_or(r.occurred_at >= s.first_action_at) AS resumed_after_action
    FROM handoff_sources s
    LEFT JOIN first_visit f ON f.visitor_id = s.visitor_id AND f.occurred_at <= s.offered_at
    LEFT JOIN measured_events r ON r.event_kind = 'content_open'
      AND r.content_id = 'handoff_resume.' || s.page_view_id::text
      AND r.occurred_at BETWEEN s.offered_at AND s.offered_at + interval '24 hours'
    WHERE :entry = 'all' OR :entry = CASE f.content_id WHEN 'visit_logged' THEN 'logged' WHEN 'visit_guest' THEN 'guest' ELSE 'direct' END
    GROUP BY s.page_view_id, s.first_action_at, s.opened, s.copied
), handoff_summary AS (
    SELECT count(*) AS offered, count(*) FILTER (WHERE opened) AS opened, count(*) FILTER (WHERE copied) AS copied,
           count(first_action_at) AS attempted, count(*) FILTER (WHERE resumed_after_action) AS resumed,
           count(*) FILTER (WHERE resumed AND NOT coalesce(resumed_after_action,false)) AS resumed_without_action
    FROM handoff_matches
), first_direct AS (
    SELECT DISTINCT ON (visitor_id) visitor_id, channel, campaign
    FROM events WHERE event_kind = 'page_view'
    ORDER BY visitor_id, occurred_at, page_view_id
), paths AS (
    SELECT e.visitor_id,
           CASE f.content_id WHEN 'visit_logged' THEN 'logged' WHEN 'visit_guest' THEN 'guest' ELSE 'direct' END AS entry,
           coalesce(f.channel,d.channel,'unknown') AS channel, coalesce(f.campaign,d.campaign,'') AS campaign,
           count(DISTINCT page_view_id) FILTER (WHERE e.event_kind = 'page_view' AND e.content_id IN ('visit_logged','visit_guest')) AS views,
           count(DISTINCT session_id) FILTER (WHERE e.event_kind = 'page_view' AND e.content_id IN ('visit_logged','visit_guest')) AS sessions,
           bool_or(e.content_id = 'interest') AS interested,
           bool_or(e.content_id NOT IN ('visit_logged','visit_guest','interest')) AS started,
           bool_or(e.content_id IN ('account_logged','account_guest','google_click','google','google_inapp','google_resumed','handoff_copy')) AS account,
           bool_or(e.content_id IN ('google_click','google','google_resumed')) AS google,
           bool_or(e.content_id IN ('payment_ready','payment_ready_app','payment_unavailable','payment_click','order_pending')) AS payment,
           bool_or(e.content_id = 'google_inapp') AS in_app,
           bool_or(e.content_id = 'handoff_copy') AS copied,
           bool_or(e.content_id IN ('google_resumed','payment_ready_app')) AS resumed,
           bool_or(e.content_id = 'payment_ready_app') AS resumed_price,
           bool_or(e.content_id = 'payment_click') AS clicked_payment,
           bool_or(e.content_id = 'already_enrolled') AS already_enrolled
    FROM events e
    LEFT JOIN first_visit f USING (visitor_id)
    LEFT JOIN first_direct d USING (visitor_id)
    WHERE f.occurred_at IS NULL OR e.occurred_at >= f.occurred_at
    GROUP BY e.visitor_id, f.content_id, f.channel, f.campaign, d.channel, d.campaign
), order_context AS (
    SELECT DISTINCT ON (page_view_id) page_view_id::text AS page_key, visitor_id, occurred_at
    FROM events
    WHERE (event_kind = 'page_view' AND content_id IN ('payment_ready','payment_ready_app')) OR content_id = 'payment_click'
    ORDER BY page_view_id, (event_kind = 'page_view') DESC, occurred_at, visitor_id
), receipt_data AS (
    SELECT d.id_usuario, d.body->'tsd_checkout_2027' AS receipt
    FROM public.desafios d JOIN public.tb_usuarios u ON u.id = d.id_usuario
    WHERE d.desafio = 'todosantodia'
      AND d.body->'tsd_checkout_2027'->>'product' = 'todosantodia2027'
      AND d.body->'tsd_checkout_2027'->>'edition' = '2027'
      AND d.body->'tsd_checkout_2027'->>'state' IS DISTINCT FROM 'courtesy'
      AND NOT coalesce(u.is_admin,false) AND NOT coalesce(u.is_dev,false)
), current_orders AS (
    SELECT DISTINCT ON (id_usuario) id_usuario, receipt,
           CASE WHEN receipt->>'created' ~ '^[0-9]{1,12}$'
                THEN to_timestamp(CAST(receipt->>'created' AS bigint)) END AS created_at,
           CASE WHEN receipt->>'state' = 'paid'
             AND receipt->>'providerOrder' LIKE 'or!_%' ESCAPE '!'
             AND receipt->>'paymentMethod' IN ('pix','credit_card')
             AND receipt->>'amount' ~ '^[1-9][0-9]{0,8}$'
             AND nullif(receipt->>'validFrom','') IS NOT NULL AND nullif(receipt->>'validUntil','') IS NOT NULL
             AND nullif(receipt->>'paidAt','') IS NOT NULL
             THEN CAST(receipt->>'paidAt' AS timestamptz) END AS paid_at
    FROM receipt_data
    ORDER BY id_usuario, paid_at DESC NULLS LAST, created_at DESC NULLS LAST, receipt->>'id' DESC
), orders AS MATERIALIZED (
    SELECT o.created_at,
           o.created_at BETWEEN b.from_at AND b.until_at AS created_in_period,
           o.paid_at,
           o.paid_at BETWEEN b.from_at AND b.until_at AS paid_in_period,
           nullif(o.receipt->>'linkId','') IS NOT NULL AS has_link,
           v.visitor_id
    FROM current_orders o CROSS JOIN bounds b
    LEFT JOIN order_context v ON v.page_key = o.receipt->>'audience_page_view_id'
    WHERE o.created_at BETWEEN b.from_at AND b.until_at OR o.paid_at BETWEEN b.from_at AND b.until_at
), attributed AS (
    SELECT visitor_id, bool_or(created_in_period) AS placed,
           bool_or(created_in_period AND has_link) AS linked,
           bool_or(paid_in_period AND created_in_period) AS paid
    FROM orders WHERE visitor_id IS NOT NULL GROUP BY visitor_id
), people AS MATERIALIZED (
    SELECT p.*,
        CASE WHEN a.paid THEN 'paid' WHEN a.linked THEN 'provider'
             WHEN a.placed THEN 'order' WHEN p.already_enrolled THEN 'already_enrolled'
             WHEN p.payment THEN 'payment' WHEN p.account THEN 'account'
             WHEN p.started THEN 'start' ELSE 'visit' END AS last_step
    FROM paths p LEFT JOIN attributed a USING (visitor_id)
    WHERE p.views > 0 OR p.started
), groups AS (
    SELECT coalesce(entry,'all') AS entry,
           count(*) FILTER (WHERE views>0) AS visitors, coalesce(sum(views),0) AS views, coalesce(sum(sessions),0) AS sessions,
           count(*) FILTER (WHERE interested) AS interest,
           count(*) FILTER (WHERE started) AS started, count(*) FILTER (WHERE account) AS account,
           count(*) FILTER (WHERE google) AS google, count(*) FILTER (WHERE payment) AS payment,
           count(*) FILTER (WHERE in_app) AS in_app, count(*) FILTER (WHERE copied) AS copied,
           count(*) FILTER (WHERE resumed) AS resumed, count(*) FILTER (WHERE resumed_price) AS resumed_price,
           count(*) FILTER (WHERE clicked_payment) AS clicked_payment,
           count(*) FILTER (WHERE last_step IN ('order','provider','paid')) AS orders,
           count(*) FILTER (WHERE last_step IN ('provider','paid')) AS provider,
           count(*) FILTER (WHERE last_step='paid') AS paid,
           count(*) FILTER (WHERE last_step='visit') AS visit_only,
           count(*) FILTER (WHERE last_step='start') AS start_only,
           count(*) FILTER (WHERE last_step='account') AS stopped_account,
           count(*) FILTER (WHERE last_step='payment') AS stopped_payment,
           count(*) FILTER (WHERE last_step='order') AS stopped_order,
           count(*) FILTER (WHERE last_step='provider') AS stopped_provider,
           count(*) FILTER (WHERE last_step='already_enrolled') AS already_enrolled
    FROM people GROUP BY GROUPING SETS ((),(entry))
), acquisition AS (
    SELECT p.channel, p.campaign, count(*) FILTER (WHERE views>0) AS visitors,
           count(*) FILTER (WHERE started) AS started, count(*) FILTER (WHERE last_step='paid') AS paid
    FROM people p
    WHERE :entry = 'all' OR p.entry = :entry
    GROUP BY p.channel,p.campaign
    ORDER BY visitors DESC,started DESC,p.channel,p.campaign LIMIT 15
), daily_visits AS (
    SELECT CAST(e.occurred_at AT TIME ZONE 'America/Sao_Paulo' AS date) AS day,
           count(DISTINCT e.visitor_id) FILTER (WHERE e.content_id IN ('visit_logged','visit_guest')) AS visitors,
           count(DISTINCT e.visitor_id) FILTER (WHERE e.content_id NOT IN ('visit_logged','visit_guest','interest')) AS started
    FROM events e JOIN people p USING (visitor_id)
    WHERE :entry = 'all' OR p.entry = :entry
    GROUP BY 1
), daily_paid AS (
    SELECT CAST(o.paid_at AT TIME ZONE 'America/Sao_Paulo' AS date) AS day, count(*) AS paid
    FROM orders o LEFT JOIN people p USING (visitor_id)
    WHERE o.paid_in_period AND (:entry = 'all' OR p.entry = :entry)
    GROUP BY 1
), daily AS (
    SELECT day AS date_day, to_char(day,'DD/MM/YYYY') AS day, coalesce(v.visitors,0) AS visitors,
           coalesce(v.started,0) AS started, coalesce(o.paid,0) AS paid
    FROM daily_visits v FULL JOIN daily_paid o USING (day)
)
SELECT CAST((SELECT coalesce(json_agg(row_to_json(g)),'[]'::json) FROM groups g) AS text) AS segments,
       CAST((SELECT coalesce(json_agg(row_to_json(c) ORDER BY c.visitors DESC,c.started DESC,c.channel,c.campaign),'[]'::json) FROM acquisition c) AS text) AS channels,
       CAST((SELECT coalesce(json_agg(row_to_json(d) ORDER BY d.date_day DESC),'[]'::json) FROM daily d) AS text) AS days,
       (SELECT row_to_json(h)::text FROM handoff_summary h) AS handoff,
       (SELECT count(*) FROM orders WHERE created_in_period) AS operational_orders,
       (SELECT count(*) FROM orders WHERE paid_in_period) AS operational_sales,
       (SELECT count(*) FROM orders WHERE paid_in_period AND visitor_id IS NULL) AS unmatched_sales,
       (SELECT to_char(from_day, 'DD/MM/YYYY') FROM bounds) AS period_start,
       (SELECT to_char(today, 'DD/MM/YYYY') FROM dates) AS period_end

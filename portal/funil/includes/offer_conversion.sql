WITH bounds AS (
    SELECT CAST(:from_day AS date)::timestamp AT TIME ZONE 'America/Sao_Paulo' AS starts_at,
           (CAST(:to_day AS date) + 1)::timestamp AT TIME ZONE 'America/Sao_Paulo' AS until_at,
           greatest(CAST(:from_day AS date)::timestamp AT TIME ZONE 'America/Sao_Paulo',
                    DATE '2026-11-26'::timestamp AT TIME ZONE 'America/Sao_Paulo',now() - interval '90 days') AS traffic_from,
           greatest(CAST(:from_day AS date)::timestamp AT TIME ZONE 'America/Sao_Paulo',
                    DATE '2026-12-04'::timestamp AT TIME ZONE 'America/Sao_Paulo',now() - interval '90 days') AS login_from,
           greatest(CAST(:from_day AS date),DATE '2026-12-03') AS pix_from
), audience_signals AS MATERIALIZED (
    SELECT e.page_view_id, e.visitor_id, e.session_id, e.event_kind, e.occurred_at, e.content_type, e.content_id,
           CASE WHEN e.content_type='verified_offer' AND e.content_id='login_completed' THEN 'login'
                WHEN e.content_type='verified_offer' THEN coalesce(nullif(e.content_id,''),'unknown') ELSE 'unknown' END AS entry,
           CASE WHEN lower(e.source)='referral' THEN coalesce(nullif(lower(e.referrer_host),''),'referral')
                ELSE coalesce(nullif(lower(e.source),''),'unknown') END AS channel
    FROM audience.events e CROSS JOIN bounds b
    WHERE e.environment = 'prod' AND NOT e.is_internal
      AND e.page_family = 'other' AND e.page_path = '/verificado/'
      AND e.occurred_at >= b.traffic_from
      AND e.occurred_at < b.until_at AND e.occurred_at <= now()
      AND (e.event_kind = 'page_view' OR (e.event_kind = 'content_open' AND e.event_key = 'content_open:verified_buy' AND e.content_type='verified_offer'))
), openings AS (
    SELECT DISTINCT ON (page_view_id) page_view_id, visitor_id, session_id, channel, entry, occurred_at
    FROM audience_signals WHERE event_kind='page_view'
    ORDER BY page_view_id, occurred_at
), login_signals AS MATERIALIZED (
    SELECT visitor_id,session_id,occurred_at,'login_starts'::text AS metric
    FROM audience.events e CROSS JOIN bounds b
    WHERE e.environment='prod' AND NOT e.is_internal AND e.page_family='other' AND e.page_path='/login/'
      AND e.occurred_at>=b.login_from AND e.occurred_at<b.until_at AND e.occurred_at<=now()
      AND e.event_kind='page_view' AND e.content_type='verified_offer' AND e.content_id='login_started'
    UNION ALL
    SELECT e.visitor_id,e.session_id,e.occurred_at,'logins'
    FROM audience_signals e CROSS JOIN bounds b
    WHERE e.occurred_at>=b.login_from AND e.event_kind='page_view'
      AND e.content_type='verified_offer' AND e.content_id='login_completed'
), click_signals AS MATERIALIZED (
    SELECT c.visitor_id,c.session_id,c.occurred_at
    FROM audience_signals c JOIN openings v USING (page_view_id,visitor_id,session_id)
    WHERE c.event_kind='content_open'
), sessions AS (
    SELECT DISTINCT ON (visitor_id,session_id) visitor_id,session_id,channel,entry
    FROM openings ORDER BY visitor_id,session_id,occurred_at,page_view_id
), clicks AS (
    SELECT visitor_id,session_id,min(occurred_at) AS clicked_at
    FROM click_signals GROUP BY visitor_id,session_id
), selo_paid AS (
    SELECT o.id,o.user_id,o.paid_at
    FROM rr_verified.orders o CROSS JOIN bounds b
    WHERE o.product_code='rr_selo_verificado_anual' AND o.state='paid'
      AND o.paid_at>=b.starts_at AND o.paid_at<b.until_at AND o.paid_at<=now()
      AND NOT EXISTS (SELECT 1 FROM rr_verified.payment_events p WHERE p.order_id=o.id AND p.event_type='refunded')
), /* ORDER_SOURCES */
, sales AS (
    SELECT p.id,p.user_id,
           CASE WHEN c.clicked_at IS NOT NULL THEN s.channel ELSE coalesce(nullif(p.channel,''),'unknown') END AS channel,
           CASE WHEN c.clicked_at IS NOT NULL THEN s.entry ELSE coalesce(nullif(p.entry,''),'unknown') END AS entry,
           c.visitor_id, c.session_id
    FROM selo_order_sources p
    LEFT JOIN openings v ON v.page_view_id::text = p.page_key AND v.occurred_at<=p.paid_at
    LEFT JOIN sessions s USING (visitor_id,session_id)
    LEFT JOIN clicks c ON c.visitor_id=v.visitor_id AND c.session_id=v.session_id AND c.clicked_at<=p.paid_at
    WHERE NOT p.internal
), traffic AS (
    SELECT s.channel,s.entry,s.visitor_id,s.session_id,c.clicked_at IS NOT NULL AS clicked
    FROM sessions s LEFT JOIN clicks c USING (visitor_id,session_id)
), traffic_metrics AS (
    SELECT grp.dimension,grp.value,count(*) AS visits,count(*) FILTER (WHERE clicked) AS clicks
    FROM traffic t CROSS JOIN LATERAL (VALUES ('channel',t.channel),('entry',t.entry)) grp(dimension,value)
    GROUP BY grp.dimension,grp.value
), sale_metrics AS (
    SELECT grp.dimension,grp.value,count(*) AS orders,
           count(DISTINCT (visitor_id,session_id)) FILTER (WHERE session_id IS NOT NULL) AS paid_sessions
    FROM sales s CROSS JOIN LATERAL (VALUES ('channel',s.channel),('entry',s.entry)) grp(dimension,value)
    GROUP BY grp.dimension,grp.value
), channels AS (
    SELECT dimension,value AS channel,coalesce(t.visits,0) AS visits,coalesce(t.clicks,0) AS clicks,
           coalesce(s.paid_sessions,0) AS paid_sessions,coalesce(s.orders,0) AS orders
    FROM traffic_metrics t FULL JOIN sale_metrics s USING (dimension,value)
), public_order_events AS (
    SELECT o.id,o.created_at,o.provider_link_id,
           min(e.created_at) FILTER(WHERE e.event_type='checkout_generated') AS checkout_at,
           min(e.created_at) FILTER(WHERE e.event_type='pix_expired') AS pix_expired_at
    FROM rr_verified.orders o
    JOIN LATERAL (
        SELECT a.details->>'environment'='prod' AND coalesce(a.details->>'is_internal','false')='false' AS public_order
        FROM rr_verified.payment_events a
        WHERE a.order_id=o.id AND a.event_type='offer_attribution_v1'
        ORDER BY a.created_at DESC,a.id DESC LIMIT 1
    ) snapshot ON snapshot.public_order
    LEFT JOIN rr_verified.payment_events e ON e.order_id=o.id AND e.event_type IN ('checkout_generated','pix_expired')
    WHERE o.product_code='rr_selo_verificado_anual'
    GROUP BY o.id,o.created_at,o.provider_link_id
), payment_signals AS MATERIALIZED (
    SELECT p.paid_at AS occurred_at,'payments'::text AS metric FROM selo_paid p JOIN sales s USING(id)
    UNION ALL
    SELECT coalesce(checkout_at,created_at),CASE WHEN checkout_at IS NULL THEN 'checkout_legacy' ELSE 'checkouts' END
    FROM public_order_events WHERE provider_link_id IS NOT NULL
    UNION ALL
    SELECT pix_expired_at,'pix_expired' FROM public_order_events WHERE pix_expired_at IS NOT NULL
), daily_navigation AS (
    SELECT (occurred_at AT TIME ZONE 'America/Sao_Paulo')::date AS day,
           count(DISTINCT (visitor_id,session_id)) FILTER(WHERE metric='visits') AS visits,
           count(DISTINCT (visitor_id,session_id)) FILTER(WHERE metric='clicks') AS clicks,
           count(DISTINCT (visitor_id,session_id)) FILTER(WHERE metric='login_starts') AS login_starts,
           count(DISTINCT (visitor_id,session_id)) FILTER(WHERE metric='logins') AS logins
    FROM (
        SELECT visitor_id,session_id,occurred_at,'visits'::text AS metric FROM openings
        UNION ALL SELECT visitor_id,session_id,occurred_at,'clicks' FROM click_signals
        UNION ALL SELECT visitor_id,session_id,occurred_at,metric FROM login_signals
    ) signals GROUP BY 1
), daily_payments AS MATERIALIZED (
    SELECT (occurred_at AT TIME ZONE 'America/Sao_Paulo')::date AS day,
           count(*) FILTER(WHERE metric IN ('checkouts','checkout_legacy')) AS checkouts,
           count(*) FILTER(WHERE metric='checkout_legacy') AS checkout_legacy,
           count(*) FILTER(WHERE metric='payments') AS payments,
           count(*) FILTER(WHERE metric='pix_expired') AS pix_expired
    FROM payment_signals s CROSS JOIN bounds b
    WHERE s.occurred_at>=b.starts_at AND s.occurred_at<b.until_at AND s.occurred_at<=now()
    GROUP BY 1
), days(day) AS (
    SELECT calendar::date
    FROM bounds b CROSS JOIN LATERAL generate_series(
        (b.traffic_from AT TIME ZONE 'America/Sao_Paulo')::date::timestamp,
        CAST(:to_day AS date)::timestamp,interval '1 day'
    ) AS calendar
    UNION
    SELECT day FROM daily_payments
), daily AS (
    SELECT to_char(d.day,'YYYY-MM-DD') AS day,
           CASE WHEN d.day>=(b.traffic_from AT TIME ZONE 'America/Sao_Paulo')::date THEN coalesce(n.visits,0) END AS visits,
           CASE WHEN d.day>=(b.traffic_from AT TIME ZONE 'America/Sao_Paulo')::date THEN coalesce(n.clicks,0) END AS clicks,
           CASE WHEN d.day>=(b.login_from AT TIME ZONE 'America/Sao_Paulo')::date THEN coalesce(n.login_starts,0) END AS login_starts,
           CASE WHEN d.day>=(b.login_from AT TIME ZONE 'America/Sao_Paulo')::date THEN coalesce(n.logins,0) END AS logins,
           coalesce(p.checkouts,0) AS checkouts,
           coalesce(p.payments,0) AS payments,
           CASE WHEN d.day>=b.pix_from THEN coalesce(p.pix_expired,0) END AS pix_expired
    FROM days d CROSS JOIN bounds b
    LEFT JOIN daily_navigation n USING(day)
    LEFT JOIN daily_payments p USING(day)
)
SELECT (SELECT row_to_json(t) FROM (
            SELECT count(DISTINCT visitor_id) AS visitors,
                   count(DISTINCT visitor_id) FILTER (WHERE clicked) AS clickers,
                   count(*) AS visits,count(*) FILTER (WHERE clicked) AS clicks,
                   (SELECT count(DISTINCT user_id) FROM sales) AS buyers,
                   (SELECT count(*) FROM sales) AS orders,
                   (SELECT count(*) FROM sales WHERE session_id IS NULL) AS outside_journey,
                   (SELECT coalesce(sum(paid_sessions),0) FROM channels WHERE dimension='channel') AS paid_sessions,
                   (SELECT count(DISTINCT (visitor_id,session_id)) FROM login_signals WHERE metric='login_starts') AS login_starts,
                   (SELECT count(DISTINCT (visitor_id,session_id)) FROM login_signals WHERE metric='logins') AS logins,
                   (SELECT coalesce(sum(checkouts),0) FROM daily_payments) AS checkouts,
                   (SELECT coalesce(sum(checkout_legacy),0) FROM daily_payments) AS checkout_legacy,
                   (SELECT count(*) FROM sales) AS payments,
                   (SELECT coalesce(sum(pix_expired),0) FROM daily_payments) AS pix_expired,
                   (SELECT until_at>traffic_from FROM bounds) AS traffic_available,
                   (SELECT to_char(traffic_from AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY') FROM bounds) AS traffic_from,
                   (SELECT until_at>login_from FROM bounds) AS login_available,
                   (SELECT to_char(login_from AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY') FROM bounds) AS login_from,
                   (SELECT CAST(:to_day AS date)>=pix_from FROM bounds) AS pix_available,
                   (SELECT to_char(pix_from,'DD/MM/YYYY') FROM bounds) AS pix_from
            FROM traffic
       ) t) AS totals,
       (SELECT coalesce(json_agg(row_to_json(c) ORDER BY dimension,orders DESC,paid_sessions DESC,visits DESC,channel),'[]'::json) FROM channels c) AS channels,
       (SELECT coalesce(json_agg(row_to_json(d) ORDER BY day),'[]'::json) FROM daily d) AS daily

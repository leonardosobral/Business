WITH bounds AS (
    SELECT CAST(:start_date AS date)::timestamp AT TIME ZONE 'America/Sao_Paulo' AS starts,
           (CAST(:end_date AS date) + 1)::timestamp AT TIME ZONE 'America/Sao_Paulo' AS ends,
           CAST(:account_id AS bigint) AS owner_id, CAST(:campaign_id AS uuid) AS campaign_id
), receipts AS MATERIALIZED (
    -- Authoritative server receipts. Never turn an audience-only action into a click.
    SELECT e.delivery_id, e.creative_id, e.event_type, e.received_at AS at_time,
           (e.received_at AT TIME ZONE 'America/Sao_Paulo')::date AS metric_date
    FROM ads.events e JOIN bounds b ON b.owner_id=e.account_id AND b.campaign_id=e.campaign_id
    WHERE e.billing_model='HOUSE' AND e.ad_type='BANNER' AND e.valid
      AND e.event_type IN ('CLICK','VIEWABLE_IMPRESSION')
      AND e.received_at>=b.starts AND e.received_at<b.ends
), measured AS MATERIALIZED (
    -- Read a preceding delivery across midnight. Session actions still start at the click.
    SELECT a.delivery_id, a.session_id, a.page_view_id, a.is_internal, a.page_path, a.received_at,
           CASE WHEN a.event_kind IN ('ad_render','ad_viewable') THEN 'render'
                WHEN a.event_key='content_open:house_banner_click:'||a.delivery_id::text THEN 'click'
                WHEN a.event_key='content_open:house_banner_landing:'||a.delivery_id::text THEN 'landing' END AS kind
    FROM audience.events a JOIN bounds b ON b.campaign_id=a.campaign_id
    WHERE a.environment='prod' AND a.delivery_id IS NOT NULL
      AND a.received_at>=b.starts-interval '1 hour' AND a.received_at<b.ends
      AND (a.event_kind IN ('ad_render','ad_viewable') OR
          (a.event_kind='content_open' AND a.content_type='house_banner' AND a.content_id=a.delivery_id::text))
), links AS (
    SELECT delivery_id, bool_or(is_internal) AS staff, count(DISTINCT session_id) AS n,
           min(session_id::text)::uuid AS session_id, bool_or(kind='render') AS rendered,
           bool_or(kind='click') AS browser_click, bool_or(kind='landing') AS landed
    FROM measured WHERE kind IS NOT NULL GROUP BY delivery_id
), classified AS MATERIALIZED (
    SELECT r.*,coalesce(l.staff,false) AS staff,
           CASE WHEN NOT l.staff AND l.n=1 AND
               (l.rendered OR (r.event_type='CLICK' AND (l.browser_click OR l.landed)))
               THEN l.session_id END AS session_id, l.browser_click, l.landed
    FROM receipts r LEFT JOIN links l USING(delivery_id)
), clicks AS MATERIALIZED (
    SELECT x.delivery_id,x.session_id,x.creative_id,x.metric_date,x.at_time,x.landed,
           CASE WHEN d.destination_url ~ '^https://(www[.])?roadrunners[.]run/'
                THEN '/' || split_part(split_part(regexp_replace(d.destination_url,
                    '^https://(www[.])?roadrunners[.]run/',''), '?', 1), '#', 1) END AS target
    FROM classified x JOIN ads.deliveries d USING(delivery_id)
    WHERE x.event_type='CLICK' AND x.session_id IS NOT NULL
), sessions AS (
    SELECT session_id,min(at_time) AS first_click FROM clicks GROUP BY session_id
), actions AS MATERIALIZED (
    SELECT a.session_id,a.page_view_id,a.page_path,a.page_family,a.event_key,a.content_type,
           a.content_id,a.event_kind,a.received_at
    FROM sessions s JOIN audience.events a ON a.session_id=s.session_id AND a.received_at>=s.first_click
    CROSS JOIN bounds b
    WHERE a.environment='prod' AND NOT a.is_internal AND a.received_at<b.ends
      AND (a.event_kind='page_view' OR (a.content_type='event' AND
          ((a.event_kind='content_open' AND a.event_key='content_open:live_coupon_copy_success:'||a.content_id)
          OR (a.event_kind='outbound_click' AND a.event_key='outbound_click:live_registration:'||a.content_id))))
), arrivals AS (
    -- Prefer the landing reference on the destination page itself. Historical fallback
    -- requires both the canonical destination and the same unambiguous external session.
    SELECT c.delivery_id, bool_or(m.page_view_id IS NOT NULL) AS explicit_arrival
    FROM clicks c JOIN actions v ON v.session_id=c.session_id AND v.received_at>=c.at_time
       AND v.event_kind='page_view' AND rtrim(v.page_path,'/')=rtrim(c.target,'/')
    LEFT JOIN measured m ON m.delivery_id=c.delivery_id AND m.kind='landing' AND m.session_id=c.session_id
       AND m.page_view_id=v.page_view_id AND m.page_path=v.page_path
    WHERE NOT c.landed OR m.page_view_id IS NOT NULL
    GROUP BY c.delivery_id
), live_catalog AS (
    SELECT DISTINCT ev.id_evento::text AS id, ev.tag, ev.cidade,ev.estado,ev.data_inicial::date AS race_day
    FROM public.tb_evento_corridas ev JOIN public.tb_agregadores_eventos ge USING(id_evento)
    JOIN public.tb_agregadores g USING(agregador_tag)
    LEFT JOIN public.tb_agrega_eventos legacy ON legacy.id_agrega_evento=g.id_agrega_evento_legado
    WHERE g.agregador_tipo='circuito' AND coalesce(nullif(legacy.tag,''),g.agregador_tag)='live-run-xp' AND ev.ativo
), pages AS (
    -- Same page takes precedence over millisecond-level arrival order inside one browser batch.
    SELECT a.session_id,a.page_view_id,a.content_id AS id,
           min(a.received_at) FILTER(WHERE a.event_kind='page_view') AS visited,
           max(a.received_at) FILTER (WHERE a.event_kind='content_open') AS copied_at,
           max(a.received_at) FILTER (WHERE a.event_kind='outbound_click') AS exited_at
    FROM actions a
    WHERE a.content_type='event' AND a.page_family='event'
    GROUP BY a.session_id,a.page_view_id,a.content_id
), by_stage AS MATERIALIZED (
    SELECT c.delivery_id,c.session_id,ev.id,ev.cidade,ev.estado,ev.race_day,
           bool_or(p.copied_at>=greatest(c.at_time,p.visited-interval '1 second')) AS copied,
           bool_or(p.exited_at>=greatest(c.at_time,p.visited-interval '1 second')) AS exited
    FROM clicks c JOIN pages p ON c.session_id=p.session_id AND p.visited>=c.at_time
    JOIN live_catalog ev ON ev.id=p.id
    WHERE rtrim(c.target,'/') IN ('/circuito/live-run-xp','/evento/'||ev.tag)
    GROUP BY c.delivery_id,c.session_id,ev.id,ev.cidade,ev.estado,ev.race_day
), by_click AS (
    SELECT delivery_id,bool_or(copied) AS copied,bool_or(exited) AS exited FROM by_stage GROUP BY delivery_id
), stats AS (
    SELECT CASE WHEN grouping(x.creative_id)=0 THEN 'creative'
                WHEN grouping(x.metric_date)=0 THEN 'day' ELSE 'total' END AS row_type,
           coalesce(x.creative_id::text,to_char(x.metric_date,'YYYY-MM-DD'),'') AS row_id,
           count(*) FILTER(WHERE x.event_type='VIEWABLE_IMPRESSION') AS impressions,
           count(*) FILTER(WHERE x.event_type='VIEWABLE_IMPRESSION' AND x.staff) AS internal_impressions,
           count(*) FILTER(WHERE x.event_type='VIEWABLE_IMPRESSION' AND x.session_id IS NOT NULL) AS linked_impressions,
           count(*) FILTER(WHERE x.event_type='CLICK') AS raw_clicks,
           count(*) FILTER(WHERE x.event_type='CLICK' AND x.staff) AS internal_clicks,
           count(*) FILTER(WHERE x.event_type='CLICK' AND x.session_id IS NOT NULL) AS linked_clicks,
           count(*) FILTER(WHERE x.event_type='CLICK' AND NOT x.staff AND x.session_id IS NULL) AS unmatched_clicks,
           count(*) FILTER(WHERE x.event_type='CLICK' AND x.session_id IS NOT NULL AND x.browser_click) AS browser_clicks,
           count(DISTINCT x.session_id) FILTER(WHERE x.event_type='CLICK') AS sessions,
           count(DISTINCT x.session_id) FILTER(WHERE a.delivery_id IS NOT NULL) AS arrivals,
           count(DISTINCT x.session_id) FILTER(WHERE a.explicit_arrival) AS explicit_arrivals,
           count(DISTINCT x.session_id) FILTER(WHERE y.delivery_id IS NOT NULL) AS visits,
           count(DISTINCT x.session_id) FILTER(WHERE y.copied) AS copies,
           count(DISTINCT x.session_id) FILTER(WHERE y.exited) AS exits,
           count(DISTINCT x.session_id) FILTER(WHERE y.copied OR y.exited) AS acted
    FROM classified x
    LEFT JOIN arrivals a ON x.event_type='CLICK' AND a.delivery_id=x.delivery_id
    LEFT JOIN by_click y ON x.event_type='CLICK' AND y.delivery_id=x.delivery_id
    GROUP BY GROUPING SETS ((), (x.metric_date), (x.creative_id))
)
SELECT s.*, CASE WHEN s.row_type='creative' THEN
       coalesce(nullif(c.alt_text,''),nullif(c.title,''),'Peça') || ' · ' || left(s.row_id,8)
       ELSE s.row_id END AS row_label
FROM stats s LEFT JOIN ads.creatives c ON c.creative_id=CASE WHEN s.row_type='creative' THEN s.row_id::uuid END
UNION ALL
SELECT 'stage',id,0,0,0,0,0,0,0,0,0,0,0,count(DISTINCT session_id),
       count(DISTINCT session_id) FILTER(WHERE copied),count(DISTINCT session_id) FILTER(WHERE exited),
       count(DISTINCT session_id) FILTER(WHERE copied OR exited),
       concat_ws(' · ',cidade||'/'||estado,to_char(race_day,'DD/MM/YYYY'))
FROM by_stage GROUP BY id,cidade,estado,race_day
ORDER BY row_type,row_label

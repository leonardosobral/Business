-- Let each report push its predicates/projection down instead of copying all event columns twice.
WITH regional AS NOT MATERIALIZED (
    SELECT e.*, coalesce(nullif(CASE :region_dimension
        WHEN 'visitor' THEN visitor_uf WHEN 'profile' THEN profile_uf
        WHEN 'context' THEN context_uf ELSE market_uf END, ''), repeat('-', 2)) AS audience_uf
    FROM audience.events e
    WHERE e.occurred_at >= (date_trunc('day', now() AT TIME ZONE 'America/Sao_Paulo')
        - (CAST(:days AS integer) - 1) * interval '1 day') AT TIME ZONE 'America/Sao_Paulo'
      AND e.occurred_at <= now()
      AND e.environment = :environment
      -- The authenticated recap measures modal openings, not additional page visits.
      AND e.page_family <> 'retrospective'
      AND (:include_internal = true OR e.is_internal = false)
      AND (:page_family <> 'verified' OR (e.page_family = 'other' AND e.page_path = '/verificado/'))
), filtered AS NOT MATERIALIZED (
    SELECT * FROM regional
    WHERE (:uf = '' OR audience_uf = :uf)
      AND (:page_family IN ('', 'verified') OR page_family = :page_family)
      AND (:device_class = '' OR device_class = :device_class)
), page_identity AS (
    -- Only the original page opening identifies the page, never video modals.
    -- Resolve before UF filtering so later slot contexts keep that same identity.
    SELECT page_view_id, max(content_type) AS page_content_type,
           max(content_id) AS page_content_id
    FROM regional WHERE event_kind = 'page_view'
      -- For the offer, content_id names the entry point, not a distinct destination.
      AND content_type IS DISTINCT FROM 'verified_offer'
    GROUP BY page_view_id
), page_signals AS (
    -- Collapse passive and advertising signals first. page_identity is unique per
    -- page_view_id and still resolves the original opening before the UF filter.
    SELECT page_view_id, visitor_id, session_id, page_family, page_path,
           source, medium, campaign, creative,
           bool_or(event_kind = 'page_view') AS has_view,
           coalesce(max(active_ms) FILTER (WHERE event_kind = 'page_engagement'), 0) AS active_ms
    FROM filtered
    GROUP BY page_view_id, visitor_id, session_id, page_family, page_path,
             source, medium, campaign, creative
), page_metrics AS (
    SELECT f.page_view_id, f.visitor_id, f.session_id, f.page_family, f.page_path,
           coalesce(i.page_content_type, '') AS page_content_type,
           coalesce(i.page_content_id, '') AS page_content_id,
           f.source, f.medium, f.campaign, f.creative, f.has_view, f.active_ms
    FROM page_signals f LEFT JOIN page_identity i ON i.page_view_id = f.page_view_id
)

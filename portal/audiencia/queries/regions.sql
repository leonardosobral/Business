/* AUDIENCE_FILTER */
-- Fold repeated slot events before counting per-region pages and browsers.
, by_page AS (
    SELECT audience_uf, page_view_id, visitor_id, bool_or(event_kind='page_view') AS opened,
        count(*) FILTER (WHERE event_kind = 'slot_opportunity') AS opportunities,
        count(*) FILTER (WHERE event_kind = 'slot_viewable') AS slot_views,
        count(*) FILTER (WHERE event_kind = 'ad_viewable') AS ad_views
    FROM filtered GROUP BY audience_uf, page_view_id, visitor_id
)
SELECT audience_uf,
    count(DISTINCT page_view_id) FILTER (WHERE opened) AS pageviews,
    count(DISTINCT page_view_id) AS active_pages,
    count(DISTINCT visitor_id) AS visitors,
    sum(opportunities)::bigint AS opportunities,
    sum(slot_views)::bigint AS slot_views,
    sum(ad_views)::bigint AS ad_views
FROM by_page GROUP BY audience_uf ORDER BY active_pages DESC, audience_uf

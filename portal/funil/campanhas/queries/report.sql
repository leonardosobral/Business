WITH recipients AS (
    SELECT r.id_notifica, r.id_usuario, r.bell_opened_at, r.bell_visible_at, c.bell_started_at,
           greatest(c.starts_at, n.data_publicacao AT TIME ZONE 'America/Sao_Paulo') AS sent_at
    FROM public.story_campaign_recipients r
    JOIN public.story_campaigns c ON c.slug = r.campaign_slug
    LEFT JOIN public.tb_notifica n ON n.id_notifica = r.id_notifica
        AND n.id_usuario = r.id_usuario AND n.link = c.notification_link
    WHERE r.campaign_slug = :slug
), activity AS (
    SELECT r.id_notifica,
           greatest(max(e.occurred_at), (
               SELECT max(a.last_at) FROM crm_interno.access_daily a
               WHERE a.user_id = r.id_usuario AND a.environment = 'prod'
                 AND a.day >= (r.sent_at AT TIME ZONE 'America/Sao_Paulo')::date
                 AND a.last_at BETWEEN r.sent_at AND statement_timestamp()
           )) AS last_access,
           r.bell_started_at,
           coalesce(r.bell_opened_at >= r.bell_started_at
             AND r.bell_opened_at BETWEEN r.sent_at AND statement_timestamp(),false) AS bell,
           coalesce(r.bell_visible_at BETWEEN r.bell_opened_at AND statement_timestamp(),false) AS visible,
           coalesce(bool_or(e.event_type = 'open'),false) AS opened,
           bool_or(e.event_type = 'view') AS viewed,
           bool_or(e.event_type = 'shuffle') AS shuffled,
           bool_or(e.event_type = 'download') AS downloaded,
           bool_or(e.event_type IN ('share', 'share_done')) AS shared,
           bool_or(e.event_type = 'share_done') AS share_done,
           bool_or(e.event_type = 'copy') AS copied
    FROM recipients r
    LEFT JOIN public.story_campaign_events e ON e.id_notifica = r.id_notifica
        AND e.occurred_at BETWEEN r.sent_at AND statement_timestamp()
    GROUP BY r.id_notifica, r.id_usuario, r.sent_at,
             r.bell_started_at, r.bell_opened_at, r.bell_visible_at
), people AS (
    SELECT *, bell OR last_access IS NOT NULL AS visited,
           bell OR last_access >= bell_started_at AS since_bell
    FROM activity
)
SELECT count(*) AS sent,
       count(*) FILTER (WHERE visited) AS visited,
       count(*) FILTER (WHERE bell) AS bell_opened,
       count(*) FILTER (WHERE bell AND visible) AS bell_visible,
       count(*) FILTER (WHERE since_bell AND NOT opened) AS monitored_unclicked,
       count(*) FILTER (WHERE bell AND NOT opened) AS bell_unclicked,
       count(*) FILTER (WHERE bell AND visible AND NOT opened) AS visible_unclicked,
       count(*) FILTER (WHERE opened) AS opened,
       count(*) FILTER (WHERE viewed) AS viewed,
       count(*) FILTER (WHERE shuffled) AS shuffled,
       count(*) FILTER (WHERE downloaded) AS downloaded,
       count(*) FILTER (WHERE shared) AS shared,
       count(*) FILTER (WHERE share_done) AS share_done,
       count(*) FILTER (WHERE copied) AS copied,
       count(*) FILTER (WHERE downloaded OR shared) AS converted,
       count(*) FILTER (WHERE downloaded AND shared) AS both,
       count(*) FILTER (WHERE opened AND viewed) AS opened_viewed,
       count(*) FILTER (WHERE opened AND (downloaded OR shared)) AS opened_converted
FROM people

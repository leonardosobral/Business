SELECT slug, title, asset_label, has_shuffle,
       starts_at AT TIME ZONE 'America/Sao_Paulo' AS starts_at,
       CASE WHEN bell_started_at IS NOT NULL THEN greatest(bell_started_at, starts_at)
         AT TIME ZONE 'America/Sao_Paulo' END AS bell_started_at,
       tracking_started_at AT TIME ZONE 'America/Sao_Paulo' AS tracking_started_at
FROM public.story_campaigns
ORDER BY story_campaigns.starts_at DESC, slug

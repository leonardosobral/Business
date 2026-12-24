-- Executar fora de uma transação. Mantém o índice dos demais desafios.
CREATE INDEX CONCURRENTLY IF NOT EXISTS tb_strava_activities_tsd_valid_runs_idx
    ON public.tb_strava_activities (athlete_id, activity_date)
    INCLUDE (activity_id, start_date, distance, total_elevation_gain)
    WHERE type IN ('Run', 'VirtualRun', 'TrailRun') AND distance >= 990
      AND strava_raw->>'aspect_type' IS DISTINCT FROM 'delete';

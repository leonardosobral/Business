-- Executar fora de transação. A sincronização continua durante a criação.
CREATE INDEX CONCURRENTLY tb_strava_activities_tsd_flagged_idx
    ON public.tb_strava_activities (activity_id, athlete_id)
    WHERE type IN ('Run','VirtualRun','TrailRun') AND distance >= 990
      AND strava_raw->>'flagged' = 'true';

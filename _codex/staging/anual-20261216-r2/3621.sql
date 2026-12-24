-- Anual 2026. Atividades usadas na projeção da célula 362. Fim exclusivo.
WITH b AS MATERIALIZED(SELECT type,strava_raw->>'aspect_type' AS aspect FROM public.tb_strava_activities WHERE activity_date>=DATE '2026-01-01' AND activity_date<DATE '2026-05-01')
SELECT '2026-01-01' AS inicio,'2026-05-01' AS fim_exclusivo,type,
 count(*) AS brutos,count(*) FILTER(WHERE aspect='delete') AS com_indicacao_delete
FROM b GROUP BY type ORDER BY type

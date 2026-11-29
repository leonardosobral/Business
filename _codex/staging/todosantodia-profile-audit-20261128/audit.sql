WITH participants AS MATERIALIZED (
 SELECT DISTINCT u.id AS user_id,u.strava_id,p.id_pagina,p.tag,p.tag_prefix,p.perfil_publico
 FROM public.desafios d JOIN public.tb_usuarios u ON u.id=d.id_usuario
 JOIN public.tb_paginas p ON p.id_usuario_cadastro=u.id
 WHERE d.status='C' AND d.desafio='todosantodia'
), athletes AS MATERIALIZED (SELECT DISTINCT strava_id FROM participants),
records AS MATERIALIZED (
 SELECT a.strava_id,r.longest,r.null_days,r.future_days
 FROM athletes a CROSS JOIN LATERAL (
  WITH days AS (
   SELECT DISTINCT activity_date AS day FROM public.tb_strava_activities
   WHERE athlete_id=a.strava_id AND type IN ('Run','VirtualRun','TrailRun') AND distance>=990
   UNION
   SELECT DISTINCT activity_date AS day FROM public.tb_strava_activities
   WHERE id_athlete_donation=a.strava_id AND type IN ('Run','VirtualRun','TrailRun') AND distance>=990
  ), islands AS (SELECT day,day-(row_number() OVER(ORDER BY day))::int AS island FROM days),
  sequences AS (SELECT count(*) AS length FROM islands GROUP BY island)
  SELECT coalesce((SELECT max(length) FROM sequences),0) AS longest,
   (SELECT count(*) FROM days WHERE day IS NULL) AS null_days,
   (SELECT count(*) FROM days WHERE day>current_date) AS future_days
 )r
), milestones(days) AS (VALUES(30),(100),(365),(500),(750),(1000),(1500),(2000)),
expected AS MATERIALIZED (
 SELECT p.*,r.longest,m.days,'todosantodia_'||m.days::text AS badge
 FROM participants p JOIN records r ON r.strava_id IS NOT DISTINCT FROM p.strava_id
 JOIN milestones m ON r.longest>=m.days
), checked AS MATERIALIZED (
 SELECT e.*,b.id_pagina_badge,b.contador,b.meta,b.valor,b.data_atualizacao,
  (t.badge IS NOT NULL) AS has_display_type,t.image_path,t.ativo AS type_active,
  (b.meta=e.days AND b.contador=1 AND CASE WHEN b.valor ~ '^[0-9]{1,10}$' THEN b.valor::bigint>=e.days ELSE false END) AS valid_values
 FROM expected e LEFT JOIN public.tb_paginas_badges b ON b.id_pagina=e.id_pagina AND b.badge=e.badge
 LEFT JOIN public.tb_paginas_badges_tipos t ON t.badge=b.badge
), candidates AS (
 SELECT c.*,row_number() OVER(PARTITION BY c.id_pagina ORDER BY c.days DESC) AS best
 FROM checked c WHERE c.perfil_publico AND c.tag_prefix='atleta' AND c.id_pagina_badge IS NOT NULL
)
SELECT jsonb_build_object(
 'measured_at',now(),
 'summary',jsonb_build_object('confirmed_users',(SELECT count(DISTINCT id_usuario) FROM public.desafios WHERE status='C' AND desafio='todosantodia'),
 'users_with_profile',(SELECT count(DISTINCT user_id) FROM participants),'profiles_checked',(SELECT count(*) FROM participants),
 'athletes_with_invalid_strava_id',(SELECT count(*) FROM athletes WHERE strava_id IS NULL OR strava_id<=0),
 'eligible_profiles',(SELECT count(DISTINCT id_pagina) FROM expected),'expected_badges',(SELECT count(*) FROM expected),
 'present_badges',(SELECT count(id_pagina_badge) FROM checked),'missing_badges',(SELECT count(*) FROM checked WHERE id_pagina_badge IS NULL),
 'invalid_values',(SELECT count(*) FROM checked WHERE id_pagina_badge IS NOT NULL AND NOT valid_values),
 'missing_display_type',(SELECT count(*) FROM checked WHERE id_pagina_badge IS NOT NULL AND NOT has_display_type),
 'dated_today',(SELECT count(*) FROM checked WHERE data_atualizacao=current_date),
 'future_activity_days',(SELECT sum(future_days) FROM records),'null_activity_days',(SELECT sum(null_days) FROM records)),
 'by_milestone',(SELECT jsonb_agg(to_jsonb(x) ORDER BY days) FROM (SELECT days,count(*) AS eligible,count(id_pagina_badge) AS recorded,count(*) FILTER(WHERE data_atualizacao=current_date) AS dated_today FROM checked GROUP BY days)x),
 'missing_examples',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]') FROM (SELECT user_id,id_pagina,days,longest FROM checked WHERE id_pagina_badge IS NULL LIMIT 10)x),
 'public_samples',(SELECT jsonb_agg(to_jsonb(x)) FROM (SELECT user_id,id_pagina,tag,longest,days,badge,image_path,data_atualizacao FROM candidates WHERE best=1 ORDER BY (data_atualizacao=current_date) DESC,days DESC,id_pagina LIMIT 4)x),
 'user_100057',(SELECT jsonb_agg(jsonb_build_object('page',id_pagina,'longest',longest,'badge',badge,'present',id_pagina_badge IS NOT NULL,'values_valid',valid_values,'date',data_atualizacao)) FROM checked WHERE user_id=100057),
 'run_28',(SELECT jsonb_build_object('status',status,'started_at_utc',started_at,'finished_at_utc',finished_at,'response',response_preview) FROM tb_cron_job_runs WHERE id_cron_job=28 ORDER BY id_cron_job_run DESC LIMIT 1)
)::text AS payload

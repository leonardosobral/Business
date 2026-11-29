SELECT jsonb_build_object(
 'measured_at',now(),'timezone',current_setting('TimeZone'),
 'procedure',(SELECT jsonb_build_object('signature',p.oid::regprocedure::text,'kind',p.prokind,'can_execute',has_function_privilege(current_user,p.oid,'EXECUTE'),'definition',pg_get_functiondef(p.oid)) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname='atualiza_todosantodia' AND p.pronargs=0),
 'confirmed_participants',(SELECT count(DISTINCT id_usuario) FROM public.desafios WHERE status='C' AND desafio='todosantodia'),
 'indexes',(SELECT jsonb_agg(jsonb_build_object('table',tablename,'definition',indexdef)) FROM pg_indexes WHERE schemaname='public' AND tablename IN ('tb_strava_activities','tb_paginas_badges')),
 'existing_jobs',(SELECT jsonb_agg(jsonb_build_object('id',id_cron_job,'nome',nome,'endpoint',endpoint_url,'interval_minutes',interval_minutes,'active',ativo,'auth_mode',auth_mode,'secret_ref',secret_ref,'status',last_status)) FROM tb_cron_jobs WHERE lower(nome) LIKE '%santo%' OR lower(endpoint_url) LIKE '%todosantodia%' OR secret_ref='business_internal'),
 'recent_runner',(SELECT max(started_at) FROM tb_cron_job_runs WHERE trigger_type='scheduled')
)::text AS payload
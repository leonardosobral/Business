-- Install disabled; authenticate a dry run before activation. No schema/procedure changes.
INSERT INTO public.tb_cron_jobs
(nome,descricao,projeto,ambiente,endpoint_url,http_method,content_type,request_body,headers_json,auth_mode,secret_ref,interval_minutes,timeout_seconds,retry_limit,ativo,executar_em_atraso,max_runtime_seconds,next_run_at,data_criacao,data_atualizacao)
SELECT 'Todo Santo Dia - Atualizar conquistas',
 'Executa CALL public.atualiza_todosantodia() a cada 60 minutos, com exclusão mútua e limite de 90 segundos no banco.',
 'business','prod','https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm','POST','application/json','{}','{}'::jsonb,
 'bearer','business_internal',60,110,0,false,true,180,
 (now() AT TIME ZONE 'UTC'),(now() AT TIME ZONE 'UTC'),(now() AT TIME ZONE 'UTC')
WHERE NOT EXISTS (SELECT 1 FROM public.tb_cron_jobs WHERE endpoint_url='https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm');

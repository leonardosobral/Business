-- Install disabled. Verify the signed dry run before enabling this exact job.
INSERT INTO public.tb_cron_jobs
(nome,descricao,projeto,ambiente,endpoint_url,http_method,content_type,request_body,headers_json,auth_mode,secret_ref,interval_minutes,timeout_seconds,retry_limit,ativo,executar_em_atraso,max_runtime_seconds,next_run_at,data_criacao,data_atualizacao)
SELECT 'RaceTag Pro - Processar pendências autorizadas',
 'A cada 5 minutos, confere a chamada pendente mais recente de até uma prova com vínculo ativo. Exige autorização no event.json atual.',
 'business','prod','https://business.roadrunners.run/api/eventos/jobs/racetag-pendentes.cfm','POST','application/json','{"scope":"racetag.pending.v1"}','{}'::jsonb,
 'hmac_sha256','business_internal',5,115,0,false,true,180,
 (now() AT TIME ZONE 'UTC'),(now() AT TIME ZONE 'UTC'),(now() AT TIME ZONE 'UTC')
WHERE NOT EXISTS (SELECT 1 FROM public.tb_cron_jobs WHERE endpoint_url='https://business.roadrunners.run/api/eventos/jobs/racetag-pendentes.cfm');

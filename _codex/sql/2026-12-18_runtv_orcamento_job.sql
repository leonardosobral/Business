-- Ativar somente depois da verificação autenticada, em modo de leitura.
INSERT INTO public.tb_cron_jobs
    (nome,descricao,projeto,ambiente,endpoint_url,http_method,content_type,request_body,
     headers_json,auth_mode,secret_ref,interval_minutes,timeout_seconds,retry_limit,ativo,
     executar_em_atraso,max_runtime_seconds,next_run_at,data_criacao,data_atualizacao)
SELECT 'RunTV - Entrega dos e-mails de orçamento',
       'Consulta os eventos transacionais dos pedidos do RunTV para o comercial e o organizador. Não reenvia e-mails.',
       'business','prod','https://business.roadrunners.run/api/runtv/status-emails.cfm','POST','application/json',
       '{}',cast('{}' AS jsonb),'bearer','business_internal',1,55,0,false,true,90,
       now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC',now() AT TIME ZONE 'UTC'
WHERE NOT EXISTS (
    SELECT 1 FROM public.tb_cron_jobs
    WHERE endpoint_url='https://business.roadrunners.run/api/runtv/status-emails.cfm'
);

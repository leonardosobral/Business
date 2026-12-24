-- Fila complementar do Road Runners. Instalar desativada e validar antes de ativar.
-- O worker assinado usa a mesma identidade da integração de produção.
INSERT INTO public.tb_cron_jobs
    (nome, descricao, projeto, ambiente, endpoint_url, http_method, content_type,
     request_body, auth_mode, secret_ref, interval_minutes, timeout_seconds,
     retry_limit, ativo, executar_em_atraso, max_runtime_seconds, next_run_at,
     data_criacao, data_atualizacao)
SELECT 'Road Runners - Fila de push',
       'Processa o saldo de entregas e as retentativas disponíveis. O worker controla validade e reserva.',
       'roadrunners', 'prod', 'https://roadrunners.run/api/push/worker.cfm', 'POST', 'application/json',
       '{"batchSize":25}', 'hmac_sha256', 'road_runners_handoff', 1, 60,
       0, false, true, 120, now() AT TIME ZONE 'UTC', now() AT TIME ZONE 'UTC', now() AT TIME ZONE 'UTC'
WHERE NOT EXISTS (SELECT 1 FROM public.tb_cron_jobs WHERE endpoint_url = 'https://roadrunners.run/api/push/worker.cfm')
RETURNING id_cron_job;

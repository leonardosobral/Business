-- Agendamento complementar. Reutiliza somente a referência da credencial do vinculador.
INSERT INTO public.tb_cron_jobs
    (nome, descricao, projeto, ambiente, endpoint_url, http_method, content_type,
     request_body, headers_json, auth_mode, secret_ref, interval_minutes,
     timeout_seconds, retry_limit, ativo, executar_em_atraso, max_runtime_seconds,
     next_run_at)
SELECT 'Business - Foco Radical - Fotos públicas',
       'Confere o botão de fotos das provas vinculadas e confirma reparos seguros no portal.',
       src.projeto, src.ambiente, src.endpoint_url || '?publicAuditOnly=1', 'POST', 'application/json',
       '{"publicAuditOnly":true,"limit":12,"dryRun":false,"autoLink":true}',
       CAST('{}' AS jsonb), 'bearer', src.secret_ref, 2, 45, 0, true, true, 45,
       (now() AT TIME ZONE 'UTC') + interval '1 minute'
FROM public.tb_cron_jobs src
WHERE src.endpoint_url='https://business.roadrunners.run/api/foco/jobs/match-events.cfm'
  AND src.ativo AND src.projeto='business' AND src.ambiente='prod'
  AND src.http_method='POST' AND src.auth_mode='bearer'
  AND src.secret_ref IN ('business_foco_eventos','runnerhub_foco_eventos')
  AND NOT EXISTS (
      SELECT 1 FROM public.tb_cron_jobs other
      WHERE other.id_cron_job<>src.id_cron_job AND (
          other.endpoint_url=src.endpoint_url OR other.endpoint_url LIKE src.endpoint_url || '?publicAuditOnly=%'
      )
  )
RETURNING id_cron_job;

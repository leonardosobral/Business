# Frequência da auditoria de fotos da Foco Radical

Em 23/12/2026, o Business passou a distribuir a auditoria pública em lotes de até 12 provas. O [job 8](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=8#historico-recente) mantém a busca horária, o limite de 20 provas para vinculação e os critérios de correspondência. O [job 33](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=33#historico-recente) consulta exclusivamente a fila de fotos. A [documentação operacional](../../api/foco/jobs/README.md) detalha os limites de carga, a retomada das páginas e os reparos permitidos.

## Resultado em produção

Nas primeiras seis horas após a publicação, a partir das 9h de Brasília, o histórico registrou os seguintes resultados.

| Medida | Job 8 | Job 33 |
|---|---:|---:|
| Execuções concluídas com sucesso | 6 | 104 |
| Provas processadas para vinculação | 120 | 0 |
| Verificações de páginas | 72 | 1.032 |
| Páginas com botão correto | 66 | 1.021 |
| Botão oculto conforme a regra | 6 | 3 |
| Leituras que pediram nova tentativa | 0 | 8 |
| Casos enviados para revisão | 0 | 0 |

As oito falhas de acesso voltaram à fila e foram confirmadas como corretas. O auxiliar interrompeu quatro lotes por indisponibilidade ou lentidão. Em 11 chamadas aguardou o intervalo de proteção e em quatro encontrou a auditoria em execução. As 89 chamadas que verificaram páginas duraram em média 14,3 segundos. O máximo foi 15,9 segundos, dentro do limite de 45 segundos.

A média foi de 184 verificações por hora. Descontadas as oito leituras sem resposta, foram 1.096 verificações conclusivas em seis horas. Para 12.639 provas com 12.806 vínculos ativos, a projeção é de aproximadamente 69 horas. O intervalo de 60 horas define quando uma página correta volta a ser elegível. A duração de uma passagem inteira varia conforme a carga, os vínculos novos e as tentativas adicionais.

A medição de CPU cobriu os primeiros 14 minutos, com 425 amostras a cada dois segundos. Durante os quatro primeiros lotes do auxiliar foram observados 15,7% de uso médio da CPU do servidor e pico de 26,6%. A medição descreve esse período, sem garantir o mesmo desempenho em outros horários.

## Publicação e reversão

- A versão `2026-12-23.1` mudou apenas `api/foco/jobs/match-events.cfm`, `public-page.cfm` e `public-audit.cfm` em produção. O executor compartilhado e os módulos de pesquisa oficial conservaram seus hashes. O agendamento complementar foi criado pelo [SQL de instalação](../../administracao/cron-jobs/foco_public_audit_job.sql). A verificação da configuração original do job 8 não encontrou alterações.
- Os testes passaram em 55 verificações do módulo público, 40 testes em PostgreSQL em memória e 336 verificações das demais regras da Foco. A simulação em fila temporária confirmou redução por carga, adiamento, proteção contra repetição e pausa por HTTP 503. O endpoint foi validado por POST autenticado em simulação antes da ativação.
- Para interromper a aceleração, desativar somente o job 33. Para reverter o código, conferir os hashes do manifesto em `backup-20261223-16` antes de restaurar os três arquivos de `before/`. Conservar o progresso atual e os recibos de reparo. A cópia `state-before.json` é uma salvaguarda para recuperação da fila. O registro prévio da configuração e a confirmação da instalação estão em `backup-20261223-17` e `backup-20261223-18`.

# E-mails dos pedidos do RunTV

O painel `/portal/runtv/` mostra separadamente a notificação ao comercial do RunnerHub e a confirmação ao organizador. O pedido em `tb_leads` continua sendo a fonte dos contatos e da data da prova. O endpoint `/runtv/orcamento.cfm` do RunnerHub também atende o Pacote RunTV.

## Histórico

Cada etapa acrescenta uma entrada a `public.tb_log`, com `log_item = 'runtv_orcamento_email'`, `site = 'RunTV'` e `log_user = 'RunTV'`. O identificador composto em `log_item_id` é um objeto JSON. O maior `id_log` para cada par `id_lead` e `destino` representa o estado atual. Os registros usam segundos Unix. O painel mostra o horário de Brasília e omite identificadores do provedor. O histórico depende da retenção de `tb_log`.

O remetente registra a tentativa e o retorno de cada envio. A Brevo pode aceitar uma mensagem antes da entrega. Só o evento `delivered` confirma a entrega. A abertura e os cliques são ignorados. Uma falha na consulta não indica falha de envio. O sistema nunca reenvia mensagens nessa rotina.

## Operação

O agendador interno chama `POST /api/runtv/status-emails.cfm` a cada minuto com a credencial existente `business_internal`. O arquivo `_codex/sql/2026-12-18_runtv_orcamento_job.sql` registra o job desativado para verificação inicial. Use o modo `{"dryRun":true}` antes de ativar. O serviço usa as credenciais transacionais do ambiente e apenas operações GET na [API de eventos da Brevo](https://developers.brevo.com/reference/get-email-event-report). A fila consulta até quatro IDs por execução e espaça as tentativas seguintes. Após sete dias, se a entrega continuar pendente, aparece como sem confirmação. Erros do provedor mantêm o estado anterior para nova consulta.

A recuperação de um recibo ausente exige um único e-mail com destinatário, assunto e horário compatíveis, sem outro pedido concorrente. O modo autenticado `{"historico":true,"dryRun":true}` verifica pedidos sem registro dos últimos 29 dias. Remova `dryRun` para gravar somente os vínculos inequívocos. Sem evidência, o painel conserva “Sem histórico”. O modo normal recebe `{}`.

Cada execução histórica examina até 20 destinatários, com limite de quatro vínculos encontrados e orçamento de tempo. A busca segue do pedido mais recente para o mais antigo, primeiro o comercial e depois o organizador. O registro `runtv_orcamento_cursor` em `tb_log` guarda apenas o identificador do último pedido examinado e o destino. Assim, a busca avança mesmo quando os primeiros pedidos não têm recibo e pode continuar entre os dois destinatários de um mesmo pedido. A simulação e a fila normal não alteram essa posição.

Ao chegar ao fim, a execução histórica seguinte volta ao início para incluir pedidos novos e rever casos inconclusivos. Se a Brevo limitar as consultas, a próxima execução retoma o destinatário que recebeu a limitação. A perda do cursor por retenção do log reinicia a busca. A posição não representa envio nem entrega.

Para interromper a atualização automática, desative apenas o job dessa URL. Antes de uma reversão de arquivos, preserve as entradas já gravadas. O formulário e a lista funcionam independentemente da consulta de entregas.

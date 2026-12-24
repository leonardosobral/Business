# Fila Strava

O menu **Plataforma → Fila Strava** abre [o painel de produção](https://business.roadrunners.run/administracao/fila-strava/). Apenas administradores globais no contexto próprio têm acesso. A sessão de suporte, a simulação de conta e a delegação não dão acesso à fila. A tela antiga do BI continua separada.

## Como ler a fila

- O painel mantém a ordem do job 6. O Todo Santo Dia tem prioridade sobre o GoRunners, seguido pela Foco atual e anterior no mesmo grupo. Em cada grupo, a pendência elegível mais antiga vem primeiro. Uma conta com várias origens ocupa uma única vaga na prioridade mais alta e aparece em todos os filtros correspondentes.
- **Maior espera** e o horário de início dessa espera consideram a fila inteira, mesmo quando o atleta com a pendência mais antiga está em outro grupo ou página. Os totais e a espera média também abrangem todas as contas elegíveis.
- A tela exibe 25 atletas por página. Cada execução automática pode processar até 50 atletas, conforme a cota do Strava e o tempo disponível. Novas entradas nos grupos prioritários podem prolongar a espera dos demais.
- **Limite de tempo** indica que o lote deixou de iniciar novos atletas após 50 segundos. O atendimento em curso pode terminar depois desse prazo. As contas restantes continuam na fila para os próximos ciclos.
- **Cota limitada** indica que a proteção de cota interrompeu o lote com saldo registrado. **Pausa sem saldo confirmado** indica que a proteção interrompeu o lote sem uma leitura completa. Isso, por si só, não comprova esgotamento da cota. Confira a hora da última leitura no cartão de cota disponível.
- A posição permanece global ao filtrar por nome, ID, desafio ou espera. A fila segue a janela do lote. Não inclui contas pausadas, sem vínculo ou sem permissão de leitura. Quando só há percursos, a idade usa a data da atividade usada pelo lote para ordenar essas pendências.
- A aba **Últimos lotes** exibe as 12 execuções recentes e oferece o histórico completo. A cota é o último saldo recebido pelo job 6 em cada janela, usando o menor entre o limite geral e o de leitura. A hora indica o fim da execução, em Brasília. As barras usam como referência os limites de leitura do aplicativo informados em 24/12/2026. Se o aplicativo mudar de plano será preciso atualizar as referências.
- A página consulta o servidor a cada minuto enquanto visível, com opção de pausa. A confirmação e a ação individual suspendem a atualização. A consulta de fila não acessa o provedor e não modifica atividades. Se a atualização falhar, os dados anteriores são sinalizados e o reprocessamento é bloqueado até uma leitura bem-sucedida.

## Reprocessamento

O botão **Reprocessar** abre a confirmação para a conta selecionada. O POST exige sessão global e CSRF. O Business consulta o estado da conta, confere o vínculo e registra a solicitação e o resultado na auditoria de usuários com uma referência comum. A ação usa a rota assinada da fila no Road Runners. O lote automático mantém prioridade quando já está executando. Nenhum erro autoriza repetição automática. Se o retorno for incerto, consulte a fila antes de repetir.

## Validação e publicação

Execute `python3 -B _codex/tests/strava-queue/browser.py` com Playwright CLI instalado para exercitar telas de computador e celular com contas fictícias. A verificação de integração usou uma aplicação ColdFusion temporária limitada ao loopback, com perfis sintéticos e operações de leitura. O servidor de produção respondeu à simulação de um único atleta sem consumir cota externa.

Publique primeiro as rotas assinadas do Road Runners, depois a pasta do painel e por último o link no menu do Business. A reversão segue a ordem inversa. Compare os hashes com o manifesto antes de reverter. Preserve edições posteriores no menu e no lote. Não é necessária migração.

# Consultas a sites oficiais no cron da Foco Radical

Em 22/12/2026, o [job 8](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=8#historico-recente) recebeu a versão `2026-12-22.1`. A agenda continuou em 60 minutos, com até 20 eventos por rodada e o limite de vinculação automática em 80 pontos. A [documentação do job](../../api/foco/jobs/README.md) detalha as fontes e as condições para transferir, confirmar e desativar vínculos.

## Comparação com a revisão de 21/12

A simulação partiu dos [23 casos anteriores](2026-12-21-foco-fontes-oficiais.md) e dos links cadastrados nas fichas. Consultou páginas reais em lotes com orçamento de rede renovado. Não gravou dados de produção. O teste compara o estado, a galeria e o titular de origem. Disponibilidade de sites e conteúdo podem mudar em novas consultas.

| Resultado da simulação | Eventos do Business |
|---|---|
| Cinco transferências corretas | 24171, 45208, 45491, 46851 e 59868 |
| Cinco titulares mantidos corretamente | 9357, 9597, 30782, 36043 e 59930 |
| Oito que ainda dependeriam de pesquisa humana | 3601, 9346, 9421, 27679, 38106, 40342, 45304 e 59827 |
| Cinco que continuaram duvidosos | 13120, 13480, 25802, 41260 e 48966 |

As dez decisões automáticas coincidiram com a revisão anterior. Três delas também desativariam galerias antigas com confirmação de cancelamento ou encerramento. Os oito casos que exigiram pesquisa adicional já tinham sido resolvidos em 21/12. Nenhum foi reaberto. A consulta usa páginas cadastradas de provedores autorizados. Alguns endereços estavam ausentes, exibiam apenas conteúdo carregado por JavaScript ou identificavam uma única categoria sem esclarecer a cobertura da galeria.

## Verificações

- Os 291 casos originais reproduziram as decisões das regras de base sem divergências.
- Passaram 46 verificações das regras anteriores, 51 de consulta e decisão, 86 de transporte e nove de banco PostgreSQL em memória, totalizando 192.
- Nove comandos de gravação foram validados por `EXPLAIN` em modo de leitura. Uma reserva inválida foi recusada.
- Os testes de acesso retornaram 405 para GET no endpoint, 401 para POST sem credencial e 404 no acesso direto aos dois arquivos auxiliares.
- A versão final respondeu com HTTP 200 e zero erros em cinco chamadas autenticadas com `dryRun=true`. O lote normal processou 20 eventos. As consultas individuais cobriram a galeria compartilhada do Ano Novo, as edições divergentes de Pernambuco, as chegadas coincidentes de Parnamirim e a preservação do vínculo da Plenitude. A consulta ao Ano Novo realizou três requisições externas, confirmou evidência de inscrição e manteve o conflito.
- Em 22/12, às 7h28 de Brasília, a primeira execução agendada após a publicação concluiu em 7,973 segundos com HTTP 200. Os 20 eventos sem candidatos foram reagendados, sem erros nem novos conflitos. A leitura posterior registrou 12.790 vínculos ativos para 12.790 galerias distintas e os mesmos cinco conflitos. Essa rodada não precisou de consulta às fontes oficiais.

## Publicação e recuperação

O primeiro recibo e a versão anterior de `match-events.cfm` estão em `backup-20261222-13`. Os módulos `official-fetch.cfm` e `official-review.cfm` foram criados nessa publicação. A verificação adicional de contradições e do ID da galeria atualizou somente `official-review.cfm`. A versão intermediária e o segundo recibo estão em `backup-20261222-14`.

Para reverter, conferir os hashes do último recibo de cada arquivo e interromper se houver alteração posterior. Para voltar integralmente à versão de 21/12, restaurar primeiro o endpoint anterior com seus metadados. Em seguida, retirar apenas os dois módulos introduzidos nesta publicação. A restauração do código preserva os vínculos e o histórico já gravados.

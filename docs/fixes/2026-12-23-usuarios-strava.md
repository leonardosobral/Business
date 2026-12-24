# Sincronização manual do Strava na conta

Em **Administração → Usuários → Conta → Integrações protegidas**, a ficha lista os desafios elegíveis e oferece três ações para o atleta. A importação utiliza o mesmo serviço do painel de desafios. Uma chamada atende aos desafios da conta. Quando o Desafio Foco está entre eles, o servidor usa a rota de pontuação da Foco para incluir o encaminhamento dos pontos.

| Botão | Comportamento no importador |
|---|---|
| 10 mais recentes | Consulta uma página de até dez atividades. |
| Ano atual | Atualiza o perfil e grava as atividades do ano corrente pela data local do atleta. |
| Histórico desde 2020 | Atualiza o perfil e inclui as atividades desde 1º de janeiro de 2020. |

O importador limita a busca ampliada a 20 páginas de 200 atividades cada. O Business usa `resumo=1`, que aplica o recorte também na última página. A resposta contém as quantidades gravadas, preservadas e enfileiradas. Uma gravação pode atualizar uma atividade já existente. O limite de paginação gera um aviso. Erros de leitura, gravação ou contagens inconsistentes impedem uma confirmação de sucesso.

## Elegibilidade e envio

A conta precisa estar ativa, ter autorização para leitura de atividades e ter inscrição confirmada em desafio vigente que use Strava. Inscrições futuras do Todo Santo Dia não antecipam a liberação, e uma renovação preserva a participação anterior confirmada. Circuitos pontuados por provas e a fase antiga da Foco ficam de fora. O filtro de pendências do painel não é exigido.

A ação usa a sessão administrativa direta, POST, proteção contra falsificação da solicitação e validação da ficha de destino. O servidor verifica novamente a elegibilidade sob a mesma trava por usuário do lote automático e da desvinculação. A chamada do portal ocorre no servidor. A ação `sincronizacao_strava` registra na auditoria o modo, os desafios, o resultado e a quantidade retornada, sem armazenar a resposta HTML de diagnóstico.

## Apuração

O importador usa o horário de São Paulo para o instante de início e a data local do atleta para o dia da prova. Somente os registros gravados pela consulta recebem a marca de processamento. A importação preserva atividades detalhadas e verifica também a elegibilidade delas para a fila da Foco. A chave por usuário e dia impede reenvios. O cron entrega os pontos à Foco. A confirmação exige estado `sent`, data de entrega e HTTP 2xx.

O Corra Todo Santo Dia considera corridas de pelo menos 990 m, inclusive virtuais e de trilha, e os abonos válidos. O cálculo do Business ignora corridas e abonos com evento explícito de exclusão. Um segundo registro válido mantém o dia. A contagem de dias é recalculada na consulta.

## Verificação inicial

Passaram 13 testes em PostgreSQL em memória e 25 verificações em ColdFusion. A renderização da versão publicada foi verificada em leitura com uma conta sem desafio, participantes de um e de dois desafios e contextos de desenvolvimento e acesso delegado. Os testes de envio usaram respostas simuladas. No Chrome foram testados 320, 390, 768 e 1366 pixels, incluindo confirmação do histórico, bloqueio durante o envio e preservação dos dados ainda não salvos.

Os arquivos em produção são `administracao/usuarios/home.cfm`, `administracao/usuarios/includes/backend.cfm` e `administracao/usuarios/includes/strava_sync.cfm`. O arquivo de tela publicado conservou dois atalhos de suporte presentes apenas no servidor. A cópia anterior, o manifesto e os hashes estão em `backup-20261223-19`. Antes de reverter, conferir os hashes, restaurar a tela e o backend e somente depois retirar o novo módulo se ele continuar na versão publicada.

## Testes com a integração real em 23/12/2026

O Chrome acionou os botões em cópias anonimizadas do formulário. Cada clique abaixo executou a rotina publicada pelo servidor com autorização operacional, sem representar um administrador. Os testes do POST administrativo ocorreram em separado com integração simulada. As cinco sincronizações reais ficaram registradas na auditoria com origem `teste_operacional_strava_20261223`.

| Participação | Botão | Páginas | Gravadas | Detalhadas preservadas | Novos pontos na fila |
|---|---|---:|---:|---:|---:|
| Ambos | 10 mais recentes | 1 | 10 | 0 | 1 |
| Ambos | Ano atual | 2 | 358 | 0 | 1 |
| Ambos | Histórico desde 2020 | 3 | 495 | 0 | 0 |
| Corra Todo Santo Dia | 10 mais recentes | 1 | 9 | 1 | 0 |
| Desafio Foco | 10 mais recentes | 1 | 10 | 0 | 1 |

As consultas se sobrepõem. As quantidades de linhas gravadas conferiram com as atualizações no banco em cada execução. A Foco confirmou os três novos pontos. Os 24 dias válidos de uma conta e os 12 da outra têm confirmação, sem duplicidade. Um recibo adicional anterior aos testes está ligado a uma atividade excluída e foi preservado. No Corra Todo Santo Dia, uma conta manteve 488 corridas e 486 dias. Na outra, ao descontar cinco corridas excluídas, o total passou de 437 para 432 corridas e de 435 para 430 dias.

Os testes automatizados cobrem elegibilidade, contrato JSON, preservação de detalhes, dias únicos, abonos, exclusões e horários. Para repetir os testes de banco, usar `node --test _codex/tests/usuarios/strava-*.test.cjs` com PGlite disponível e o checkout RoadRunners ao lado do Business. O gerador `_codex/tests/usuarios/strava-sync.py` produz as verificações ColdFusion sem acesso ao Strava.

Para reverter os ajustes do Business, comparar os hashes atuais aos manifestos antes de usar `backup-20261223-20` para o módulo de sincronização e `backup-20261223-21` para o painel. Restaurar o consumidor do resumo antes de uma eventual reversão do importador do portal.

## Desempenho do painel agregado

Em 23/12/2026, o operador executou `desafios/todosantodia_performance_index.sql` no DataGrip em produção. O PostgreSQL concluiu a criação concorrente de `tb_strava_activities_tsd_valid_runs_idx` (169 MB) e manteve o índice anterior. Ambos estavam válidos, ativos e prontos para uso. O plano real de `qBase` usou `Index Only Scan` no novo índice para as corridas próprias e o índice de doações para os abonos.

Antes da criação, a apuração isolada sem o filtro de exclusão levou 3,7 s. Com o filtro, atingiu os limites de teste de 6 e 10 s. Depois da criação, foram feitas três medições de cada consulta em produção, sem o cache de consultas do ColdFusion. O cache do banco permaneceu em uso.

| Consulta | Primeira | Segunda | Terceira | Mediana |
|---|---:|---:|---:|---:|
| Apuração com o filtro de exclusão | 5,308 s | 0,752 s | 0,741 s | 0,752 s |
| Consulta completa do painel (`qBase`) | 1,311 s | 1,168 s | 1,193 s | 1,193 s |

Uma segunda consulta agrupou as corridas e os abonos por usuário e dia e comparou os resultados com o painel na mesma leitura. Os 788 usuários distintos com inscrição confirmada somaram 525.850 atividades e 472.957 dias válidos. Nenhum usuário faltou e nenhuma contagem divergiu. As duas contas conferidas antes e depois mantiveram 486 e 430 dias, com sequências atuais de 357 e zero dias, respectivamente.

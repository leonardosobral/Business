# Importador manual RaceTag Pro

## Objetivo

O módulo `/racetag/` é a etapa manual entre a fila pública de submissões e a
publicação dos resultados. Ele foi reativado para validar a integração RaceZone
antes de qualquer automatização por cron.

Administradores internos podem acessar todas as submissões e manter o modo
avulso. Usuários de conta podem executar o módulo quando seu papel possui
`result_imports.process` e a submissão pertence a uma integração ativa da conta.

## Diferenças entre os processadores encontrados

### `/RunnerHub/api/racezone`

- começa com um evento Road Runners já escolhido;
- recebe diretamente a URL de `event.json`;
- lê o `results.json` agregado;
- transforma os atletas em `tb_resultados_temp`;
- chama `gera_resultados` e `atualiza_classific_f1`;
- exibe grade temporária, grade final, totais e logs.

### `Business/_legado/racetag`

- contém essencialmente o mesmo processamento e o mesmo feedback;
- começa um passo antes, pela URL pública do RaceTag Pro;
- lê `data/events.json`, identifica o evento externo e tenta encontrar o evento
  Road Runners por local e datas;
- estava inacabado: dependia do separador não convencional `##`, perdia o estado
  ao trocar selects e exigia igualdade rígida entre `place` e `cidade`.

### Módulo ativo `/racetag/`

O módulo ativo mantém o processador detalhado de `_legado/racetag/parse.cfm`, mas
corrige a etapa anterior:

- aceita URL técnica `.../data/{id}/event.json` ou pública `.../#/{slug}`;
- usa `external_event_id` da fila quando disponível;
- reaproveita vínculo anterior bem-sucedido do mesmo cliente, timer, conta externa
  e fonte de evento, mesmo sem `external_event_id` no envio;
- pré-seleciona evento ativo quando sua URL de resultado/técnica coincide de forma
  única; ambiguidades continuam exigindo escolha manual;
- permite navegar pelos eventos retornados por `events.json`;
- sugere vínculos na mesma UF, priorizando cidade exata, com tolerância de um dia
  antes do início e um dia depois do fim informado pela fonte; uma prova de 12/09
  inclui os cadastros de 11, 12 e 13/09. Eventos de vários dias são comparados por
  sobreposição de períodos, sem reduzir a busca apenas à data inicial;
- quando a fonte envia só o município, consulta o cadastro de cidades para
  preencher a UF se houver uma única correspondência;
- mostra as distâncias do provedor no cartão de conferência. Usa metros abaixo
  de 1.000 m e quilômetros para as demais, com a precisão informada pelo RaceTag;
- mostra primeiro os títulos semelhantes, desconsiderando termos comuns de
  corrida, anos, edições e distâncias, e deixa os demais na lista manual. A
  similaridade por nome exige confirmação. Sem sugestão, administradores podem
  abrir o formulário oficial de cadastro, salvar o evento e recarregar a submissão;
- preserva todos os campos do formulário entre as confirmações;
- exige `POST` com CSRF antes de alterar resultados;
- reaplica o escopo da conta ao abrir e ao reservar a submissão;
- impede que usuários externos troquem a URL validada pela API ou processem uma
  submissão de outro cliente;
- recusa uma lista de largada sem tempos líquidos positivos ou marcações de
  desclassificação e abandono antes de substituir os registros temporários.
  O campo `tl` identifica chips. Um lote misto mantém as inscrições sem tempo
  separadas dos concluintes. A grade final conta apenas os concluintes
  homologados com situação 0;
- reserva e atualiza o estado da submissão da fila;
- executa carga, procedures e atualização da fila dentro de transação;
- atualiza `url_wiclax` e `url_resultado` somente após execução válida.
- arquiva pendências/falhas anteriores da mesma fonte após sucesso, preservando
  histórico e chamadas posteriores; uma releitura serializada impede uma aba
  antiga de substituir uma importação mais nova já concluída.
- a fila também exibe em **Arquivadas** as chamadas RaceTag pendentes com
  vínculo ativo para um evento que já teve uma chamada mais nova processada,
  mesmo quando ela veio de outra fonte. O detalhe indica o motivo; nenhum
  envio ou resultado publicado é alterado por essa classificação.
- ao concluir uma submissão, exige que a fonte/evento externo selecionado ainda
  corresponda à chamada original. Trocar para outra prova não conclui a chamada
  nem arquiva suas pendências; deve-se abrir a submissão correta ou usar o modo
  avulso interno.

O payload da API usa `open_results_enabled`. Ao ler `event.json`, a tela avalia
o campo original da RaceTag, `openResultsEnabled`:

- `true` no `event.json` autoriza o processamento normal, mesmo que o payload
  recebido anteriormente tenha informado `false`;
- `false` no `event.json` bloqueia a importação, mesmo que o payload tenha
  informado `true`;
- ausência usa a intenção persistida do payload da API; sem uma submissão da
  fila, mantém compatibilidade com fontes legadas e assume `true`;
- valor presente que não seja booleano bloqueia por segurança;
- somente administradores internos podem confirmar uma exceção manual para
  qualquer decisão efetiva de bloqueio. A exceção exige CSRF, confirmação
  explícita e é registrada no log `business_result_imports`.

| `event.json` | Payload persistido | Decisão normal | Fonte efetiva |
| --- | --- | --- | --- |
| `true` | qualquer valor | processar | `event.json` |
| `false` | qualquer valor | bloquear | `event.json` |
| inválido | qualquer valor | bloquear | `event.json` |
| ausente | `true` | processar | payload da API |
| ausente | `false` | bloquear | payload da API |
| ausente | inexistente | processar | compatibilidade legada |

A tela destaca separadamente a intenção recebida pela API, o valor atual do
`event.json`, eventuais divergências e a decisão efetiva. A fila administrativa
usa somente o valor persistido, sem fazer requisições remotas durante a listagem.
Na fila, **Não importar** separa das pendências e do lote os envios com intenção
negativa ou recusa confirmada no `event.json`. A separação é de triagem: mantém
o estado original da submissão e o histórico. O cron pode reavaliar fontes
elegíveis, mas só importa com `openResultsEnabled: true` no arquivo atual.

A resposta atual da fonte pode ser expandida na mesma tela para consultar status
HTTP, headers e o corpo bruto de `event.json`. A exibição do corpo é limitada aos
primeiros 256 KB e representa o conteúdo atual da URL, não uma fotografia do
momento em que a submissão chegou ao webhook.

No modal **Vincular prova**, **Ver dados da origem** consulta, ao expandir, o
`event.json` atual e apenas o registro com o mesmo ID no `events.json`. Os dois
arquivos são mostrados separadamente, sem alterar o vínculo ou iniciar uma
importação. A visualização é limitada a 256 Ki caracteres por arquivo.

## Operação

Na fila administrativa, use o botão de engrenagens de uma submissão RaceZone
pendente ou com falha. O processador abre na mesma aba, com botão para voltar à
fila, e já recebe:

- URL técnica;
- URL pública;
- ID externo;
- evento Road Runners, se a API já o vinculou.

Confira o evento externo, confirme o evento interno e só então use **Processar
resultado agora**. O feedback detalhado do processador permanece na página para
inspeção inicial.

Se a decisão efetiva bloquear o envio, o processamento normal não aparece. Uma
eventual exceção operacional deve ser executada por um administrador interno
usando **Processar manualmente mesmo assim**.

## Limites desta fase

- execução iniciada por operador no importador ou na fila, individual ou em
  rodadas de até dez. O processamento rápido exige a autorização explícita no
  `event.json` atual e usa o mesmo processador de resultados do importador;
- o futuro cron deve aplicar a mesma regra de `openResultsEnabled` e nunca usar a
  exceção administrativa automática;
- contas externas precisam iniciar pela fila; somente administradores internos
  podem usar uma URL avulsa;
- formato atual RaceTag Pro com `results.json` agregado;
- nenhum evento Road Runners é criado automaticamente;
- o formato antigo com um arquivo `result/{route}.json` por percurso continua no
  processador separado `RunnerHub/api/racezone_legacy` e não foi ativado aqui;
- `services/RaceTagQueueProcessor.cfc` concentra a política e a transação de
  gravação. A transformação consolidada permanece no adaptador RaceTag legado.

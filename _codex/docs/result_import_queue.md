# Fila administrativa de importações de resultados

## Objetivo

A rota `/administracao/importacoes-resultados/` oferece uma visão operacional da
tabela `public.tb_resultados_importacoes` e um ponto de entrada manual para o
adaptador RaceTag Pro.

Ela não utiliza a telemetria do Apache e não faz parte do Monitor da API. Cada
linha da visão principal representa a chamada mais recente de um evento externo.
O link **Histórico** abre todas as submissões persistidas daquele grupo.

A entrada na fila usa **Processamento: Pendente** por padrão. A opção **Todos**
continua disponível e é preservada nos links de atualização, paginação e detalhes
por `status=` explícito. O histórico de um evento não herda o padrão Pendente:
continua mostrando todas as suas chamadas, inclusive canceladas e arquivadas.

Em **Pendente**, **Com vínculo** mostra só as provas com evento ativo elegíveis
para o lote. As demais provas vinculadas ficam em **Bloqueios**, com o motivo.
**Sem vínculo** mostra as provas sem um evento ativo identificado. As contagens
respeitam o período e os filtros da fila.

Para operadores com acesso ao vínculo, **Sem vínculo** ordena antes de paginar:
ainda não analisadas, provável vínculo, candidatos para conferir, sem
correspondência forte, origem indisponível/sem análise automática e dados
insuficientes. Dentro de cada faixa, aparecem primeiro os envios mais recentes.
Depois de analisar uma página, **Atualizar ordem** reaplica essa classificação no
recorte atual. A lista usa apenas as sugestões em cache, sem chamadas ao provedor;
quando o cache expira, a sugestão volta a aparecer como ainda não analisada.

### Vínculo automático pelo código RaceTag

A fila, o lote e o cron reconhecem um único evento ativo do catálogo pelo
endereço técnico em `url_wiclax` ou `url_resultado`. Para RaceTag, aceitam
também o domínio com ou sem `www.` e a dupla `result.racetag.com.br` /
`resultados.racetag.com.br`. O código em `/data/CÓDIGO/event.json` precisa
coincidir exatamente, inclusive a caixa. O diretório deve ser o mesmo,
exceto no caso da MyCrono e das origens confirmadas abaixo. Não se ampliam endereços de teste nem
grupos com ID externo contraditório.

- O vínculo vale para as pendências existentes sem abrir a revisão, mesmo
  com dados incompletos ou outro título na URL pública. O mesmo endereço
  público sozinho não prevalece sobre um código técnico diferente.
  Referências que apontam para cadastros distintos exigem revisão.
- A consulta preserva a prioridade do vínculo manual, da submissão e do
  histórico. Não grava uma confirmação manual, não une grupos nem altera
  URLs. O processamento bem-sucedido registra o evento na submissão.
- O vínculo não é autorização: o cron mantém as verificações de origem,
  conflitos e conteúdo e exige `openResultsEnabled: true` no `event.json`
  atual. Só as pendências elegíveis entram em **Com vínculo**.

### Espelho MyCrono

Nos dois domínios oficiais acima, `/mycrono/data/1I5RDZ5/event.json` e
`/trcrono/data/1I5RDZ5/event.json` identificam a mesma prova. A regra vale
nos dois sentidos para um único diretório de cronometrador real. Não relaciona
dois cronometradores reais entre si, nem se estende a domínios próprios.
Se houver mais de um destino ativo para o código, a fila exige conferência.

### Agrupamento automático de fontes pendentes

O cron real compara até **10 duplas** de arquivos por execução. Após 20 s de
comparações não inicia outra dupla, reservando tempo para revalidar as decisões
em uma única consulta e para a importação normal de, no máximo, uma prova.
Tentativas indisponíveis e divergências consomem vaga; pares em intervalo de
retentativa não. A checagem avulsa de domínio do catálogo só roda quando nenhuma
dupla é consultada. A fila e o dry run não baixam nada.
O agrupamento independe da triagem histórica, da página, da data, da tag
pública e de haver um evento RR sugerido. Só são candidatas fontes RaceTag
não experimentais de clientes habilitados, da mesma conta externa e cliente,
com o mesmo código técnico (incluindo caixa). Fontes hospedadas, MyCrono
e domínios próprios passam pela mesma validação.

- O cron compara cada cópia com o envio mais recente (data e ID).
  O código deve coincidir com o `id` nos JSONs e o `cloudId` deve ser o
  mesmo UUID válido, não zerado. Comparam-se os percursos por identificador,
  nome normalizado e distância positiva, não pela ordem. Só para espelhos,
  se o mesmo percurso se chamar **Kids**, **Corrida Kids** ou **Caminhada**,
  a distância pode faltar nas duas fontes (campo ausente, nulo ou em branco).
  Não se ignora o percurso: distância unilateral, zero, valor inválido ou
  qualquer outra divergência mantém a revisão manual. Nesse agrupamento de
  envios, o `tenantId` do arquivo não é critério. Isso não altera o
  isolamento por cliente e conta externa nem a conferência avulsa de uma
  URL do catálogo. O vínculo e a publicação revalidam a mesma regra.
- `tb_log` guarda o parecer do cron (`result_import_mirror_ok`,
  `result_import_mirror_mismatch` ou `result_import_mirror_retry`) com chave
  que inclui os dois grupos e as duas submissões atuais. Novo envio invalida
  o parecer anterior. Falha de rede tem nova tentativa após uma hora. JSON
  válido sem `id`, `cloudId` ou campos obrigatórios de percurso exige
  revisão; não é falha de rede.
- Para reanalisar uma divergência antiga, a operação interna
  `confirmPendingMirror(reviewProofs=...)` recebe até dez chaves de
  `mirror_checks` selecionadas no servidor. Inclua todas as duplas de cada
  prova, mesmo as já aprovadas. Só grava novos pareceres para um grupo em
  revisão ainda atual e conferido por inteiro. Preserva o histórico e não
  chama o importador. Não há parâmetro novo no webhook ou no endpoint do cron.
- Só se agrupam duas ou três fontes verificadas. Quatro ou mais requerem
  revisão para limitar as leituras síncronas. Fontes divergentes, destinos
  incompatíveis, divisões de distâncias e identidades não confirmadas permanecem
  separados. Não se publica por lote ou cron enquanto há dúvida.
- **Aguardando dados** permite comparar fontes, não importar. Com a equivalência
  confirmada, uma única origem em espera mantém a prova agrupada nessa aba,
  mesmo quando o envio mais recente está vinculado. Se a última chamada não
  está pendente, não se oculta a origem em espera. **Aguardar dados** e
  **Voltar para pendências** registram a decisão para todas as origens
  confirmadas, em uma transação e apenas pelo representante atual.
- O grupo pode aproveitar um único destino ativo inequívoco. Sem destino,
  basta um vínculo manual, confirmação ou cadastro expresso. A gravação
  valida novamente as fontes e trava os grupos em ordem estável.
- Só a última chamada pode ser processada. Antes de publicar, revalidam-se
  identidade, percursos e autorização explícita de todas as fontes.
  O domínio próprio tem preferência sobre a hospedagem e os agregadores.
  Uma página oficial independente é preservada. Só o sucesso arquiva as
  anteriores na mesma transação. Uma origem arquivada por substituição
  continua servindo de referência, sem voltar a concorrer ao processamento.

No cadastro, uma atualização da MyCrono preserva as URLs do cronometrador
real do mesmo código. Uma atualização direta do cronometrador substitui as
URLs do espelho. Se a MyCrono for a última chamada do par, o processador
pode usar as duas URLs explícitas do envio direto para substituir as do
espelho. A consulta da fila não altera cadastros nem fabrica endereços.

### Domínio próprio confirmado e cópias de teste

Quando não há comparação de espelhos, o cron verifica no máximo um par de URLs técnicas
com código exato e um único destino ativo no catálogo: um cronometrador real
em RaceTag e um domínio próprio. A credencial deve aceitar domínios parceiros.
O código sozinho não basta: os dois `event.json` devem ser válidos, com
percursos e valores iguais de `id`, `tenantId` e `cloudId`. Não se inclui a
MyCrono nesta regra. Não há download ao listar a fila nem no dry run.

O registro `result_import_origin_confirmed` em `tb_log` identifica o grupo
de origem, a prova e o endereço técnico cadastrado. Não cria um vínculo
manual nem altera URLs. A fila recalcula o vínculo a partir dessa confirmação
e respeita decisões manuais e a separação entre contas. Na ausência de
confirmação, o caso continua disponível para revisão; novas consultas ao
mesmo par são espaçadas em uma hora pelo cache. Na importação automática
via domínio equivalente, a identidade é revalidada e ambos os arquivos
precisam de `openResultsEnabled: true`. Uma divergência impede a publicação.
Se as duas fontes estiverem pendentes, apenas a mais recente concorre.

Quando há um único cronometrador oficial com o código exato no cadastro
ativo ou em outro envio da mesma conta e cliente, envios de teste na
plataforma RaceTag (por exemplo `racezone-test`) pendentes ou com falha
aparecem em **Arquivadas**. O webhook original não é alterado. Vínculos
antigos dessas cópias não impedem a confirmação da fonte oficial.

### Revisar vínculos em lote

Na fila de pendentes (inclusive **Sem vínculo**), **Revisar vínculos em lote**
compara os envios RaceTag elegíveis da página atual, sem precisar executar a
análise individual antes. A ação está disponível apenas para administradores
internos com identidade reconhecida e permissão de processamento. Não faz
consultas ao provedor no carregamento da fila. A comparação usa o catálogo
em cache e consulta os percursos somente se houver uma sugestão.

- A origem e o cadastro aparecem lado a lado, com nome, datas, município,
  distâncias, URLs e alertas. Dados do provedor são uma prévia, não uma
  autorização para publicar. A busca prioriza o endereço técnico completo:
  domínio, diretório do cronometrador e código exato em `/data/CÓDIGO/event.json`.
  Aceita os aliases `result` / `resultados.racetag.com.br` e com / sem `www.`.
  As equivalências automáticas confirmadas acima não precisam de revisão.
  Isso não unifica grupos nem libera domínios para consulta.
- A conferência compara **UF, cidade, nome, data, distância e URL** para a
  opção escolhida. Verde (✓) indica coincidência, laranja (≈) indica comparação
  parcial, vermelho (×) indica divergência e cinza (–), falta de dados comparáveis.
  Nomes sugeridos por similaridade, períodos sobrepostos ou adjacentes, parte
  das distâncias em comum ou só uma das URLs coincidente são parciais. A URL
  considera os endereços técnico e público. A cidade é comparada separadamente
  da UF; uma UF inferida não fica verde. As cores não aprovam vínculos.
- Ao terminar a análise, uma sugestão visível pode vir marcada se for única,
  sem disputa pelo destino, com autorização positiva na prévia, sem origem
  de teste nem conflito explícito de edição. Há duas formas de identificação:
  - **Código RaceTag**: endereços técnico e público equivalentes prevalecem
    sobre o preenchimento do cadastro. Divergências e **Já tem resultados**
    continuam visíveis. Casos que a fila já vinculou não precisam da revisão.
  - **Dados coincidem**: opção provável, nome normalizado, datas, município,
    UF explícita e distâncias coincidentes, sem resultados ou URLs cadastradas.
- A pré-seleção respeita escolhas feitas durante a análise. É possível
  desmarcar, limpar a seleção ou usar **Marcar mais seguras** para marcar
  novamente. Alterar o candidato desmarca a linha. Nada é salvo sem confirmação.
- Em locais como `Praça da Avenida Cascata - Marilia - SP`, a UF informada
  continua explícita ao identificar o município depois do local de largada.
  Uma UF obtida apenas pela consulta do município não atende a esse critério.
- **Confirmar vínculos** exige que todas as escolhas estejam visíveis e
  tenham destinos distintos. Cada POST revalida a permissão, o CSRF, o par
  sugerido e as evidências. A gravação sob lock revalida a pendência mais
  recente e recusa conflitos, sem substituir vínculos. Falhas de uma linha
  não desfazem as confirmações anteriores. Atualize a fila ao terminar.
- O destino com outro vínculo salvo ou outra origem pendente/em processamento
  fica desabilitado. A prévia e os conflitos surgidos ao confirmar exibem
  o número do envio, código, motivo e URLs seguras da outra fonte, quando
  disponíveis. Outros destinos podem ser selecionados normalmente.
- Não importa resultados, não cria provas, não altera URLs e não concede
  autorização ao cron. O fluxo normal de arquivamento por importação posterior
  continua valendo após o vínculo. Para cadastro expresso, pesquisa livre ou
  alteração de vínculo, use **Vincular** na linha da fila.

### Triagem da simulação de 31/12/2026

Em **Todas pendentes** ou **Sem vínculo**, os dois atalhos de simulação são
globais para o administrador com permissão de processamento. Não são recortes
da página, da busca ou do período selecionado. Só aparecem na prévia os envios
ainda pendentes, sem vínculo e atuais no grupo.

- **Vínculos prováveis**: a quantidade de escolhas depende das confirmações
  de origem e dos vínculos já realizados. **Revisar par** permite uma única
  decisão, desmarcada por padrão, quando a sugestão tiver duas fontes
  verificadas. Um mesmo destino, sozinho, nunca autoriza o agrupamento.
  Quatro dos sete pares iniciais passaram para vínculos fortes. Releitura das duas origens
  (RaceTag e catálogo interno), sem marcação automática. Se a prova não estiver
  disponível ou houver outro vínculo, confira o motivo e use a revisão individual.
  A busca ampliada considera datas coincidentes sem UF, ou até sete dias de
  diferença para nomes fortes com município e UF. É só uma sugestão; a correção
  de `resultados.html/data/` da Runway também vale somente para a consulta.
  Se o ID não consta no índice disponível, só o par proposto no servidor pode ser
  exibido pelo código e pela tag pública idênticos ao cadastro, com percurso
  validado no arquivo da prova. ID duplicado no índice continua bloqueado.
- **Cadastro expresso em lote**: 50 rascunhos (26 anteriores e 24 adicionais) sem duplicar a cópia
  MyCrono. Confira os municípios sugeridos, edite os dados, marque as provas e
  use **Revisar seleção**. Só **Criar e vincular** envia as confirmações, uma
  de cada vez. MTB e travessia aquática são visíveis, mas exigem cadastro completo.
  Cada gravação confere novamente assinatura da prévia, estado da fila, origem,
  município e possíveis duplicatas. Uma recusa não desfaz cadastros já concluídos.
- **Aguardando dados**: os 21 envios incompletos iniciais vão para pesquisa.
  **Voltar para pendências** prevalece sobre essa classificação. Um envio novo
  não herda a pendência de pesquisa inicial, ao contrário de uma decisão manual.
- **Testes**: origens de teste não entram no lote nem no cron. Continua valendo
  a regra de arquivar uma cópia de teste quando a oficial estiver disponível.

O arquivo protegido `services/queries/racetag_triage.cfm` contém o recorte
revisado, não um conjunto de regras por nome. Os 23 vínculos fortes (10 anteriores
e 13 adicionais) são
resolvidos pela consulta compartilhada, sem fabricar confirmação de operador,
gravar resultados ou reescrever as URLs. Exigem o grupo da conta e cliente,
o envio original, o código exato, cadastro ativo com as mesmas referências
e ausência de concorrente de catálogo para o código. Vínculos manuais têm
precedência. Espelhos e distâncias divididas não substituem resultados de
outra fonte; pares entre domínios ainda passam pela confirmação do cron.
Não remova as decisões fortes do arquivo ao preparar novos lotes: elas são
reavaliadas a cada consulta. Para a Runway, confira também a unicidade do código
em `resultados.html?e=CODIGO` nos dois campos de URL antes de incluir uma decisão.
O vínculo não corrige o endereço recebido nem libera importação sem autorização.
A retirada de um rascunho não apaga um cadastro
nem um vínculo já confirmado. Não há mudança de esquema ou da API pública.

Com acesso de processamento, use **Processar** ou **Reprocessar** na própria
lista. A contagem de **Com vínculo** usa os mesmos critérios da seleção em lote,
antes do limite de dez por rodada. O modal informa quantas chamadas conferiu e o
resultado por prova. A autorização continua sendo consultada na hora da importação. Bloqueios já
conhecidos, origens fora do fluxo automático e erros temporários ainda em espera
não ocupam vagas. O cron mantém a rechecagem normal da autorização e novos envios
não herdam o bloqueio anterior. Se a conexão cair, recarregue a fila para conferir
quais execuções chegaram a terminar. A ação rápida aceita as fontes técnicas do
host `resultados.racetag.com.br` e exige `openResultsEnabled: true` no `event.json`
atual. Outros hosts e casos que exigem revisão podem ser abertos no importador.

Uma importação só fica **Processada** depois que uma nova execução é finalizada
e seus resultados estão associados à chave dessa execução. Se o banco gravar
resultados e rejeitar registros individuais, a fila mostra **Processado com
avisos** e conta somente os resultados gravados pela execução atual. Falhas de
gravação preservam os dados anteriores, registram a tentativa e ficam em
**Falhas**. As chamadas afetadas pela antiga regra `ProcedureError` podem ser
tentadas novamente em lote na lista **Falhas**, com nova conferência da
autorização do provedor. Se a autorização não puder ser confirmada, a chamada
mantém seu estado e as demais têm prioridade na próxima rodada.

Uma **Descoberta no catálogo RaceTag** é um registro interno, identificado pela
auditoria `result_import_catalog` em `tb_log`, não por um webhook ou pelo
cabeçalho de idempotência. Ela exige `openResultsEnabled: true` no `event.json`
atual, inclusive no importador detalhado; a exceção manual de webhooks não se
aplica a descobertas. O piloto da TR Crono não inclui varredura ou cadastro
automático de outras provas.

O **Cadastro expresso** grava o `event.json` da submissão em `url_wiclax` e a
URL pública validada em `url_resultado`, no mesmo commit que salva o vínculo.
Sem uma URL pública válida, esse campo fica vazio. Salvar referências não
importa resultados; o cron continua consultando a autorização do provedor.
O botão fica disponível para envios elegíveis sem vínculo mesmo quando a
busca mostra candidatos. As checagens de duplicidade continuam no salvamento.
Quando faltam metadados em uma fonte aceita, o rascunho pode ser completado
manualmente. A leitura do local aceita a sigla ou o nome da UF por extenso e
só infere o município quando a correspondência pode ser confirmada.

Para provas RaceTag sem vínculo que exigem pesquisa ou retorno do provedor, a
ação **Aguardar dados** coloca o grupo em uma lista separada com um clique.
O cron e o lote não selecionam a prova, e novos envios da mesma origem ficam
nela até que um operador use **Voltar para pendências**. Não há descarte nem
alteração do status persistido pela API. As decisões são auditadas por grupo com
`result_import_awaiting_data` e `result_import_resume_data` no Business.

Se o `event.json` não corresponder à prova de origem ou não tiver percursos,
a conferência rápida e o cron classificam a chamada como **Falhou**
(`invalid_event`). Ela sai de **Pendentes** e não é retentada pelo cron ou pelo
lote de falhas. O detalhe da submissão explica se o ID diverge, se falta o ID
exigido na origem, se a lista de percursos é inválida ou se ambos os problemas
ocorreram. Uma nova conferência só descreve o arquivo disponível naquele momento.
O importador detalhado continua disponível para conferência, e
um envio novo permanece elegível. Indisponibilidade temporária do provedor e
autorização ausente ou negada não recebem essa classificação.

## Acesso

- administradores internos podem consultar todas as submissões;
- usuários de conta precisam da capacidade `result_imports.view` para o seu papel;
- sem integração ativa em `tb_conta_integracoes_resultados`, a página permanece
  acessível, mas a fila fica vazia e o processamento não pode ser iniciado;
- usuários de conta veem somente submissões compatíveis com o `client_id`,
  `cod_timer` e escopo de `external_account_id` da integração;
- usa o datasource padrão `runner_dba` do Business;
- não exibe tokens nem o `payload_hash` da submissão;
- a listagem não altera o estado por `GET`;
- o processamento exige confirmação em uma segunda tela e `POST` com CSRF.

Submissões `pendente` ou `falhou` podem ser descartadas por usuários com
`result_imports.process`. Na fila agrupada, a lixeira cancela a chamada selecionada
e as anteriores elegíveis do mesmo grupo de origem; envios posteriores e chamadas
em processamento ou já processadas não são alterados. No histórico, a lixeira
cancela somente a chamada selecionada. O descarte usa `POST` com CSRF e repete a
validação do escopo no `UPDATE`. Preserva registros e chaves de idempotência;
as chamadas continuam disponíveis no histórico e no filtro **Canceladas**.

## Informações exibidas

- identificador público e identificador interno;
- data de recebimento, início, processamento e atualização;
- cliente da API e código do cronometrador;
- status de publicação recebido: `extraoficial`, `final` ou `atualizacao`;
- intenção recebida no payload da API em `open_results_enabled`, exibida como
  **Importar** ou **Não importar** sem consultar a origem remota;
- status de processamento: `pendente`, `processando`, `processado`, `falhou` ou
  `cancelado`;
- evento associado e referências de evento informadas pelo integrador;
- URLs dos dados e da publicação oficial;
- tentativas, total de resultados e eventual erro;
- `Idempotency-Key`, útil para reconciliar reenvios.

Quando ainda não há vínculo Road Runners, a coluna de evento mostra a primeira
referência disponível entre a tag informada, o `external_event_id`, o fragmento
ou último segmento da URL pública e o ID presente em `.../data/{id}/event.json`.
Quando há um único vínculo anterior bem-sucedido ou uma URL específica coincidente
com `url_resultado`/`url_wiclax` de um evento ativo, esse evento aparece como
pré-selecionado também no importador. A confirmação de sugestões por
similaridade continua manual; ambiguidade não gera escolha automática nem
alteração do cadastro por GET.

O valor persistido de `open_results_enabled` é a intenção declarada pelo provedor
no momento da submissão. Ele orienta a fila, mas não substitui a validação feita
pelo processador: quando o `event.json` informa um `openResultsEnabled` booleano
válido, esse valor prevalece.

## Filtros

A lista pode ser filtrada por busca livre, status de processamento, status de
publicação, cronometrador, cliente e período. Os indicadores respeitam período,
publicação, cronometrador, cliente e busca; o filtro de processamento é aplicado
somente à lista para permitir comparar os estados no mesmo recorte.

Em **Busca**, informe parte do nome ou da tag, o ID da prova ou da
submissão, ou o código externo completo. Para provas sem vínculo, a tag
exibida a partir de `#/nome-da-prova` também é pesquisável com espaços.
O código técnico corresponde ao segmento inteiro de `/data/CÓDIGO/event.json`,
sem distinguir maiúsculas e minúsculas. Essa tolerância vale apenas na busca,
não na validação da identidade para o vínculo ou a importação.

Somente um endereço explícito (HTTP/HTTPS ou domínio seguido de barra)
pesquisa nas duas URLs completas recebidas. Por exemplo, `bike` encontra
`1-nac-bike`, mas não o diretório `/bikedracena/` ou o nome da conta externa.
A lista, os indicadores e a seleção em lote compartilham esse filtro.

## Agrupamento e arquivamento (14/09/2026)

- A identidade é isolada por `client_id`, `cod_timer` e `external_account_id`.
  A URL técnica `data/{id}/event.json` tem preferência; depois vem a URL pública
  RaceTag com fragmento de evento. Uma URL genérica não identifica uma prova:
  nesses casos usa-se o ID externo com sua origem, ou mantém-se a chamada isolada.
- O agrupamento mantém a URL original sem espaços ou barras finais. A
  equivalência entre domínios descrita em **Vínculo automático pelo código
  RaceTag** vale só para consultar o catálogo, nunca por `LIKE '%slug%'`.
  Casos inconclusivos exigem escolha manual.
- A chamada representativa é escolhida antes dos filtros da visão principal;
  filtrar publicação não promove uma versão anterior como se fosse a última.
- O corte usa `(data_recebimento, id_resultado_importacao)` da submissão que foi
  processada com sucesso, **não** a hora em que o processamento terminou. Empates
  no recebimento são desempatados pelo ID sequencial.
- Após sucesso, chamadas anteriores `pendente`/`falhou` são arquivadas na mesma
  transação: estado persistido `cancelado`, `erro_codigo = superseded`, e referência
  à submissão substituta. Não apaga linhas, IDs nem chaves de idempotência.
- Registros `processando`, `processado` e cancelamentos manuais não são alterados
  por essa limpeza. Chamadas posteriores permanecem disponíveis.
- O backlog anterior à implantação recebe a classificação **Arquivado** por
  consulta quando já existe sucesso posterior. Não há migração nem escrita por
  GET. A mesma consulta impede o processamento via links antigos.
- O importador serializa pelo evento externo e revalida o corte dentro da
  transação antes de carregar resultados, inclusive para abas abertas anteriormente.
- **Arquivadas** e **Canceladas** são filtros distintos. O histórico mantém ambos.
  Indicadores operacionais contam eventos; os de arquivo/cancelamento contam chamadas.

Implementação compartilhada: `services/ResultImportQueueService.cfc` e SQLs em
`services/queries/` (bloqueados para HTTP por `.htaccess`). Não muda a API pública,
não cria cron e não busca arquivos remotos ao abrir a fila.

Validação local integrada: `node _codex/scripts/test_result_import_groups.mjs`
(PostgreSQL temporário + CommandBox/Lucee existentes). Compilação nativa Adobe CF
e backup/hash-check fazem parte de `_codex/scripts/deploy_result_import_groups.py`.

## Processamento manual RaceZone

Submissões com `cod_timer = racezone` e estado `pendente` ou `falhou` exibem uma
ação que abre `/racetag/` na mesma aba quando o papel também possui
`result_imports.process`. A tela:

1. lê `data/events.json` quando disponível;
2. resolve o `event.json` pelo ID externo ou slug da URL pública;
3. valida que o documento possui percursos RaceTag Pro;
4. sugere eventos Road Runners pela sobreposição do período com um dia de
   tolerância antes e depois, na mesma UF, priorizando a
   mesma cidade;
5. exige confirmação explícita do vínculo;
6. executa o processador legado completo e mantém seu feedback detalhado;
7. atualiza a submissão para `processando`, `processado` ou `falhou`.

O menu administrativo também expõe o importador para uso manual sem uma
submissão da fila. Esse modo avulso permanece exclusivo de administradores
internos; usuários externos sempre começam por uma submissão autorizada da fila.
O cron/worker automático continua fora desta fase.

## Configuração da conta

A conta do provedor não precisa possuir eventos em `tb_conta_eventos`. Um
administrador configura capacidades e integrações na aba **Acessos** de
`/administracao/contas/`, após aplicar:

```text
_codex/sql/2026-08-06_tb_conta_permissoes_integracoes_resultados.sql
```

Para a credencial RaceZone atual, o cadastro esperado usa `client_id` igual ao
valor configurado na API, `cod_timer = racezone` e a opção de abranger todas as
contas externas quando a conta Business representar o próprio provedor.

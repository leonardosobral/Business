# Revisao de agregadores de eventos

O Business possui uma area administrativa em `/administracao/agrega-revisao/` para revisar sugestoes de eventos que provavelmente sao edicoes anuais do mesmo evento.

## Objetivo

- Comparar eventos de `tb_evento_corridas`.
- Considerar nome, cidade/UF, país e tipo de corrida.
- Ignorar anos e edicoes no nome durante a normalizacao.
- Nunca alterar `tb_evento_corridas.id_agrega_evento` automaticamente durante a geracao.
- Permitir que um admin aplique manualmente um agregador existente de `tb_agrega_eventos` aos eventos selecionados.
- Permitir criar manualmente um novo agregador quando nenhum existente representar o grupo sugerido.

## Banco

Antes de usar a tela, aplique:

`/administracao/agrega-revisao/agrega_review_schema.sql`

As tabelas auxiliares criadas sao:

- `tb_evento_agrega_review_groups`
- `tb_evento_agrega_review_candidates`

Elas armazenam apenas a fila de revisao e auditoria. O vinculo real continua em `tb_evento_corridas.id_agrega_evento`.

O campo `display_name` em `tb_evento_agrega_review_groups` guarda a sugestao humana para o nome do agregador, preservando acentuacao e capitalizacao, enquanto `normalized_name` permanece para busca/comparacao.

Grupos onde todos os eventos ja possuem o mesmo `id_agrega_evento` nao sao acionaveis e nao devem permanecer na revisao. A fila mostra apenas grupos em `review` com algum evento sem agregador ou com agregadores divergentes.

## Fluxo

1. O admin acessa `/administracao/agrega-revisao/`.
2. Clica em `Gerar sugestões`.
3. O sistema cruza os calendários completos de dois a quatro anos e sugere pares de eventos ativos.
4. A tela lista pares com os critérios de correspondência.
5. O admin escolhe um agregador existente.
6. O admin marca os eventos que devem receber esse agregador.
7. Ao aplicar, o sistema atualiza `tb_evento_corridas.id_agrega_evento` somente para os eventos selecionados.

Quando nao houver agregador adequado:

1. No proprio grupo, o admin usa `Criar agregador para este grupo`.
2. Informa os campos reais de `tb_agrega_eventos`: nome, tipo, tag, tema, divisao e ordem.
3. O sistema cria o registro em `tb_agrega_eventos`.
4. O novo agregador passa a ficar selecionado como sugestao daquele grupo.
5. O admin ainda precisa clicar em `Aplicar aos selecionados` para alterar os eventos.

Na tela de detalhe, `Criar agregador` e `Aplicar aos selecionados` executam a ação ao clicar, sem diálogo de confirmação. As validações dos campos e as permissões administrativas continuam no fluxo existente.

Antes de criar, o sistema verifica se ja existe agregador com o mesmo nome ou com a mesma tag informada. Se existir, ele nao cria duplicado; apenas seleciona o agregador existente para o grupo e exibe aviso na tela.

## Descoberta e auditoria de 2024 a 2027

A [fila do Business](https://business.roadrunners.run/administracao/agrega-revisao/) inicia com os quatro calendários de 2024 a 2027. O formulário admite de dois a quatro anos inclusive. A [fila prioritária](https://business.roadrunners.run/administracao/agrega-revisao/?recorte=2025-2026&chegadas=ambas) reúne as sugestões com chegadas em ambos os anos na geração. Os cartões consultam as chegadas atuais, que podem mudar depois. As fichas futuras permanecem pesquisáveis. O ano vem do término do evento ou, quando ausente, do início.

### Como se forma um par

1. O gerador lê o calendário inteiro e retira da chave textual os anos do intervalo e os ordinais de edição, inclusive números romanos, 3ª e 3a. Um número sem sufixo no início exige uma palavra de prova reconhecida. Mantém a distinção de etapas, distâncias e outros números. Confere cidade, UF, país e tipo preenchidos e iguais. A existência de mais de uma ficha com o mesmo nome normalizado no mesmo ano e local bloqueia esse nome naquele ano, inclusive quando uma delas está inativa.
2. Cruza os seis pares de anos possíveis da janela padrão. Para nomes longos iguais admite até 90 dias de diferença sazonal, inclusive na virada de ano bissexto. Para nomes curtos ou semelhantes combina palavras distintivas, grafia aproximada, diferenças de patrocinador, ordem das palavras, proximidade de datas e sequência das edições. Grafia aproximada aceita uma inserção, remoção ou substituição em palavra com pelo menos cinco caracteres. Uma cidade e um termo genérico por si sós não sustentam uma aproximação.
3. Quando os dois números são conhecidos, o avanço esperado é a diferença dos anos. Para uma pausa de calendário, aceita avanço menor e positivo com nomes iguais e até 35 dias de diferença sazonal. Mantém apenas a melhor opção recíproca por ano e descarta alternativas muito próximas na pontuação. Cada par depende de comparação direta. A coincidência de duas provas com uma terceira nunca cria uma relação entre elas.
4. Preserva os agregadores existentes. Não sugere circuitos, pares já vinculados entre si ou a inclusão em um destino que já tem prova ativa no ano do outro candidato. A fila reserva primeiro os pares de 2025 e 2026, depois anos adjacentes e intervalos maiores. Os demais IDs diretamente relacionados ficam como pistas no cartão. A busca no detalhe aceita o ID da ficha. Depois de resolver os pares, uma nova geração pode encontrar outras edições da série.
5. O POST exige token de sessão. A inserção da fila é transacional e usa o bloqueio de geração anterior. Conserva pares revisados, inclusive os ignorados, e eventos em revisão pendente. A exceção segue sendo o histórico de circuitos migrados. Sem alteração de esquema. Um lote operacional sem autor individual usa created_by nulo. O botão administrativo registra o perfil da sessão.
6. A chave edicoes-v1 conserva os atalhos para pares exatos de anos consecutivos, sujeitos às verificações do destino e das fichas. A chave edicoes-v2 abre a revisão detalhada para nomes semelhantes ou curtos, intervalos e alertas de resultados. O score prioriza a análise e não representa uma probabilidade. O filtro de chegadas e a ordenação por prioridade usam a indicação da geração em review_note. Um histórico antigo sem essa indicação continua acessível na consulta sem filtro.

### Conferência dos cadastros

[Auditoria dos vínculos existentes](https://business.roadrunners.run/administracao/agrega-revisao/?aba=auditoria) compara cada par em cada agregador ativo da janela, inclusive fichas no mesmo ano. A prioridade considera local, época, nomes, ordinais, etapas, tamanho e composição das chegadas por distância. O quadro mostra também participação feminina, dados das fichas e possíveis cadastros paralelos na mesma cidade e dia. Consulte a [metodologia e os limites](../_codex/docs/2026-12-19_agrega_auditoria.md). A tela é de consulta e encaminha ao cadastro de agregadores para conferência.

[Edições a localizar](https://business.roadrunners.run/administracao/agrega-revisao/?aba=pistas) usa cada ordinal como hipótese anual para investigar anos anteriores sem correspondência identificada. A terceira edição em 2027 pode indicar edições em 2026 e 2025. Uma pausa, alteração de local ou numeração diferente também pode explicar a lacuna. A pesquisa não cria eventos. Os dados agregados da auditoria e as pistas têm cache de até 15 minutos.

A revisão administrativa não altera a edição congelada do estudo. Após a conferência e aprovação humana, atualizar a carga, o mapa e a consolidação anual conforme o [fluxo do estudo](../_codex/docs/2026-12-18_atualizacao_automatica_anual.md). Reaplicar as regras de elegibilidade e as correções editoriais. O volume de sugestões não é incremento da coorte.

## Histórico da geração por edições — 27/09/2026

A geração usa dois anos consecutivos escolhidos na tela (por padrão, anterior e atual), sem o antigo limite de 5.000 eventos ordenados por cidade. A data de referência é `coalesce(data_final, data_inicial)`. Não depende de resultados coletados: calendários completos incluem provas futuras.

`includes/matching.cfm` é a implementação do Business; não depende de arquivos do estudo no RoadRunners. O estudo usa uma coorte com período e resultados elegíveis adicionais, por isso a quantidade de sugestões desta ferramenta não é o tamanho da coorte.

Critérios:

- Nome idêntico após remover acentos, pontuação, os dois anos comparados e ordinais explícitos de edição ou no início do nome. Um ordinal antes de `Etapa` é preservado. Distâncias, números de etapas, patrocinadores e outros anos no nome são preservados.
- Pelo menos três palavras e 15 caracteres no nome normalizado.
- Mesma cidade, UF, país e tipo de corrida, todos preenchidos.
- Exatamente um evento de cada ano para essa chave, contando também inativos para não esconder ambiguidades; ambos precisam estar ativos para gerar sugestão.
- Data comparada deslocada para o ano base a até 90 dias da outra edição. O ajuste de ano trata 29/02.
- Se os dois nomes informam número de edição, os números precisam ser consecutivos.
- Eventos vinculados a agregadores `circuito` não entram. Pares que já usam o mesmo agregador também não precisam de sugestão.

Nomes alterados, múltiplas edições anuais, circuitos e mudanças grandes de calendário continuam acessíveis na busca/criação manual. A geração antiga por similaridade de tokens foi substituída por correspondência exata normalizada; score não representa probabilidade. Os grupos novos guardam 100 nos campos legados de score para compatibilidade, e a tela explica o critério.

Cada sugestão nova é um par, com chave estável `edicoes-v1:<id antigo>:<id novo>`. Não encadeia A≈B≈C. A geração grava somente as tabelas de revisão. O vínculo real só é alterado por `Aplicar aos selecionados` no detalhe ou `Aceitar sugestão` na listagem, após decisão do administrador.

A geração preserva pares existentes em qualquer status e pula eventos ativos em outra revisão pendente. Um advisory lock transacional evita duas gerações simultâneas. Quando só um agregador já existe, ele é sugerido; quando existem dois divergentes, o administrador precisa escolher. Repetir a geração não recria pares aplicados ou ignorados.

A lista agora tem contadores reais, busca, ordenação e paginação de dez grupos. O resumo abre a revisão completa pelo link do grupo. O status atual dos vínculos vem de `tb_evento_corridas`, sem modificar a fotografia histórica na tabela de candidatos. Páginas que ficaram vazias voltam à primeira página mantendo os filtros. Filtros de aplicados/ignorados exibem o histórico em modo de consulta.

## Verificação e publicação

- Testes do normalizador e dos pares: `_codex/tests/agrega_edicoes_test.cfm` (colocar junto de uma cópia de `matching.cfm` em ambiente de teste protegido; não publicar os testes como página aberta).
- Publicação limitada aos três arquivos de runtime: `includes/matching.cfm`, `includes/backend.cfm` e `home.cfm`.
- Sem migração de schema, alteração de autenticação ou dependência nova. O `index.cfm` mantém login e `require_admin.cfm`.
- Verificar geração repetida, histórico, busca/paginação, visualização desktop/mobile e ausência de alterações nos vínculos antes/depois de gerar.

## Resultado da publicação

Publicado em 27/09/2026, com compilação dos três templates e backup em `/var/backups/business-agrega-edicoes-20260927/baseline`. A geração autenticada analisou 19.515 eventos de 2025–2026 e criou **1.036 pares pendentes**; um par já estava no histórico. Repetir a operação criou zero novos pares. Os hashes dos vínculos dos 34.181 eventos e do histórico anterior permaneceram iguais; não há evento em duas revisões pendentes. Os 24 casos automatizados passaram. Busca com acento, paginação, revisão individual e layout de 390 px foram conferidos no Chrome autenticado.

Recibos e resultados ficam em `_codex/docs/agrega_edicoes_2026_09_27/`. Nenhum agregador foi criado e nenhum vínculo foi aplicado nesta publicação; esses passos continuam manuais.


## Aceitar sugestão na listagem — 27/09/2026

Pares `edicoes-v1:` em revisão, com exatamente duas candidatas ativas, duas provas ativas sem agregador e sem agregador sugerido, mostram o campo **Nome do agregador** preenchido com a sugestão e o botão **Aceitar sugestão**. O nome é editável. Um clique cria o agregador e vincula as duas provas, sem diálogo adicional. **Revisar este par** continua disponível para conferir detalhes ou escolher campos avançados.

O atalho usa os mesmos valores iniciais do formulário detalhado: tipo `corrida`, tema `1`, divisão `distancia`, ordem `300` e tag vazia. As três mudanças (criação, vínculos e auditoria da revisão) pertencem à mesma transação. O servidor exige POST com token da sessão e verifica novamente o grupo, os IDs exibidos, os status e os vínculos atuais com bloqueio de linhas. Um envio repetido de grupo já aplicado não cria outro agregador.

Se o nome sugerido já estiver em uso, a lista e o detalhe desses pares acrescentam ` - Cidade` ao campo editável, como em **Corrida de São Sebastião - Dom Aquino**. A comparação ignora maiúsculas, minúsculas e espaços nas extremidades. O título do grupo permanece igual. Se faltar a cidade ou o nome já terminar com esse sufixo, o campo mantém o nome original. Para respeitar o limite de 256 caracteres, a sugestão encurta apenas o nome da prova quando necessário.

Se o nome enviado ainda estiver em uso, o aceite rápido orienta a abrir a revisão detalhada ou ajustar o nome e preserva os vínculos. A criação na listagem e no detalhe compartilha um advisory lock por nome. Mudanças concorrentes nas provas são verificadas antes de gravar. O botão fica desabilitado durante o envio. Após sucesso, o navegador volta à listagem preservando filtros, ordenação e página, com mensagem junto à lista.

Implementação em `includes/quick_accept.cfm`, chamada pelo backend existente. Testes em `_codex/tests/agrega_quick_accept_test.cfm`: 14 casos com tabelas temporárias locais à conexão e rollback, sem usar eventos reais. Conferidos também a renderização completa em transação somente leitura, o bloqueio de envio inválido, a compilação dos três templates, a listagem autenticada e a revisão detalhada no Chrome. Layout conferido em desktop e 390 px, sem rolagem horizontal.

Publicado somente `includes/quick_accept.cfm`, `includes/backend.cfm` e `home.cfm`. Backup: `/var/backups/business-agrega-aceitar-sugestao-20260927/baseline`. Recibos em `_codex/docs/agrega_edicoes_2026_09_27/quick_accept/`. Nenhum agregador ou vínculo real foi criado nos testes.

## Circuitos separados — 28/09/2026

Circuitos foram migrados para `tb_agregadores` / `tb_agregadores_eventos`. O campo de edição foi liberado, e agora as etapas podem entrar no gerador normalmente. Os cadastros legados de circuito não são oferecidos como grupos de edições. Revisões historicamente aplicadas a circuitos migrados são preservadas e não bloqueiam uma nova sugestão de edições; as demais proteções de histórico e pendências permanecem.

Execução, números, compatibilidade de cupons e recuperação em [Migração de circuitos](../_codex/docs/2026-09-28_circuitos_migracao.md).

## Atalho para agregador existente — 28/09/2026

A listagem oferece **Vincular ao agregador existente** nos pares `edicoes-v1:` pendentes com exatamente duas candidatas ativas, uma sem vínculo e outra em um único agregador de edições válido. Mostra nome/ID do destino e preserva a revisão detalhada. Grupos conflitantes, circuitos, candidatos inativos ou sugestões de outro destino não recebem o atalho. O botão de criar agregador continua disponível para pares sem vínculos.

O mesmo POST `aceitar_sugestao` recebe `agregador_esperado`. A operação administrativa mantém CSRF, bloqueia grupo/candidatas/eventos e revalida os IDs esperados e o destino. Reutilizar não cria nem renomeia agregadores: atualiza somente a prova ainda sem vínculo, conclui os dois candidatos e registra auditoria em uma transação. Repetir um envio concluído não reaplica. A listagem conserva busca, ordenação e página após o POST, sem confirmação JavaScript.

Validação: 27 cenários CFML/PostgreSQL passaram usando tabelas temporárias com nomes exclusivos e rollback; incluem criação anterior, reutilização, repetição, destino alterado, dois destinos, circuito, inatividade e falha de escrita. Compilação dos três arquivos bem-sucedida, publicação limitada ao escopo e hashes verificados. Chrome autenticado mostrou o atalho do grupo 5777 para **Corrida dos Bancários - Salvador · #1253**, mantendo o grupo pendente; nenhum vínculo real foi aplicado no teste. Desktop e mobile 390px verificados, sem overflow horizontal. Evidências em `_codex/docs/agrega_existing_2026_09_28/`; backup remoto `/var/backups/circuitos-20260928/quick-existing/Business/baseline`.

# Edição anual de 2026 · Atualização automática do Business

## O que muda para a equipe

Ao congelar no notebook a saída consolidada do estudo anual de 2026, o Business prepara os quadros complementares em segundo plano. O [leitor interno](https://business.roadrunners.run/estudo/anual/?ano=2026) usa a edição completa mais recente ao abrir ou recarregar a página. Isso inclui os sete capítulos, os gráficos, os filtros, os arquivos CSV e o link de desempenho em Maratonas. A página aberta conserva a mesma edição durante a leitura.

A coleta de mais resultados, uma atualização do BI ou o congelamento de uma consulta intermediária não trocam a edição. A equipe continua responsável por conferir o período nos dois anos, atualizar o mapa de pares e as fontes no notebook e consolidar a saída anual. A web acompanha esse último passo automaticamente. A divulgação pública e o fechamento editorial continuam separados.

Enquanto a nova edição está em preparação ou revisão, a capa identifica a última edição completa disponível. Uma divergência mantém os quadros e as exportações anteriores juntos. Os totais do PDF do parecer são uma referência da data indicada no documento. Os links automáticos nele contidos abrem a edição completa disponível. Referências com edição e pacote, introduzidas no parecer v18, reabrem os dados indicados.

## Fontes e publicação

1. `estudo/includes/StudyNotebook.cfc` chama `AnnualWeb.schedule` após concluir o congelamento da célula `bqc-2026-anual-output`. Os demais congelamentos conservam o fluxo anterior. A consulta do leitor também detecta uma saída mais nova congelada por outro caminho ou uma tarefa interrompida.
2. `AnnualWeb.cfc` usa a mesma ordem do catálogo de edições, por `frozen_at` e identificador, em ordem decrescente. Exige uma única linha completa de `payload`, com o contrato anual de 2026. Confere as séries da edição anterior, os doze meses, totais, corte em dezembro e referência equivalente de 2025. O fechamento de 31/12 e os cortes parciais de dezembro usam o mesmo fluxo.
3. A apuração lê as fontes indicadas em `meta.anual_r2.pares_execucao`, `meta.idades_anual.execucao`, `meta.maratonas.execucao` e o cadastro correspondente da própria edição. As consultas de leitura passam por `SqlReadGuard` e usam o papel `estudo_reader` numa única transação de leitura com isolamento repetível. Os resultados congelados permanecem imutáveis.
4. `AnnualGrowth.cfc` reconstrói o calendário antes do corte e do filtro por resultados. Confere os identificadores, os métodos de pareamento, os percursos, as amostras, o sentido da variação e as somas. Produz as quatro origens do saldo, os cinco portes e a lista de provas da [análise de crescimento](2026-12-18_panorama_crescimento.md). O leitor calcula as estatísticas e escolhe os destaques para a distribuição encontrada.
5. `AnnualProfile.cfc` agrupa os perfis por edição, prova, percurso, gênero e faixa de idade. Confere as somas por prova, distância e gênero e a distribuição de idade com as séries anuais. Recalcula o grupo com idade identificada em todas as chegadas nas duas edições. O reaproveitamento do perfil exige os mesmos identificadores congelados do mapa e das idades e o mesmo corte. A [nota metodológica](2026-12-18_panorama_perfil.md) registra os tratamentos históricos de 2025 e da execução 670.
6. `AnnualMarathon.cfc` confere os resultados de 42 km, exclusões da fonte de desempenho, sedes, pares, faixas etárias e substituição oficial de Floripa uma única vez. O [desempenho da edição atual](https://business.roadrunners.run/estudos/lancamento/maratonas-anual.cfm?ano=2026&edicao=atual) acompanha o leitor. O [endereço de arquivo](https://business.roadrunners.run/estudos/lancamento/maratonas-anual.cfm?ano=2026) conserva a execução 733 e os sete quadros anteriores.
7. `AnnualTerritory.cfc` calcula o calendário e os perfis por sede na mesma apuração. [Geografia e Calendário](2026-12-18_geografia_calendario.md) usam as mesmas fontes e somente reaproveitam o perfil e o território juntos. As referências de população, localização, regiões metropolitanas e feriados ficam fixas para a comparação 2025–2026.
8. `AnnualPrices.cfc` usa as duas consultas de inscrições indicadas em `meta.inscricoes` e `meta.inscricoes_geral`. Valida o calendário comum, as estatísticas e as faixas antes de anexar valores e ofertas. `AnnualBehavior.cfc` usa o mapa, a fonte de idades e os vínculos de resultados para gerar somente agregados de contas. Os [novos indicadores e limites da etapa 5](2026-12-18_precos_recorrencia.md) são recalculados em cada consolidação, inclusive se o perfil e o território puderem ser reaproveitados.
9. `estudo/anual/dados.cfm` continua restrito aos administradores. Une os dados do notebook e os seis complementos do mesmo identificador sem reserializar a saída original. A chave adicional `anual_publicacao` traz `edicao`, `recente` e `estado`. A leitura automática usa `preparando`, `revisar` ou `pronta`. A leitura explícita usa `fixada`. O leitor web também recebe `pacote` e `edicoes`. A resposta usa `Cache-Control: private, no-store`.

## Operação

Os complementos ficam em `/var/lib/runnerhub/business-anual/`, diretório privado do usuário de serviço ColdFusion, modo 0700, arquivos 0600. Incluir o diretório no backup do serviço. Na infraestrutura atual o Business usa um servidor. Em uma implantação distribuída, preservar o armazenamento compartilhado e coordenar a exclusão entre nós. O diretório contém o calendário das provas, os agregados e os identificadores de processamento.

A chave de cada edição é seu identificador de execução. A tarefa escreve um temporário e só publica o JSON completo pela renomeação no mesmo diretório. As tentativas têm identificadores únicos. Uma segunda chamada para a mesma edição não abre uma tarefa concorrente. Uma tarefa antiga não pode sobrescrever uma edição pronta. Se a preparação for interrompida, a próxima leitura após 20 minutos pode retomá-la. Após falha de conferência, o serviço registra o motivo no log `estudo` e só tenta de novo a mesma execução após seis horas em uma nova leitura. Uma nova consolidação válida pode ser preparada imediatamente.

No caso de aviso de revisão, verificar a origem no notebook. As consultas devem conservar a estrutura utilizada pelos cálculos, incluindo o calendário do mapa, as projeções de idade e a seleção de maratonas. Mudanças de estrutura ou nas regras de negócio podem exigir adaptar os componentes. Uma nova execução anual com dados corrigidos tem um novo identificador e preserva a anterior. A atualização não modifica o notebook, as tabelas de cadastro nem os resultados de atletas.

## Q01 a Q10 · Versão atual

Desde 19/12/2026, o [painel de qualidade](https://business.roadrunners.run/estudo/anual/?ano=2026#plano-anual) acompanha a edição aberta. A fila e os seis complementos permanecem iguais. Ao abrir ou recarregar o leitor automático após a conclusão do pacote, a equipe vê os dez controles recalculados para a edição disponível. Um link com edição e pacote explícitos mantém a referência selecionada.

No leitor administrativo, `AnnualWeb.read("", true)` acrescenta `anual_publicacao.cobertura` à resposta com catálogo. A composição do mapeamento vem da execução congelada que fundamenta a edição. O vínculo exige correspondência de execução, célula, revisão e corte. A saída inclui o identificador da execução, o corte e linhas com ano, categoria, contagem e denominador. A leitura tradicional sem catálogo e o conteúdo consolidado continuam iguais.

Se faltar uma fonte ou se houver divergência, o controle identifica o limite da conferência e preserva o quadro de origem. A disponibilidade técnica de uma edição até 31/12 ainda exige revisão de Q09 e aceite editorial. A aprovação de uma edição não se transfere à seguinte.

A [nota de conferência](2026-12-19_qualidade_anual.md) registra a validação da referência 800/11, o teste das edições anteriores, a simulação de novo corte em ambiente isolado e a recuperação da publicação. O parecer v20 guarda o resultado desta rodada. A atualização automática aplica-se à web.

## Histórico da etapa 17

A [revisão editorial](2026-12-19_revisao_editorial_anual.md) reorganiza a apresentação a cada abertura da edição. O [link automático](https://business.roadrunners.run/estudo/anual/?ano=2026) continua usando a saída anual consolidada e os complementos aprovados em conjunto. A [referência fixa](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11) conserva a edição e o pacote indicados. A fila de consolidação, a API, as permissões e o histórico permanecem iguais.

O sumário indexa apenas as seções presentes. Contas e vínculos respeitam a data e a edição de origem. Gerações e distâncias preservam os dois denominadores. Os seis quadros de inscrição recalculam a cobertura de acordo com a seleção. O calendário confere os meses, as séries e as bases antes de oferecer a comparação agrupada. Os destaques de datas usam os eventos, feriados e pares do próprio complemento de concorrência. Quando uma fonte não está disponível, o leitor preserva os quadros originais sem completar lacunas com zeros ou dados de outra edição.

Na conferência de 19/12/2026, as referências 733/3, 798/5 e 800/11 preservaram 82, 93 e 119 seções, respectivamente. Uma carga posterior simulada em ambiente isolado também atualizou as leituras. Os números do [mapa editorial](2026-12-19_mapa_editorial_anual.md) e do parecer v19 são referências da edição 800/11. A web acompanha a próxima consolidação ao abrir ou recarregar a página. A equipe deve rever o parecer e a paginação no fechamento.

## Histórico da etapa 16

O [Guia](https://business.roadrunners.run/estudo/anual/?ano=2026#resumo) acrescenta seis seções às 113 existentes. A [nota de operação](2026-12-19_guia_executivo.md) descreve os controles e a conferência da edição 800. O pacote corrente continua v11. Sem nova fonte a congelar, a abertura, a metodologia, o confronto, os roteiros e a central de exportações usam os dados recebidos em uma única leitura. Ao reabrir ou recarregar o estudo depois da consolidação, a edição automática acompanha a fila. A equipe revisa as interpretações antes do lançamento comercial.

A chamada `AnnualWeb.read()` mantém o retorno anterior. O leitor solicita o catálogo com `read("",true)`. O [histórico de edições](https://business.roadrunners.run/estudo/anual/?ano=2026#edicoes) reúne saídas congeladas do anual com arquivo privado. A referência `?ano=2026&edicao=800&pacote=11#resumo` só aceita aquele conjunto. O servidor confere edição, mapa, corte e os requisitos da versão. A referência indisponível devolve erro em vez de escolher outra edição. Preservar as execuções e todos os arquivos citados, inclusive os pacotes v3 e v4 do acervo. A cópia fixa congela os dados e os complementos. A apresentação continua sendo a do leitor instalado.

## Histórico da etapa 15

A [série histórica de 2023 a 2026](https://business.roadrunners.run/estudo/anual/?ano=2026#historico) acrescenta quatro quadros ao Panorama e quatro CSVs. O leitor passa a 113 seções em sete capítulos. A [nota técnica](2026-12-19_serie_historica.md) e as páginas K1 a K10 do parecer v17 descrevem o recorte da edição 800.

A fila prepara `<execução>-v11.json`, com os marcadores `-v11.preparando` e `-v11.revisar`. A leitura aceita as versões v10 a v5 enquanto aguarda outra edição. O novo campo `territorio.historico` reúne a data de apuração, as referências de edição, corte e mapa, os agregados de 2023 e 2024, as distâncias do mapa de 2025 e 2026, o controle de sobreposições e os grupos acompanhados. O serviço `AnnualHistory.cfc` recalcula os quatro anos na transação de leitura da fila, mesmo que os dados de perfil e território sejam reaproveitados.

A data de encerramento da prova define o ano. O dia do corte de dezembro vale para os quatro anos. O acervo antigo reflete o momento de preparação da edição e pode incorporar revisões posteriores à data da prova. Os dois anos recentes permanecem vinculados ao mapa congelado. A preparação valida unicidade, janela, volumes e pares. Divergência mantém a última edição válida. Um painel sem grupos não impede a publicação de totais válidos. A consulta por UF, modalidade, método ou prova não demanda outra chamada ao banco. O PDF é datado e continua separado da troca automática da web.

## Histórico da etapa 14

A [análise de organizadores, circuitos e concentração](https://business.roadrunners.run/estudo/anual/?ano=2026#organizadores) acrescenta quatro quadros no Panorama e cinco CSVs. O leitor passa a 109 seções em sete capítulos. A [nota técnica](2026-12-19_organizadores_circuitos.md) e as páginas J1 a J10 do parecer v16 registram o recorte da edição 800. O fechamento e a divulgação do estudo continuam separados.

A fila grava `<execução>-v10.json`, com os marcadores `-v10.preparando` e `-v10.revisar`. Pode ler as versões v9 a v5. A v10 contém `territorio.mercado`. A cada consolidação, `AnnualMarket.cfc` usa o calendário da execução anual e consulta os vínculos disponíveis na transação de preparação. Os vínculos são recalculados mesmo quando se reaproveitam o território e o perfil. A saída acrescenta apenas códigos de agrupamento, indicadores de cobertura e vínculos de circuitos às provas, sem documentos ou textos livres de organizadores.

Uma linha por prova da janela é obrigatória, inclusive quando não há chegadas ou vínculos. Repetição de prova, associação duplicada ou referência de circuito desconhecida interrompem a preparação. A edição completa anterior segue disponível. Alterar um cadastro isolado não altera o arquivo pronto. A nova fotografia cadastral entra com a próxima consolidação. Não há nova consulta ao banco ao escolher UF, circuito, situação da etapa ou fonte no leitor.

## Histórico da etapa 13

A [evolução dos públicos por idade](https://business.roadrunners.run/estudo/anual/?ano=2026#publicos) acrescenta quatro quadros e cinco CSVs em Quem corre. O leitor passa a 105 seções em sete capítulos. A [nota técnica](2026-12-19_evolucao_publicos.md) e as páginas I1 a I10 do parecer v15 registram a edição 800, o mapa 799, a execução de idade 784 e o corte de 16/12. Esses identificadores variam com a consolidação.

O serviço grava `<execução>-v9.json`, com os marcadores `-v9.preparando` e `-v9.revisar`. Conserva a leitura de v8, v7, v6 e v5. A v9 inclui `panorama_perfil.publicos` calculado na mesma extração do perfil. A fila verifica contagens por prova e reconcilia cada célula com as três bases do Panorama, inclusive ao reaproveitar agregados. A presença de `publicos` passa a ser obrigatória para o reaproveitamento do perfil e do território. A primeira v9 da edição 800 acrescentou apenas esse campo e preservou o arquivo v8 e a saída congelada.

Na abertura da edição, `publicos.js` refaz a seleção das provas com cobertura integral, os cruzamentos, a composição por prova e a comparação de jovens. A leitura de gerações usa as séries nacionais da própria edição. Os filtros e os CSVs são locais. O PDF registra uma data e continua separado da atualização da web.

## Histórico da etapa 12

A [análise de concorrência e impacto das datas](https://business.roadrunners.run/estudo/anual/?ano=2026#impacto) acrescenta quatro quadros em Calendário e cinco CSVs. O leitor passa a 101 seções em sete capítulos. A [nota técnica](2026-12-19_concorrencia_datas.md) e as páginas H1 a H9 do parecer v14 registram a edição 800, o mapa 799 e o corte de 16/12. A versão v8 dos complementos continua em uso.

A cada abertura ou recarga, o leitor usa a última edição completa. O módulo `impacto.js` vincula os pares e os percursos do Panorama aos eventos e municípios do calendário. Confere o identificador da edição, o mapa, o corte e os IDs do par. A busca usa as datas de encerramento dos dois anos e fica limitada ao corte de cada ano. O calendário nacional é a fonte de vizinhas, inclusive com filtros de UF dos pares. Uma nova consolidação fornece os dados para recalcular os 48 cenários, as fichas e os arquivos, sem outra fila ou intervenção no notebook.

Na edição 800, os 1.611 pares têm as duas sedes identificadas. Na simulação isolada de uma edição posterior, mudar o encerramento de uma prova sem par em Maceió transferiu um par de “Só em 2026” para “Sem coincidência”. A ficha e o nome do CSV acompanharam a mudança. Os dados do catálogo ficaram intactos. A [conferência e recuperação](2026-12-19_concorrencia_datas.md#recuperacao) descreve o controle das próximas edições.

## Histórico da etapa 11

O [comparador de provas semelhantes](https://business.roadrunners.run/estudo/anual/?ano=2026#comparador) acrescenta três quadros e três exportações no Panorama, totalizando 97 seções em sete capítulos. A [nota da etapa](2026-12-19_comparador_provas.md) detalha os denominadores e as regras de amostra. Os exemplos e as páginas G1 a G9 do parecer v13 correspondem à edição 800, com o mapa 799 e o corte de 16/12.

O serviço grava `<execução>-v8.json` e usa os marcadores `-v8.preparando` e `-v8.revisar` no diretório privado. A leitura preserva a compatibilidade com v7, v6 e v5. Em cada consolidação, `AnnualTerritory.cfc` entrega em `territorio.comparador` as contagens por idade e por percurso de cada prova com chegadas em 2026. A conferência por prova e por sede ocorre antes da publicação. O reaproveitamento conjunto do perfil e do território exige o mesmo corte, mapa e fonte congelada de idades, além da presença do comparador. A apuração das ofertas e do comportamento continua em cada execução. O leitor exige que o calendário, os pares, o território e os preços sejam da mesma edição.

Na edição 800, as 7.922 provas e os 14.342 registros de percurso conferem com 6.813.461 chegadas. A primeira v8 acrescentou apenas o campo do comparador aos dados anteriores. A saída congelada e os arquivos históricos continuam intactos. A simulação digitada fica na página do leitor. O grupo de referência e os CSVs usam a edição carregada na abertura.

Em teste isolado da fila, duas chamadas para a mesma edição iniciaram uma única preparação. A leitura passou da 800 para a nova edição completa. Na execução seguinte, uma divergência proposital em uma faixa etária levou ao estado `revisar` e manteve a última edição válida. Não foram criadas consolidações de teste no catálogo. Para conferir uma troca de edição ou investigar uma falha, seguir a [rotina de conferência e recuperação](2026-12-19_comparador_provas.md#recuperacao).

## Histórico da etapa 10

A [etapa 10](2026-12-19_mercados_municipais.md) acrescenta cinco quadros e oito CSVs em [Geografia](https://business.roadrunners.run/estudo/anual/?ano=2026#mercados). A edição 800 reúne 94 seções em sete capítulos. O contrato privado v7 e a fila de consolidação da etapa 9 continuam em vigor. Para o novo recorte, o leitor já recebe todos os dados de que precisa. A integração dispensa outra consulta, tarefa agendada ou alteração do notebook.

Ao abrir uma edição, `territorio.js` entrega a `mercados.js` os eventos georreferenciados e os pares do Panorama. A identificação municipal e as referências do IBGE permanecem as da etapa 4. O leitor confere a edição e o corte, a quantidade de pares e os dois calendários de `meta.anual_r2.pares`, incluindo cadastros, coleta, provas com chegadas e volume. Os quadros usam as sedes e os denominadores dessa edição. Sem coincidência das bases, o novo bloco não é montado.

A troca de edição recalcula presença, mudanças na quantidade e na média de chegadas por prova, recorrência, portes, referências municipais e exportações. A navegação na mesma edição preserva as escolhas de consulta. Uma prova recorrente exige um par do mapa com a mesma sede identificada nos dois anos. A população de 1º de julho de 2025 é fixa.

Na simulação local da etapa 10, uma segunda edição realocou quatro cadastros sem coleta de 2025 entre duas sedes da mesma UF. A quantidade de sedes com chegadas só em 2026 e cadastro anterior mudou de 331 para 330 no leitor e no CSV filtrado. A simulação não gerou congelamento no notebook. A [nota da etapa](2026-12-19_mercados_municipais.md#recuperacao) registra os testes e o procedimento de recuperação.

## Histórico da etapa 9

A [etapa 09](2026-12-19_representatividade_percursos.md) acrescenta seis quadros e 12 CSVs ao [Panorama](https://business.roadrunners.run/estudo/anual/?ano=2026#representatividade). A edição 800 passou a ter 89 seções nos sete capítulos. O serviço prepara a versão 7 dos seis complementos no arquivo `<execução>-v7.json` e usa os marcadores `-v7.preparando` e `-v7.revisar`. Para execuções anteriores sem arquivo v7, o leitor admite os formatos v6 e v5, mostrando as seções disponíveis na edição escolhida.

A cada consolidação, `AnnualGrowth` lê o calendário da própria edição e grava `panorama_crescimento.escopo`. Cada grupo reúne modalidade original, elegibilidade ao ranking, completude da lista e IDs dentro da janela. O serviço verifica a unicidade, os cadastros, a coleta, as provas com chegadas, os volumes dos dois anos e a completude dos pares. Também confere o corte, os cadastros, as provas e as chegadas do ano de Porte. Essa apuração é refeita inclusive quando o perfil e o território podem ser reaproveitados.

O leitor calcula o peso da amostra, os critérios de comparação, as mudanças decimais e as equivalências documentadas com os dados da mesma edição. Uma nova correspondência por nome recebe automaticamente os indicadores e o efeito de sua exclusão. A revisão documental individual precisa de conferência editorial. As notas existentes só se aplicam aos dois IDs revisados. Uma alteração no cadastro após o congelamento entra no estudo quando a fonte for atualizada e a nova saída for consolidada.

Para a edição 800, a apuração acrescentou somente `escopo` ao conteúdo v6. Os arquivos anteriores e a saída congelada foram preservados. Na simulação em ambiente isolado, dois pedidos para a mesma edição geraram uma única tarefa. A edição válida ficou pronta. Uma divergência provocada na contagem de Porte da edição seguinte produziu o estado `revisar` e manteve a última edição válida em leitura. A [nota técnica](2026-12-19_representatividade_percursos.md#recuperacao) registra a cópia conferida.

## Histórico da etapa 8

A partir da edição 800, o Business produz `<execução>-v6.json`, `-v6.preparando` e `-v6.revisar`. O leitor continua aceitando arquivos completos da versão 5 para manter a edição anterior disponível durante a transição. A versão 6 exige as linhas por percurso e as regras documentadas de `panorama_perfil.mulheres`. Os seis complementos continuam vinculados ao mesmo identificador da saída consolidada. A [etapa 08](2026-12-19_transformacao_feminina.md) acrescenta cinco seções e seis CSVs em Quem corre, chegando a 83 seções nos sete capítulos.

O mapa da célula 590, revisão 3 e execução 799, atualiza os identificadores e tipos de vínculo da base da execução 791. A célula 418, revisão 18 e execução 800, referencia esse mapa. O corte continua em 16/12. Para atualizar apenas vínculos, aplicar os vínculos vigentes ao calendário de referência antes de comparar as edições, recalcular o mapa no calendário anual completo e conferir a janela, as somas e os pares por método. Para atualizar resultados, partir da nova carga versionada com seus próprios controles. Não transportar correções ou contagens históricas para outra carga sem conferência. A web lê o mapa da edição oficial, sem refazer vínculos com dados posteriores ao congelamento.

`AnnualGrowth` localiza as consultas de calendário e mapa também quando o volume de vínculos leva o início do mapa além de 64 KiB. `AnnualBehavior` usa o mesmo método. `AnnualProfile` agrega chegadas por ID, percurso e gênero durante a extração do perfil. Exige cobertura dos dois lados de cada par, igualdade dos volumes por distância e conciliação dos totais por gênero com o Panorama. Não há identificação de atletas. Quando mapa, idades e corte permitem reaproveitar o perfil, ele deve conter os dados das etapas 06, 07 e 08. A cada consolidação, mesmo com reaproveitamento, o serviço confere o perfil e consulta novamente as declarações de participação. Uma edição com outro mapa exige nova apuração.

Na simulação isolada da etapa 08, dois pedidos simultâneos produziram uma única tarefa. A primeira edição ficou pronta com 6.534 linhas por distância e 130 declarações. A variação proposital de uma contagem feminina na edição seguinte gerou o estado `revisar`, preservando a última edição válida. Os identificadores usados na simulação não foram gravados no notebook.

## Histórico da etapa 7

O arquivo completo usa `<execução>-v5.json` e os marcadores `-v5.preparando` e `-v5.revisar`. Os seis complementos e todas as séries originais continuam juntos. O [panorama das meias maratonas](2026-12-18_meias_maratonas.md) acrescenta `panorama_perfil.meias`. As cinco seções em Distâncias e ritmo, o cruzamento em Maratonas e os oito CSVs vêm da mesma edição. A 798 passou a ter 78 seções nos sete capítulos.

O perfil de 21 km reaproveita a apuração por prova e percurso. O reaproveitamento entre consolidações exige as mesmas execuções do mapa e das idades, o mesmo corte e a presença dos perfis das etapas 6 e 7. A cada nova consolidação, inclusive ao reaproveitar os perfis, o serviço consulta o cadastro de percursos sob a mesma transação de leitura. O resultado registra a data dessa consulta e compara os volumes com o calendário e o perfil nacional. A auditoria de maratonas continua sendo a da própria edição. Não há consulta de cadastro na abertura dos quadros. Divergências no processamento deixam a última edição íntegra disponível ao leitor.

A primeira carga da 798 no formato v5 acrescentou apenas o agregado de meias maratonas ao conteúdo do v4. O arquivo anterior foi preservado. Em caso de perda, recuperar o arquivo privado completo da versão 5 ou a [cópia conferida da etapa 7](2026-12-18_meias_maratonas.md#conferência-e-recuperação). O [plano de evolução](plano_evolucao_estudo_anual_2026.md) controla o estado dos itens editoriais.

## Histórico da etapa 6

A versão completa usava `<execução>-v4.json` e os marcadores `-v4.preparando` e `-v4.revisar`. O leitor exigia os seis complementos e o perfil agregado `panorama_perfil.dupla`. A [comparação por distância](2026-12-18_distancias_comparaveis.md) utiliza as chegadas de rua, os pares e as faixas etárias já apuradas. Uma divergência da dupla em relação ao mapa impede a troca da edição. O reaproveitamento de perfil e território exige também a presença desse agregado. O carregamento mantém a última edição completa da versão atual durante a preparação da próxima.

A edição 798 tem 72 seções nos sete capítulos. A carga inicial preservou o arquivo 798 da versão 3 em separado e todos os seus valores. O novo arquivo da versão 4 acrescentou apenas o perfil da dupla. As próximas edições seguem o fluxo automático. Em caso de recuperação, usar os arquivos privados da versão 4 ou a [cópia conferida da etapa 6](2026-12-18_distancias_comparaveis.md#conferência-e-recuperação). Manter as versões anteriores com os próprios nomes.

O [plano de evolução](plano_evolucao_estudo_anual_2026.md) registra itens, decisões, controles de qualidade, vínculos com estudos específicos e o histórico de cada entrega. Os números do parecer e as conferências datadas mantêm a edição de referência.

## Histórico da etapa 5

A versão completa usava `<execução>-v3.json` e os marcadores `-v3.preparando` e `-v3.revisar`. O leitor exigia os seis complementos, incluindo `precos_anual` e `comportamento_anual`, com a mesma edição. A edição 733 reúne 67 seções nos mesmos sete capítulos. As referências da edição 733 nas versões 1 e 2 continuam intactas. Na recuperação, usar o backup privado ou a [cópia conferida da etapa 5](2026-12-18_precos_recorrencia.md#conferência-e-recuperação). Não mudar o sufixo de arquivos antigos, pois faltariam os dois novos conjuntos.

## Histórico da etapa 4

Na etapa 4, o arquivo privado completo usava `<execução>-v2.json`. Os marcadores de andamento e revisão também usavam o sufixo `-v2`. O leitor exigia o território junto com os três complementos anteriores e conferia a edição e o corte. As cópias anteriores ficam preservadas. O utilitário do formato inicial gera apenas a versão anterior dos dados. Para recuperar a versão 2, usar o backup do diretório privado ou a [cópia verificada da etapa 4](2026-12-18_geografia_calendario.md#conferência-e-recuperação). A edição 733 passou a ter 60 seções em sete capítulos.

## Histórico da primeira versão de 18/12/2026 e recuperação

O Business manteve a execução 733, revisão 16, com corte em 16/12/2026. O conteúdo consolidado conservou o SHA-256 `79c1d20e797086d87d66e810a97ddea5caf6f881fd634b54ee04a807a18ab282`. A resposta do leitor preservou a saída original e os três complementos e acrescentou o estado da publicação. O recálculo integral em ambiente isolado reproduziu os indicadores da edição em cerca de 114 segundos.

- No leitor autenticado foram conferidos os 15 quadros do Panorama, as 991 provas comparáveis, o saldo de 28.942 chegadas e as 217 provas com idade completa. As rotas privadas recusaram acesso sem sessão, anos inválidos e leitura direta dos três arquivos históricos.
- Em testes isolados do serviço, duas solicitações para a mesma edição geraram uma única tarefa. Uma edição válida substituiu a anterior por inteiro. Um corte divergente manteve a última versão válida com aviso de revisão. Nenhuma edição de teste foi consolidada na base oficial.
- Na simulação de fechamento em 31/12, o leitor acompanhou a mudança para 986 provas comparáveis e 216 com idade completa. Foram conferidos os títulos, gráficos, filtros e CSVs, preservando as 53 seções em sete capítulos. O estudo de desempenho conservou sete quadros e nove exportações. Os testes incluíram telas de computador e celular.

A publicação alterou 13 arquivos do Business. O diretório `/var/backups/bqc-automatico-18122026-v1/business/` contém `manifest.json`, `baseline/`, `candidate/` e o registro de compilação. Para reverter, aguardar o fim das tarefas, comparar os hashes com o manifesto e preservar alterações posteriores. Restaurar os nove arquivos preexistentes e retirar apenas os quatro componentes novos desta publicação, `AnnualWeb`, `AnnualGrowth`, `AnnualProfile` e `AnnualMarathon`. Preservar o armazenamento privado e os arquivos de origem. Conferir novamente o leitor autenticado e o bloqueio de acesso sem sessão.

Em caso de perda do armazenamento privado, recuperar os arquivos completos a partir do backup. Para reconstituir especificamente `733.json`, o utilitário [anual_web_arquivo_733.py](../scripts/anual_web_arquivo_733.py) lê os três arquivos históricos protegidos, verifica o conteúdo e envia os bytes à saída padrão. Para conferir sem gravar, usar `python3 -B _codex/scripts/anual_web_arquivo_733.py | shasum -a 256` na raiz do Business. O resumo deve ser `c13aa10fedcdfeb0c60a66a2775fc7266c742d4585157a7679b329a01a0624fd`, idêntico ao arquivo instalado. Se for preciso restaurá-lo, gerar primeiro um arquivo temporário privado, conferir o resumo e instalar com o proprietário e as permissões acima, sem sobrescrever outra edição. O utilitário serve somente para recuperar o arquivo histórico.

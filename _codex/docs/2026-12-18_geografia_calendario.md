# Estudo anual de 2026 · Etapa 4

O Business passa de 53 para 60 seções nos mesmos sete capítulos. A publicação de 18/12/2026 usa a edição 733, com o período de 1º de janeiro a 16 de dezembro dos dois anos. A versão 6 do parecer editorial registra essa fotografia nas páginas A12 a A15. Os links e o leitor acompanham a [atualização automática](2026-12-18_atualizacao_automatica_anual.md).

## O que o leitor pode consultar

| Quadro | Comparação e exportação |
| --- | --- |
| [Crescimento regional](https://business.roadrunners.run/estudo/anual/?ano=2026#geografia-6) | Total da base, pares, saldo, mediana da variação por prova, altas, quedas e empates no Brasil, em cinco regiões e nas 27 UFs. |
| [Fichas das 27 UFs](https://business.roadrunners.run/estudo/anual/?ano=2026#geografia-7) | Mercado, cobertura, capilaridade, média, mediana, indicadores por 100 mil habitantes, perfil, distâncias, temporada e concentração. CSV individual ou de todas as UFs. |
| [Capitais e interior](https://business.roadrunners.run/estudo/anual/?ano=2026#geografia-8) | Todos os eventos e mesmas provas. Filtro de UF e desdobramento do interior entre regiões metropolitanas ou integradas e demais sedes. Porte, participação feminina e idade por grupo. |
| [Municípios](https://business.roadrunners.run/estudo/anual/?ano=2026#geografia-9) | Municípios com chegadas em ambos os anos ou só em um. Busca por nome, UF, cobertura e população. CSV das faixas e da seleção completa, inclusive as demais páginas. |
| [Datas de maior movimento](https://business.roadrunners.run/estudo/anual/?ano=2026#calendario-6) | Comparação dos fins de semana, dias da semana, feriados e meses por UF e ano. Dois arquivos CSV, por fim de semana e por dia. |
| [Provas no mesmo dia](https://business.roadrunners.run/estudo/anual/?ano=2026#calendario-7) | Outras provas na cidade ou em municípios próximos, com filtros de ano, mês, UF, município, base e raio. Exportação das coincidências com os nomes das provas. |
| [Mudanças de mês](https://business.roadrunners.run/estudo/anual/?ano=2026#calendario-8) | Permanências, entradas e saídas no mês. CSV de saldos mensais e das datas de todos os pares da seleção de UF. |

Os 11 arquivos complementares usam o corte da edição no nome. O CSV geral conserva o formato e as séries anteriores.

## Como interpretar

São chegadas, inclusive quando uma pessoa conclui mais de uma prova. Os sete novos quadros cobrem todas as modalidades do calendário anual. O quadro precedente sobre capital e interior em Geografia continua restrito às provas de rua. A comparação nas mesmas provas usa o mapa do Panorama e a sede da edição inicial. A mediana considera uma variação por prova. UFs sem pares não apresentam taxa e amostras pequenas podem depender de poucas provas.

- A cobertura de chegadas divide os cadastros com pelo menos uma chegada pelo total de cadastros. Uma coleta pode ter registros sem conclusão elegível. Os cadastros sem UF contam no Brasil. A edição 733 tem 15 em 2025 e cinco em 2026, todos sem chegadas.
- Os recortes de idade seguem as [faixas do Panorama](2026-12-18_panorama_perfil.md). Os percentuais usam todas as chegadas do grupo. Para a distância de rua, as classes são maior que zero e menor que 6 km, de 6 a menos de 11, de 11 a menos de 30 e 30 km ou mais. O restante fica separado.
- O local é o da prova. A população de julho de 2025 fornece um denominador constante nos dois anos. As taxas por 100 mil moradores medem a atividade sediada, inclusive a de visitantes. Brasília representa o DF. Fernando de Noronha entra como unidade equivalente a município.
- Um município entra na contagem de sedes com chegadas se houver resultado elegível. A ausência em um ano pode refletir o cadastro, a cobertura da coleta ou a identificação do local. Evitar inferências sobre estreia ou cancelamento.
- O dia considerado é o encerramento cadastrado. Um fim de semana incompleto fica fora do ranking. A concorrência local exige outro cadastro na mesma data e município, ou outra prova com chegadas quando essa base estiver selecionada. O cálculo de proximidade usa distância em linha reta entre sedes municipais, incluindo outras UFs. Os dois grupos podem se sobrepor. A mesma data não assegura conflito de horário ou disputa pelo mesmo público.
- A variação mensal dos pares soma o saldo de quem permaneceu, mais as chegadas de quem entrou no mês em 2026, menos as chegadas de 2025 de quem saiu. Uma mudança de mês altera a composição dos dois meses.

## Identificação municipal e fontes

O calendário congelado tem códigos de município ausentes ou conflitantes. O leitor exige correspondência única por nome e UF com a referência do IBGE, normalizando acentos, pontuação, caixa e espaços. Não há busca aproximada. Sedes sem confirmação ficam fora da consulta de vizinhança e entram como não classificadas nas análises territoriais. A UF da edição permanece preservada. Por exemplo, na 733, as 220 chegadas do evento 47128 ainda estão no Acre, sem município identificado. O [histórico de correções](2026-12-17_geografia.md) documenta o registro no exterior para a próxima carga. Não se aplicam correções posteriores diretamente a uma edição congelada.

O [gerador de municípios](../scripts/anual_ibge_2025.py) confere os resumos dos três arquivos oficiais, o total de habitantes por UF, as chaves e as coordenadas. Usa [estimativas de população do IBGE](https://ftp.ibge.gov.br/Estimativas_de_Populacao/Estimativas_2025/POP2025_20260828.ods), [composição de regiões metropolitanas e integradas de 2025](https://geoftp.ibge.gov.br/organizacao_do_territorio/estrutura_territorial/municipios_por_regioes_metropolitanas/Situacao_2020a2029/Composicao_RM_2025_v2.ods) e [Localidades do Brasil do Censo 2022](https://www.ibge.gov.br/geociencias/organizacao-do-territorio/estrutura-territorial/27385-localidades). As regiões metropolitanas e integradas excluem colares, áreas de expansão e aglomerações urbanas classificadas separadamente. Para verificar a referência na raiz do Business, usar `python3 -B _codex/scripts/anual_ibge_2025.py pasta_das_fontes | cmp - estudo/anual/municipios.js`. O navegador usa a cópia local, sem chamadas externas. Os feriados nacionais seguem os calendários do MGI de [2025](https://www.gov.br/previc/pt-br/acesso-a-informacao-1/institucional/normas/portarias-1/2025/portaria-mgi-no-9-783-de-27-de-dezembro-de-2024.pdf#page=1) e [2026](https://www.gov.br/gestao/pt-br/assuntos/noticias/2025/dezembro/confira-o-calendario-oficial-de-feriados-nacionais-e-pontos-facultativos-em-2026/). Pontos facultativos ficam de fora. As referências externas são fixas para a comparação 2025–2026.

## Atualização e contrato de dados

A consolidação habitual continua acionando `AnnualWeb`. O novo `AnnualTerritory.cfc` usa a saída de `AnnualGrowth.cfc` com o indicador de coleta e as faixas de `AnnualProfile.cfc`. Não há nova consulta a registros individuais. A mesma apuração fornece os totais por local e ano sem enviar dados pessoais de atletas. Só se reaproveitam os dois complementos juntos se o mapa, a execução de idades e o corte forem os mesmos. Os demais casos geram ambos novamente. Conferir os 24 meses, o volume das UFs, os pares, a participação feminina, as idades e as distâncias condiciona a troca de edição.

A chave adicional `territorio` contém `edicao`, `corte` e dois conjuntos indexados a partir de zero.

- `locais` contém UF, nome original e dois vetores, de 2025 e 2026. Cada vetor tem as oito contagens etárias, incluindo a faixa ausente, seguidas das cinco distâncias.
- `eventos` contém ID, data final, nome da prova, índice de local, indicador de coleta, chegadas, chegadas femininas e indicador de rua. Um perfil de local só entra uma vez por ano nas somas de `territorio.js`. O código de `concorrencia.js` usa as mesmas datas e a mesma identificação das sedes.
- `index.cfm` carrega os dois módulos, os estilos e a referência pública de municípios. `anual.js` incorpora os quadros ao sumário, à navegação e à leitura contínua. Os dados do estudo continuam privados no endpoint administrativo.

## Conferência e recuperação

Na edição 733 foram conferidos 21.482 cadastros e as contagens de idade e distância por local contra os extratos anteriores. As 640 provas comparáveis do interior somam +33.556 chegadas e as 351 das capitais, −4.614. Há 1.046 municípios com chegadas nos dois anos, 988 só em 2026 e 258 só em 2025. Ficam sem correspondência municipal 21 cadastros de 2025 (300 chegadas) e 47 de 2026 (6.550 chegadas). Das 991 provas, 274 mudaram de mês.

Testes locais com `node _codex/tests/estudo_territorio_anual.test.cjs` e no navegador verificaram a troca do corte, saldos, ausência de pares, filtros, 11 CSVs, as 53 seções preservadas e a leitura em 1.440, 390 e 320 pixels. No serviço isolado, uma nova execução válida ficou pronta. Outra, com corte divergente, manteve a anterior e sinalizou revisão. A publicação teve conferência de hashes, bloqueios de acesso, conteúdo do leitor e visualização autenticada de Geografia e Calendário.

O diretório `/var/backups/bqc-et4-18122026-v1/business/` contém o manifesto, arquivos anteriores, pacote compilado e cópia privada de `733-v2.json`. O SHA-256 desse agregado é `52b8dee6da92418309e95d476ebe871d0704f3f707ca8d4c7610e527bf9fa53d`. O `733.json` anterior segue intacto. Para reverter, aguardar o término das tarefas, conferir os hashes do manifesto, preservar alterações posteriores e restaurar os cinco arquivos anteriores. Retirar apenas os seis arquivos novos do pacote desta etapa. Preservar as duas versões dos agregados privados. Conferir a leitura administrativa, a restrição de acesso e as 53 seções da versão anterior.

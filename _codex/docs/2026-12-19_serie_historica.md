# Panorama · Série histórica de 2023 a 2026

Etapa 15 do [plano editorial](plano_evolucao_estudo_anual_2026.md#e15). Edição anual 800, mapa 799, acervo de 2023 e 2024 consultado em 19/12/2026. As páginas K1 a K10 do parecer v17 registram a edição. O leitor abre a edição completa disponível. Use os arquivos CSV para guardar outro corte.

| Item | Quadro no leitor | Pergunta |
| --- | --- | --- |
| 15.01 e 15.02 | [Série histórica](https://business.roadrunners.run/estudo/anual/?ano=2026#historico) | Quanto a coleta e o território observado mudaram junto com as chegadas? |
| 15.02 | [Gênero e distâncias](https://business.roadrunners.run/estudo/anual/?ano=2026#historico-2) | Quais tendências atravessam os três intervalos anuais? |
| 15.03 | [Painel de quatro edições](https://business.roadrunners.run/estudo/anual/?ano=2026#historico-3) | Quanto muda a leitura quando acompanhamos as mesmas provas? |
| 15.03 | [Consulta por prova](https://business.roadrunners.run/estudo/anual/?ano=2026#historico-4) | Quais edições foram ligadas e com qual grau de evidência? |

## Resultados e limites da edição 800

A janela vai de 1º de janeiro a 16 de dezembro de cada ano, inclusive, pela data de encerramento. A edição de 2026 tem resultados até 13/12 nesse corte. Dezembro é parcial nos quatro períodos. O intervalo inclui o dia adicional de fevereiro de 2024. O plano começa em 2023. Um quinto ano não passou pela mesma conferência.

| Ano | Cadastros | Com coleta | Cobertura | Com chegadas | Chegadas | Mediana por prova | Sedes IBGE | Provas com chegadas sem sede confirmada |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2023 | 4.585 | 1.313 | 28,64% | 1.303 | 1.442.631 | 492 | 419 | 0 |
| 2024 | 5.977 | 3.146 | 52,64% | 3.144 | 3.157.867 | 470 | 870 | 1 |
| 2025 | 9.061 | 4.987 | 55,04% | 4.985 | 5.146.648 | 473 | 1.304 | 2 |
| 2026 | 12.421 | 7.969 | 64,16% | 7.922 | 6.813.461 | 408 | 2.034 | 23 |

O volume registrado cresceu 372,29% entre os extremos, enquanto a parcela do calendário com coleta aumentou 35,52 pontos percentuais. A expansão do cadastro, a coleta e as mudanças de público se misturam. Não é possível inferir a taxa de crescimento do mercado brasileiro ou o número de pessoas distintas a partir dessa variação.

| Ano | Chegadas femininas | % do total | Rua com distância válida | 5 km | 10 km | 21 km | 42 km |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2023 | 701.852 | 48,65% | 1.423.137 | 44,65% | 22,43% | 9,68% | 2,25% |
| 2024 | 1.604.008 | 50,79% | 3.093.003 | 50,21% | 19,70% | 7,25% | 1,43% |
| 2025 | 2.722.378 | 52,90% | 5.104.075 | 54,09% | 17,85% | 6,61% | 1,17% |
| 2026 | 3.704.101 | 54,36% | 6.747.479 | 56,94% | 14,95% | 6,06% | 1,18% |

Na base anual, a participação feminina cresceu nos três intervalos. Nas mesmas provas, passou de 46,83% para 49,21%, com queda em 2025. Os 5 km ganharam 12,29 pontos na base anual e perderam 1,23 no painel. Os 21 km perderam 3,62 pontos na base e ganharam 3,58 no painel. As variações usam valores sem arredondamento. O desenho dos percursos e a composição do calendário limitam interpretações sobre preferência individual.

## Como reconstruir a série

1. Usar o [calendário e os critérios da carga anual](../sql/2026-12-17_preparar_estudo_anual.sql). Os dois portais compartilham os registros de provas e resultados. Não somar extratos dos portais, totais anuais fechados de outros estudos ou resumos de atletas. A série P03 anterior usava outros critérios. Nesta série a unidade do calendário é o evento ativo no Brasil. Todas as modalidades entram, com opção de análise apenas de rua. Não se exige classificação em ranking, idade, tempo válido ou coleta completa.
2. Para 2023 e 2024, consultar `public.tb_evento_corridas`, `public.tb_agrega_eventos` e `public.tb_resultados` na preparação de cada edição. Para 2025 e 2026, usar `calendario_pr` e `mapa` da consulta congelada, com revisões de reservas, vínculos e resultados aplicadas naquela edição. A reconstrução de 2023 e 2024 reflete o acervo consultado na preparação. Não houve a mesma revisão editorial caso a caso dos dois anos mais recentes. A fonte disponível permite comparar as quatro janelas com essa ressalva.
3. Um evento com qualquer linha de resultado tem coleta. Para cada chegada, exigir `homologado`, `concluinte` e `status_final=0`. Cada chegada conta uma vez, inclusive se a mesma pessoa participou de outras provas. A proporção feminina divide as chegadas de sexo F por todas as chegadas da seleção. As quatro distâncias dividem as chegadas na faixa pelo total de rua com percurso positivo. Considerar o quilômetro inteiro, de 21 inclusive até menos de 22 para a faixa dos 21 km, por exemplo. A faixa dos 42 km não equivale ao recorte de maratonas certificadas.
4. Contar cada município com alguma chegada uma vez por ano pela [referência comum](../../estudo/anual/municipios.js), combinando UF e nome normalizado como em [Geografia](2026-12-18_geografia_calendario.md). Uma sede sem correspondência fica fora do indicador de municípios e preserva suas chegadas nos totais.

## Conferência de fichas repetidas no acervo

A [consulta histórica](../../estudo/includes/AnnualHistory.cfc) considera provas no mesmo dia e UF. Na triagem, selecionar peitos positivos múltiplos de 19, percurso e tempo positivos e sexo F ou M. Pelo menos três peitos distintos com os demais campos iguais levam o par à conferência de todas as chegadas elegíveis. O segundo passo exige correspondência individual e única de peito, percurso, tempo total, sexo e nome aparado em maiúsculas. Exigir ao menos dez correspondências e metade do menor volume. A triagem não garante a identificação de toda duplicidade.

Somente a bijeção integral e sem outros pares conflitantes permite contar as duas fichas uma vez. Preservar a que tiver agrupamento positivo se apenas uma tiver vínculo. Em empate, usar o menor ID. Isso resolve a contagem no estudo. A escolha não atesta a exatidão dos metadados da prova. Nenhuma ficha ou resultado de origem foi alterado. As demais coincidências permanecem nos totais, fora do painel, e requerem revisão antes de qualquer desconto adicional.

| Ano | Cadastros antes da triagem | Chegadas antes da triagem | Cópias integrais | Chegadas nas cópias | Pares a conferir | Coincidências nesses pares |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2023 | 4.596 | 1.447.495 | 11 | 4.864 | 14 | 35.000 |
| 2024 | 6.003 | 3.174.046 | 26 | 16.179 | 7 | 8.692 |

## As mesmas provas nos quatro anos

O painel exige um evento por ano no calendário inteiro para a mesma sede, UF, modalidade e chave. As quatro edições precisam ter chegadas até o corte e o par 2025–2026 deve constar no mapa anual. Admitir até 90 dias de diferença em relação ao aniversário da edição anterior. Quando reconhecidos, os ordinais de edição devem avançar de acordo com os anos. Excluir chaves de circuito. Uma etapa pode pertencer a um circuito se for identificável individualmente.

A primeira opção usa o mesmo agrupamento cadastrado nos quatro anos. A alternativa exige o mesmo nome normalizado com ao menos três palavras e 15 caracteres, sem chaves positivas conflitantes. A rotina retira o ano, o ordinal inicial ou a expressão numérica de edição, padroniza acentos e espaços e preserva o número de etapa. O vínculo cadastrado prevalece sobre o nome. As ligações por nome são estimativas. Os filtros permitem separar os dois métodos.

| Amostra | Provas | Chegadas 2023 | 2024 | 2025 | 2026 | 2025 a 2026 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Vínculo cadastrado | 31 | 142.643 | 190.507 | 230.836 | 242.330 | +4,98% |
| Nome normalizado | 106 | 214.937 | 278.259 | 314.608 | 305.519 | −2,89% |
| Painel completo | 137 | 357.580 | 468.766 | 545.444 | 547.849 | +0,44% |

Em 2026 o painel cobre 68 sedes, 1,73% das provas com chegadas e 8,04% das chegadas. A mediana é de 1.689 chegadas, ante 408 na base anual. Todas as 15 provas do painel com chegadas na faixa dos 42 km em 2026 pertencem ao grupo com vínculo cadastrado. Elas reúnem 38.608 das 79.614 chegadas da faixa. A composição ajuda a entender por que os dois métodos podem mostrar tendências diferentes.

Entre 2025 e 2026, 68 dessas provas cresceram, 68 recuaram e uma manteve o volume. O saldo é de 2.405 chegadas. A exigência de quatro anos com resultados favorece provas recorrentes e bem documentadas. O painel não substitui o [comparativo de dois anos](https://business.roadrunners.run/estudo/anual/?ano=2026#panorama-3) nem representa uma amostra aleatória do calendário.


## Atualização e contrato de dados

A [fila do estudo anual](2026-12-18_atualizacao_automatica_anual.md) usa [AnnualWeb.cfc](../../estudo/includes/AnnualWeb.cfc) e [AnnualHistory.cfc](../../estudo/includes/AnnualHistory.cfc). A leitura roda na mesma transação das demais consultas, com o papel `estudo_reader`. Mesmo quando a edição reaproveita perfil, território e mapa, a série é reconstruída. Ao abrir ou recarregar o leitor, a equipe recebe a última edição integralmente preparada. Alterar um cadastro sem consolidar uma nova edição não atualiza a fotografia existente. O parecer PDF é uma versão datada.

A v11 acrescenta apenas `territorio.historico`. Os demais campos foram comparados integralmente com a v10.

- `edicao`, `pareamento`, `corte` e `apurado` registram as referências. O último campo é a data da apuração dos dois anos antigos.
- `anteriores` contém uma linha por evento de 2023 ou 2024 na janela. Na ordem, ID, data final, título, UF, sede, indicador de coleta, chegadas, chegadas femininas, indicador de rua, volumes nos 5, 10, 21 e 42 km e total de rua com distância válida. `recentes` usa o ID e as cinco últimas medidas da mesma sequência, na ordem de `territorio.eventos`. Nenhum identificador de atleta ou chave individual de comparação sai da consulta.
- `painel` contém quatro IDs por grupo, em ordem cronológica. `vinculados` identifica pelo ID de 2026 o subconjunto por vínculo cadastrado. `revisao` registra por ano as quatro últimas colunas da tabela de conferência de fichas.
- [historico.js](../../estudo/anual/historico.js) e [historico.css](../../estudo/anual/historico.css) integram o Panorama por [territorio.js](../../estudo/anual/territorio.js), [anual.js](../../estudo/anual/anual.js) e [index.cfm](../../estudo/anual/index.cfm). Os arquivos `anual-<corte>-historico-<tema>-<edição>.csv` usam os filtros locais. Na edição 800, `serie` e `perfil` têm quatro linhas de dados cada, `painel` tem oito e `provas` tem 548 antes dos filtros. A exportação contém todas as páginas da seleção.

## Publicação e recuperação

- Os [sete testes da etapa](../tests/estudo_historico_anual.test.cjs) e os 38 testes de `node --test _codex/tests/estudo*.test.cjs` passaram. A conferência independente reproduziu as contagens brutas de 2023 e 2024 e a seleção dos 58 pares. A verificação das 32.044 linhas conciliou o perfil de distâncias dos dois anos recentes com os indicadores anteriores. Os 137 grupos têm 548 IDs distintos.
- Na simulação isolada, a tarefa 915100 recompôs a série apesar de o painel e o acervo anterior terem sido esvaziados na cópia de teste. Duas chamadas abriram uma tarefa. A injeção de ID repetido em 915101 bloqueou o arquivo e manteve 915100 em leitura com aviso de revisão. Nenhuma execução simulada foi gravada no estudo oficial.
- Conferidos em 1.440, 390 e 320 px o sumário, os filtros, a busca, a paginação e a navegação. Verificados o formato anterior, a edição simulada, as quatro exportações e a preservação das 109 seções e do CSV geral. A equipe passa a ter 113 seções em sete capítulos.
- Publicação de 19/12/2026. Sete arquivos conferidos com 51 dependências. O leitor autenticado exibiu os quatro quadros e os valores da edição 800. Mantidos os bloqueios sem sessão (401), de ano inválido (400) e de fontes históricas privadas (404). Os recursos versionados responderam 200. O arquivo privado `800-v11.json`, modo 0600, tem SHA-256 `ffaf44825358d1e0e8b03a0ad68b1d44c818726fdfc59c76b6d3cdfafde659e1`. A saída consolidada manteve `c9f8455227d2198e4d669c1c86d93d0bc43be9fd28e7d734c3ac2cd99ca1c1a0`.
- O parecer v17 tem 127 páginas, com as 117 anteriores preservadas. SHA-256 `aa0132167ba0f3b591aa7f4eeb5d7959e556a6ac82bd331b72ca306bfd9d42c8`.

Para reverter, aguardar as tarefas da fila e conferir o manifesto e as versões no backup `/var/backups/bqc-et15-19122026-v1/business/`. Preservar alterações posteriores. Restaurar `estudo/includes/AnnualWeb.cfc` e `estudo/anual/{anual.js,territorio.js,index.cfm}`. Retirar apenas os três arquivos novos, `estudo/includes/AnnualHistory.cfc` e `estudo/anual/{historico.js,historico.css}`. Preservar as versões privadas e os dados congelados. Conferir novamente a leitura autenticada e os bloqueios de acesso.


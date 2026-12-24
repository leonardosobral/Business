# O Brasil que Corre Provas 2026 · Concorrência e impacto das datas

[Etapa 12 do plano](plano_evolucao_estudo_anual_2026.md#e12) · [Calendário no Business](https://business.roadrunners.run/estudo/anual/?ano=2026#impacto) · [Atualização automática](2026-12-18_atualizacao_automatica_anual.md)

Referência de 19/12/2026, edição 800, mapa 799. A comparação abrange 1º de janeiro a 16 de dezembro de 2025 e de 2026. Dezembro é parcial. O parecer v14 registra os resultados nas páginas H1 a H9. O leitor web acompanha o corte consolidado mais recente.

**Das 123 provas que passaram a dividir a data e o município com outra prova com chegadas, 74 perderam volume e 49 cresceram.** A mediana foi −3,70%, com metade das variações entre −23,32% e +20,52%. Onze provas que partiram de 5.000 chegadas ou mais responderam por 16.820 das 21.205 chegadas perdidas no saldo do grupo. A leitura muda com o porte, o critério de vizinhança e a cobertura. O resultado indica situações a investigar antes de decidir uma data. Ele não permite atribuir as perdas à concorrência.

## 12.01 · As mesmas provas nos dois anos

O [quadro dos quatro grupos](https://business.roadrunners.run/estudo/anual/?ano=2026#impacto) começa pelas provas que têm resultados nos dois anos, pareadas no [Panorama](2026-12-19_representatividade_percursos.md). Cada edição procura outro ID na data de encerramento cadastrada e no município daquela edição. O próprio ID fica fora. Cada par entra uma vez no grupo correspondente, independentemente de quantas provas coincidiram. Uma prova pode ser vizinha de vários pares.

| Coincidência | Pares | Em 2025 | Em 2026 | Saldo | Variação conjunta | 1º quartil | Mediana | 3º quartil | Quedas | Estáveis | Altas |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sem coincidência | 1.216 | 1.368.641 | 1.465.147 | 96.506 | +7,05% | −11,30% | +6,55% | +28,24% | 492 | 5 | 719 |
| Apenas em 2026 | 123 | 289.254 | 268.049 | −21.205 | −7,33% | −23,32% | −3,70% | +20,52% | 74 | 0 | 49 |
| Apenas em 2025 | 66 | 146.298 | 141.186 | −5.112 | −3,49% | −16,39% | −1,77% | +19,61% | 34 | 0 | 32 |
| Nos dois anos | 206 | 721.850 | 707.148 | −14.702 | −2,04% | −17,05% | −3,21% | +12,42% | 117 | 1 | 88 |

Os quatro grupos reúnem 1.611 pares, com 2.526.043 chegadas em 2025 e 2.581.530 em 2026. O saldo é +55.487 e o crescimento conjunto é +2,20%. A mediana das taxas individuais é +3,97%. No grupo que passou a coincidir, 60,16% das provas perderam volume. No grupo sem coincidência, foram 40,46%.

- Para cada par, o saldo é a diferença entre as chegadas de 2026 e 2025. A variação individual divide essa diferença pelo volume inicial. A mediana dá o mesmo peso a cada prova. A taxa conjunta usa os totais anuais dos mesmos pares.
- Os quartis usam interpolação linear na posição `(n − 1) × p` da série ordenada a partir de zero, antes do arredondamento.
- Nos quadros agrupados e CSVs, menos de cinco pares suprimem taxas e quartis. Grupos de cinco a 19 recebem aviso de amostra pequena. A ficha individual conserva os valores observados.
- Cada chegada é uma participação. A mesma pessoa pode concluir várias provas. Os cadastros não fornecem uma contagem de concorrentes diretos.

## 12.02 · Quanto a conclusão depende do cenário?

Na [matriz de datas e raios](https://business.roadrunners.run/estudo/anual/?ano=2026#impacto-2), a seleção de uma célula aplica o local e a janela aos quatro quadros. Trocar o grupo destacado na matriz altera a leitura das células. O cenário inicial cobre todas as modalidades com chegadas.

As distâncias usam a [referência municipal da etapa 4](2026-12-18_geografia_calendario.md). A opção de município exige a mesma chave. Os raios de 25, 50 e 100 km incluem o próprio município e outras UFs, com os extremos incluídos. O cálculo é em linha reta entre sedes municipais pela fórmula de haversine, com raio terrestre de 6.371 km. Os pontos representam as sedes, sem informação sobre o deslocamento até a largada. A UF e os filtros de perfil limitam os pares analisados. A busca pelas demais provas continua nacional.

- **Mesmo dia.** Exige a mesma data de encerramento.
- **Fim de semana.** Cada edição precisa terminar no sábado ou no domingo. A busca cobre os dois dias desse fim de semana, integralmente dentro do corte. Há 1.522 pares elegíveis. Os outros 89 ficam fora da comparação.
- **±7 e ±14 dias.** A busca inclui o próprio dia e os extremos antes e depois dele, respeitando 1º de janeiro e o corte de cada ano. A opção de dias disponíveis sinaliza pares com janelas incompletas. Exigir janelas completas nos dois anos deixa 1.556 pares em ±7 dias e 1.490 em ±14 dias.

### Pares com coincidência só em 2026, entre provas com chegadas

| Raio e intervalo | Pares | Em 2025 | Em 2026 | Saldo | Variação conjunta | 1º quartil | Mediana | 3º quartil | Quedas | Estáveis | Altas |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Mesmo município · dia | 123 | 289.254 | 268.049 | −21.205 | −7,33% | −23,32% | −3,70% | +20,52% | 74 | 0 | 49 |
| Mesmo município · fim de semana | 149 | 275.277 | 256.464 | −18.813 | −6,83% | −21,26% | −4,46% | +16,95% | 89 | 1 | 59 |
| Mesmo município · ±7 dias | 172 | 178.622 | 184.656 | 6.034 | +3,38% | −13,18% | +5,14% | +25,55% | 71 | 1 | 100 |
| Mesmo município · ±14 dias | 160 | 135.753 | 139.890 | 4.137 | +3,05% | −11,91% | +6,25% | +28,14% | 64 | 2 | 94 |
| 25 km · dia | 210 | 348.962 | 326.742 | −22.220 | −6,37% | −19,43% | −1,98% | +22,03% | 112 | 0 | 98 |
| 25 km · fim de semana | 234 | 412.698 | 408.234 | −4.464 | −1,08% | −18,67% | −2,24% | +20,43% | 124 | 1 | 109 |
| 25 km · ±7 dias | 217 | 182.193 | 194.199 | 12.006 | +6,59% | −14,24% | +6,42% | +29,18% | 89 | 0 | 128 |
| 25 km · ±14 dias | 166 | 124.972 | 130.117 | 5.145 | +4,12% | −13,26% | +6,31% | +26,42% | 68 | 0 | 98 |
| 50 km · dia | 276 | 377.453 | 374.566 | −2.887 | −0,76% | −14,15% | +2,10% | +27,00% | 130 | 0 | 146 |
| 50 km · fim de semana | 265 | 423.756 | 432.927 | 9.171 | +2,16% | −13,15% | +3,13% | +23,51% | 119 | 1 | 145 |
| 50 km · ±7 dias | 177 | 134.781 | 147.311 | 12.530 | +9,30% | −9,26% | +11,41% | +28,21% | 64 | 1 | 112 |
| 50 km · ±14 dias | 121 | 72.149 | 80.084 | 7.935 | +11,00% | −5,30% | +14,12% | +29,18% | 35 | 1 | 85 |
| 100 km · dia | 274 | 379.582 | 383.994 | 4.412 | +1,16% | −15,98% | +0,11% | +21,44% | 136 | 0 | 138 |
| 100 km · fim de semana | 200 | 316.703 | 321.747 | 5.044 | +1,59% | −15,52% | +4,26% | +21,19% | 89 | 0 | 111 |
| 100 km · ±7 dias | 93 | 56.438 | 62.680 | 6.242 | +11,06% | −6,15% | +13,13% | +30,08% | 30 | 1 | 62 |
| 100 km · ±14 dias | 46 | 21.043 | 23.596 | 2.553 | +12,13% | −5,38% | +15,86% | +33,56% | 13 | 0 | 33 |

Com sete dias de margem na mesma cidade, entram 172 pares no grupo e a mediana passa a +5,14%. Ampliar a área ou o período também pode reduzir o grupo. Uma prova que passa a ter uma coincidência em 2025 pode sair de “Só em 2026” e ir para “Nos dois anos”. Os cenários se sobrepõem. Cada um descreve uma seleção diferente.

## 12.03 · Cobertura, porte e semelhança de público

| Ano | Cadastros | Com chegadas | Cobertura de chegadas | Cadastros localizados | Com chegadas localizados |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2025 | 9.061 | 4.985 | 55,02% | 9.040 | 4.983 |
| 2026 | 12.421 | 7.922 | 63,78% | 12.374 | 7.899 |

Os 1.611 pares têm as duas sedes identificadas. A busca de vizinhas deixa de fora 21 cadastros de 2025 e 47 de 2026 sem município confirmado, incluindo duas e 23 provas com chegadas, respectivamente. Nesta edição, todas as sedes resolvidas têm coordenadas. A ausência de resultados pode refletir falta de coleta. Uma coincidência nova pode aparecer com a melhora de cobertura.

### O que muda ao incluir todos os cadastros

| Coincidência | Pares | Em 2025 | Em 2026 | Saldo | Variação conjunta | 1º quartil | Mediana | 3º quartil | Quedas | Estáveis | Altas |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sem coincidência | 1.114 | 1.099.052 | 1.187.986 | 88.934 | +8,09% | −11,27% | +6,90% | +29,10% | 453 | 5 | 656 |
| Apenas em 2026 | 139 | 313.428 | 306.942 | −6.486 | −2,07% | −22,68% | −2,92% | +16,80% | 78 | 0 | 61 |
| Apenas em 2025 | 93 | 210.483 | 223.456 | 12.973 | +6,16% | −13,14% | +6,52% | +22,37% | 35 | 0 | 58 |
| Nos dois anos | 265 | 903.080 | 863.146 | −39.934 | −4,42% | −17,39% | −3,23% | +16,64% | 151 | 1 | 113 |

No grupo com coincidência só em 2025, a mediana passa de −1,77% para +6,52%. Dos 66 pares originais, 44 permanecem e 22 passam a ter coincidência nos dois anos. Entram outros 49, totalizando 93. A mudança vem da composição do grupo.

| Chegadas / cadastros | Sem coincidência | Apenas em 2026 | Apenas em 2025 | Nos dois anos |
| --- | ---: | ---: | ---: | ---: |
| Sem coincidência | 1.114 | 45 | 49 | 8 |
| Apenas em 2026 | 0 | 94 | 0 | 29 |
| Apenas em 2025 | 0 | 0 | 44 | 22 |
| Nos dois anos | 0 | 0 | 0 | 206 |

### Proximidade na participação feminina

O terceiro critério exige outra prova com chegadas e diferença absoluta de até 10 pontos percentuais na participação feminina naquele ano. O cálculo compara as frações antes do arredondamento, inclusive no limite. A escolha editorial permite examinar uma dimensão disponível para todas as provas com chegadas nos dois anos. Essa semelhança agregada não comprova identidade de pessoas, idade, renda, objetivos ou interesse em uma distância.

| Coincidência | Pares | Em 2025 | Em 2026 | Saldo | Variação conjunta | 1º quartil | Mediana | 3º quartil | Quedas | Estáveis | Altas |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sem coincidência | 1.328 | 1.654.907 | 1.751.062 | 96.155 | +5,81% | −11,91% | +5,89% | +27,65% | 559 | 5 | 764 |
| Apenas em 2026 | 113 | 296.025 | 277.793 | −18.232 | −6,16% | −16,60% | −4,08% | +12,42% | 69 | 0 | 44 |
| Apenas em 2025 | 61 | 128.755 | 123.112 | −5.643 | −4,38% | −15,93% | −1,27% | +24,39% | 31 | 0 | 30 |
| Nos dois anos | 109 | 446.356 | 429.563 | −16.793 | −3,76% | −20,63% | −2,43% | +11,68% | 58 | 1 | 50 |

### Perfil das provas analisadas

O [quadro de recortes](https://business.roadrunners.run/estudo/anual/?ano=2026#impacto-3) permite combinar porte inicial, mês de encerramento de 2026, mudança de mês e presença de distâncias em 2026. O recorte abaixo usa o mesmo município e dia com chegadas e destaca as provas que passaram a coincidir.

| Recorte | Pares | Em 2025 | Em 2026 | Saldo | Variação conjunta | 1º quartil | Mediana | 3º quartil | Quedas | Estáveis | Altas |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 a 99 | 0 | 0 | 0 | 0 | — | — | — | — | 0 | 0 | 0 |
| 100 a 499 | 22 | 5.859 | 6.237 | 378 | +6,45% | −20,18% | +4,76% | +30,23% | 10 | 0 | 12 |
| 500 a 999 | 26 | 19.160 | 19.227 | 67 | +0,35% | −19,28% | −5,83% | +21,64% | 15 | 0 | 11 |
| 1.000 a 4.999 | 64 | 147.179 | 142.349 | −4.830 | −3,28% | −21,84% | −3,87% | +17,22% | 42 | 0 | 22 |
| 5.000 ou mais | 11 | 117.056 | 100.236 | −16.820 | −14,37% | −29,86% | −15,54% | +3,32% | 7 | 0 | 4 |
| Mesmo mês | 82 | 189.657 | 183.769 | −5.888 | −3,10% | −20,97% | −3,45% | +21,64% | 46 | 0 | 36 |
| Outro mês | 41 | 99.597 | 84.280 | −15.317 | −15,38% | −27,18% | −5,66% | +8,55% | 28 | 0 | 13 |

Entre 500 e 999 chegadas, houve queda em 15 das 26 provas. O saldo permaneceu positivo em 67 chegadas porque algumas altas compensaram as perdas. A mudança de mês também merece atenção. As 41 provas que mudaram de mês somaram −15.317 chegadas. Mesmo um deslocamento de poucos dias pode levar a outro mês.

O filtro de 5 km considera percursos com chegadas de 5 até menos de 6 km. A mesma regra se aplica a 10, 21 e 42 km. Cada prova tem um voto na mediana da faixa e a variação usa a prova inteira. As linhas podem se sobrepor. Entre as 123 provas que passaram a coincidir, 100 tiveram 5 km, 82 tiveram 10 km, 14 tiveram 21 km e uma teve 42 km. “Outra distância” inclui qualquer percurso fora das quatro faixas. “Sem as quatro principais” exige ausência de todas elas.

## 12.04 · Aplicação no planejamento

Na [consulta por prova](https://business.roadrunners.run/estudo/anual/?ano=2026#impacto-4), pesquisar o ID de uma das edições, nome ou município. A ficha identifica as duas edições e as demais provas encontradas. Exibe até 12 registros de vizinhança e permite baixar todos. Valores de dias negativos indicam eventos anteriores e os positivos, posteriores.

Em Vitória, duas provas do mesmo circuito passaram a coincidir na cidade, com trajetórias opostas.

| Prova | IDs 2025 e 2026 | Encerramento de 2026 | Outra prova | Chegadas | Variação |
| --- | --- | --- | --- | ---: | ---: |
| Shopping Vitória I | 26490 e 37275 | 17/05 | Desafio Energia Petrobras | 904 → 1.404 | +55,31% |
| Shopping Vitória II | 26468 e 38494 | 15/11 | Corrida da Maior Torcida | 1.314 → 1.004 | −23,59% |

Antes de propor uma troca, conferir horários, capacidade, deslocamento, perfil dos inscritos, divulgação, preços, inscrições e alterações de percurso. Comparar a data exata com o fim de semana e os raios próximos. Para avaliar se há concorrência, confirmar também a realização dos eventos entre os cadastros sem resultados.

**Revisão cadastral pendente.** A consulta assinala outros IDs no mesmo dia e sede com iguais totais de chegadas e chegadas femininas. Em 2026 aparecem Araranguá em 15/03 (39939 e 59634, 389 chegadas e 182 femininas) e Campina Grande em 16/08 (42194 e 46401, 2.949 chegadas e 1.608 femininas). Os sinais pedem conferência da organização e dos percursos. Mantivemos todos os registros. Numa simulação separada, desconsiderar apenas essas duas coincidências reduz o grupo de 123 para 121. A mediana permanece em −3,70% com duas casas decimais.

**Produto V05.** A recomendação é testar com organizadores a comparação de duas datas futuras por município e percurso. Conferir quais conflitos aparecem após confirmar horários e quais alertas levam a uma mudança na operação. Registrar se o organizador volta para uma segunda decisão. Uma integração ao calendário do Road Runners depende dessa validação e de uma fonte atualizada de confirmações. A etapa 12 se limita ao histórico do Business.

## Atualização e arquivos

A [consolidação anual](2026-12-18_atualizacao_automatica_anual.md) já reúne as fontes necessárias. O leitor usa a mesma edição de `territorio.eventos`, `territorio.locais` e `panorama_crescimento.pares`. A lista de percursos vem de `km` em cada par. O código confere a execução, o mapa, o corte e os IDs dos pares e reconstrói as referências ao carregar outra edição. A análise usa a data de cada evento. Os dias são inteiros em UTC e a busca fica dentro do respectivo ano.

O arquivo `estudo/anual/impacto.js` usa os dados territoriais de `territorio.js` e o cálculo de distância de `concorrencia.js`. O estilo fica em `impacto.css`. A ordem do capítulo e o carregamento passam por `anual.js` e `index.cfm`. As 97 seções anteriores continuam disponíveis. O estudo passa a 101 seções nos mesmos sete capítulos. O contrato v8, a fila, o notebook e a tabela de resultados permanecem como estavam.

| CSV | Conteúdo e conferência na edição 800 |
| --- | --- |
| Grupos | Quatro linhas com contagens, totais, saldo, distribuição, alertas e janelas parciais. |
| Cenários | 192 linhas, uma por grupo em cada uma das 48 combinações de quatro locais, quatro janelas e três bases. |
| Perfis | 100 linhas com quatro grupos em cada faixa de porte, mês, mudança de mês e presença de distâncias. |
| Pares | Todas as provas da seleção, com IDs, nomes, sedes, datas e volume. A referência inicial tem 1.611 linhas e o filtro “Só em 2026” tem 123. |
| Outras provas | IDs e indicadores das vizinhas da ficha atual. Um ano sem vizinha tem uma linha de ausência, com ID da outra prova vazio. |

O corte e a edição acompanham o nome dos arquivos. Dentro de cada arquivo constam os filtros e a ressalva sobre interpretação causal. O CSV geral mantém a estrutura anterior.

<a id="recuperacao"></a>
## Conferência e recuperação

1. Após uma nova consolidação, recarregar o leitor autenticado e confirmar edição, mapa e corte. Conferir que os quatro grupos somam os pares elegíveis e o saldo combinado. Repetir com os três critérios de vizinhança. Mantidos os demais filtros, o número de vizinhas por alvo deve satisfazer cadastros ≥ com chegadas ≥ participação feminina próxima.
2. Conferir os dias limites, o sábado e domingo completos, a quantidade de janelas parciais e as duas datas na ficha individual. Confrontar o CSV de pares com o de grupos e repetir o teste em uma UF de fronteira. Os totais da edição 800 são referências históricas. Se a edição ficar em revisão, seguir a [rotina da fila anual](2026-12-18_atualizacao_automatica_anual.md).
3. Em caso de reversão da interface, conferir a versão atual e os hashes do manifesto em `/var/backups/bqc-et12-19122026-v1/business/`. Se os arquivos ainda forem os publicados na etapa 12, restaurar juntos os quatro arquivos anteriores de `baseline/estudo/anual/`, começando pelo carregador `index.cfm`. Retirar somente os novos `impacto.js` e `impacto.css` se os hashes ainda coincidirem. Preservar os complementos privados e as edições do notebook. Havendo publicação posterior, reconciliar as diferenças antes de restaurar. Conferir as 97 seções anteriores e os controles de acesso.

### Evidências de 19/12/2026

- Os seis testes de `node --test _codex/tests/estudo_impacto_datas_anual.test.cjs` e a suíte anual de 16 testes passaram. Foram verificados os limites exatos de distância, janelas, perfis femininos, mudança de sede, ausência de município, exclusão do próprio ID, virada de ano, grupos vazios e interpolação.
- A apuração independente em Python coincidiu com a implementação nos 48 cenários, incluindo o recálculo sem janelas truncadas. Foram conferidas 76.260 combinações de par e cenário e 101.713 relações entre edições e outros eventos até 100 km e ±14 dias.
- Em 1.440, 390 e 320 pixels, foram conferidos os filtros, a matriz, a busca por nome e ID, os grupos com um e nenhum par, a navegação e as exportações. A comparação preservou as 97 seções e o CSV geral da etapa 11. Em teste isolado com outra edição, trocar o encerramento do ID 41604 de 02/05 para 04/05 reclassificou o par 23857 e 34838 em Maceió. A ficha, os grupos e o CSV acompanharam a mudança. Nenhuma consolidação fictícia entrou no catálogo.
- O Business confirmou os seis arquivos publicados e 44 dependências. A edição 800 estava pronta com 137 séries, 835 comparações e seis complementos, sem mudança nos dados da etapa 11. O leitor autenticado exibiu os quatro quadros e os valores conferidos. Os testes sem autenticação retornaram 401 para o leitor e os dados, 400 para ano inválido e 404 para os antigos caminhos restritos.
- O parecer v14 contém 97 páginas, incluindo as 88 anteriores. SHA-256 `d65d472a7160ef534e0515b6d5d2c3c627984b0f1a271f96454f7e84fe434c26`.

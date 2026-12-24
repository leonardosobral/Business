# O Brasil que Corre Provas 2026 · Comparador de provas semelhantes

[Etapa 11 do plano](plano_evolucao_estudo_anual_2026.md#e11) · [Panorama no Business](https://business.roadrunners.run/estudo/anual/?ano=2026#comparador) · [Atualização automática](2026-12-18_atualizacao_automatica_anual.md)

Publicada em 19/12/2026. A edição 800 usa o mapa 799 e o período de 1º de janeiro a 16 de dezembro em 2025 e 2026. O parecer v13 registra o corte nas páginas G1 a G9 e conserva as 79 páginas anteriores. Os links abrem a última edição completa do leitor interno.

**Uma prova que cresceu 15% ficou acima da mediana das semelhantes?** Na simulação nacional de 800 para 920 chegadas, sim. Entre os 343 pares com 500 a 999 chegadas em 2025, 216 cresceram menos de 15%. Para saber se 920 chegadas representam um volume alto hoje, a referência muda para as 1.669 provas desse porte em 2026.

## 11.01 · Seleção da prova

No [primeiro quadro](https://business.roadrunners.run/estudo/anual/?ano=2026#comparador), o organizador pode procurar uma das 7.922 provas com chegadas pelo nome, cidade, UF ou ID. A seleção sugere a modalidade, UF, capital ou interior, faixa populacional e portes da prova. O próprio ID de 2026 fica fora das referências de perfil e crescimento. Uma simulação exige as chegadas de 2026, aceita valores adicionais e mantém todas as provas elegíveis na referência. Os valores digitados ficam na página.

Os filtros de região, UF, tipo de sede, população, mês de encerramento, modalidade e distâncias descrevem a edição de 2026. O interior inclui os municípios de regiões metropolitanas e Ride fora das capitais. A divisão e a estimativa populacional do IBGE de julho de 2025 seguem [Geografia](2026-12-19_mercados_municipais.md). A sede identifica o local da prova. A base permite observar chegadas e uma mesma pessoa pode participar de vários eventos.

Cada distância selecionada precisa ter chegadas. O filtro de 7 km, por exemplo, abrange percursos de 7 até menos de 8 km. Ao escolher 5 e 10 km, ambas as faixas precisam estar presentes. Os indicadores continuam descrevendo a prova inteira.

## 11.02 · Denominadores da ficha

A [ficha comparativa](https://business.roadrunners.run/estudo/anual/?ano=2026#comparador-2) separa o perfil atual do crescimento. As faixas de porte vão de 1 a 99, 100 a 499, 500 a 999, 1.000 a 4.999 e 5.000 chegadas ou mais. Cada ano permite seleção automática, escolha de faixa ou todos os portes.

- **Perfil.** Considera as provas com chegadas pelo porte de 2026, inclusive as sem par em 2025.
- **Crescimento.** Usa os 1.611 pares do [Panorama](2026-12-19_representatividade_percursos.md) antes dos filtros e o porte de 2025. Inclui quem mudou de porte ou de percurso. Exigir também o porte final excluiria justamente as provas que mais mudaram. Sem valor de partida, o porte inicial automático fica sem referência e a variação da prova fica em branco.

| Indicadores | Cálculo por prova |
| --- | --- |
| Chegadas e crescimento | Total de 2026 e variação percentual sobre o total de 2025. A taxa conjunta compara o total dos pares em 2026 com o total dos mesmos pares em 2025. |
| Participação feminina | Chegadas femininas sobre todas as chegadas de 2026. |
| Menor preço geral | Menor valor anunciado para o público geral ou adulto em `precos_anual.ofertas`, uma observação por prova entre distâncias, lotes e kits. O valor pago é desconhecido. Dos 902 IDs com preço, 564 têm chegadas e 338 ficam fora do perfil. |
| Cobertura etária | Parcela das chegadas com faixa identificada. São 5.737.277 das 6.813.461 chegadas. |
| Sete parcelas de idade | Até 19 anos, décadas de 20 a 69 e 70 ou mais. O denominador é o volume com idade conhecida. Adotamos cobertura mínima de 80% antes do arredondamento, inclusive na simulação. São 5.835 provas elegíveis, quatro exatamente no limite. |
| Cinco parcelas de distância | 5, 10, 21, 42 km e demais. Usamos a parte inteira da quilometragem em todas as modalidades e dividimos por todas as chegadas da prova. Uma prova sem chegadas naquela faixa contribui com zero. |

As 17 medidas descrevem distribuições separadas. As medianas das parcelas podem somar mais ou menos de 100%. Os dados de idade descrevem a prova inteira mesmo quando o filtro exige um percurso.

## 11.03 · Distribuição, referência ampliada e exportação

A [lista de provas e os critérios](https://business.roadrunners.run/estudo/anual/?ano=2026#comparador-3) permitem conferir o grupo de cada ano. Cada prova tem o mesmo peso na mediana. Contamos apenas os valores disponíveis por indicador, incluindo zeros observados. Ordenamos os dados sem arredondar e interpolamos em `(n − 1) × p`, a partir do índice zero, com p igual a 0,25, 0,50 ou 0,75. A posição percentual é `100 × (menores + iguais / 2) / n`. Se todos empatarem com a prova, a posição é 50%. O percentil de preço indica a posição do anúncio, sem julgamento sobre sua qualidade.

| Valores disponíveis no indicador | Leitura |
| --- | --- |
| 0 a 4 | Mostrar a contagem e o valor da prova quando conhecido. Omitir quartis, mediana, posição e variação agregada na ficha e no CSV de indicadores. A lista individual continua disponível. |
| 5 a 19 | Apresentar a distribuição com aviso de amostra pequena. |
| 20 ou mais | Apresentar a distribuição sem o aviso. |

Esses limites e o corte de idade são escolhas editoriais. O leitor pode pedir uma segunda comparação nacional, que libera território, mês e distâncias e mantém a modalidade e os dois portes. A seleção original continua visível. Os CSVs de indicadores e critérios contêm 17 e 23 linhas por recorte, respectivamente. O CSV das provas contém todas as páginas do grupo ativo. Edição, corte e recorte acompanham os arquivos.

## 11.04 · Exemplos reproduzíveis

### Simulação nacional

Usar 800 chegadas em 2025, 920 em 2026, portes automáticos e todas as modalidades, sem outros filtros. Os 343 pares incluem 341 vínculos cadastrados e dois por nome normalizado. Juntos passaram de 250.098 para 272.927 chegadas, crescimento de 9,13%. A mediana individual foi +0,95%. Na edição 733, a mesma simulação superava 134 de 196 pares. A revisão dos vínculos mudou a referência.

| Indicador | Prova | n | Q1 | Mediana | Q3 | Menores | Iguais | Posição (%) | Exibição |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Crescimento (%) | 15,00 | 343 | −13,89 | 0,95 | 26,75 | 216 | 0 | 62,97 | Normal |

### Provas de rua no interior paulista

Na mesma simulação, escolher corrida de rua, SP, interior e municípios com mais de 100 mil e até 500 mil habitantes. Das 168 provas de perfil, 109 têm sede no interior metropolitano e 59 nos demais municípios. As nove com preço representam 5,36% do grupo. Antes de decidir um preço, vale conferir o que cada kit inclui.

| Indicador | Prova | n | Q1 | Mediana | Q3 | Menores | Iguais | Posição (%) | Exibição |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Chegadas | 920,00 | 168 | 579,25 | 689,00 | 837,25 | 154 | 0 | 91,67 | Normal |
| Crescimento (%) | 15,00 | 30 | −11,54 | 2,37 | 31,62 | 19 | 0 | 63,33 | Normal |
| Feminino (%) | — | 168 | 48,72 | 52,71 | 55,61 | — | — | — | Normal |
| Menor preço geral (R$) | — | 9 | 65,00 | 89,00 | 110,00 | — | — | — | Sinalizar |

### 8ª Night Race Itanhaém

Escolher o ID 45022 no recorte paulista. A edição anterior é a 31236. O volume caiu de 848 para 625, uma perda de 223 chegadas. O público feminino passou de 445 para 339, mas sua participação cresceu de 52,48% para 54,24%. A exclusão da própria prova deixa 167 referências de perfil e 29 de crescimento.

| Indicador | Prova | n | Q1 | Mediana | Q3 | Menores | Iguais | Posição (%) | Exibição |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Chegadas | 625,00 | 167 | 578,50 | 692,00 | 837,50 | 59 | 0 | 35,33 | Normal |
| Crescimento (%) | −26,30 | 29 | −11,51 | 4,92 | 31,95 | 2 | 0 | 6,90 | Normal |
| Feminino (%) | 54,24 | 167 | 48,65 | 52,70 | 55,63 | 107 | 0 | 64,07 | Normal |
| Menor preço geral (R$) | 65,00 | 8 | 65,00 | 99,45 | 114,23 | 1 | 2 | 25,00 | Sinalizar |

O anúncio de R$ 65,00 tem um valor abaixo e dois iguais entre os oito preços observados. A posição é 100 × (1 + 2 ÷ 2) ÷ 8 = 25%. O terceiro quartil de R$ 114,225 aparece como R$ 114,23. Ao restringir o mês a setembro, restam 15 provas, três pares e um preço. A ampliação nacional traz 1.648 provas, 333 pares e 122 preços, sempre excluindo o ID 45022.

Das 625 chegadas, 571 têm faixa identificada. As 198 chegadas de participantes de 40 a 49 anos representam 34,68% do total classificado, acima do terceiro quartil do grupo. Só 131 das 167 provas têm cobertura suficiente para a comparação etária.

| Indicador | Prova | n | Q1 | Mediana | Q3 | Menores | Iguais | Posição (%) | Exibição |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Cobertura de idade (%) | 91,36 | 167 | 87,47 | 96,43 | 100,00 | 57 | 0 | 34,13 | Normal |
| Até 19 entre as idades conhecidas (%) | 4,55 | 131 | 2,37 | 3,36 | 4,49 | 100 | 0 | 76,34 | Normal |
| 20–29 entre as idades conhecidas (%) | 9,46 | 131 | 13,95 | 17,03 | 19,59 | 10 | 0 | 7,63 | Normal |
| 30–39 entre as idades conhecidas (%) | 25,74 | 131 | 29,31 | 31,52 | 35,95 | 3 | 0 | 2,29 | Normal |
| 40–49 entre as idades conhecidas (%) | 34,68 | 131 | 26,94 | 29,26 | 31,22 | 120 | 0 | 91,60 | Normal |
| 50–59 entre as idades conhecidas (%) | 15,59 | 131 | 10,49 | 12,12 | 14,01 | 111 | 0 | 84,73 | Normal |
| 60–69 entre as idades conhecidas (%) | 8,06 | 131 | 3,38 | 4,66 | 5,86 | 121 | 0 | 92,37 | Normal |
| 70+ entre as idades conhecidas (%) | 1,93 | 131 | 0,43 | 1,01 | 1,75 | 104 | 1 | 79,77 | Normal |

As duas edições da prova tiveram apenas 7 km. No recorte paulista sem filtro de mês, ao exigir também 7 km, restam cinco provas, três com cobertura de idade suficiente e nenhuma com preço geral. A tabela abaixo usa o recorte paulista completo, sem restringir o percurso.

| Indicador | Prova | n | Q1 | Mediana | Q3 | Menores | Iguais | Posição (%) | Exibição |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 5 km (%) | 0,00 | 167 | 57,17 | 74,80 | 100,00 | 0 | 33 | 9,88 | Normal |
| 10 km (%) | 0,00 | 167 | 0,00 | 13,22 | 25,16 | 0 | 81 | 24,25 | Normal |
| 21 km (%) | 0,00 | 167 | 0,00 | 0,00 | 0,00 | 0 | 156 | 46,71 | Normal |
| 42 km (%) | 0,00 | 167 | 0,00 | 0,00 | 0,00 | 0 | 167 | 50,00 | Normal |
| Demais (%) | 100,00 | 167 | 0,00 | 0,00 | 0,00 | 136 | 31 | 90,72 | Normal |

### Utilidade e oferta futura

O organizador pode confrontar uma meta de crescimento com eventos de porte inicial semelhante, examinar mudanças na composição do público e verificar anúncios antes de rever um lote. A recomendação é incluir a ferramenta no acesso anual. Para avaliar uma assinatura futura, observar se o organizador volta em diferentes fases, quais decisões mudam com novos resultados ou preços e se há disposição a pagar por provas salvas, histórico e alertas. O parecer v13 discute essas hipóteses em G9. As permissões de acesso permanecem as mesmas.

## Dados e atualização automática

A [fila anual](2026-12-18_atualizacao_automatica_anual.md) continua ligada ao congelamento de `bqc-2026-anual-output`. O arquivo privado `<execução>-v8.json` mantém os seis complementos. Em `estudo/includes/AnnualTerritory.cfc`, a chave `territorio.comparador` contém uma linha por prova com chegadas de 2026 no formato `[id, [oito contagens etárias], [[km, chegadas], ...]]`. A última contagem de idade corresponde às chegadas sem faixa. A idade e os percursos são totais separados, sem registros individuais.

A validação exige todos os IDs esperados uma única vez, confere separadamente os totais de idade e de percurso por ID e reconcilia as oito faixas de idade e as cinco classes territoriais de distância por sede de origem. A verificação independente da edição 800 cobriu os 3.191 locais e 14.342 registros de percurso. O leitor calcula as parcelas de quilômetros com a distância original. As classes territoriais preservam a definição anterior de Geografia.

`AnnualWeb.cfc` restringe o reaproveitamento do perfil e do território aos dados compatíveis com o mapa congelado, a execução de idades e o corte. As ofertas e o comportamento são apurados novamente. O leitor usa `estudo/anual/comparador.js` e `comparador.css`, integrados por `index.cfm`, `territorio.js` e `anual.js`. A mesma edição fornece o calendário, os pares, as modalidades, as faixas etárias e os preços. Uma página aberta mantém a edição carregada até a próxima abertura ou recarga.

<a id="recuperacao"></a>
## Conferência e recuperação

1. Depois de consolidar, conferir a identificação e o estado no leitor autenticado. Verificar o número de provas com chegadas e a quantidade de pares antes dos filtros na nova edição. Repetir uma simulação e selecionar uma prova. Conferir a exclusão do próprio ID, o corte e o identificador nos arquivos CSV. Aceitar mudanças de amostra e valores quando as fontes mudarem.
2. Se aparecer `revisar`, consultar o log `estudo` e conferir as fontes congeladas, a soma das faixas etárias, os percursos e os totais por sede. A publicação só troca o conjunto completo. Corrigir a fonte e consolidar uma nova saída quando necessário. Preservar os arquivos históricos em `/var/lib/runnerhub/business-anual/`.
3. Antes de uma reversão de código, conferir tarefas em curso, versões e o manifesto em `/var/backups/bqc-et11-19122026-v1/business/`. Se ainda forem os arquivos desta entrega, restaurar em conjunto as versões anteriores de `AnnualTerritory.cfc`, `AnnualWeb.cfc`, `index.cfm`, `territorio.js` e `anual.js`. Retirar apenas os dois novos arquivos do comparador se os respectivos hashes continuarem iguais aos do manifesto. Preservar os complementos privados, confirmar a leitura da edição anterior e testar novamente a restrição de acesso. Se houver publicação posterior, revisar as diferenças antes de restaurar.

### Evidências de 19/12/2026

- A fila isolada recebeu duas solicitações para a mesma execução, iniciou uma única preparação e publicou a edição completa com 7.922 perfis. Na solicitação seguinte, uma divergência proposital nas idades ativou `revisar` e manteve a edição íntegra. O catálogo do notebook permaneceu intacto.
- O teste `node --test _codex/tests/estudo_comparador_anual.test.cjs` cobre amostras pequenas, interpolação, empates, ausência de valores, porte inicial, seleção de prova, ampliação e cobertura etária. Foram conferidos o formulário, os filtros, a paginação e a leitura contínua em 1.440, 390 e 320 pixels. Outra edição simulada alterou o preço e a identificação do arquivo baixado.
- As 94 seções anteriores e o CSV geral foram comparados com a versão precedente. O leitor agora contém 97 seções em sete capítulos. A exportação nacional incluiu as 1.669 provas de perfil. A ficha e os critérios entregaram 17 e 23 linhas por recorte. Os arquivos das listas de crescimento em setembro e na ampliação incluíram respectivamente três e 333 pares.
- Foram conferidos sete arquivos publicados e 41 dependências. O serviço indicou `pronta` para a edição 800. O conteúdo lido coincidiu com o validado, incluindo 137 séries e 835 comparações. Sem `territorio.comparador`, a estrutura é a mesma da etapa 10. O leitor autenticado exibiu os três títulos e os números da simulação nacional. As requisições externas sem sessão receberam 401 no leitor e nos dados. O ano inválido recebeu 400 e os antigos caminhos restritos, 404.

| Material da edição 800 | SHA-256 |
| --- | --- |
| Saída congelada | `c9f8455227d2198e4d669c1c86d93d0bc43be9fd28e7d734c3ac2cd99ca1c1a0` |
| Complementos v7 | `7636fda02f6f0bee703b34391e4a2cddb06b2226b6580220b2032b6c6b07e810` |
| Complementos v8 | `c0ea19f13dbaab6dc44dad29d3a6a51c0b2d73d40fa5ed391441ff08f4d540f1` |
| Parecer v13 · 88 páginas | `1c8bb2f08712905ce7d37565bef32c56e7b140a2381f43b80f4c9ef6370c0d76` |

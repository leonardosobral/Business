# Panorama · organizadores, circuitos e concentração de mercado

Etapa 14 do [plano de evolução](plano_evolucao_estudo_anual_2026.md#e14). Publicada no Business em 19/12/2026. O parecer v16 registra essa edição nas páginas J1 a J10. Os links abaixo abrem a edição completa disponível no leitor.

| Item | Quadro | Consulta |
| --- | --- | --- |
| 14.01 | [Cobertura da organização e da cronometragem](https://business.roadrunners.run/estudo/anual/?ano=2026#organizadores) | Calendário inteiro ou provas com chegadas, Brasil, UF e sem UF. |
| 14.02 | [Concentração de mercado](https://business.roadrunners.run/estudo/anual/?ano=2026#organizadores-2) | Distribuição por atividade, maiores por provas e chegadas e comparação com pares atribuídos nos dois anos. |
| 14.03 | [Presença territorial](https://business.roadrunners.run/estudo/anual/?ano=2026#organizadores-3) | Circuito, UF, região e municípios nos dois anos ou em apenas um. |
| 14.03 | [Etapas e títulos](https://business.roadrunners.run/estudo/anual/?ano=2026#organizadores-4) | Edições, títulos, quantidades, datas e pares em que há vínculo só de um lado. |

## Leitura da edição 800

O Brasil que Corre Provas · edição 800 · mapa 799 · de 1º de janeiro a 16 de dezembro em 2025 e em 2026. As setas seguem a ordem dos anos e comparam o mesmo intervalo. O calendário tem 21.482 eventos distintos e 11.960.109 chegadas. A saída original é idêntica após retirar o campo adicional `territorio.mercado`. Há uma linha por evento, nenhum identificador repetido e nenhuma associação duplicada por evento e papel. A UF é desconhecida em 15 e 5 eventos de cada ano, todos sem chegadas.

A cobertura de chegadas com nome padronizado caiu de 64,23% para 30,40%. Há 3.461 provas de 2026 com organizador específico escrito no cadastro, sem correspondência exata na referência anual. Juntas somam 1.139.658 chegadas. Antes de divulgar posições nominais, conferir esses vínculos, os casos de múltiplos responsáveis e a identificação de parceiros por prova. Nenhum cadastro foi corrigido por esta entrega.

Nos dez maiores nomes do BI, a parcela das provas atribuídas passa de 12,26% para 14,12%. Nos 494 pares com nome atribuído nos dois anos, passa de 20,85% para 20,45%. Em chegadas, a parcela vai de 35,65% a 30,96% na parte atribuída e de 37,78% a 37,31% nesses mesmos pares. O contraste mostra o efeito de mudar o universo observado. Os dez nomes que lideram em cada cálculo podem variar. A leitura não permite concluir se houve desconcentração no mercado brasileiro.

## Como atribuir as provas

1. O universo é a janela do mapa congelado. A data final define o ano e o corte de dezembro é parcial em ambos os anos. A UF é a do evento. A consulta permite manter provas sem chegadas ou exigir chegadas em cada ano. Nos pares com atribuição, as duas edições precisam de chegadas e de organização identificada na fonte selecionada. A entidade pode ter mudado.
2. A leitura principal segue a [consulta de manutenção de organizadores](../sql/manutencao-2026/organizadores.sql). O texto de `tb_evento_corridas.organizador` precisa coincidir exatamente com `nome_original` da dimensão `tbbi_dim_organizacao_2025` ou `tbbi_dim_organizacao_2026` no ano da prova. A correspondência requer uma linha e um padrão específico preenchido. O agrupamento usa `nome_padrao` aparado. Variações livres só se unem se a dimensão as atribui ao mesmo padrão. Não usar a semelhança da grafia para unir homônimos ou presumir grupos empresariais.
3. As categorias de qualidade são mutuamente exclusivas. Primeiro verificar ausência de texto, depois termos genéricos, falta de correspondência, linha duplicada ou padrão inválido, e por fim padrão aceito. O filtro também rejeita um padrão só com algarismos ou símbolos e textos como “Prefeitura Municipal” sem localidade. A lista está em [AnnualMarket.cfc](../../estudo/includes/AnnualMarket.cfc). Um padrão pode identificar uma marca, um nome usado em conjunto ou um organizador local. Não equivale necessariamente a uma pessoa jurídica.
4. A fonte alternativa usa os [vínculos por papel](../../eventos/form_edicao_fornecedores.cfm) em `tb_evento_corridas_fornecedores`. O tipo 1 representa organização e o tipo 2, cronometragem. Uma mesma empresa pode ocupar ambos. A [rotina de associação por texto](../sql/2026-10-04_preservar_percursos_bloqueados.sql) pode inserir vínculos de organização de forma automática. Nem todo vínculo múltiplo comprova coorganização. A URL dos resultados, o cadastro comercial e o fornecedor de cronometragem não são substitutos do organizador.
5. Para cada papel e evento, contar uma vez cada chave distinta. Cadastros de pessoa jurídica com o mesmo documento de 14 dígitos, exceto sequências de um único algarismo, recebem a mesma chave. É um teste de formato. Não há validação de dígitos ou união por raiz. Nos demais casos, usar o identificador do fornecedor. Essa operação fica na consulta do servidor. A saída guarda códigos numéricos de agrupamento válidos apenas na edição. Nenhum documento, texto livre ou nome de fornecedor foi anexado.

## Cobertura

A ligação pelo nome padronizado do BI e a ligação por fornecedor de organização são leituras alternativas. A coincidência por prova não comprova que o nome e o fornecedor identificam a mesma empresa. Uma pessoa pode ter concluído mais de uma prova. A presença de cronometragem também é independente da organização.

| Indicador | Provas | % do calendário | Chegadas | % do total |
|:---|---:|---:|---:|---:|
| Calendário | 9.061 → 12.421 | 100,00% → 100,00% | 5.146.648 → 6.813.461 | 100,00% → 100,00% |
| Com chegadas | 4.985 → 7.922 | 55,02% → 63,78% | 5.146.648 → 6.813.461 | 100,00% → 100,00% |
| Nome padronizado no BI | 5.050 → 2.464 | 55,73% → 19,84% | 3.305.936 → 2.071.352 | 64,23% → 30,40% |
| Sem nome preenchido | 3.766 → 6.450 | 41,56% → 51,93% | 1.743.189 → 3.593.382 | 33,87% → 52,74% |
| Nome genérico | 121 → 46 | 1,34% → 0,37% | 46.020 → 9.069 | 0,89% → 0,13% |
| Sem correspondência exata | 121 → 3.461 | 1,34% → 27,86% | 49.947 → 1.139.658 | 0,97% → 16,73% |
| Padrão inválido ou ambíguo | 3 → 0 | 0,03% → 0,00% | 1.556 → 0 | 0,03% → 0,00% |
| Fornecedor de organização | 454 → 218 | 5,01% → 1,76% | 933.150 → 397.964 | 18,13% → 5,84% |
| Organização múltipla | 16 → 13 | 0,18% → 0,10% | 3.674 → 3.484 | 0,07% → 0,05% |
| Ambas as fontes | 370 → 73 | 4,08% → 0,59% | 840.038 → 186.509 | 16,32% → 2,74% |
| Somente BI | 4.680 → 2.391 | 51,65% → 19,25% | 2.465.898 → 1.884.843 | 47,91% → 27,66% |
| Somente fornecedor | 84 → 145 | 0,93% → 1,17% | 93.112 → 211.455 | 1,81% → 3,10% |
| Nenhuma fonte | 3.927 → 9.812 | 43,34% → 79,00% | 1.747.600 → 4.530.654 | 33,96% → 66,50% |
| Cronometragem | 33 → 6 | 0,36% → 0,05% | 85.716 → 25.844 | 1,67% → 0,38% |
| Circuito | 345 → 195 | 3,81% → 1,57% | 690.531 → 466.379 | 13,42% → 6,84% |
| Mais de um circuito | 1 → 1 | 0,01% → 0,01% | 933 → 12.935 | 0,02% → 0,19% |
| Sem vínculo com circuito | 8.716 → 12.226 | 96,19% → 98,43% | 4.456.117 → 6.347.082 | 86,58% → 93,16% |
| Circuito no nome sem vínculo | 813 → 1.046 | 8,97% → 8,42% | 464.195 → 825.778 | 9,02% → 12,12% |

## Distribuição por atividade

Cada responsável entra uma vez na sua classe de número de provas distintas. Para a participação dos maiores, uma prova com vários fornecedores de organização tem o volume e a unidade de prova repartidos em partes iguais. O cálculo em Python usa frações exatas e fecha o total de toda a parte atribuída.

| Base | Provas atribuídas | Ativos | 1 | 2 a 4 | 5 a 9 | 10 ou mais |
|:---|---:|---:|---:|---:|---:|---:|
| Padrões do BI · todas | 5.050 → 2.464 | 2.369 → 672 | 1.797 → 343 | 373 → 197 | 130 → 67 | 69 → 65 |
| Padrões do BI · com chegadas | 2.648 → 1.550 | 1.249 → 491 | 960 → 267 | 179 → 137 | 77 → 52 | 33 → 35 |
| Padrões do BI · pares com vínculo em ambos | 494 → 494 | 272 → 246 | 198 → 163 | 57 → 61 | 13 → 19 | 4 → 3 |
| Fornecedores · todas | 454 → 218 | 37 → 35 | 14 → 24 | 14 → 5 | 1 → 4 | 8 → 2 |
| Fornecedores · com chegadas | 358 → 188 | 35 → 30 | 12 → 21 | 14 → 3 | 1 → 4 | 8 → 2 |
| Fornecedores · pares com vínculo em ambos | 72 → 72 | 14 → 14 | 9 → 9 | 4 → 4 | 0 → 0 | 1 → 1 |

## Concentração

Os maiores por provas e por chegadas podem diferir. Se o volume observado dos maiores é S, o total atribuído é V e o total da seleção é T, calculam-se S/V e S/T. O extremo (S + T − V)/T representa atribuir aos maiores todo o volume em aberto. Não é uma previsão nem estima participação na receita. Quando V é zero a concentração do grupo não pode ser calculada.

O leitor separa os maiores 1, 5, 10 e 20 em cada classificação. Havendo menos ativos, inclui todos. Os empates na última posição não mudam o volume. A distribuição conta o número de vínculos por organizador antes do rateio. A unidade com mais de um vínculo divide uma prova e suas chegadas em frações iguais apenas na leitura de concentração por fornecedor. O traço representa uma taxa sem base de cálculo. Os cálculos usam os valores antes do arredondamento.

### Padrões do BI · provas

| Base e até quantos maiores | Volume | % atribuído | % total | Extremo |
|:---|---:|---:|---:|---:|
| Todas · 1 | 130 → 60 | 2,57% → 2,44% | 1,43% → 0,48% | 45,70% → 80,65% |
| Todas · 5 | 422 → 225 | 8,36% → 9,13% | 4,66% → 1,81% | 48,92% → 81,97% |
| Todas · 10 | 619 → 348 | 12,26% → 14,12% | 6,83% → 2,80% | 51,10% → 82,96% |
| Todas · 20 | 823 → 548 | 16,30% → 22,24% | 9,08% → 4,41% | 53,35% → 84,57% |
| Com chegadas · 1 | 109 → 59 | 4,12% → 3,81% | 2,19% → 0,74% | 49,07% → 81,18% |
| Com chegadas · 5 | 342 → 169 | 12,92% → 10,90% | 6,86% → 2,13% | 53,74% → 82,57% |
| Com chegadas · 10 | 443 → 264 | 16,73% → 17,03% | 8,89% → 3,33% | 55,77% → 83,77% |
| Com chegadas · 20 | 589 → 410 | 22,24% → 26,45% | 11,82% → 5,18% | 58,70% → 85,61% |
| Pares atribuídos · 1 | 24 → 24 | 4,86% → 4,86% | 4,86% → 4,86% | 4,86% → 4,86% |
| Pares atribuídos · 5 | 70 → 67 | 14,17% → 13,56% | 14,17% → 13,56% | 14,17% → 13,56% |
| Pares atribuídos · 10 | 103 → 101 | 20,85% → 20,45% | 20,85% → 20,45% | 20,85% → 20,45% |
| Pares atribuídos · 20 | 152 → 155 | 30,77% → 31,38% | 30,77% → 31,38% | 30,77% → 31,38% |

### Padrões do BI · chegadas

| Base e até quantos maiores | Volume | % atribuído | % total | Extremo |
|:---|---:|---:|---:|---:|
| Todas · 1 | 367.211 → 135.731 | 11,11% → 6,55% | 7,13% → 1,99% | 42,90% → 71,59% |
| Todas · 5 | 902.307 → 438.972 | 27,29% → 21,19% | 17,53% → 6,44% | 53,30% → 76,04% |
| Todas · 10 | 1.178.716 → 641.197 | 35,65% → 30,96% | 22,90% → 9,41% | 58,67% → 79,01% |
| Todas · 20 | 1.500.261 → 891.254 | 45,38% → 43,03% | 29,15% → 13,08% | 64,92% → 82,68% |
| Com chegadas · 1 | 367.211 → 135.731 | 11,11% → 6,55% | 7,13% → 1,99% | 42,90% → 71,59% |
| Com chegadas · 5 | 902.307 → 438.972 | 27,29% → 21,19% | 17,53% → 6,44% | 53,30% → 76,04% |
| Com chegadas · 10 | 1.178.716 → 641.197 | 35,65% → 30,96% | 22,90% → 9,41% | 58,67% → 79,01% |
| Com chegadas · 20 | 1.500.261 → 891.254 | 45,38% → 43,03% | 29,15% → 13,08% | 64,92% → 82,68% |
| Pares atribuídos · 1 | 88.049 → 73.176 | 9,22% → 7,83% | 9,22% → 7,83% | 9,22% → 7,83% |
| Pares atribuídos · 5 | 255.359 → 237.017 | 26,74% → 25,37% | 26,74% → 25,37% | 26,74% → 25,37% |
| Pares atribuídos · 10 | 360.709 → 348.532 | 37,78% → 37,31% | 37,78% → 37,31% | 37,78% → 37,31% |
| Pares atribuídos · 20 | 510.743 → 496.331 | 53,49% → 53,13% | 53,49% → 53,13% | 53,49% → 53,13% |

### Fornecedores · provas

| Base e até quantos maiores | Volume | % atribuído | % total | Extremo |
|:---|---:|---:|---:|---:|
| Todas · 1 | 208 → 149 | 45,81% → 68,35% | 2,30% → 1,20% | 97,29% → 99,44% |
| Todas · 5 | 392 → 189 | 86,34% → 86,70% | 4,33% → 1,52% | 99,32% → 99,77% |
| Todas · 10 | 434,16 → 203 | 95,63% → 93,12% | 4,79% → 1,63% | 99,78% → 99,88% |
| Todas · 20 | 449,44 → 213,50 | 98,99% → 97,94% | 4,96% → 1,72% | 99,95% → 99,96% |
| Com chegadas · 1 | 141 → 135 | 39,39% → 71,81% | 2,83% → 1,70% | 95,65% → 99,33% |
| Com chegadas · 5 | 302,16 → 165 | 84,40% → 87,77% | 6,06% → 2,08% | 98,88% → 99,71% |
| Com chegadas · 10 | 339,16 → 177 | 94,74% → 94,15% | 6,80% → 2,23% | 99,62% → 99,86% |
| Com chegadas · 20 | 354,44 → 186 | 99,00% → 98,94% | 7,11% → 2,35% | 99,93% → 99,97% |
| Pares atribuídos · 1 | 56 → 56 | 77,78% → 77,78% | 77,78% → 77,78% | 77,78% → 77,78% |
| Pares atribuídos · 5 | 63 → 63 | 87,50% → 87,50% | 87,50% → 87,50% | 87,50% → 87,50% |
| Pares atribuídos · 10 | 68 → 68 | 94,44% → 94,44% | 94,44% → 94,44% | 94,44% → 94,44% |
| Pares atribuídos · 20 | 72 → 72 | 100,00% → 100,00% | 100,00% → 100,00% | 100,00% → 100,00% |

### Fornecedores · chegadas

| Base e até quantos maiores | Volume | % atribuído | % total | Extremo |
|:---|---:|---:|---:|---:|
| Todas · 1 | 318.970 → 202.222 | 34,18% → 50,81% | 6,20% → 2,97% | 88,07% → 97,13% |
| Todas · 5 | 762.863 → 337.273 | 81,75% → 84,75% | 14,82% → 4,95% | 96,69% → 99,11% |
| Todas · 10 | 886.803,39 → 387.436 | 95,03% → 97,35% | 17,23% → 5,69% | 99,10% → 99,85% |
| Todas · 20 | 931.804,48 → 397.024 | 99,86% → 99,76% | 18,11% → 5,83% | 99,97% → 99,99% |
| Com chegadas · 1 | 318.970 → 202.222 | 34,18% → 50,81% | 6,20% → 2,97% | 88,07% → 97,13% |
| Com chegadas · 5 | 762.863 → 337.273 | 81,75% → 84,75% | 14,82% → 4,95% | 96,69% → 99,11% |
| Com chegadas · 10 | 886.803,39 → 387.436 | 95,03% → 97,35% | 17,23% → 5,69% | 99,10% → 99,85% |
| Com chegadas · 20 | 931.804,48 → 397.024 | 99,86% → 99,76% | 18,11% → 5,83% | 99,97% → 99,99% |
| Pares atribuídos · 1 | 120.227 → 122.009 | 43,98% → 42,83% | 43,98% → 42,83% | 43,98% → 42,83% |
| Pares atribuídos · 5 | 240.233 → 255.038 | 87,88% → 89,52% | 87,88% → 89,52% | 87,88% → 89,52% |
| Pares atribuídos · 10 | 271.975 → 283.809 | 99,49% → 99,62% | 99,49% → 99,62% | 99,49% → 99,62% |
| Pares atribuídos · 20 | 273.370 → 284.880 | 100,00% → 100,00% | 100,00% → 100,00% | 100,00% → 100,00% |

## Circuitos e expansão

De acordo com a [migração dos circuitos](2026-09-28_circuitos_migracao.md), cruzam-se `tb_agregadores_eventos` e `tb_agregadores` pelo identificador `agregador_tag`, somente para `agregador_tipo='circuito'`. A associação é deduplicada por prova e identificador. O grupo de edições `id_agrega_evento` serve ao pareamento. Um circuito não herda automaticamente o vínculo de uma edição anterior. Mudanças de identificador exigem revisão, ainda que os nomes sejam parecidos.

São 26 circuitos distintos na união dos períodos, 23 em 2025 e 16 em 2026. O cadastro não dispõe de declaração negativa de vínculo. A quantidade de provas independentes não é mensurável. As 8.716 e 12.226 provas sem circuito confirmado permanecem com vínculo desconhecido. O título que contém a palavra “circuito” é apenas uma pista. As 813 e 1.046 ocorrências sem vínculo permanecem nessa categoria.

A sede é resolvida pela mesma referência municipal do restante do estudo. Municípios sem chave resolvida ficam de fora da contagem de sedes, com o evento e suas chegadas preservados. Dos municípios com provas vinculadas, 66 aparecem em ambos os períodos, 51 apenas em 2025 e 12 apenas em 2026. Em cada ano uma prova pertence a duas redes. A soma direta das linhas duplicaria 933 chegadas em 2025 e 12.935 em 2026.

O total conta eventos únicos. As linhas por circuito podem repetir uma prova em mais de uma rede. Chegadas incluem todos os percursos da prova vinculada. A ausência de associação não comprova que a prova seja independente. A elegibilidade de atletas para um circuito pode depender da distância.

| Circuito | Provas | Chegadas | Cidades | UFs | Regiões | Pares | Títulos alterados |
|:---|---:|---:|---:|---:|---:|---:|---:|
| Todos os circuitos | 345 → 195 | 690.531 → 466.379 | 117 → 78 | 27 → 27 | 5 → 5 | 102 | 8 |
| Circuito Angeloni | 12 → 13 | 7.472 → 5.946 | 12 → 13 | 2 → 2 | 1 → 1 | 10 | 1 |
| Asics Run Challenge | 2 → 6 | 1.883 → 11.125 | 2 → 6 | 2 → 6 | 1 → 4 | 2 | 0 |
| Avenida Fest Run | 1 → 1 | 1.340 → 1.893 | 1 → 1 | 1 → 1 | 1 → 1 | 1 | 0 |
| Bota Pra Correr | 2 → 0 | 1.610 → 0 | 2 → 0 | 2 → 0 | 2 → 0 | 0 | 0 |
| Brasil Gigante | 5 → 8 | 63.638 → 100.061 | 5 → 8 | 5 → 8 | 3 → 4 | 5 | 0 |
| Campeonato Mineiro de Corrida de Rua | 3 → 0 | 1.125 → 0 | 1 → 0 | 1 → 0 | 1 → 0 | 0 | 0 |
| Circuito 4 Elementos | 3 → 0 | 0 → 0 | 1 → 0 | 1 → 0 | 1 → 0 | 0 | 0 |
| Circuito Anapolino de Corrida de Rua | 6 → 3 | 26.441 → 16.415 | 1 → 1 | 1 → 1 | 1 → 1 | 0 | 0 |
| Circuito Cervejeiro de Corrida | 1 → 1 | 0 → 0 | 1 → 1 | 1 → 1 | 1 → 1 | 0 | 0 |
| Circuito de Corridas Caixa | 2 → 0 | 0 → 0 | 2 → 0 | 2 → 0 | 2 → 0 | 0 | 0 |
| Circuito de Corridas Jaú Serve | 6 → 0 | 3.263 → 0 | 5 → 0 | 1 → 0 | 1 → 0 | 0 | 0 |
| Circuito de Corridas Pague Menos | 1 → 1 | 2.969 → 2.485 | 1 → 1 | 1 → 1 | 1 → 1 | 1 | 0 |
| Circuito de Corridas TV Atalaia | 1 → 2 | 831 → 1.411 | 1 → 1 | 1 → 1 | 1 → 1 | 1 | 0 |
| Circuito de Rústicas Arroio Grande | 1 → 0 | 0 → 0 | 1 → 0 | 1 → 0 | 1 → 0 | 0 | 0 |
| Correndo Por Uma Causa | 2 → 0 | 0 → 0 | 1 → 0 | 1 → 0 | 1 → 0 | 0 | 0 |
| Corrida Verde | 0 → 3 | 0 → 1.761 | 0 → 3 | 0 → 1 | 0 → 1 | 0 | 0 |
| Circuito das Estações | 78 → 25 | 303.699 → 80.427 | 22 → 19 | 20 → 19 | 5 → 5 | 19 | 0 |
| FCA Corrida de Rua | 0 → 6 | 0 → 29.144 | 0 → 5 | 0 → 1 | 0 → 1 | 0 | 0 |
| FCA Trail Run | 0 → 6 | 0 → 5.445 | 0 → 6 | 0 → 1 | 0 → 1 | 0 | 0 |
| Circuito Live! Run XP | 51 → 69 | 86.256 → 107.960 | 44 → 53 | 27 → 27 | 5 → 5 | 26 | 1 |
| Runforlife Airport | 1 → 0 | 0 → 0 | 1 → 0 | 1 → 0 | 1 → 0 | 0 | 0 |
| Circuito Sesc de Corridas | 13 → 1 | 10.472 → 293 | 10 → 1 | 2 → 1 | 2 → 1 | 0 | 0 |
| Track&Field Experience | 81 → 0 | 31.215 → 0 | 57 → 0 | 16 → 0 | 5 → 0 | 0 | 0 |
| Track&Field Run Series | 69 → 48 | 146.333 → 113.050 | 34 → 23 | 17 → 15 | 5 → 4 | 35 | 6 |
| Discover Trail | 4 → 3 | 2.917 → 1.898 | 4 → 3 | 2 → 2 | 1 → 1 | 2 | 0 |
| TRun | 1 → 0 | 0 → 0 | 1 → 0 | 1 → 0 | 1 → 0 | 0 | 0 |

| Região | Provas únicas | Chegadas | Cidades |
|:---|---:|---:|---:|
| Centro-Oeste | 31 → 20 | 69.900 → 56.608 | 8 → 6 |
| Nordeste | 83 → 43 | 151.874 → 95.863 | 21 → 12 |
| Norte | 22 → 12 | 27.695 → 18.306 | 7 → 7 |
| Sudeste | 163 → 70 | 350.353 → 185.527 | 58 → 26 |
| Sul | 46 → 50 | 90.709 → 110.075 | 23 → 27 |

## Etapas e vínculos

Há 346 e 196 vínculos nas duas janelas. A consulta reúne 440 linhas, das quais 102 são recorrentes, 244 só têm vínculo em 2025 e 94 só em 2026. Entre as 244, há 64 com par oficial sem a mesma associação no ano seguinte. No sentido inverso, há nove entre 94. Os 102 pares com circuito em comum passam de 271.232 para 269.504 chegadas. Cada par conta uma vez nesse volume. A falta de par não permite afirmar que a etapa estreou ou deixou de existir.

O [leitor](../../estudo/anual/organizadores.js) mantém o número da etapa e a distância ao comparar os títulos. Retira os anos 2025 e 2026, o ordinal explícito de edição e o ordinal no início quando não se refere à etapa. Uniformiza caixa, acentuação, pontuação e espaços para sinalizar diferenças. Um título diferente merece conferência e não comprova troca de marca.

A comparação de nomes usa os pares oficiais sem inferir vínculos adicionais. O ano, a edição, diferenças entre maiúsculas e minúsculas e sinais de pontuação são desconsiderados. Dos 102 pares com vínculo nos dois anos na mesma rede, 94 mantêm o título comparável e oito apresentam alterações. Entre esses 102 pares, nenhum título ficou sem classificação.

| Circuito | Título em 2025 | Título em 2026 |
|:---|---:|---:|
| Circuito Angeloni | Circuito Angeloni 2025 - Etapa Florianópolis | CIRCUITO ANGELONI 2026 - ETAPA FLORIPA |
| Circuito Live! Run XP | Live! Run XP 2025 - Belo Horizonte I | LIVE! RUN XP Belo Horizonte 2026 |
| Track&Field Run Series | Track&Field Run Series 2025 - Goiânia | Track&Field Run Series 2026 - Shopping Bougainville |
| Track&Field Run Series | Track&Field Run Series 2025 - Stfrs Santos | Track&Field Run Series 2026 - Santos I |
| Track&Field Run Series | Track&Field Run Series 2025 - Brasília | Track&Field Run Series 2026 - Iguatemi Brasília |
| Track&Field Run Series | Track&Field Run Series 2025 - Recife | Track&Field Run Series 2026 - RioMar Recife |
| Track&Field Run Series | Track&Field Run Series 2025 - Jk II | Track&Field Run Series 2026 - JK Iguatemi II |
| Track&Field Run Series | Track&Field Run Series 2025 - São José do Rio Preto | Track&Field Run Series 2026 - Iguatemi São José do Rio Preto |

Separar ausência de par e ausência de vínculo na outra edição muda a leitura. No Circuito das Estações, 60 das 78 provas associadas em 2025 têm par no mapa oficial. Destas, 19 mantêm a associação e 41 têm uma edição correspondente sem associação a qualquer circuito em 2026. Essas 41 provas somam 210.984 chegadas em 2026 e permanecem fora do total vinculado. No LIVE! RUN XP, dos 53 municípios de 2026, 43 estavam associados também em 2025 e dez aparecem somente em 2026. Uma sede aparece somente em 2025.

## Recortes estaduais

| UF | Provas | Chegadas | % BI provas | % BI chegadas | Padrões ativos | Até 10 maiores / chegadas atribuídas |
|:---|---:|---:|---:|---:|---:|---:|
| AC | 21 → 12 | 872 → 4.666 | 71,43% → 25,00% | 100,00% → 40,01% | 7 → 3 | 100,00% → 100,00% |
| AL | 168 → 253 | 57.622 → 111.598 | 50,00% → 10,67% | 77,17% → 20,87% | 69 → 19 | 62,49% → 85,19% |
| AM | 70 → 101 | 63.983 → 91.643 | 87,14% → 54,46% | 81,65% → 63,24% | 30 → 15 | 95,11% → 100,00% |
| AP | 78 → 97 | 23.384 → 14.032 | 64,10% → 25,77% | 41,01% → 51,37% | 20 → 9 | 100,00% → 100,00% |
| BA | 612 → 839 | 250.900 → 345.628 | 44,28% → 7,27% | 57,18% → 15,31% | 178 → 32 | 61,52% → 84,23% |
| CE | 310 → 394 | 194.215 → 241.974 | 48,39% → 4,82% | 54,25% → 10,32% | 108 → 12 | 61,05% → 100,00% |
| DF | 148 → 247 | 219.276 → 306.556 | 60,81% → 10,93% | 55,69% → 11,96% | 63 → 15 | 68,70% → 100,00% |
| ES | 215 → 239 | 122.514 → 152.873 | 66,98% → 26,78% | 67,94% → 24,10% | 95 → 35 | 65,18% → 76,42% |
| GO | 276 → 453 | 140.667 → 233.118 | 40,58% → 7,28% | 30,80% → 9,99% | 71 → 15 | 79,13% → 99,21% |
| MA | 145 → 272 | 37.006 → 96.471 | 48,28% → 2,94% | 58,67% → 6,96% | 45 → 7 | 89,97% → 100,00% |
| MG | 792 → 1.118 | 358.310 → 484.302 | 59,22% → 16,99% | 78,60% → 35,84% | 261 → 53 | 90,19% → 92,95% |
| MS | 186 → 209 | 28.005 → 56.339 | 81,18% → 26,79% | 70,05% → 36,54% | 107 → 33 | 98,78% → 86,46% |
| MT | 193 → 216 | 84.857 → 106.041 | 30,05% → 11,57% | 30,63% → 9,99% | 38 → 12 | 79,31% → 100,00% |
| PA | 252 → 459 | 137.779 → 228.537 | 66,27% → 15,90% | 62,21% → 10,52% | 58 → 24 | 71,83% → 86,41% |
| PB | 268 → 354 | 130.334 → 174.529 | 24,25% → 3,67% | 41,45% → 11,64% | 40 → 8 | 91,36% → 100,00% |
| PE | 376 → 617 | 160.326 → 231.978 | 55,32% → 13,45% | 64,92% → 21,91% | 153 → 47 | 58,54% → 67,87% |
| PI | 146 → 138 | 16.959 → 52.035 | 50,00% → 10,14% | 48,98% → 5,12% | 39 → 6 | 100,00% → 100,00% |
| PR | 620 → 825 | 436.400 → 570.011 | 60,97% → 26,91% | 74,07% → 36,20% | 171 → 65 | 64,95% → 73,16% |
| RJ | 549 → 950 | 636.008 → 743.969 | 67,40% → 32,11% | 78,98% → 52,92% | 190 → 101 | 73,22% → 75,46% |
| RN | 246 → 346 | 104.959 → 156.591 | 42,68% → 10,12% | 39,77% → 13,95% | 74 → 15 | 68,66% → 100,00% |
| RO | 109 → 129 | 28.209 → 24.343 | 47,71% → 13,18% | 49,38% → 22,12% | 26 → 5 | 83,88% → 100,00% |
| RR | 60 → 53 | 22.538 → 18.506 | 35,00% → 24,53% | 21,74% → 23,62% | 13 → 8 | 100,00% → 100,00% |
| RS | 480 → 654 | 173.880 → 267.351 | 51,67% → 15,90% | 58,26% → 33,66% | 112 → 37 | 67,80% → 88,72% |
| SC | 580 → 724 | 301.650 → 374.026 | 63,97% → 41,71% | 78,29% → 52,54% | 160 → 79 | 53,52% → 56,34% |
| SE | 99 → 130 | 75.032 → 107.141 | 53,54% → 16,15% | 51,80% → 31,67% | 22 → 8 | 99,74% → 100,00% |
| SP | 1.988 → 2.511 | 1.321.591 → 1.578.956 | 59,46% → 26,48% | 62,43% → 34,45% | 523 → 189 | 51,59% → 45,82% |
| TO | 59 → 76 | 19.372 → 40.247 | 54,24% → 5,26% | 64,94% → 2,29% | 24 → 4 | 99,21% → 100,00% |
| Sem UF | 15 → 5 | 0 → 0 | 0,00% → 0,00% | — → — | 0 → 0 | — → — |

## Atualização e exportações

[AnnualWeb.cfc](../../estudo/includes/AnnualWeb.cfc) chama [AnnualMarket.cfc](../../estudo/includes/AnnualMarket.cfc) a cada consolidação anual, inclusive quando reutiliza o mapa e os eventos do território. A consulta usa o papel `estudo_reader` na mesma transação de leitura dos demais quadros. A versão 10 acrescenta somente `territorio.mercado`. As versões 9 a 5 continuam disponíveis para recuperação. O [fluxo automático](2026-12-18_atualizacao_automatica_anual.md) troca a edição completa ao abrir ou recarregar o leitor. Editar cadastros sem consolidar outra edição não atualiza as tabelas. O parecer permanece uma fotografia da data indicada.

- `edicao`, `pareamento` e `corte` identificam as referências. Cada par em `circuitos` contém a chave e o nome do circuito.
- Cada registro de `linhas` contém, nesta ordem, o identificador do evento, a situação no BI, o código do padrão ou zero, os códigos dos fornecedores de organização, os de cronometragem e as chaves dos circuitos. A situação é 0 para ausência de texto, 1 para genérico, 2 para falta de correspondência, 3 para caso ambíguo ou inválido e 4 para correspondência exata aceita.
- A validação exige uma linha por prova do calendário, chaves conhecidas e nenhuma repetição no mesmo papel. A nova saída só substitui a anterior depois da conferência integral.

O [leitor](../../estudo/anual/organizadores.js) oferece cinco CSVs com o corte e a edição no nome. Na seleção nacional inicial da edição 800, sem cabeçalhos, foram conferidas 928 linhas de cobertura, 464 de concentração, 54 de circuitos, 134 de regiões e municípios e 440 de etapas. A exportação de etapas respeita os filtros e inclui todas as páginas da consulta.

## Verificação e recuperação

- Os 31 testes de `node --test _codex/tests/estudo*.test.cjs` passaram, incluindo os [oito da etapa 14](../tests/estudo_organizadores_anual.test.cjs). O cálculo independente conferiu 174 recortes, 1.566 combinações de circuitos, 56.042 valores e conjuntos, 21.482 títulos e os limites de 8.352 percentuais.
- Em ambiente isolado, a fila gerou a edição 914100 com o mesmo mapa e recompôs o complemento inteiro uma vez. A repetição de um identificador na simulação 914101 levou à situação `revisar` e preservou 914100. Nenhuma edição de teste foi gravada na base oficial.
- Nas larguras de 1.440, 390 e 320 px foram testados navegação, filtros, paginação, CSVs, compatibilidade com a versão 9 e troca de edição. As 105 seções anteriores e o CSV geral foram preservados. Os quatro quadros adicionais elevam o total a 109.
- No Business foram conferidos os sete arquivos da entrega e 48 dependências, as quatro seções com sessão autenticada, os recursos versionados (200), a recusa sem sessão (401), o ano inválido (400) e a proteção do histórico (404). A edição 800 permaneceu pronta. O arquivo privado `800-v10.json` tem permissão 0600 e SHA-256 `7ce2149c861604eaf467d4cafd024431f3d655d2eea8649d6d18c5ccbf57d286`. A saída congelada conservou `c9f8455227d2198e4d669c1c86d93d0bc43be9fd28e7d734c3ac2cd99ca1c1a0`.
- O parecer v16 tem 117 páginas, com as 107 anteriores preservadas. SHA-256 `dc07cd98a0c42b3f409a580c66f615a3b684164c9d5cdf611fcdfcff6bccb420`.

Para reverter, aguardar o fim das tarefas e conferir as versões em `/var/backups/bqc-et14-19122026-v1/business/`. Preservar alterações posteriores. Restaurar `estudo/includes/AnnualWeb.cfc` e `estudo/anual/{anual.js,territorio.js,index.cfm}`. Retirar apenas os três arquivos introduzidos nesta publicação, `estudo/includes/AnnualMarket.cfc` e `estudo/anual/{organizadores.js,organizadores.css}`. Conservar os arquivos privados e as edições congeladas. Conferir o leitor autenticado e a proteção das rotas.


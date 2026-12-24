# Quem corre · Transformação feminina prova por prova

[Etapa 08 do plano](plano_evolucao_estudo_anual_2026.md#e08) · [Estudo anual do Business](https://business.roadrunners.run/estudo/anual/?ano=2026#mulheres) · [Atualização automática](2026-12-18_atualizacao_automatica_anual.md)

**A maioria feminina passou de 815 para 959 provas entre os 1.611 pares comparáveis.** Das 144 maiorias a mais, 115 vieram do interior. A participação feminina aumentou em 1.010 provas. Em 289 delas houve menos chegadas femininas, porque o total caiu em proporção maior.

Valores da edição 800, parecer v10. As comparações vão de 1º de janeiro a 16 de dezembro de 2025 e de 2026. A última prova com chegadas em 2026 ocorreu em 13 de dezembro. O leitor acompanha as próximas consolidações. Este registro conserva a referência usada na revisão.

## Revisão da base antes da etapa 08

A edição 798 já tinha o controle R09 dos resultados. Para medir o efeito dos vínculos, conservamos os resultados e o calendário dessa edição, incluindo as correções de 2025. A consulta de 19/12 às 08h14 de Brasília encontrou mudanças de identificador ou tipo de agregador em 3.695 das 22.138 fichas dos dois anos. Preservamos três fichas sem correspondência atual no cadastro, sem chegadas e sem efeito nos pares. O processo não editou o cadastro nem as fichas de resultados.

A [auditoria dos agregadores](2026-12-19_agrega_auditoria.md) registrara 2.746 combinações entre os dois anos na base operacional. Um agregador com mais de uma ficha por ano admite várias combinações. No calendário do estudo, 2.705 agregadores comuns admitiam 2.742 combinações. O [pareador do anual](../staging/anual-20261216-carga/pareamento.py) exige uma edição de cada ano no grupo de comparação, com cidade, UF e tipo compatíveis. Avalia a unicidade no ano inteiro, evita circuitos na passagem por vínculo, testa a proximidade sazonal de até 90 dias e confere ordinais consecutivos quando ambos estão disponíveis. A segunda passagem usa nome normalizado. As pendências de auditoria do cadastro continuam disponíveis para revisão editorial.

| Reconciliação | Pares |
| --- | ---: |
| Calendário anual após pareamento, com 2.683 vínculos e 8 por nome | 2.691 |
| Fora do período em pelo menos um ano | −96 |
| Chegadas apenas em 2025 | −191 |
| Chegadas apenas em 2026 | −419 |
| Sem chegadas nas duas edições dentro do período | −374 |
| **Comparáveis, com 1.605 vínculos e 6 por nome** | **1.611** |

A revisão preservou 989 dos 991 pares anteriores. Entraram 622 pares e dois deixaram de atender aos critérios. O conjunto da amostra mudou. Uma mudança de grupo entre as edições do estudo não implica cancelamento ou criação de uma prova.

| Indicador | Edição 798 | Edição 800 |
| --- | ---: | ---: |
| Pares com chegadas nos dois anos | 991 | 1.611 |
| Chegadas em 2025 | 1.765.777 | 2.526.043 |
| Chegadas em 2026 | 1.794.671 | 2.581.530 |
| Cobertura das chegadas de 2025 | 34,31% | 49,08% |
| Cobertura das chegadas de 2026 | 26,34% | 37,89% |
| Saldo e crescimento na amostra | +28.894 · +1,64% | +55.487 · +2,20% |
| Provas com 5 e 10 km em ambos os anos | 475 | 737 |
| Saldo conjunto dos 5 e 10 km nessas provas | −4.476 | +3.102 |
| Provas com 21 km nos dois anos | 125 | 170 |
| Parcela do saldo dos 21 km em provas com maratona nos dois anos | 92,21% | 76,16% |

As 5.146.648 chegadas de 2025 e as 6.813.461 de 2026 no Brasil continuam iguais. Entre os 1.611 pares, 888 cresceram, 717 caíram e seis repetiram o total. Em 1.141 os percursos com chegadas foram os mesmos. Na dupla de 5 e 10 km, o saldo de +27.935 nos 5 km supera a queda de 24.833 nos 10 km. O novo sinal se deve à composição da amostra. Não é possível deduzir uma migração de pessoas entre distâncias.

## 08.01 · [Maioria e transições](https://business.roadrunners.run/estudo/anual/?ano=2026#mulheres)

Cada par conta uma vez. Uma edição tem maioria feminina quando duas vezes o número de chegadas classificadas como femininas supera todas as chegadas elegíveis. As 235 chegadas sem classificação F/M em 2025 e 373 em 2026 permanecem no denominador. Os 10 empates exatos em 2025 e 11 em 2026 entram no grupo sem maioria. A classificação independe do arredondamento exibido.

| Situação em 2025 | Maioria em 2026 | Sem maioria em 2026 | Total |
| --- | ---: | ---: | ---: |
| Maioria | 712 | 103 | 815 |
| Sem maioria | 247 | 549 | 796 |
| Total | 959 | 652 | 1.611 |

A proporção de provas com maioria passou de 50,59% a 59,53%. A fração feminina entre todas as chegadas da amostra passou de 1.319.267 em 2.526.043 (52,23%) para 1.371.098 em 2.581.530 (53,11%). As duas medidas ponderam as provas de forma diferente. Uma pessoa pode registrar várias chegadas.

## 08.02 · [Participação e volume](https://business.roadrunners.run/estudo/anual/?ano=2026#mulheres-2)

A direção da variação da participação usa o sinal de `F26 × total25 − F25 × total26`. O volume usa o sinal de `F26 − F25`. Selecionar uma célula abre a lista de provas da respectiva combinação.

| Participação feminina | Mais chegadas femininas | Mesmo volume | Menos chegadas femininas | Total |
| --- | ---: | ---: | ---: | ---: |
| Alta | 717 | 4 | 289 | 1.010 |
| Estável | 18 | 1 | 13 | 32 |
| Queda | 204 | 1 | 364 | 569 |
| Total | 939 | 6 | 666 | 1.611 |

Para marcas que dimensionam uma ativação, as 717 provas com alta nas duas medidas combinam maior volume observado com ganho de participação. Outras 204 registraram mais chegadas femininas e perderam participação. A comparação não identifica pessoas únicas nem mede exposição efetiva a uma marca.

## 08.03 · [Sedes, regiões, UFs, portes e distâncias](https://business.roadrunners.run/estudo/anual/?ano=2026#mulheres-3)

| Recorte | Pares | Maioria 2025 | Maioria 2026 | Entradas | Saídas |
| --- | ---: | ---: | ---: | ---: | ---: |
| Capitais | 548 | 340 | 369 | 52 | 23 |
| Interior | 1.063 | 475 | 590 | 195 | 80 |
| Centro-Oeste | 129 | 90 | 95 | 9 | 4 |
| Nordeste | 396 | 180 | 235 | 76 | 21 |
| Norte | 96 | 77 | 86 | 13 | 4 |
| Sudeste | 538 | 253 | 284 | 68 | 37 |
| Sul | 452 | 215 | 259 | 81 | 37 |
| Até 99 chegadas em 2025 | 25 | 5 | 8 | 3 | 0 |
| 100 a 499 | 622 | 245 | 323 | 127 | 49 |
| 500 a 999 | 343 | 181 | 210 | 53 | 24 |
| 1.000 a 4.999 | 515 | 330 | 356 | 52 | 26 |
| 5.000 ou mais | 106 | 54 | 62 | 12 | 4 |
| 5 km de rua | 1.148 | 853 | 905 | 114 | 62 |
| 10 km de rua | 773 | 97 | 114 | 35 | 18 |
| 21 km de rua | 170 | 3 | 5 | 2 | 0 |
| 42 km de rua | 41 | 0 | 0 | 0 | 0 |

Usamos a sede da prova e o porte de 2025. A amostra reúne 1.577 pares de rua e 34 de trilha. A abertura por distância usa somente rua, com chegadas naquela faixa em ambos os anos. Para cada prova, somamos os percursos pelo quilômetro inteiro sem arredondar e recalculamos a maioria dentro da distância. Uma prova pode aparecer em várias linhas. O recorte de 42 a menos de 43 km não equivale à classificação de maratonas do capítulo específico. A opção de ver os denominadores expõe o número de chegadas femininas e totais dos dois anos.

## 08.04 · [Exclusividade documentada](https://business.roadrunners.run/estudo/anual/?ano=2026#mulheres-4)

A análise consulta a regra de participação corrigida por uma pessoa, o trecho documentado com data da edição ou a descrição original do cadastro. O reconhecimento procura declarações literais de participação exclusiva ou de abertura a homens e mulheres. Usa frases restritas e deixa casos conflitantes ou insuficientes sem classificação. Não usa redação gerada, nomes das corridas ou proporção de chegadas como prova da regra. É uma verificação parcial dos registros disponíveis. A leitura manual do regulamento continua útil em casos ambíguos.

Há 130 edições com evidência nas 3.222 fichas dos pares, 12 exclusivas e 118 abertas. Oito pares têm exclusividade em pelo menos uma edição, dos quais quatro em ambas. Há 30 com abertura comprovada nos dois anos, 58 com abertura em apenas um e outro ano desconhecido, e 1.515 sem confirmação em nenhum ano. Encontramos 35 listas inteiramente femininas em 2025 e 36 em 2026. Em 30 e 29 dessas listas, respectivamente, não havia regra identificada.

Retirar o par inteiro quando uma das duas edições é exclusiva resulta em **807 → 951 maiorias nos 1.603 pares restantes** (50,34% → 59,33%). As oito provas mantiveram a maioria, de modo que o saldo continuou em +144. Os casos desconhecidos permanecem nessa simulação, que não representa um universo de provas comprovadamente abertas.

## [Consulta prova por prova](https://business.roadrunners.run/estudo/anual/?ano=2026#mulheres-5)

A consulta permite buscar pelos nomes dos dois anos, cidade ou identificador e filtrar por UF, transição, participação, volume, regra, sede e porte. O detalhe mostra as datas, os totais, os trechos documentais e os percursos. Os seis CSVs abrangem transições, matriz, abertura selecionada, controle de exclusividade, declarações e a seleção de provas inteira, inclusive além da página visível. Todos incluem edição e corte.

## Origem, controles e manutenção

- O pareamento começa na consulta congelada da execução 791, parte anterior a `mapa AS`. O identificador de edição faz a ligação com `public.tb_evento_corridas` e `public.tb_agrega_eventos`. A execução 799 da célula 590, revisão 3, conserva em `vinculos_1912` as diferenças de vínculo daquela fotografia. O mapa foi calculado com o mesmo método da edição anterior e conferido novamente pelo SQL do leitor, inclusive quanto à igualdade dos percursos. A captura inicial foi às 08h14min12s de 19/12/2026 em Brasília.
- A edição 800 da célula 418, revisão 18, referencia a 799. Em relação à 798, as 137 séries originais permanecem iguais e só quatro das 835 comparações mudaram, referentes à amostra, aos volumes de 2025 e 2026 e à variação dos pares. Os complementos dependentes do pareamento são recalculados. Indicadores que consultam os vínculos de contas também usam a data da nova apuração.
- O serviço agrega `[id, km, total, feminino, fora de F/M]` por edição e distância real. A classificação da regra acrescenta `[id, tipo, origem, trecho]` somente quando há evidência. A camada web confere IDs, anos, edição, corte, totais e distâncias antes de montar as comparações. Nenhuma dessas linhas expõe fichas individuais.
- O [teste de maiorias](../tests/estudo_mulheres_anual.test.cjs) cobre as nove combinações, a precisão das frações, a direção de cada transição, empates e amostra vazia. As sete suítes do estudo passaram. Com os mesmos dados da 800, o teste de navegador preservou os textos, os gráficos, as fontes, as âncoras e os controles das 78 seções da interface anterior, além do CSV geral. Foram verificadas 83 seções, sete capítulos, seis CSVs novos, filtros, paginação, leitura contínua e a troca de edição. As larguras foram 1.440, 390 e 320 pixels.
- A simulação da fila usou armazenamento isolado. A divergência deliberada de uma unidade na contagem feminina levou a tarefa para revisão, mantendo a edição completa anterior. O procedimento de operação está no [histórico da automação](2026-12-18_atualizacao_automatica_anual.md).

## Publicação e recuperação

Em 19/12/2026, os oito arquivos de runtime foram compilados e implantados com conferência de 34 dependências. A execução 800 acionou a fila no congelamento da saída anual. O Business serviu a 798 durante a preparação e passou à 800 em estado `pronta`. Os seis complementos coincidiram integralmente com o cálculo isolado. O leitor autenticado confirmou os cinco quadros, os 1.611 pares, as 815 e 959 maiorias e as 289 provas com participação em alta e volume em queda. O anual e o especial de maratonas continuaram protegidos contra leitura sem sessão. Os três arquivos históricos protegidos mantiveram a resposta 404.

- A saída original da edição 800 tem SHA-256 `c9f8455227d2198e4d669c1c86d93d0bc43be9fd28e7d734c3ac2cd99ca1c1a0`. O arquivo privado `800-v6.json` tem SHA-256 `557c0ee3ef8fac6c2ea1c95efdd9365c4e2155ec649d1d3c4d7c7e96014dac8e`. O arquivo da 798 na versão 5 permaneceu intacto.
- A pasta restrita `/var/backups/bqc-et8-19122026-v1/business/` guarda manifesto, originais, candidatos, registro de compilação e cópia privada do `800-v6.json`. Em caso de perda, conferir o resumo, o proprietário do serviço e o modo 0600 antes de repor o arquivo por renomeação atômica. Preservar as versões anteriores.
- Em caso de reversão, verificar primeiro os hashes e as tarefas ativas. Para voltar ao conjunto anterior, é preciso compatibilizar a saída do notebook com o leitor anterior, cujo reconhecimento do mapa longo é limitado. Usar uma nova revisão pelo fluxo versionado com as fontes da 798, conferindo a saída completa antes da troca. Preservar os congelamentos já feitos. Restaurar em conjunto `AnnualGrowth.cfc`, `AnnualBehavior.cfc`, `AnnualProfile.cfc`, `AnnualWeb.cfc`, `anual.js` e `index.cfm` pelo manifesto. Retirar apenas os novos `mulheres.js` e `mulheres.css` se ainda corresponderem à publicação. Conferir o leitor e as restrições de acesso após qualquer recuperação.

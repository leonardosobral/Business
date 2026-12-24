# Revisão editorial e reorganização do estudo anual de 2026

[Etapa 17 do plano](plano_evolucao_estudo_anual_2026.md#e17) · Publicada em 19/12/2026 no [Business](https://business.roadrunners.run/estudo/anual/?ano=2026) com acesso administrativo. A [referência fixa](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11) usa a edição 800, pacote 11. A comparação cobre o período de 1º de janeiro a 16 de dezembro de cada ano. Dezembro é parcial.

## Onde encontrar cada leitura

**17.01 · Sumário e fontes.** A busca aceita palavras sem acento. Tudo abre as 119 seções. Leitura agrupa 117 delas por assunto. Equipe reúne a [revisão dos 42 km](https://business.roadrunners.run/estudo/anual/?ano=2026#maratonas-revisao) e as [pendências de fechamento](https://business.roadrunners.run/estudo/anual/?ano=2026#plano-anual), com acesso aos fluxos de operação. Em 64 detalhes de tabelas, “Ver códigos da equipe” revela as referências técnicas do notebook. Datas, critérios e ressalvas continuam junto dos dados. A divisão organiza a consulta dentro do acesso administrativo existente.

**17.02 · [O comportamento dos usuários do Road Runners](https://business.roadrunners.run/estudo/anual/?ano=2026#perfil).** Seis seções permitem passar de contas e atividades a vínculos, recorrência, retorno e progressão. As 64.360 contas acumuladas até o corte e as 5.612 contas com 19.965 chegadas vinculadas no período respondem a perguntas distintas. As 379.453 atividades incluem corrida. A rodagem considera 20.249 pares de tênis e a média de pares ativos usa 8.341 contas. Esses registros descrevem usuários da plataforma. Uma análise de compras ou de rotina de treinos exigirá apuração própria em V11 e V17.

**17.03 · Gerações e distâncias.** Escolher uma geração e uma distância mantém o mesmo grupo nas duas perspectivas. As 797.453 chegadas da geração Z até 5 km representam 18,82% das 4.237.964 chegadas [nessa distância](https://business.roadrunners.run/estudo/anual/?ano=2026#distancias-3) e 66,16% das 1.205.324 chegadas [dessa geração](https://business.roadrunners.run/estudo/anual/?ano=2026#distancias-4). Manter a mesma legenda e identificar cada base na dupla comercial das páginas 36 e 37.

**17.04 · [Inscrições](https://business.roadrunners.run/estudo/anual/?ano=2026#inscricoes-geral).** Quatro perguntas organizam seis quadros. A cobertura acompanha os filtros de cada um.

| Pergunta | Evidência na edição 800 |
| --- | --- |
| Qual é o preço anunciado? | Das 12.045 provas elegíveis, 3.257 informam entrada e 902 têm preço da categoria geral. |
| Como varia por mercado e porte? | Há porte observado em 1.857 das 3.257 e em 564 das 902. No RJ, são 21 das 43 com preço geral. |
| O que muda por distância, kit e lote? | Das 902, há distância válida em 784, kit identificado em 211 e lote identificado em 214. Só 27 têm os três na mesma oferta. |
| Quanto diferem na mesma prova? | A comparação direta entre entrada e categoria geral abrange 901 provas com os dois preços. |

O preço anunciado pode diferir do valor pago. Contar uma prova uma vez por critério evita atribuir a um mesmo produto as características de ofertas distintas.

**17.05 · [Os 42 km no relógio](https://business.roadrunners.run/estudo/anual/?ano=2026#ritmo42-trabalho).** O anual registra 33.262 de 79.614 chegadas em até quatro horas. O especial registra 22.207 de 50.743 abaixo de quatro horas nas dez maiores elegíveis. A [conferência dos CSVs e critérios](2026-12-19_conferencia_tempos_42km.md) explica por que as 15 linhas nacionais precisam continuar acessíveis. Todos os quadros de maratonas permanecem no anual.

**17.06 · [Calendário](https://business.roadrunners.run/estudo/anual/?ano=2026#calendario).** A comparação alterna entre meses, trimestres e estações, com indicação dos períodos parciais. O verão reúne janeiro, fevereiro e dezembro do próprio ano. As datas em destaque usam três bases. Das 12.421 provas cadastradas, 634 encerraram em feriado nacional. Das 7.899 com chegadas e sede identificada, 1.265 coincidiram com outra com chegadas no mesmo dia e município. Dos 1.611 pares, 365 mudaram de mês. A coincidência isolada não permite atribuir perda de público à concorrência.

**17.07 · Projeto comercial.** O [mapa editorial](2026-12-19_mapa_editorial_anual.md) posiciona 88 quadros principais, 17 de apoio e 12 consultas web e identifica dois controles internos. As 96 páginas propostas dependem de diagramação, conferência dos acessos e aprovação. O parecer v19 registra as decisões em M1 a M12 e conserva as 138 páginas anteriores, totalizando 150.

## Atualização, validação e recuperação

A [atualização automática](2026-12-18_atualizacao_automatica_anual.md) continua a cargo da consolidação anual. Ao abrir ou recarregar, o leitor recalcula as novas leituras com a edição completa disponível. Links fixos mantêm a referência indicada. Esta etapa preservou a API, a fila, a base e os controles de acesso.

- Passaram 71 testes com os dados da edição 800. No navegador, a comparação antes e depois preservou as 119 seções, seus endereços, tabelas e controles, os 164 comandos de CSV, os 56 de PNG e o conteúdo do CSV geral de 834 linhas de dados.
- O teste incluiu teclado, leitura contínua, filtros, roteiros, sete larguras de 320 a 1.440 pixels, três edições arquivadas e uma carga seguinte simulada em ambiente isolado. A equipe não precisou gerar uma nova consolidação em produção.
- O Business recebeu sete arquivos em `estudo/anual/` após conferência e pré-compilação. São `index.cfm`, `anual.js`, `concorrencia.js` e os pares JS e CSS de `editorial` e `inscricoes-editorial`. Conferidos os arquivos servidos, o acesso restrito e a leitura autenticada do calendário automático e dos preços no RJ em referência fixa.
- Para recuperação, conferir o manifesto e as versões em `/var/backups/bqc-et17-19122026-v1/business/`. Usar `baseline/` para os arquivos preexistentes e verificar no manifesto os quatro arquivos novos antes de reverter. Preservar qualquer alteração posterior.

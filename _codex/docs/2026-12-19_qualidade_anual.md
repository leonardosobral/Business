# Controles do estudo anual de 2026

[Plano de evolução](plano_evolucao_estudo_anual_2026.md#qualidade) · [Painel automático](https://business.roadrunners.run/estudo/anual/?ano=2026#plano-anual) · [Edição 800, pacote 11](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11#plano-anual) · Conferência de 19/12/2026.

**Os dez controles estão ativos no Business. A edição ainda é parcial.** O painel liga cada controle ao respectivo quadro e exporta a evidência com edição, pacote, corte e situação. A base disponível vai de 1º de janeiro a 16 de dezembro nos dois anos. O parecer v20 preserva as 150 páginas precedentes e documenta a rodada em N1 a N22. A última página aponta para os dez controles da referência conferida.

## Q01 · Do cadastro ao resultado elegível

O [mapa](https://business.roadrunners.run/estudo/anual/?ano=2026#controle-q01) responde se há informação sobre a prova. A [coleta](https://business.roadrunners.run/estudo/anual/?ano=2026#coleta) responde se o portal recebeu resultados. As duas análises partem do mesmo calendário, usam a data final do evento e se ramificam. A base territorial inclui as provas sem UF. Um cadastro pode corresponder a um evento cancelado e uma lista coletada pode ser parcial.

| Todas as modalidades | 2025 | 2026 |
| --- | ---: | ---: |
| Provas cadastradas | 9.061 | 12.421 |
| Sem coleta | 4.074 | 4.452 |
| Com alguma coleta | 4.987 | 7.969 |
| Com coleta ÷ cadastradas | 55,04% | 64,16% |
| Coletadas sem chegada elegível | 2 | 47 |
| Com pelo menos uma chegada elegível | 4.985 | 7.922 |
| Com chegada ÷ coletadas | 99,96% | 99,41% |
| Com chegada ÷ cadastradas | 55,02% | 63,78% |
| Chegadas elegíveis | 5.146.648 | 6.813.461 |

Uma linha bruta caracteriza coleta. A chegada exige homologação do resultado, status final zero e indicação de conclusão. Uma pessoa pode contribuir com mais de uma chegada no ano. Na revisão R09, a retirada de 1.007 chegadas em 38 provas levou o total de 6.814.468 para 6.813.461. O número de provas com chegadas permaneceu igual.

| Mapeamento nacional por ID | 2025 | 2026 |
| --- | ---: | ---: |
| Base reconhecida pela fonte de UF | 9.044 | 12.416 |
| Com resultado coletado | 4.987 | 7.969 |
| Sem coleta, com link | 1.946 | 1.400 |
| Sem coleta ou link, situação identificada | 311 | 745 |
| Mapeadas, soma das três linhas | 7.244 | 10.114 |
| Mapeadas ÷ base reconhecida | 80,10% | 81,46% |
| Sem informação suficiente dentro dessa base | 1.800 | 2.302 |
| Fora da base do mapa | 17 | 5 |
| Com coleta fora da base do mapa | 0 | 0 |

Cada prova entra na primeira categoria aplicável, na ordem da tabela. A execução 731 da célula 495, revisão 11, usa resultado bruto, link de classificação ou situação conhecida. Desconsidera links trocados em 32727, 27579 e 29104, trata 27579 como situação conhecida e não atribui a observação de setembro a 33615. “Não encontrado” segue pendente. O CSV de mapeamento conserva a composição dos dois anos. Em 2026, as 4.452 sem coleta se distribuem entre 1.400 com link, 745 com situação conhecida, 2.302 pendentes e cinco fora do mapa. Nas próximas edições, descontar do último grupo as que tiverem coleta.

**Conferência independente.** Reproduzimos a parte da consulta 731 até `calendario_pr` e cruzamos os 21.482 IDs em janela com o território do mapa 799. Nenhum ID repetido ou ausente. As marcas de coleta coincidiram nos dois anos. As categorias vieram do resultado congelado. Reconsultar links e observações no cadastro atual mudaria a referência.

Em 2025, a fonte de mapeamento compara `estado` com `tb_uf.uf`. A soma territorial, que padroniza as letras, reconhece mais duas provas, 35289 com “Sp” e 37433 com “Pe”. As outras 15 estavam sem UF. Em 2026, os cinco cadastros sem UF foram 38352, 43488, 46854, 59220 e 59878. Nenhum deles tinha coleta no corte. A coleta nacional pode divergir da coleta da base de mapeamento em outra edição.

O novo seletor territorial cobre Brasil, as 27 UFs e o grupo sem UF. A soma desses 28 grupos confere com a linha nacional nos dois anos. No RJ, por exemplo, as coletas aumentaram de 313 para 539, enquanto a cobertura passou de 57,01% para 56,74% porque o calendário cresceu de 549 para 950. As classes de link e situação só estão disponíveis como agregados nacionais. Um índice estadual de mapeamento exigirá congelar a classe e a UF por ID.

## Q02 a Q07 · Fontes específicas

A [conferência de provas e tempos](2026-12-19_qualidade_provas.md) registra a exclusão de 40615 do ranking, os recortes dos 42 km, a substituição única de Floripa, o tratamento de revezamentos e os critérios de Ritmo e Corrida no Ar. A [conferência de públicos](2026-12-19_qualidade_publicos.md) documenta idade, preços, a simulação de “meia maratona” e a cobertura das contas. As revisões posteriores à edição permanecem separadas das contagens congeladas.

## Q08 · Qual parcela da diferença vem do período?

O [quadro de 2025](https://business.roadrunners.run/estudo/anual/?ano=2026#controle-q08) confronta a publicação v3.10.3 de 09/03/2026, página 3, com o período efetivamente disponível. O material informou 5,3 milhões de concluintes, 9,2 mil eventos e 84,1% de resultados mapeados. A nota sobre os 15,9% restantes não recupera o denominador. A auditoria da regra antiga do Stats, célula 325 rev1, execução 127, encontrou 508 sobreposições e 83,6060% em outra coleta. Não há base para atribuir essa fórmula à publicação nem para calcular uma mudança em pontos percentuais frente aos 84,1%.

Para medir somente o efeito do período, usamos a consulta do mapa 799, célula 590 rev3, até `calendario_pr`. Agrupamos os cadastros ativos de 2025 por `na_janela`, contamos os com `registros_coletados > 0`, os com `concluintes > 0` e somamos `concluintes`.

| Calendário do mapa 799 | Cadastros | Com coleta | Com chegadas | Chegadas |
| --- | ---: | ---: | ---: | ---: |
| Até 16/12/2025 | 9.061 | 4.987 | 4.985 | 5.146.648 |
| De 17 a 31/12/2025 | 266 | 136 | 136 | 169.234 |
| Ano completo na fonte consultada | 9.327 | 5.123 | 5.121 | 5.315.882 |

O total anual é uma conferência datada do calendário dessa fonte. O comparativo com 2026 usa 5.146.648. O intervalo adicional fica fora da coorte pareada. Para decompor o restante entre coletas posteriores, duplicidades e correções, seria necessária uma fotografia por prova da publicação original. Subtrair volumes abreviados daria uma precisão inexistente.

## Q09 e Q10 · Critérios de fechamento

O [controle de fechamento](https://business.roadrunners.run/estudo/anual/?ano=2026#controle-q09) verifica o início, o fim exclusivo, os dois cortes, os indicadores mensais, os metadados das fontes e o catálogo. A última prova com chegada é de 16/12 em 2025 e 13/12 em 2026. A aprovação requer a carga de 01/01 a 31/12, revisão dos casos pendentes e decisão editorial vinculada à edição e ao pacote. O estado “pronta” do catálogo indica disponibilidade técnica.

O [controle de confiança](https://business.roadrunners.run/estudo/anual/?ano=2026#controle-q10) vincula as dez conclusões ao valor, período, base, limite e origem. Há seis consolidadas, duas comparáveis, uma amostral e uma exploratória. A legenda é proposta editorial. A conferência automática verifica os campos, os quadros e a categoria prevista para cada indicador. O aceite da interpretação continua com a equipe.

## Publicação e repetição

O [fluxo automático](2026-12-18_atualizacao_automatica_anual.md) continua acionado pela saída anual congelada. A leitura com catálogo acrescenta `anual_publicacao.cobertura`. O objeto traz somente execução, corte e as contagens de cada categoria por ano. A leitura sem catálogo, os seis complementos, os arquivos de versões fixas e o conteúdo consolidado mantêm a estrutura anterior. A consulta exige a mesma célula, revisão, execução e corte, com resultado congelado, íntegro e bem-sucedido. Divergências impedem a síntese afetada e mantêm os quadros originais.

A publicação de 19/12 no Business incluiu `estudo/includes/AnnualWeb.cfc` e oito arquivos de `estudo/anual/`, a saber `index.cfm`, `anual.js`, `territorio.js`, `guia.js`, `qualidade.js`, `qualidade.css`, `qualidade-provas.js` e `qualidade-publicos.js`. O backup, o manifesto e a pré-compilação estão em `/var/backups/bqc-q01-q10-19122026-v1/business/`. Para recuperar, conferir o manifesto e eventuais edições posteriores, restaurar os cinco arquivos preexistentes de `baseline/` e retirar apenas os quatro novos identificados no manifesto. A operação não requer migração da base.

- 98 testes aprovados na suíte de estudo com quatro referências de leitura e uma simulação. Para repetir, usar `node --test _codex/tests/estudo*.test.cjs`. Os testes de integração recebem caminhos locais separados por vírgula em `ANUAL_QUALIDADE_JSON`, `ANUAL_PROVAS_JSON` e `ANUAL_PUBLICOS_JSON` e um arquivo em `ANUAL_42_JSON`.
- Conferimos o conteúdo anterior das 119 seções, o CSV geral, o inventário anterior e os 11 novos CSVs. Há 175 ações de CSV e 56 de PNG. As referências 733/3 e 798/5 preservam seus quadros e sinalizam a indisponibilidade do detalhamento de Porte por cadastro.
- A validação abrangeu sete larguras de 320 a 1.440 pixels, navegação, filtros, links diretos, sessão administrativa e recusas de acesso. Em ambiente isolado, um mapa divergente suspendeu a síntese. Uma carga simulada até 31/12 alterou a composição do mapeamento e levou Q09 a revisão, sem conceder aprovação. O retorno ao corte de 16/12 restabeleceu os valores anteriores.
- Em produção, verificamos os nove arquivos e 81 dependências, a equivalência com o consolidado, as três edições disponíveis e o leitor autenticado na edição automática e na referência fixa com RJ. Nenhuma carga simulada entrou no catálogo.

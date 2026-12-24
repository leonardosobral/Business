# Tempos de 42 km no anual e no especial de maratonas

Etapa 17.05 do [plano editorial](plano_evolucao_estudo_anual_2026.md#e17) · Conferência em 19/12/2026 · Edição 800, pacote 11 · Dados de 01/01 a 16/12/2026.

**Decisão editorial.** Manter [Os 42 km no relógio](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11#ritmo42-trabalho) em Distâncias e ritmo, com os filtros de gênero, a tabela de origem, o CSV e o aviso de revisão. O especial permite comparar o desempenho das dez maiores provas elegíveis. Falta ali a distribuição nacional dos tempos por faixa e gênero. Além disso, os cortes de tempo e de distância diferem.

Conservar os quatro quadros gerais do capítulo de [Maratonas](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11#maratonas) sobre volume e evolução, sedes, perfil e maiores provas. Preservar também o [cruzamento com as meias](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11#maratonas-meias) e a [revisão do cadastro](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11#maratonas-revisao).

## O que cada fonte permite dizer

| Questão | Anual · distribuição nacional | Especial · dez maiores |
| --- | --- | --- |
| Origem na edição 800 | Célula 489, revisão 6, execução 675 | Célula 490, revisão 4, execução 676 |
| Recorte | Rua, distância de 42 a menos de 43 km e tempo válido. Distância efetiva e modalidade em revisão. | Rua, de 42 a 42,2 km, ranking elegível e tempo positivo. Exclui PCD pela marcação e por termos de modalidade. |
| Cobertura | 79.614 chegadas com tempo válido | 50.743 chegadas nas dez maiores, dentro de 79.090 em 96 eventos |
| Limite de quatro horas | **Até** 4h, incluindo 04:00:00 | **Abaixo de** 4h, excluindo 04:00:00 |
| Resultado | 33.262 de 79.614, ou 41,78% | 22.207 de 50.743, ou 43,76% ao somar as dez provas |
| Detalhamento | Cinco faixas no geral, feminino e masculino | Menor tempo, média e mediana por prova, cortes sub-4h, sub-3h e sub-2h30, grupos e pódio |

O percentual agregado das dez provas foi recalculado pela soma dos numeradores dividida pela soma das bases. A diferença entre os percentuais não mede o efeito de terminar em quatro horas exatas. A seleção de eventos, a distância e a elegibilidade também mudam. As séries agregadas não permitem isolar a quantidade em 04:00:00. O volume de 79.090 do especial incorpora uma única substituição em Floripa, de 3.608 chegadas operacionais por 3.592 oficiais, sobre a base de 79.106.

### Distribuição que precisa permanecer acessível no anual

| Chegadas por faixa | Geral | Feminino | Masculino |
| --- | ---: | ---: | ---: |
| Até 3h | 3.464 | 206 | 3.203 |
| Acima de 3h até 3h30 | 9.572 | 916 | 8.644 |
| Acima de 3h30 até 4h | 20.226 | 3.791 | 16.433 |
| Acima de 4h até 4h30 | 19.387 | 5.192 | 14.194 |
| Acima de 4h30 | 26.965 | 8.551 | 18.414 |
| **Total** | **79.614** | **18.656** | **60.888** |
| **Acumulado até 4h** | **33.262** | **4.913** | **28.280** |

As duas seleções de gênero deixam 70 chegadas fora de sua soma, 69 delas em até quatro horas. Conservar o denominador da coluna Geral. As faixas de classificação do Corrida no Ar também têm universo próprio.

A [manutenção de revezamentos](../sql/manutencao-2026/registro.md) documentou apurações posteriores em bases diferentes. A edição 800 ainda identifica 675 e 676 nesses indicadores. A revisão nacional R09 não comprova, por si só, a incorporação das apurações 776 e 773 de revezamentos. Não descontar manualmente 613 ou 560 resultados. Reapurar e conferir as séries quando as fontes congeladas mudarem.

## Edições, links e exportações

- O anual permite [fixar a edição 800 e o pacote 11](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11#ritmo42-trabalho) ou [acompanhar a última edição pronta](https://business.roadrunners.run/estudo/anual/?ano=2026#ritmo42-trabalho).
- O [especial arquivado](https://business.roadrunners.run/estudos/lancamento/maratonas-anual.cfm?ano=2026) conserva a execução 733. O especial com `edicao=atual` abre a edição automática, inclusive nos links de [tempos](https://business.roadrunners.run/estudos/lancamento/maratonas-anual.cfm?ano=2026&edicao=atual#maratonas-2) e [sub-4h](https://business.roadrunners.run/estudos/lancamento/maratonas-anual.cfm?ano=2026&edicao=atual#maratonas-3). Esses endereços não fixam 798 ou 800. Ao citar, conferir a execução indicada na capa. O acesso continua restrito.
- O CSV geral do anual tem 834 linhas de dados. As três séries `performance_42k_geral`, `performance_42k_F` e `performance_42k_M` respondem por 15 delas. O botão do quadro exporta cinco linhas da seleção ativa.
- O [adaptador do especial](../../estudos/lancamento/maratonas-anual.js) limita a exportação geral às séries iniciadas por `maratonas_`. Na edição 800, são 24 séries e 235 linhas de dados. Nenhuma das 15 linhas de distribuição nacional entra nesse arquivo. Os CSVs dos quadros de tempos e sub-4h se organizam por prova.

A [conferência reproduzível](../tests/estudo_conferencia_42km.test.cjs) executa os dois adaptadores de exportação e cruza contagens, denominadores, percentuais, faixas e corte. Foram lidas as edições 733/3, 798/5 e 800/11, a resposta automática 800 e a simulação isolada 915100/11. As distribuições e os totais acima coincidiram nos cinco arquivos. Nos arquivos históricos essa comparação aplica o código do especial aos dados disponíveis localmente. A consulta pelo link automático pode abrir outra edição.

Na raiz do Business, executar `node --test _codex/tests/estudo_conferencia_42km.test.cjs`. Para conferir também uma resposta anual local já autorizada, definir `ANUAL_42_JSON` com o caminho do arquivo fora do repositório. O teste não consulta o servidor. O [fluxo automático](2026-12-18_atualizacao_automatica_anual.md) continua responsável por preparar cada edição.

Só reavaliar a equivalência se for possível reabrir a mesma edição, demonstrar os mesmos critérios e reproduzir as cinco faixas nas três seleções, nos quadros e nos CSVs, preservando as referências existentes. Qualquer retirada continua dependendo de decisão editorial específica.

# Migração dos resumos de resultados

**Adiada em 17/12/2026 · sem data de retomada.** O diagnóstico está concluído. A equipe ainda precisa decidir se a tabela `tb_resultados_resumo_2025` será a fonte única dos resumos. Manter a carga anual do estudo baseada em `tb_resultados`. Esta migração não é um requisito de publicação do anual.

**Primeiro passo ao retomar** — ler as versões vigentes do notebook e das rotinas do DBA, repetir a auditoria em modo de leitura e comparar com a posição abaixo. Começar pelos eventos 42856 e 44156. Não executar o SQL de mudança da coluna inteira da tabela antiga enquanto a estratégia estiver em aberto.

## Referência de 17/12

[Business · Estudo · Manutenção da base](https://business.roadrunners.run/estudo/?caderno=6&secao=70) · Caderno 6, seção 70. O [plano resumido](2026-12-17-resumos/nota-notebook.md) está na célula 551, revisão 1. A célula 550, revisão 1, execução congelada 583, verifica distâncias em 506 eventos. A consulta de conciliação por evento está no pacote técnico.

| Brasil · eventos ativos por data final | 2025 | 2026 até 17/12 |
|---|---:|---:|
| Fichas com registros em pelo menos uma das três fontes | 5.189 | 8.109 |
| Conclusões elegíveis no detalhe | 5.382.537 | 6.873.185 |
| Conclusões no resumo antigo | 5.384.222 | 6.871.026 |
| Conclusões na versão 2025, apenas sexo nulo | 5.393.134 | 6.908.265 |
| Fichas com divergência entre fontes | 47 | 131 |
| Destas, fichas com resumo novo sem detalhe | 7 | 86 |
| Conclusões do resumo novo sem detalhe nessas fichas | 8.891 | 31.714 |

Contagens operacionais por ficha, antes da deduplicação editorial. Os 86 casos já fazem parte dos 131. Todos os 86 tinham observação preenchida, que também os excluía da fila automática. O histórico registra exclusão manual em dois casos. A causa dos demais segue aberta. A ausência de detalhe, por si só, não autoriza apagar o resumo.

## Etapas para retomada

### 1. Refazer a conferência · DBA e manutenção

- [ ] Ler a revisão atual da célula 550 e das consultas de apoio. Conferir alterações desde 17/12 nas importações, exclusões, views e chamadas dos sites. Preservar o congelamento 583 e as alterações do DBA.
- [ ] Repetir a consulta `auditar-resumos.sql` do pacote, revisar o corte do ano e os filtros atuais do crawler. A expressão de fila usa o ano corrente e muda depois da virada. Comparar as listas por ID de evento. Registrar data, totais e explicação para entradas e saídas.
- [ ] Classificar as divergências por ausência de detalhes, ausência de resumo, edição incorreta, exclusão, diferença de elegibilidade ou defasagem. Conferir a fonte de cronometragem antes de propor recuperação ou remoção.

**Saída** — lista atual com causa ou encaminhamento por ficha e decisão sobre a fonte de referência. Se o problema alcançar o detalhe usado no anual, abrir uma pendência específica do estudo.

### 2. Impedir novas divergências · Business, RunnerHub e DBA

- [ ] Conferir os caminhos de excluir resultados, reimportar, consolidar e transferir fichas. A exclusão manual encontrada removia o detalhe e a tabela antiga. Distinguir a exclusão de resultados da exclusão do evento inteiro, que tem cascata.
- [ ] Planejar atualização atômica dos dois resumos durante a transição. Revisar `gera_resultados`, `atualiza_resultados_resumo`, `atualiza_resultados_resumo_2025`, `atualiza_resumo_geral` e rotinas de conciliação. Restringir a atuação à prova tratada e preservar edições manuais.
- [ ] Testar em homologação uma exclusão, uma reimportação repetida, uma consolidação e uma falha intermediária. Verificar a fila e a cobertura do Stats.

**Saída** — dados consistentes após cada operação, repetição sem duplicidade e falha sem gravação parcial.

### 3. Definir o contrato e corrigir o histórico · DBA e APIs

- [ ] Decidir se a nova tabela atende todos os consumidores. Para o total usar `sexo IS NULL`. Para as aberturas usar `sexo IS NOT NULL`. Em 59220, 85 + 36 = 121. Somar o total novamente daria 242.
- [ ] Preservar a distância decimal e o indicador `concluintes_sub3`, ausente na nova. A regra antiga usa tempo total inferior a três horas e percurso de pelo menos 42 km. Documentar eventual mudança de critério separadamente. Propor uma view de compatibilidade para as linhas gerais.
- [ ] Conciliar por evento, distância exata, modalidade e sexo. Exemplos de regressão incluem 46854 (300, 600 e 900 m e 1 km), 59878 (11,4 km), 33016 (6,1 km registrados como 61) e 46568 (507 conclusões separadas por grafia). Confirmar também 21,097 e 42,195 km.
- [ ] Ensaiar o reprocessamento de um lote pequeno com cópia dos registros afetados, verificação dos totais, tempos e percentis e reversão por lote. Tratar só casos com origem comprovada.

**Saída** — nenhum desvio inexplicado no lote. As exceções aceitas devem ter fonte, motivo e decisão registrados. Os testes de 2026 partem de 886 grupos arredondados e 13 a revisar na antiga, além de 31 a revisar na nova, com possível sobreposição.

### 4. Migrar os consumidores em etapas · responsáveis pelos produtos

- [ ] Começar pelas leituras paralelas em homologação. Validar as views `vw_evento_corridas`, `rh_stats_obs_resultado_por_grupo` e `akkio_bi_vw_resultados_resumo`, inclusive dependentes externos.
- [ ] Business e RunnerHub — confrontar BI, agendas, parceiros, Stats, homologação, fila e conciliação. Distinguir presença de resultados de contagem de concluintes.
- [ ] Road Runners e LiveRunners — conferir fichas, busca, histórico, API autenticada, campos `summary` e `genderSummary`, sub-3 e cache de última edição. O endpoint retornou 401 no teste sem credencial.
- [ ] OpenResults e Brasil Gigante — validar cartões, catálogo, ranking, estatísticas e maratonas. Corrigir conversões para inteiro e filtros de distância conforme o critério de cada produto.
- [ ] Trocar um consumidor por vez. Em caso de regressão, voltar a leitura para a fonte anterior e manter os dois resumos atualizados até concluir a revisão.

**Saída** — paridade de volumes, precisão, tempos e contrato, ou diferenças aprovadas e justificadas. Registrar o aceite e o caminho de reversão de cada produto.

### 5. Avaliar aposentadoria da antiga · decisão separada

- [ ] Refazer o inventário e observar tráfego durante um ciclo que inclua importação, fechamento, relatórios e integrações. Confirmar que não restam consumidores diretos ou indiretos.
- [ ] Conferir backup e restauração testada, dependências, permissões e reversão. Solicitar aprovação específica antes de interromper gravações ou remover objetos. Não usar remoção em cascata.

**Saída** — decisão explícita de manter, desativar ou retirar a tabela. Nenhuma dessas ações foi executada ao registrar este plano.

## Registro da próxima rodada

| Data | Responsável | Etapa | Evidência e decisão | Próxima ação |
|---|---|---|---|---|
| 17/12/2026 | A definir | Diagnóstico concluído | Mapa, 178 divergências e execução 583 preservados | Ao retomar, iniciar pela etapa 1 |

## Arquivos para retomar

- [Mapa interativo dos consumidores](2026-12-17-resumos/mapa-resumos.html) e [inventário dos 96 arquivos](2026-12-17-resumos/arquivos-resumos.csv).
- [178 divergências de 2025 e 2026](2026-12-17-resumos/divergencias-resumos.csv) e [consulta de conferência por evento](2026-12-17-resumos/auditar-resumos.sql).
- [Análise anterior das distâncias](2026-12-17_resumo_km.md). A migração que altera diretamente a tabela antiga permanece em espera.
- [Cópia da consulta de distâncias da célula 550](../sql/manutencao-2026/percursos-resumo.sql). Antes de editar, comparar com a revisão vigente no notebook.

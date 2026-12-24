### 16/12/2026 · Resultados transferidos para São Paulo e revisão da função de idades

**Transferência concluída na origem.** Foram transferidos da [ficha 37644 de Caém](/eventos/?id_evento=37644&sessao=dados) para a [ficha 33084 de São Paulo](/eventos/?id_evento=33084&sessao=dados) os 1.559 resultados oficiais da Corrida e Caminhada da Consciência de 20/11/2025. Conferência por ID e assinatura de linha, incluindo tempos, números de peito e chaves. Lote, área temporária, processamento, auditoria da importação e resumos acompanharam as chegadas. Preservados os três registros de desvinculação. Os dois cadastros continuam ativos. O link e a indicação de resultado completo foram retirados de Caém. A prova baiana aguarda a própria classificação. O serviço gerou uma nova auditoria pendente e vazia para Caém.

| Percurso de São Paulo | Mulheres | Homens | Total |
|---|---:|---:|---:|
| 5 km | 572 | 381 | 953 |
| 10 km | 245 | 361 | 606 |
| Total | 817 | 742 | 1.559 |

**Conferência mensal na origem.** Mesma consulta da célula 460, versão 2, com os dois meses afetados. Em novembro de 2025 as conclusões passaram de 722.366 para 723.925 e as provas coletadas de 770 para 771. Em fevereiro de 2026 passaram de 187.378 para 185.819 e de 224 para 223 provas coletadas. O total dos dois meses não mudou. O lote aparece uma única vez nas views operacionais de resultados e histórico.

**Atenção antes de publicar.** Manter os congelamentos antigos para referência. A view auxiliar de comparação 20261216_r2 reúne 2025 ao vivo e 2026 congelado. Depois da transferência ela ainda lista 1.559 linhas em cada ficha. Não usar essa versão para recalcular o comparativo. Renovar a carga versionada do anual e verificar uma única ocorrência por ID de resultado antes de usar os números. O rascunho 442 permanece anterior à mudança.

**Manutenção de 2026.** Novos congelamentos das nove verificações, na ordem das células 469 a 477, são 479, 471, 478, 474, 470, 472, 475, 473 e 476. A execução 471 contabiliza 26 provas com resultados sem correspondência municipal única, com 7.629 conclusões. As 10 cidades vazias e 5 UFs ausentes não têm conclusões no recorte. A saída de 37134 da fila de UF decorre de inativação independente desta operação.

**Faixas etárias.** A nova função já está instalada. Seu script cria e testa a definição, sem atualizar os valores anteriores de idade_range. O diagnóstico detalhado da célula 508, execução 477, confirma os mesmos 187.280 alertas da execução 461 em 2.161 provas. Na Chevrolet Run, os 282 registros de M-36-41 ainda têm a faixa de 36 a 40. A função agora retorna 36 a 41.

A simulação da primeira rodada de reprocessamento histórico selecionou 179.611 registros com a faixa gravada anterior intacta e a próxima faixa começando no ano seguinte ao teto, na mesma prova, distância e sexo. Deixou 7.188 sem essa vizinha, 468 com sobreposição e 13 com código ambíguo para revisão. Arquivo para o DBA em `_codex/sql/2026-12-16_reprocessar_faixas_i06.sql`. Sem execução de atualização das faixas nesta rodada. Reexecutar 473, 474 e 508 após a correção e reavaliar o grupo de categorias por extenso em separado.

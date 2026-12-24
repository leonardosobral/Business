# Edições de provas • 23 de dezembro de 2026

## Origem da fila

Às 20h06 de Brasília, a [revisão do Business](https://business.roadrunners.run/administracao/agrega-revisao/) mostrava 442 grupos. Das 45 exceções de 18/12, oito continuavam pendentes. Às 23h13 de 22/12, uma geração administrativa criou 436 grupos entre 8617 e 9052. Os dois primeiros já tinham sido aplicados na listagem. Dos 434 restantes, 405 tinham um vínculo, 17 tinham duas fichas livres e 12 tinham destinos divergentes.

O gerador reserva cada ficha durante a análise de uma rodada e enquanto a proposta está pendente. Ao concluir a revisão, ela pode servir de referência para uma edição de outro ano. O cruzamento dos IDs nas notas históricas encontrou 406 pares já indicados como pistas. Outros 27 contêm fichas incluídas após a geração de 18/12. No par restante, o histórico da ficha 59803 da Sun Run em Jequié registra a retirada de “COPIA DE” do nome em 22/12. Nenhum dos 434 repetia um par anterior de dois IDs. Os eventos do grupo 8674 já pertenceram juntos ao grupo 3554, de 48 fichas do circuito Angeloni. O par em questão é específico da etapa de Florianópolis.

## Lote ED2427-2312-01A28BEE

O proprietário autorizou expressamente os 326 pares recomendados. A transação das 20h13 de 23/12 preencheu 335 vínculos antes vazios. Foram 317 inclusões em 299 agregadores existentes e nove criações de dois eventos cada, com IDs 6129 a 6137. Os dois casos de homônimos receberam os sufixos de Garanhuns e Guaraciaba. O nome de Natal de Encantos preserva a parte comum às duas edições e omite o subtítulo específico de 2025.

A seleção revalidou as correspondências com o calendário atual de 2024–2027. Foi feita uma simulação dos vínculos e das demais comparações em cada destino, com conferência de cidade, tipo, numeração, época, nome, chegadas, participação feminina e distribuição por distância. Os casos sem resultados receberam avaliação de identidade pelo cadastro e pela sequência quando disponíveis. Permaneceram para análise os conflitos, as oito pendências anteriores e suspeitas como edição repetida, cadastro paralelo, modalidade diferente, percursos incompatíveis, alertas altos ou vínculos que recuperariam uma combinação ignorada. O grupo 9024, por exemplo, recolocaria juntas as duas fichas do grupo 8034. O grupo 9050 compara etapas distintas da CICORRE na UFPE e na UFRPE, ambas com 4 e 8 km.

| Período | Pares aplicados | Com chegadas nas duas fichas | Pendências após o lote |
| --- | ---: | ---: | ---: |
| 2024–2025 | 250 | 162 | 60 |
| 2025–2026 | 3 | 2 | 0 |
| 2026–2027 | 59 | 0 | 13 |
| 2024–2026 | 8 | 4 | 30 |
| 2025–2027 | 6 | 0 | 11 |
| 2024–2027 | 0 | 0 | 2 |
| Total | 326 | 168 | 116 |

A leitura posterior conferiu os 326 grupos e 652 candidatos contra os recibos, os vínculos das provas e a integridade dos 4.357 agregadores e 10.053 vínculos anteriores. Foi gravada uma nota do lote nos grupos e candidatos, sem identificar um administrador como revisor individual. A fila de 116 pendências inclui 14 conflitos e 102 casos para conferência. Na contagem bruta do painel geral, somam-se três grupos antigos, 5192 e 5947 já com destino único e 6083 com um único candidato ativo.

## Efeito na auditoria

As 326 ligações entre pares permitiram mais 341 comparações com outras edições. Entre as 667 novas comparações, 248 ficaram sem alerta, 329 pedem conferência dos dados, 90 pedem atenção e nenhuma atingiu prioridade alta. São combinações de edições, com possível repetição das mesmas chegadas. Na [janela principal](https://business.roadrunners.run/administracao/agrega-revisao/?aba=auditoria&recorte=2025-2026) entraram seis comparações, três delas com resultados nos dois anos.

| Série | Agregador | Origem | Chegadas em 2025 e 2026 |
| --- | ---: | --- | --- |
| Jingle Bells | 5596 | Direta | 4.443 e 3.200 |
| Corredores do Vale | 2420 | Direta | Sem coleta em 2025 e 969 em 2026 |
| Natal de Encantos | 6129 | Direta | 1.723 e 1.741 |
| Polícia Penal do Ceará | 5675 | Outra edição do mesmo agregador | 1.262 e 960, com mudança sazonal de 106 dias |
| Nossa Senhora da Penha | 217 | Outra edição do mesmo agregador | Sem chegadas nos dois anos |
| São Francisco de Assis | 5710 | Outra edição do mesmo agregador | Sem coleta em 2025 e 188 em 2026 |

Uma nova simulação de descoberta com 30.181 fichas mostrou apenas uma sugestão disponível fora da fila, entre 9980 e 50265 da Corrida Rústica de Pé de Serra. É uma pista entre 2024 e 2027 com 60 dias de diferença sazonal, fora do lote autorizado. A simulação não adicionou pendências. A edição anual do estudo não foi recalculada. Resultados, percursos e circuitos ficaram fora da escrita.

## Recuperação

O backup privado em `/var/backups/business-agrega-ed2427-2312-01a28bee` inclui o estado anterior dos registros afetados, o manifesto, as verificações, o recibo e o arquivo de reversão por grupo. SHA-256 do manifesto descompactado `payload.json` em 23/12, `7580abc13f0151b5e7536ea0871229d16a0568cdd0b4edea1223a02291be4b06`. O roteiro de reversão foi gerado e conferido sem execução na base operacional. Para eventual reversão autorizada, testar em cópia isolada e selecionar os IDs dos grupos explicitamente. Interromper em caso de divergência de versão ou novas referências. Preservar agregadores preexistentes e sequências.

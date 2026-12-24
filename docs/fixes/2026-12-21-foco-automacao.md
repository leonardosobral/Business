# Automação dos conflitos da Foco Radical em 21/12/2026

O [job 8](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=8#historico-recente) continua ativo a cada 60 minutos. O limite é de 20 eventos por execução, com 70 pontos para considerar uma sugestão e 80 para vinculação automática. A publicação alterou somente `api/foco/jobs/match-events.cfm`. As [regras da decisão](../../api/foco/jobs/README.md) documentam os critérios e os retornos. Os [conflitos em aberto](https://business.roadrunners.run/administracao/foco-revisao/?status=conflict) permanecem fora da seleção rotineira do cron.

## Comparação com a análise anterior

Na reprodução isolada foram usados os dados das [291 decisões originais](2026-12-21-foco-conflitos.md), antes da correção. O código recalculou as notas das 331 sugestões. A comparação incluiu o estado final de cada evento, o ID da galeria escolhida e o ID de origem de cada transferência. A versão publicada não usa uma lista de IDs conhecidos.

| Decisão | Análise anterior | Simulação |
|---|---:|---:|
| Galeria transferida | 20 | 20 |
| Vínculo existente confirmado | 7 | 7 |
| Sugestão descartada | 241 | 241 |
| Conflito para revisão | 23 | 23 |

Um caso dependeu de uma segunda busca. O evento 9339 ainda tinha uma galeria de 2024 que não apareceu na busca de 2023. Quando o evento 13221 recebeu a galeria 30803, a origem voltou à fila. Sem aquele vínculo, a sugestão restante para o evento 9339 foi descartada porque já pertencia a uma prova compatível. Uma nova passagem sobre os vínculos corrigidos não propôs outras transferências.

## Verificações

- O ColdFusion passou nas 46 verificações de decisão. A reprodução das 291 decisões, também no ColdFusion, teve zero divergências.
- O teste em PostgreSQL em memória aplicou as 20 transferências, comparou os vínculos e preservou as decisões manuais. A reversão foi testada tanto depois da retirada do primeiro vínculo quanto depois do lote completo. Os dados voltaram ao estado inicial nos dois testes.
- A consulta autenticada em produção com `dryRun=true` processou 20 eventos sem erros. Três simulações por ID verificaram um conflito preservado, um descarte e um vínculo confirmado. As requisições GET e POST sem autorização retornaram 405 e 401, respectivamente.
- A execução agendada das 17h08 de Brasília retornou HTTP 200 em 7,249 segundos. Os 20 eventos ficaram em `not_found` e os 20 receberam nova data de busca. Não houve erro, transferência nem novo conflito nessa rodada. A consulta posterior confirmou os 23 IDs originais em revisão e 12.792 vínculos ativos para 12.792 galerias distintas.

## Publicação e recuperação

O arquivo foi publicado às 17h00 de Brasília. A cópia privada do arquivo anterior, os hashes e o recibo estão em `backup-20261221-04`. Para reverter o código, conferir o arquivo atual contra `after` do manifesto e a cópia contra `before`. Interromper se os hashes divergirem. Repor somente esse arquivo, mantendo seus metadados. A reversão do código não desfaz decisões já gravadas. Cada transferência mantém o vínculo anterior como `unlinked` com a identificação do destino.

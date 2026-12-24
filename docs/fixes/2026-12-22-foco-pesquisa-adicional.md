# Foco Radical — pesquisa adicional em oito conflitos

Em 22/12/2026, às 7h59 de Brasília, publiquei a versão `2026-12-22.2` do [cron 8](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=8#historico-recente). A agenda permanece ativa a cada 60 minutos, com até 20 eventos por lote e limite de 80 pontos para vinculação automática.

Os oito casos já haviam sido corrigidos na [revisão de 21/12](2026-12-21-foco-fontes-oficiais.md). As regras da [versão anterior](2026-12-22-foco-consulta-oficial.md) reproduziam dez das 18 decisões. A nova versão reproduziu as 18, sem reabrir os casos nem repetir as gravações.

## Decisões reproduzidas

O cron confere a identificação atual da galeria na Foco, a data, o município e a UF. As pesquisas abaixo complementam os dados das fichas, sem usar os IDs da tabela como critérios. As quatro manutenções encerram somente a sugestão concorrente. As quatro transferências indicam a origem e o destino no Business.

| Caso | Galeria | Decisão simulada | Confirmação adicional |
|---|---|---|---|
| 3601 · Cross Country Timbó | 22689 | Manter 1410 | A [Catarina Run](https://www.catarinarun.com.br/evento/cross-country-timbo-2023) confirma a prova em 23/04/2023. A UF aparece por extenso. As duas fichas indicam a mesma galeria. |
| 9346 · Corredores do Vale PNZ | 28678 | Manter 9143 | A [Foco](https://www.focoradical.com.br/evento/20231105-3-edicao-desafio-corredores-do-vale-pnz-2023-petrolina-petrolina) confirma a terceira edição em Petrolina em 17/12/2023. Ambas as fichas têm a mesma referência e edição. O ano no nome do titular está desatualizado. A antiga inscrição da Cronoschip está indisponível. |
| 9421 · Saúde Sem Limite | 32217 | Manter 8802 | A [inscrição em Carvalhos](https://www.portaldascorridas.com.br/event-details/corrida-da-saude-de-carvalhos) confirma município, UF e data em 22/10/2023. O endereço aparece em texto. As duas fichas indicam a mesma galeria. |
| 27679 · Running Fortaleza Stark | 83728 | 27131 → 27679 | O [calendário da Porto](https://blog.portoseguro.com.br/porto-trackfield-experience-2025-confira-o-calendario-completo) separa a geral da Kids em 15/02/2025. O título da galeria identifica a geral. |
| 38106 · Circuito Farmais | 182240 | 36458 → 38106 | A [RaceTag](https://resultados.racetag.com.br/bikedracena/data/events.json) identifica Junqueirópolis na 3ª etapa em 20/09/2026 e Presidente Venceslau na 2ª em 21/06. A [galeria](https://www.focoradical.com.br/evento/20260920-circuito-de-corridas-farmais-3a-etapa-presidente-venceslau-4064) ainda menciona a sede anterior no endereço. O vínculo era legado e sem autoria, embora o estado registrasse revisão. |
| 40342 · Corrida do Dragão | 193172 | 39129 → 40342 | O [Atlético Goianiense](https://atleticogoianiense.com.br/noticias/corrida-do-dragao-2026.html) identifica a quarta edição de 29/03/2026, com largadas geral às 6h30 e infantil às 9h. A galeria identifica a edição geral. |
| 45304 · Night Run | 304444 | Manter 51943 | A [ChipRun](https://chiprun.com.br/evento/2a-night-run-paraiso-da-serra/) confirma a 2ª Paraíso da Serra. O [resultado da outra ficha](https://www.supercrono.com.br/resultados/result/#/1-neumarkt-night-run-2026) identifica a 1ª Neumarkt. As chegadas não coincidem por nome e número. A possível inconsistência dos resultados do 45304 continua separada da conciliação de fotos. |
| 59827 · RioMar Fortaleza II | 33760 | 10603 → 59827 | A [Fotop](https://fotop.com.br/fotos/webservices/eventos/nome-eventos?h=1&n=riomar%20fortaleza%20ii) e o [título da Foco](https://www.focoradical.com.br/evento/20241020-corrida-trackefield-iguatemi-fortaleza-fortaleza) confirmam RioMar II em 20/10/2024. O endereço antigo ainda menciona Iguatemi. |

## Limites e verificação

As fontes disponíveis podem mudar. O cron usa domínios e formatos reconhecidos, com o mesmo limite de 16 consultas adicionais por lote. Uma pesquisa complementar incompleta pode voltar à fila uma vez. Se faltar comprovação, o conflito permanece em revisão. As [regras e os limites](../../api/foco/jobs/README.md) descrevem as restrições de transferência e de acesso.

- As regras de base reproduziram as 291 classificações originais. A simulação dos 23 casos históricos consultou fontes reais em lotes, com 51 requisições e nenhuma divergência de situação, galeria ou origem.
- Passaram 288 verificações no ColdFusion e dez testes com PostgreSQL em memória. Nove comandos de gravação foram validados por `EXPLAIN` sem execução. Uma reserva inválida foi rejeitada.
- Após a publicação, a simulação dos oito casos com os módulos de produção fez 22 consultas em lotes e confirmou as oito decisões. As oito chamadas autenticadas ao endpoint em `dryRun` retornaram HTTP 200 sem erros. Uma processou 20 eventos, cinco confirmaram as dúvidas e duas verificaram decisões anteriores.
- A leitura de produção confirmou 12.790 vínculos ativos para 12.790 galerias distintas e os [cinco conflitos restantes](https://business.roadrunners.run/administracao/foco-revisao/?status=conflict) nos eventos 13120, 13480, 25802, 41260 e 48966. Os motivos estão na [revisão dos 23 casos](2026-12-21-foco-fontes-oficiais.md#cinco-decisões-que-precisam-de-revisão).
- O endpoint retornou 405 para GET e 401 para POST sem credencial. Os três módulos auxiliares retornaram 404 no acesso direto.

## Recuperação

A cópia privada em `backup-20261222-15` contém os arquivos anteriores, o manifesto e o recibo. Para reverter, conferir os hashes atuais com o recibo, interrompendo se houver alterações posteriores. Restaurar `match-events.cfm`, `official-review.cfm` e `official-fetch.cfm` a partir de `before/`. Retirar apenas o novo `official-research.cfm` após restaurar o módulo que o inclui. Conferir novamente as proteções e a versão anterior em simulação. A publicação não alterou o esquema nem os dados das provas.

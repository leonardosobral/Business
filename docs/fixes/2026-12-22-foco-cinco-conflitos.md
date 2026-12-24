# Foco Radical — revisão dos cinco conflitos restantes

Em 22/12/2026, às 8h33 de Brasília, a correção em produção resolveu três dos cinco conflitos do [lote original de 291 casos](2026-12-21-foco-conflitos.md). A [fila do Business](https://business.roadrunners.run/administracao/foco-revisao/?status=conflict) ficou com **dois conflitos e 289 resolvidos**. O [cron 8](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=8#historico-recente) recebeu a versão `2026-12-22.3` e continua ativo a cada 60 minutos.

## Correções aplicadas

| Caso | Decisão | Evidência |
|---|---|---|
| 13480 · Vitória de Santo Antão | Mantida a [galeria 34322](https://www.focoradical.com.br/evento/20240114-1a-corrida-do-cgb-2024-vitoria-de-santo-antao-vitoria-de-santo-antao) em 10815. Encerrada a sugestão concorrente. | O [logo da galeria](https://cdn.focoradical.com.br/newfoco/logos/2024011210520920240110151054Logo-1-GCM-removebg-preview.png) identifica a corrida do 1º GB, mesmo com CGB no título. O [Diário Oficial da ALEPE, p. 5](https://www.alepe.pe.gov.br/servicos/download.php?arquivo=%2FFlip%2Fpubs%2Fdiario-oficial-2022-09-21%2FFlip.pdf#page=5) identifica o grupamento e o município. A inscrição antiga não foi usada como prova. |
| 25802 · Itaquaquecetuba | Mantida a [galeria 81809](https://www.focoradical.com.br/evento/20241229-super-corrida-de-ano-novo-itaquaquecetuba) em 25801 e preservadas as referências nos dois cadastros. | A Foco nomeia as duas provas em uma galeria com 32.479 fotos. As inscrições de [Ano Novo](https://www.ticketsports.com.br/e/super-corrida-de-ano-novo-70471) e [Safari](https://www.ticketsports.com.br/e/corrida-kids-aventura-no-safari-70461) confirmam o mesmo parque em 29/12/2024, com horários distintos. O sistema aceita um único titular. |
| 41260 · Jacareí | A [galeria 262482](https://www.focoradical.com.br/evento/20261017-corrida-e-caminhada-da-saude-jacarei-559) passou de 41259, Kids, para 41260, noturna. | O [hospital](https://www.hsfa.org.br/blog/6a-edicao-da-corrida-e-caminhada-da-saude) confirma a data e o local. A [Cronoserv](https://www.cronoserv.com.br/evento/3744) identifica a prova noturna e a [Fotop](https://fotop.com.br/events/6-corrida-e-caminhada-da-saude-hospital-sao-francisco-edicao-noturna/e/301452) informa largadas às 16h e às 20h. As 9.140 fotos dos dois fotógrafos têm horários entre 19h08 e 21h26. Nenhuma coincide com a largada infantil. |

Foram conferidos os horários informados pelas câmeras. Não houve reconhecimento facial nem download das fotos dos atletas. A origem de Jacareí ficou registrada como `unlinked` para preservar o histórico. Nenhum cadastro de prova, resultado, marcador de duplicidade ou candidato foi alterado. O cadastro 10815 mantém o estado antigo de revisão, mas sua única sugestão corresponde à própria galeria ativa e não aparece como revisão pendente no painel.

## Conflitos restantes

- [13120 · Boca Loka](https://business.roadrunners.run/administracao/foco-revisao/?status=conflict&busca=13120) mistura o nome da [21ª Boca Loka](https://www.focoradical.com.br/evento/20240623-21a-corrida-da-fogueira-boka-loka-2024-jaboatao-dos-guararapes), de 23/06/2024 em Jaboatão, com a data, a cidade e o organizador da [52ª Corrida da Fogueira do Náutico](https://nautico-pe.com.br/public/noticias/4425/confira-os-resultados-da-52-corrida-da-fogueira), de 30/06 no Recife. A [FEPA, p. 5](https://atletismope.com.br/arquivos/resultados/0979120de3d91fddf9fada1aad2444b3.pdf#page=5) distingue as provas. É preciso confirmar qual delas o cadastro representa. Mantidos o vínculo 39492 no evento 22664 e o 13120 sem galeria ativa.
- [48966 · Empório Prime](https://business.roadrunners.run/administracao/foco-revisao/?status=conflict&busca=48966) tem [galeria sem fotos](https://www.focoradical.com.br/evento/20261018-emporio-prime-ilheus-27788). A [geral](https://www.races.com.br/1-corrida-emporio-prime) e a [Kids](https://www.races.com.br/corrida-kids-emporio-prime) anunciam 10/01/2027 às 6h30 em endereços diferentes. Mantido o vínculo existente em 49467. A próxima consulta fica elegível em 11/01/2027 às 12h no relógio do banco. Sem confirmação da cobertura, a dúvida permanece.

## Verificação

A [documentação do cron](../../api/foco/jobs/README.md) descreve as condições de cada decisão. A comparação usou os 23 casos históricos com os dados anteriores e fontes reais, em lotes com renovação dos limites de rede. Foram reproduzidas as 18 decisões anteriores e as três novas, mantendo as duas dúvidas. Passaram 336 verificações em ColdFusion e dez testes de armazenamento em PostgreSQL em memória. Foram validados nove comandos de escrita por `EXPLAIN`, a recusa de uma reserva inválida e a reversão integral da simulação.

Os cinco casos responderam com HTTP 200 e zero erros em chamadas autenticadas de simulação no endpoint publicado. A simulação posterior de 20 eventos terminou sem erros. A releitura de Jacareí confirmou o vínculo da prova noturna. A base manteve 12.790 galerias distintas para 12.790 vínculos ativos. Os controles de acesso retornaram 405 para GET, 401 para POST sem credencial e 404 para os quatro módulos internos.

Na verificação pública, [Ano Novo](https://roadrunners.run/evento/2024-super-corrida-de-ano-novo/) exibiu a galeria. As páginas de [Safari](https://roadrunners.run/evento/2024-corrida-kids-aventura-no-safari/), [Bombeiros](https://roadrunners.run/evento/2024-1-corrida-do-1-grupamento-de-bombeiros/) e [Jacareí noturna](https://roadrunners.run/evento/2026-corrida-e-caminhada-da-saude-edicao-noturna-2026/) responderam com HTTP 200, mas não exibiram o botão de fotos na consulta. Os vínculos foram confirmados no Business. O portal público é outro projeto e não foi alterado.

## Recuperação

As cópias privadas em produção incluem os registros anteriores e os recibos. Antes de restaurar, comparar o estado atual com cada recibo e interromper se houver mudanças posteriores.

- `backup-20261222-10` contém as versões anterior e posterior dos registros, as fontes, as verificações e as instruções SQL. Restaurar somente as diferenças das três tabelas afetadas em uma transação.
- `backup-20261222-11` contém o estado antes da correção da mensagem de referência compartilhada. Reverter essa alteração primeiro para retornar à versão inicial da publicação.
- `backup-20261222-12` contém a versão anterior de `match-events.cfm`, `official-review.cfm` e `official-fetch.cfm`. Restaurar esses arquivos antes de retirar o novo `official-coverage.cfm`. Conferir os controles de acesso e o endpoint em simulação.

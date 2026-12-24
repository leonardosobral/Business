# Auditoria do botão de fotos no job 8

Em 22/12/2026 foi publicada a versão `2026-12-22.4` do vinculador no Business. O agendamento de 60 minutos, o limite de 120 segundos e a configuração de correspondência foram preservados. A [documentação do vinculador](../../api/foco/jobs/README.md) descreve os limites de execução, as tentativas, o diagnóstico de uma prova e os critérios de correção.

## Verificação

- Passaram 40 verificações em ColdFusion com HTML sintético, 25 testes em PostgreSQL em memória e 336 verificações de regressão das regras de correspondência e pesquisa. A consulta da fila também foi exercitada com 13 mil registros de progresso.
- A integração isolada testou a fila de busca vazia, o redirecionamento de Fortaleza, duas galerias em Floripa, uma prova futura, uma ficha sem resultados e uma ficha do Circuito Sesc. As opções de simulação e de desativação de vínculos automáticos preservaram os registros.
- Na [Volta da Pampulha de 2024](https://roadrunners.run/evento/2024-25-volta-internacional-da-pampulha-2024/), o botão continha a galeria 56310 e uma busca por ID zero. A chamada exclusiva para a prova 10612 mudou para `unlinked` o vínculo legado vazio de ID interno 1. A comparação dos registros encontrou alterações apenas em `status` e `data_atualizacao` dessa linha. O vínculo válido, o marcador, a ficha e o estado de correspondência foram preservados. Uma repetição com gravação habilitada não fez outro reparo.
- O Chrome abriu o modal e conferiu os links exibidos em 390 × 844 e 1440 × 900 nas páginas da Pampulha, de Floripa e de Paranavaí. Essa checagem de navegador complementa a inspeção de HTML feita pelo job.
- A [execução automática do job 8](https://business.roadrunners.run/administracao/cron-jobs/?aba=historico&historico_job_id=8#historico-recente) de 22/12 às 21h55 de Brasília terminou em 75,8 segundos com HTTP 200. Processou 20 provas na busca e conferiu 40 páginas. O botão estava disponível nas três provas encerradas e ausente nas 37 ainda dentro do prazo. Não houve falhas ou revisões no lote. A consulta de conferência do próximo lote selecionou 40 outras provas, sem repetição.

Na conferência havia 12.793 vínculos ativos em 12.626 provas. A 40 provas por execução, uma passagem exige pelo menos 316 execuções. Novidades, novas tentativas e limites de tempo podem aumentar esse prazo.

## Publicação e reversão

O diretório privado `backup-20261222-07` contém a cópia anterior de `match-events.cfm`, o manifesto e o recibo da publicação. Foram incluídos somente `public-page.cfm` e `public-audit.cfm` além do endpoint. Ambos os novos módulos recusaram acesso direto com HTTP 404. O endpoint respondeu HTTP 405 a GET e 401 a POST sem autenticação.

Antes de reverter arquivos, comparar os hashes atuais com os do manifesto. Restaurar primeiro o endpoint anterior e retirar os dois módulos apenas se continuarem nas versões publicadas. Preservar o rodízio e os recibos privados. A publicação não alterou o esquema do banco.

Os registros da prova 10612 antes e depois do reparo estão nos arquivos privados `result.txt` de `backup-20261222-08` e `backup-20261222-09`. A reversão de dados é independente da reversão do código. Comparar o recibo e a linha atual com a cópia posterior antes de restaurar qualquer campo em transação. Preservar decisões e atualizações posteriores.

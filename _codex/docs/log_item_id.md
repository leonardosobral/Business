# Limites de `tb_log.log_item_id` no Business

Na `main`, oito gravações ativas e cinco legadas usam `services/LogItemValue.cfc`. O limite vale para cada campo de texto copiado para o log, em pontos de código Unicode. Os dados originais, os IDs e as vírgulas que separam os campos permanecem intactos.

| Arquivo | Gravações | Limites por campo |
| --- | ---: | --- |
| `eventos/includes/backend/event_mutations.cfm` | 4 | `nome_evento` 512 na criação e edição, `resumo` 1000, `categorias` 512 |
| `eventos/includes/backend/backend_evento_edicao.cfm` | 1 | `agregador_tag` 512 |
| `includes/backend/business_google_callback.cfm` | 1 | Nome 256, e-mail 320 |
| `logout.cfm` | 1 | Nome 256, e-mail 320 |
| `leaderboard/admin/includes/backend.cfm` | 1 | E-mail 320, `tag` da página 256 |
| `_legado/admin/includes/backend/backend_evento_edicao.cfm` | 5 | Mesmos limites dos dois arquivos de Eventos |

`services/RunTVQuoteMail.cfc` mantém o JSON de controle integral. O painel e a fila dependem dos registros de entrega e do cursor de consulta.

## Ordem de publicação

Publique e valide `services/LogItemValue.cfc` antes dos arquivos que chamam `limit()`. Sem o componente, a gravação do log pode falhar.

## Cópias antigas exclusivas de produção

`admin/includes/backend/backend_evento_edicao.cfm` e `admin/includes/backend/backend_login.cfm` usam `COOKIE` e estão fora da `main`. Não sobrescreva esses arquivos com cópias de `_legado` nem os restaure no Git.

Nessas cópias, em 24/12/2026, foram limitados somente os parâmetros de `log_item_id` em 12 gravações de eventos e uma de login. A cópia textual de `COOKIE.id` fica em até 64 caracteres. Os limites de nome, e-mail e dados de eventos seguem a tabela acima. O servidor mantém os originais e o manifesto de hashes em `/var/backups/business.roadrunners.run-logitem-20261224-ixmib70f/`.

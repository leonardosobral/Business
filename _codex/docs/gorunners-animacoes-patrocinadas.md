# Animações patrocinadas do GoRunners

A tela **Plataforma → GoRunners → Animações patrocinadas** registra vendas consultivas para o mapa web em desktop e celular. Cada registro corresponde a uma peça e guarda a empresa, a marca, o formato, o período, o valor negociado em reais e, se houver, o número da proposta ou pedido externo. A referência gerada pelo Business é estável. Em homologação, pode-se registrar uma peça com valor zero.

## Preparação no Business

1. Execute [a migração aditiva](../sql/business_gorunners_map_animation_sales.sql) no PostgreSQL do RunnerHub/Business. Ela cria `public.business_gorunners_map_animation_sales` e concede ao papel `runner` as permissões usadas pela tela. O PostgreSQL do GoRunners é independente.
2. Crie a credencial de homologação `test` com `media:write` em **Admin → Comercial → Integração RunnerHub**, no GoRunners. Configure `GR_MEDIA_KEY` em `/etc/runnerhub-business-gorunners/business-media-test.env`, em uma única linha `GR_MEDIA_KEY=...`, com leitura para o serviço `coldfusion`. Para veiculação, instale uma chave `live` dedicada em `/etc/runnerhub-business-gorunners/map-animations-live.key`. Mantenha cada arquivo fora da raiz pública.
3. Registre uma venda de homologação, envie uma peça e confira o formato, o período e o ambiente em [GoRunners → Animações](https://gorunners.roadrunners.run/admin/comercial/animacoes). Um superadministrador do GoRunners revisa a versão. Verifique também a consulta da aprovação, a pausa e a retomada no Business.

## Venda e envio

Na venda real, registre o recebimento após conferi-lo pelo canal usado na negociação. O Business guarda a referência informada, a data do registro e o responsável. Depois disso, a peça pode ser enviada ao GoRunners para aprovação. O período começa na data inicial e termina antes da data final, em São Paulo.

A API oferece `GET`, `PUT` e `PATCH` em `/api/commerce/v1/map-animations/{ref}`. As artes PNG e WebP são enviadas pelo servidor. A API expõe versão, aprovação e pausa por referência. Para substituir uma peça, reenvie todas as artes e as cores que deseja manter. O GoRunners tira a versão anterior do ar e exige nova aprovação. Ao trocar de chave, prepare outra referência e aprove a peça no novo conjunto antes de interromper a anterior.

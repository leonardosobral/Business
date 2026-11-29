# Integrações e Dependências

## Banco de dados

Datasource principal identificado:

- `runner_dba`

Definicao principal:

- [Application.cfc](/Users/geraldoprotta/IdeaProjects/Business/Application.cfc)

Schemas e tabelas relevantes observadas:

- schema `public`
- schema `news`
- `tb_usuarios`
- `tb_paginas`
- `tb_permissoes`
- `tb_bi`
- `tb_agregadores`
- `tb_agrega_eventos`
- `tb_media`
- `tb_youtube_canais`
- `tb_evento_treinos_config`
- `news.tb_content_types`

## Autenticacao Google

Fluxo observado:

- frontend carrega Google Sign-In
- backend decodifica `credential`
- usuario e criado ou atualizado em `tb_usuarios`
- cookies de sessao sao escritos no browser

Pontos de entrada:

- [home.cfm](/Users/geraldoprotta/IdeaProjects/Business/home.cfm)
- [includes/backend/backend_login.cfm](/Users/geraldoprotta/IdeaProjects/Business/includes/backend/backend_login.cfm)
- [includes/estrutura/head.cfm](/Users/geraldoprotta/IdeaProjects/Business/includes/estrutura/head.cfm)

## Email / SMTP

O worker do Teams usa a API transacional da Brevo por HTTPS. O adaptador `services/TransactionalMail.cfc` lê `apiKey` e `sender` do arquivo privado `/etc/runnerhub/brevo-transactional.json`, acessível ao ColdFusion. As variáveis `RR_BREVO_TRANSACTIONAL_API_KEY` e `RR_BREVO_TRANSACTIONAL_SENDER` também podem fornecer os valores. A tela **Administração → Verificação de configuração** indica se o transporte está configurado.

As campanhas de marketing usam `services/BrevoMarketingService.cfc`. A fila histórica `tb_mailing` fica disponível para consulta em **E-mail marketing**. Os atalhos antigos da fila abrem esse painel.

## Integracoes HTTP externas

### Resultados / transmissao

- `https://resultadoseventosapi.runking.com.br/...`

Arquivos:

- [leaderboard/api/crono.cfm](/Users/geraldoprotta/IdeaProjects/Business/leaderboard/api/crono.cfm)
- [leaderboard/api/cronof.cfm](/Users/geraldoprotta/IdeaProjects/Business/leaderboard/api/cronof.cfm)

### RaceTag

Uso de `cfhttp` para consumir JSON de eventos e resultados:

- [racetag/form.cfm](/Users/geraldoprotta/IdeaProjects/Business/racetag/form.cfm)
- [racetag/parse.cfm](/Users/geraldoprotta/IdeaProjects/Business/racetag/parse.cfm)

### Google Maps Geocoding

Uso antigo observado em `admin/api/processar`, mas esse endpoint nao existe mais na arvore ativa.

### Endpoints Road Runners / RunnerHub

Ha consumo e links diretos para endpoints externos ou paralelos, por exemplo:

- atualizacao de Strava em `roadrunners.run`
- endpoints publicos `runnerhub.run/leaderboard/api/...`

### Trello / Kanban departamental

O módulo [`administracao/kanban`](/Users/geraldoprotta/IdeaProjects/Business/administracao/kanban) permite que administradores operem, dentro do Business, os quadros departamentais autorizados. O Trello permanece como fonte de verdade; o Business mantém apenas a allowlist dos quadros e a auditoria das mutações.

Configuração, instalação e operação:

- [Integração Trello / Kanban](/Users/geraldoprotta/IdeaProjects/Business/docs/trello-kanban.md)

## APIs internas e remotas

### APIs baseadas em CFC

Exemplos:

- [leaderboard/api/transmissao.cfc](/Users/geraldoprotta/IdeaProjects/Business/leaderboard/api/transmissao.cfc)
- [leaderboard/api/leaderboard.cfc](/Users/geraldoprotta/IdeaProjects/Business/leaderboard/api/leaderboard.cfc)

Padrao:

- `access="remote"`
- retorno em `xml` ou `string`

### APIs baseadas em CFM

Exemplos:

- [portal/banners](/Users/Shared/Projects/RunnerHub/Business/api/portal/banners)
- [portal/runner-apps](/Users/Shared/Projects/RunnerHub/Business/api/portal/runner-apps)

Nota:

- `/admin/api/` nao existe mais na arvore ativa; referencias antigas foram tratadas como legado removido.

## Frontend e assets

### Area logada moderna

- `assets/css/mdb.min.css`
- `assets/js/mdb.umd.min.js`
- `assets/css/style.css`
- `assets/css/cores_admin.css`

### Area publica / legado

- `lib/css/*`
- `lib/js/*`

## Dependencias implicitas de ambiente

Para a aplicacao funcionar fora do repositorio, o ambiente precisa oferecer:

- Adobe ColdFusion compativel com o codigo atual
- datasource `runner_dba`
- acesso a SMTP externo
- acesso HTTP de saida para APIs remotas
- assets estaticos servidos na mesma app

## Integracao com o projeto News

Ha integracao conceitual e agora tambem operacional com o repositorio News:

- a area [`portal/conteudo-canais`](/Users/geraldoprotta/IdeaProjects/Business/portal/conteudo-canais) governa a exibicao de canais vindos de `news.tb_content_types`
- a area [`portal/banners`](/Users/geraldoprotta/IdeaProjects/Business/portal/banners) expoe uma API publica para entrega e tracking de banners consumidos por outros sites da plataforma
- a area [`portal/runner-apps`](/Users/geraldoprotta/IdeaProjects/Business/portal/runner-apps) expoe uma API publica de catalogo para o menu `Runner Apps`, consumido pelo `Road Runners` e demais sites da plataforma

Campos esperados:

- `rr_portal_enabled`
- `rr_home_featured_enabled`
- `rr_news_featured_enabled`

Script auxiliar:

- [portal/conteudo-canais/news_tb_content_types_portal_flags.sql](/Users/geraldoprotta/IdeaProjects/Business/portal/conteudo-canais/news_tb_content_types_portal_flags.sql)
- [portal/banners/portal_banner_schema.sql](/Users/geraldoprotta/IdeaProjects/Business/portal/banners/portal_banner_schema.sql)
- [api/portal/banners/index.cfm](/Users/geraldoprotta/IdeaProjects/Business/api/portal/banners/index.cfm)
- [api/portal/banners/click.cfm](/Users/geraldoprotta/IdeaProjects/Business/api/portal/banners/click.cfm)
- [portal/runner-apps/runner_apps_schema.sql](/Users/geraldoprotta/IdeaProjects/Business/portal/runner-apps/runner_apps_schema.sql)
- [api/portal/runner-apps/index.cfm](/Users/geraldoprotta/IdeaProjects/Business/api/portal/runner-apps/index.cfm)

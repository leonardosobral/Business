# RunnerHub Business

Área de administração, BI e operações do ecossistema `roadrunners.run` / `runnerhub.run`.

Este repositório hoje funciona como um monólito em Adobe ColdFusion/CFML, com renderização server-side em `*.cfm`, componentes `*.cfc`, PostgreSQL como base principal e interface apoiada em MDBootstrap.

## Resumo do Comparador — 19/10/2026

[PLATAFORMA → Comparador → Resumo](https://business.roadrunners.run/administracao/comparador/resumo/): painel de acervo, cobertura por campo e fila de revisão com prioridade Brasil, consultando os dados atuais. Restrito a administradores globais, somente leitura, com protótipos e arquivados separados das lacunas técnicas. [Operação, publicação e validação](_codex/docs/2026-10-19_comparador_resumo.md).

## Resumo rápido

- Stack principal: Adobe ColdFusion + CFML + PostgreSQL + MDBootstrap.
- Estilo de arquitetura: monólito orientado a páginas, com muita regra de negócio em `include` e `backend/*.cfm`.
- Entrada principal: [`Application.cfc`](/Users/leonardosobral/Git/RunnerHub/Business/Application.cfc).
- Datasource padrão da aplicação: `runner_dba`.
- Autenticação: Google Sign-In verificado no servidor, sessão com 24 horas de inatividade e credencial persistente de 30 dias (requer a migration de dispositivos). Cookies legados de ID não autenticam.
- Áreas principais: `eventos`, `bi`, `crm`, `emailmkt`, `leaderboard`, `inscricoes` e módulos satélite para operação.

## Como o projeto está organizado

### Administração do GoRunners

O submenu **Plataforma → GoRunners** reúne os indicadores do jogo, a audiência e os pedidos comerciais para administradores do Business no contexto global. A visão geral do admin consulta `GET /api/commerce/v1/admin/dashboard` com `admin:dashboard:read`. Ela mostra atividade, alertas, denúncias, feedbacks, fila do mapa, versões do aplicativo e competições globais. Quando a leitura administrativa fica indisponível, a visão geral usa os indicadores públicos disponíveis. [Abrir no Business](https://business.roadrunners.run/administracao/gorunners/)

Para o relatório de audiência dos últimos 30 dias e a série mensal, o Business consulta `GET /api/commerce/v1/analytics/audience` pelo servidor usando a integração comercial e o escopo `reports:read`. O GoRunners calcula os indicadores e protege as contagens pequenas por cidade.

**Pedidos comerciais** consulta `GET /api/commerce/v1/orders?scope=all` com a chave existente e o escopo `orders:write`, exigido pela API para esse GET. A tela de leitura reúne pedidos de todas as origens e produtos, com filtros de situação e produto e paginação. O ID do pedido abre os detalhes no painel original do jogo. [Pedidos comerciais](https://business.roadrunners.run/administracao/gorunners/?aba=pedidos)

**Relatório por pedido** e **Relatório por patrocinador** usam `reports:read` na mesma chave comercial e consultam `GET /api/commerce/v1/analytics/orders/{id}` e `GET /api/commerce/v1/analytics/sponsors/{sponsor_key}`. O primeiro aceita o ID e tem atalho na lista de pedidos. O segundo consulta pelo nome público do patrocinador e lista os pedidos incluídos pelo GoRunners, entre eles competições e desafios patrocinados. Quando o GoRunners informa o detalhamento das campanhas, a tela destaca suas visualizações e seus cliques, já incluídos nos totais da marca. É possível limitar o período nas duas telas. [Relatório por pedido](https://business.roadrunners.run/administracao/gorunners/?aba=relatorio-pedido) · [Relatório por patrocinador](https://business.roadrunners.run/administracao/gorunners/?aba=relatorio-patrocinador)

**Integração comercial** mostra os produtos e as regras do catálogo com `catalog:read`. **Histórico de preços** usa `pricing:read` para mostrar as versões e alterações. O relatório de um pedido oferece **Baixar CSV diário** com as datas selecionadas e a mesma supressão de contagens pequenas da API. [Integração comercial](https://business.roadrunners.run/administracao/gorunners/integracao.cfm) · [Histórico de preços](https://business.roadrunners.run/administracao/gorunners/historico-precos.cfm)

**Visão comercial** mostra pedidos recentes, receita mensal de zonas e direitos de nome e os totais de pedidos pendentes e patrocínios ativos. **Acessos e dispositivos**, **Saúde das importações** e **Consumo de mapas** têm escopos dedicados de leitura. As séries operacionais, a atividade mensal e os horários da audiência, a distribuição de plataformas e a emissão e gasto de **Run Points** usam o Chart.js distribuído pelo Business. Os valores também estão disponíveis nas tabelas. [Visão comercial](https://business.roadrunners.run/administracao/gorunners/comercial.cfm) · [Estado da migração](_codex/docs/gorunners-admin-migracao.md)

**Campanhas patrocinadas** lista competições e desafios por situação e abre o relatório de cada pedido. A simulação de uma nova campanha usa `pricing:read`. A confirmação do administrador cria a cotação e o pedido de pagamento externo com `orders:write`, registrando a campanha em rascunho. A data final fica fora da vigência. [Campanhas patrocinadas](https://business.roadrunners.run/administracao/gorunners/campanhas.cfm)

No filtro **Pedidos desta integração**, o administrador pode revisar e confirmar o cancelamento de um pedido da mesma chave que esteja aguardando pagamento. O GoRunners verifica a situação e a chave durante o encerramento do pedido. O cancelamento despublica a campanha e não efetua estorno.

No mesmo filtro, **Registrar pagamento** confirma o recebimento externo do valor integral de uma competição ou desafio da integração, com referência opcional do comprovante. A ação ativa o pedido, abre a competição ou publica o desafio no GoRunners. Pagamentos efetuados pelo checkout do GoRunners são confirmados pelo próprio checkout.

**Editar campanha** permite atualizar título, descrição, marca e logo de pedidos pendentes da mesma chave, além do texto do regulamento da competição ou do título da placa do desafio. A cotação mantém valor, vigência, critérios e áreas acordados. Os links do Business para o GoRunners abrem em uma nova aba ou janela, conforme a configuração do navegador.

Em **Mecânicas de clube**, a edição exige revisão e confirmação de um administrador global do Business. O GoRunners valida a assinatura do servidor do Business e confere se a identidade Google da sessão está vinculada a um administrador ativo do jogo. A API usa `admin:clubs:write` e registra quem confirmou a alteração. Em **Permissões por nível**, a mudança de nível mínimo de um recurso sem cotas usa `admin:gates:min-level:write` e exige superadministrador, motivo e confirmação. [Mecânicas de clube](https://business.roadrunners.run/administracao/gorunners/mecanicas-clubes.cfm) · [Permissões por nível](https://business.roadrunners.run/administracao/gorunners/gates.cfm)

### Audiência e inventário (07–08/09/2026)

O módulo administrativo [`portal/audiencia/`](/Users/Shared/Projects/RunnerHub/Business/portal/audiencia/index.cfm) reúne acessos, inventário de posições, exposição visível, regiões, conteúdo e aquisição UTM. A medição é produzida pelo RoadRunners, sem depender da interface do Google Analytics e sem debitar créditos Ads. O painel usa o datasource explícito `runnerhub` para leitura do schema `audience`.

Painel publicado no Business em 07/09/2026, com SQLs protegidos contra download e autenticação existente preservada. Após a instalação dos objetos de audiência pelo operador, a revalidação autenticada reconheceu a instalação e mostrou **“Aguardando os primeiros eventos”**; a retenção aparecia instalada, ainda sem execução. O recorte SC/30 dias/contexto comercial passou em desktop1460px e mobile390px. Esse registro descreve o estado anterior à ativação, não métricas reais.

O runtime RoadRunners de audiência também foi publicado nessa data: 30 arquivos, sendo18 substituídos e12 novos. `includes/ads_v1/viewability.cfm`, que controla beacon Ads independente, ficou fora do pacote e foi preservado. Verificação independente confirmou os30 hashes/metadados,18 backups, seis guards e ausência dos três overrides locais. No momento da publicação, o coletor permaneceu desligado (`503`, corpo `disabled`) e as páginas testadas não carregaram tracker; 104/104 verificações HTTP passaram em cinco rotas públicas/origin e três assets. Apache PID1780160 e ColdFusion PID1780425 permaneceram sem restart.

A coleta foi ativada em 08/09/2026 às 23:53:19.083536 UTC (20:53 em Brasília), por override local protegido em `/var/www/roadrunners.com.br/config/audience.local.cfm` (`0600`, UID/GID65534), com backup privado em `/var/backups/roadrunners-audience-activation-20260908.az0scvhm`. Às20:56, o painel Business sem incluir acessos internos mostrou2 visitantes,2 páginas/aberturas,2 sessões,7 posições,2 posições visíveis e2 anúncios visíveis. O recorte contém uma visita anônima de validação e, por isso, não deve ser descrito como tráfego orgânico. O proxy confiável já havia sido aplicado e verificado às16:34:43 UTC. A role de runtime e a identidade `rr_audience_retention_job` foram validadas; somente senha, conexão privada e agenda de retenção ainda serão providenciadas pelo DBA, sem bloquear a coleta, e a retenção segue sem execução comprovada. Consulte o [recibo da ativação](/Users/Shared/Projects/RunnerHub/Business/_codex/docs/2026-09-08_audience_activation_receipt.json), [publicação e gates operacionais](/Users/Shared/Projects/RunnerHub/Business/_codex/docs/2026-09-07_audiencia_publicacao.md), [publicação RoadRunners](/Users/Shared/Projects/RunnerHub/Business/_codex/docs/2026-09-07_audiencia_publicacao_roadrunners.md) e [testes da implementação](/Users/Shared/Projects/RunnerHub/Business/_codex/docs/2026-09-07_audiencia_painel_finalizacao.md). Senha/conexão privada/agenda de retenção e homologação operacional final continuam pendentes. O restante deste README preserva o diagnóstico inicial do repositório; para autenticação, prevalecem o código e os registros específicos de segurança mais recentes.

### Todo Santo Dia 2027

O painel administrativo da edição virtual do Todo Santo Dia 2027 fica em `/desafios/todosantodia/2027/` e exige acesso de administrador. A aba **Resumo** mostra o total de atletas por situação e os valores brutos confirmados por meio de pagamento. A aba **Inscrições** permite consultar o atleta pelo nome ou pela tag, com filtro por situação.

Em **Inscrições → Conceder cortesia**, localize uma conta Road Runners ativa pelo ID, pela @tag ou pelo e-mail. Confira a conta e registre o motivo. O Business confirma uma inscrição por cortesia de R$ 0,00 e guarda a data e o administrador responsável. A cortesia libera o Painel diário na conta do atleta e conta no total de confirmações, com receita zero e sem transação na Pagar.me.

O painel lê `public.desafios.body.tsd_checkout_2027`. O checkout Road Runners grava inscrições pagas e o Business grava cortesias com `state = 'courtesy'`. A vigência segue a regra anual da edição e a data final armazenada é exclusiva. Em uma publicação coordenada, publique primeiro o suporte à cortesia no Road Runners e depois a concessão no Business. A rota de 2026 continua em `/desafios/todosantodia/`.

O menu **Desafios e treinos → Todo Santo Dia 2027** abre a aba **Funil do hotsite**. A consulta lê os eventos `tsd_2027` de `audience.events` e compara as etapas de inscrição por navegador medido. O primeiro acesso ao hotsite no recorte define o grupo com ou sem login. Inscrições sem visita registrada ficam em um grupo próprio. Os pedidos e pagamentos do período também aparecem em uma contagem operacional, inclusive quando o navegador não pôde ser associado. O relatório de navegação só tem cobertura a partir da ativação da medição e usa o horário de Brasília.

Em **Do aplicativo ao navegador**, cada tela de origem conta uma tentativa quando o atleta abre o navegador ou copia o link. A taxa mostra quantas dessas tentativas tiveram uma retomada vinculada em até 24 horas. A abertura pelo menu nativo pode aparecer como uma retomada sem toque registrado. O histórico por navegador continua disponível para os períodos anteriores a essa medição.

### Funil do Atleta Verificado

Em **Portal → Funil → Atleta Verificado → Funil**, o quadro **Evolução diária da oferta** mostra sessões que entraram e clicaram em comprar, sessões que chegaram ao login ou voltaram após autenticar, pedidos com link de checkout gerado, pagamentos confirmados e Pix vencidos. As datas usam o horário de Brasília. Navegação e pedidos têm unidades diferentes. Quem já está logado pode comprar direto.

A cobertura de acessos começa em 26/11/2026, a de Pix vencido em 03/12/2026 e a de login em 04/12/2026. Checkouts históricos com link registrado aparecem na data de criação do pedido. A partir do evento `checkout_generated`, vale a data em que o site confirmou o link. Pix vencido entra no dia em que o conciliador confirmou o vencimento. A tabela de conversão por canal continua usando a sessão original com visita, clique e pagamento vinculados.

### Bootstrap da aplicação

- [`Application.cfc`](/Users/leonardosobral/Git/RunnerHub/Business/Application.cfc): configura nome da aplicação, session, datasource padrão, locale e ciclo de request.
- [`index.cfm`](/Users/leonardosobral/Git/RunnerHub/Business/index.cfm): decide se o usuário cai na home pública ou no template logado.
- [`template.cfm`](/Users/leonardosobral/Git/RunnerHub/Business/template.cfm): template base da área logada principal.

### Estrutura compartilhada

- [`includes/backend`](/Users/leonardosobral/Git/RunnerHub/Business/includes/backend): regras reutilizáveis de autenticação, parceiros, inscritos, saúde e treinos.
- [`includes/estrutura`](/Users/leonardosobral/Git/RunnerHub/Business/includes/estrutura): head, header, navbar, sidenav, footer e variáveis globais da interface.
- [`includes/parts`](/Users/leonardosobral/Git/RunnerHub/Business/includes/parts): componentes parciais para listagens e filtros.

### Módulos mais relevantes

- [`eventos`](/Users/Shared/Projects/RunnerHub/Business/eventos): manutenção e edição operacional de eventos, resultados, homologação e solicitações de vínculo entre conta e evento.
- [`admin`](/Users/Shared/Projects/RunnerHub/Business/admin): rota de compatibilidade que redireciona para `eventos`.
- [`bi`](/Users/leonardosobral/Git/RunnerHub/Business/bi): portal de BI por permissões, com acessos por tema/agregador/evento.
- [`leaderboard`](/Users/leonardosobral/Git/RunnerHub/Business/leaderboard): páginas, APIs e assets voltados a rankings, startlists, parciais e transmissão.
- [`crm`](/Users/leonardosobral/Git/RunnerHub/Business/crm): fila e disparo de comunicação.
- [`emailmkt`](/Users/leonardosobral/Git/RunnerHub/Business/emailmkt): composição e envio de e-mail marketing.
- [`inscricoes`](/Users/leonardosobral/Git/RunnerHub/Business/inscricoes) e [`ads`](/Users/leonardosobral/Git/RunnerHub/Business/ads): inscrições, campanhas e peças comerciais.
- [`fornecedores`](/Users/leonardosobral/Git/RunnerHub/Business/fornecedores): gestão operacional ligada a fornecedores.
- [`usuarios`](/Users/leonardosobral/Git/RunnerHub/Business/usuarios), [`faq`](/Users/leonardosobral/Git/RunnerHub/Business/faq), [`helpdesk`](/Users/leonardosobral/Git/RunnerHub/Business/helpdesk), [`notificacoes`](/Users/leonardosobral/Git/RunnerHub/Business/notificacoes): áreas de suporte e operação interna.

O envio de foto de perfil em `/administracao/usuarios/` é assinado pelo
Business. O Road Runners valida a assinatura e grava a imagem. Os dois
serviços usam o mesmo `RR_HANDOFF_SECRET`, configurado pelo ambiente ou pelo
override local de cada aplicação. Publique primeiro o assinador no Business e
confira a configuração antes de ativar a validação no Road Runners.

## Fluxo técnico observado

### 1. Inicialização

A aplicação nasce em [`Application.cfc`](/Users/leonardosobral/Git/RunnerHub/Business/Application.cfc), com `SessionManagement = true`, timeout configurado e `THIS.datasource = "runner_dba"`.

### 2. Controle de acesso

Grande parte das páginas protegidas inclui [`includes/backend/backend_login.cfm`](/Users/leonardosobral/Git/RunnerHub/Business/includes/backend/backend_login.cfm), que:

- carrega o perfil do usuário a partir de `REQUEST.businessIdentity`, estabelecida pela sessão verificada
- resolve permissões
- carrega vínculos com contas, usuários, páginas e eventos
- trata login/logout com Google
- faz redirects com `cflocation` quando o contexto não está válido

O fluxo de permanência do login, a migration necessária e o procedimento de publicação estão documentados em [Login persistente do Business](_codex/docs/2026-09-09_business_login_persistente.md).

### 3. Composição das telas

O padrão mais recorrente é:

1. definir `VARIABLES.template`
2. incluir backend(s)
3. incluir template estrutural (`head`, `header`, `footer`)
4. renderizar `home.cfm` ou alguma view principal do módulo

Isso aparece claramente em módulos como [`bi/index.cfm`](/Users/leonardosobral/Git/RunnerHub/Business/bi/index.cfm), [`administracao/contas/index.cfm`](/Users/Shared/Projects/RunnerHub/Business/administracao/contas/index.cfm) e [`crm/index.cfm`](/Users/leonardosobral/Git/RunnerHub/Business/crm/index.cfm).

## Convenções que já existem na prática

- `index.cfm`: shell da página do módulo.
- `home.cfm`: conteúdo principal do módulo.
- `includes/backend.cfm` ou `backend/*.cfm`: consultas e ações do módulo.
- `form_*.cfm`: formulários de edição/manutenção.
- `api/*.cfm` e `api/*.cfc`: endpoints ou rotinas auxiliares.

Em outras palavras: a convenção do projeto hoje é mais importante do que qualquer camada formal de arquitetura.

## Dependências implícitas

Hoje o repositório não traz uma receita completa de setup local, mas pelo código é possível afirmar que ele depende de:

- Adobe ColdFusion com suporte a CFML
- datasource `runner_dba` configurado no servidor
- banco PostgreSQL com tabelas de operação, BI, usuários, eventos, permissões e logs
- servidor SMTP para fluxos de e-mail
- assets estáticos locais em [`assets`](/Users/leonardosobral/Git/RunnerHub/Business/assets), [`lib`](/Users/leonardosobral/Git/RunnerHub/Business/lib) e módulos específicos como [`leaderboard/assets`](/Users/leonardosobral/Git/RunnerHub/Business/leaderboard/assets)

## Pontos de atenção técnicos

Durante a leitura inicial apareceram alguns riscos importantes:

- Segredos e credenciais estão hardcoded em arquivos CFML/CFC.
- Há mistura forte de view, controller e acesso a dados no mesmo arquivo.
- O projeto depende bastante de `COOKIE`, `URL` e `FORM` em escopo global.
- Existem consultas SQL longas embutidas em páginas e includes.
- Parte da UI parece conter trechos de template/demo ainda não conectados ao domínio do produto.
- O setup local não está documentado.

## Melhorias prioritárias

### Curto prazo

- Remover segredos hardcoded e migrar para variáveis de ambiente ou configuração segura do servidor.
- Documentar setup local mínimo: versão do ColdFusion, criação do datasource, hostnames e variáveis obrigatórias.
- Mapear módulos críticos e responsáveis de negócio.
- Criar um `docs/` com fluxos centrais: login, permissões, BI, eventos, leaderboard e e-mail.

### Médio prazo

- Separar melhor leitura/escrita de dados das views.
- Centralizar autenticação/autorização em uma camada única.
- Padronizar nomes e responsabilidades de `backend.cfm`.
- Reduzir duplicação entre raiz, `bi/`, `stats/` e módulos parecidos.

### Longo prazo

- Evoluir de includes soltos para serviços/componentes mais previsíveis.
- Extrair APIs mais claras para operações críticas.
- Criar cobertura mínima de teste, nem que seja primeiro em smoke tests e queries mais sensíveis.
- Avaliar uma estratégia de modularização por domínio.

## Sugestão de mapa funcional inicial

Se a ideia for continuar organizando o projeto, eu seguiria este inventário:

1. autenticação e sessão
2. permissões e perfis
3. cadastro e gestão de eventos
4. BI e agregadores
5. leaderboard e transmissões
6. CRM/e-mail marketing
7. campanhas, cupons e anúncios

## Estado atual do repositório

- `git status`: limpo no momento desta análise.
- `README` original: praticamente vazio.
- Esta documentação foi escrita a partir de leitura estática do código, sem subir a aplicação localmente.

## Próximos passos recomendados

Se a gente continuar evoluindo essa base, o melhor próximo passo é escolher uma destas frentes:

1. documentar setup local e dependências reais do ambiente
2. mapear módulos e fluxos em mais detalhe
3. atacar débitos técnicos de segurança e configuração
4. começar uma limpeza estrutural em um módulo específico, como `admin` ou `bi`

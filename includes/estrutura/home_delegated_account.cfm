<cfprocessingdirective pageencoding="utf-8"/><cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.delegatedHomeContext=REQUEST.businessAccessContext/>
<cfset VARIABLES.delegatedHomeService=REQUEST.businessDelegationService/>
<cfquery name="qDelegatedHomeNames" datasource="runnerhub">
  SELECT client.nome_conta AS client_name,manager.nome_conta AS manager_name
  FROM tb_contas client JOIN tb_contas manager ON manager.id_conta=<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.delegatedHomeContext.managerAccountId#"/>
  WHERE client.id_conta=<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.delegatedHomeContext.accountId#"/>
</cfquery>
<cfset VARIABLES.delegatedHomeCampaigns = VARIABLES.delegatedHomeService.has(VARIABLES.delegatedHomeContext,'ads.campaigns.view')/>
<cfset VARIABLES.delegatedHomePayments = VARIABLES.delegatedHomeService.has(VARIABLES.delegatedHomeContext,'ads.payments.view')/>
<cfset VARIABLES.delegatedHomeEvents = VARIABLES.delegatedHomeService.has(VARIABLES.delegatedHomeContext,'events.view')/>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
  <meta charset="utf-8"/>
  <meta name="viewport" content="width=device-width,initial-scale=1"/>
  <meta name="robots" content="noindex,nofollow"/>
  <title>Conta do cliente | Road Runners Business</title>
  <link rel="icon" href="/favicon.ico"/>
  <link rel="preload" href="/assets/fonts/runpro-public/display.woff2" as="font" type="font/woff2" crossorigin/>
  <link rel="preload" href="/assets/fonts/runpro-public/body.woff2" as="font" type="font/woff2" crossorigin/>
  <link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1"/>
  <link rel="stylesheet" href="/assets/css/runpro-public.css?v=20270102-1"/>
  <link rel="stylesheet" href="/assets/css/runpro-home-delegated.css?v=20261207-1"/>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body class="business-delegated-home">
  <a class="skip-link" href="#servicos">Ir para os serviços</a>
  <header class="site-header">
    <div class="container header-inner">
      <div class="brand"><img class="business-wordmark" src="/lib/images/business.svg" alt="Road Runners Business" width="244" height="25"/></div>
      <cfinclude template="/includes/estrutura/theme_switch.cfm"/>
      <a class="login-button" href="/selecionar-conta/">Trocar conta <span aria-hidden="true">↗</span></a>
    </div>
  </header>
  <main class="container business-workspace">
    <nav aria-label="Contexto da conta">
      <a class="delegated-back" href="/gestao-clientes/"><span aria-hidden="true">←</span> Voltar à carteira</a>
    </nav>
    <div class="hero delegated-context">
      <span class="kicker">Conta do cliente</span>
      <cfif qDelegatedHomeNames.recordCount>
        <cfoutput>
          <h1>#encodeForHTML(qDelegatedHomeNames.client_name)#</h1>
          <p class="business-workspace-warning">Via <strong>#encodeForHTML(qDelegatedHomeNames.manager_name)#</strong></p>
        </cfoutput>
      <cfelse>
        <h1>Conta do cliente</h1>
      </cfif>
    </div>
    <section id="servicos" tabindex="-1" aria-labelledby="delegated-services-title">
      <h2 id="delegated-services-title">Serviços autorizados</h2>
      <cfif VARIABLES.delegatedHomeCampaigns OR VARIABLES.delegatedHomePayments OR VARIABLES.delegatedHomeEvents>
        <ul class="business-delegated-shortcuts">
          <cfif VARIABLES.delegatedHomeCampaigns>
            <li>
              <a href="/ads/?view=campaigns">
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9h5l11-5v16L9 15H4zm5 0v6m-4 0 2 5h4l-2-5"/></svg>
                <div><strong>Campanhas</strong><p>Acompanhe os anúncios do cliente.</p></div>
                <span aria-hidden="true">↗</span>
              </a>
            </li>
          </cfif>
          <cfif VARIABLES.delegatedHomePayments>
            <li>
              <a href="/ads/?view=payments">
                <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20M6 15h4"/></svg>
                <div><strong>Saldo e pagamentos</strong><p>Consulte o saldo e os pagamentos de mídia.</p></div>
                <span aria-hidden="true">↗</span>
              </a>
            </li>
          </cfif>
          <cfif VARIABLES.delegatedHomeEvents>
            <li>
              <a href="/eventos/">
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 21V4m0 1c4-4 10 4 15 0v11c-5 4-11-4-15 0"/></svg>
                <div><strong>Eventos</strong><p>Consulte as provas vinculadas à conta.</p></div>
                <span aria-hidden="true">↗</span>
              </a>
            </li>
          </cfif>
        </ul>
      <cfelse>
        <p>Nenhum serviço foi liberado para o seu perfil nesta conta. Confira suas permissões com a gestora.</p>
      </cfif>
    </section>
  </main>
</body>
</html>

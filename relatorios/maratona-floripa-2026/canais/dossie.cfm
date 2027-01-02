<cfset VARIABLES.mifRequestedChannel = structKeyExists(URL, "canal") ? lCase(trim(URL.canal & "")) : ""/>
<cfif reFind("^[a-z0-9-]+$", VARIABLES.mifRequestedChannel)>
    <cfset VARIABLES.mifReportRequestedReturnPath = "/relatorios/maratona-floripa-2026/canais/dossie.cfm?canal="
        & urlEncodedFormat(VARIABLES.mifRequestedChannel)/>
</cfif>
<cfinclude template="../includes/auth.cfm"/>
<cfinclude template="../includes/data.cfm"/>

<cfset VARIABLES.mifChannelSlug = VARIABLES.mifRequestedChannel/>
<cfset VARIABLES.mifChannelDatasetPath = "channels/" & VARIABLES.mifChannelSlug & ".json"/>
<cfif NOT reFind("^[a-z0-9-]+$", VARIABLES.mifChannelSlug)
    OR NOT structKeyExists(VARIABLES.mifReportManifest.artifacts, VARIABLES.mifChannelDatasetPath)>
    <cfheader statuscode="404"/>
    <cfcontent type="text/html; charset=utf-8"/>
    <!doctype html>
    <cfinclude template="/includes/estrutura/business_html.cfm"/>
    <head><meta charset="utf-8"/><meta name="viewport" content="width=device-width,initial-scale=1"/><title>Canal não encontrado</title><link rel="stylesheet" href="../assets/report.css?v=20260903-9"/>
        <cfinclude template="/includes/estrutura/theme_head.cfm"/>
    </head>
    <body>
        <div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
        <main class="report-content"><section class="report-section"><h1>Canal não encontrado</h1><p>O dossiê solicitado não existe neste fechamento.</p><p><a href="./">Voltar à lista de canais</a></p></section></main>
    </body>
    </html>
    <cfabort/>
</cfif>

<cfset VARIABLES.mifChannelPayload = mifReadDataset(VARIABLES.mifChannelDatasetPath)/>
<cfset VARIABLES.mifChannelPayloadJson = serializeJson(VARIABLES.mifChannelPayload)/>
<cfset VARIABLES.mifChannelPayloadJson = replace(VARIABLES.mifChannelPayloadJson, "</", "<\/", "all")/>

<cfheader name="Cache-Control" value="private, no-store, max-age=0"/>
<cfcontent type="text/html; charset=utf-8"/>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
  <meta charset="utf-8"/>
  <meta name="viewport" content="width=device-width, initial-scale=1"/>
  <meta name="robots" content="noindex,nofollow,noarchive"/>
  <title>Dossiê de canal — Maratona de Floripa 2026</title>
  <link rel="preconnect" href="https://fonts.googleapis.com"/>
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin/>
  <link href="https://fonts.googleapis.com/css2?family=Barlow+Condensed:ital,wght@0,600;0,700;0,800;0,900;1,700;1,800&amp;family=Inter:wght@400;500;600;700;800&amp;display=swap" rel="stylesheet"/>
  <link rel="stylesheet" href="../assets/report.css?v=20260903-9"/>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body>
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
  <div class="report-shell">
    <header class="report-topbar no-print">
      <div class="report-topbar-start">
        <a class="report-brand" href="/" aria-label="Road Runners Business, início"><img class="business-wordmark-compact" src="/lib/images/business-compact.svg" alt="Road Runners Business" width="132" height="19"/></a>
      </div>
      <nav class="report-actions" aria-label="Áreas do estudo">
        <a class="button" href="/relatorios/maratona-floripa-2026/">Visão geral</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/portfolio/">Portfólio 2027</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/estados/">Estados</a>
        <a class="button button-current" aria-current="page" href="/relatorios/maratona-floripa-2026/canais/">Canais</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/portfolio/simulador.cfm">Simulador</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/explorador/">Explorador</a>
        <button class="button button-pdf" type="button" onclick="window.print()">Gerar PDF</button>
      </nav>
    </header>
    <section class="report-hero">
      <span class="eyebrow">Dossiê individual de canal</span>
      <h1 id="mif-channel-name">Perfil comercial</h1>
      <p id="mif-channel-hero-summary">Escala, ciclo, distâncias, lotes, territórios, produtos e códigos de cupom consolidados.</p>
    </section>
    <nav class="chapter-nav no-print" aria-label="Seções do dossiê">
      <a href="#canal-resumo">Resumo</a>
      <a href="#canal-ciclo">Ciclo</a>
      <a href="#canal-distancias-lotes">Distâncias e lotes</a>
      <a href="#canal-territorios">Territórios</a>
      <a href="#canal-produtos">Produtos</a>
      <a href="#canal-cupons">Cupons</a>
      <a href="#canal-recomendacao">Recomendação</a>
    </nav>
    <main class="report-content" id="mif-report-root" aria-live="polite"></main>
  </div>

  <script type="application/json" id="mif-report-data"><cfoutput>#VARIABLES.mifChannelPayloadJson#</cfoutput></script>
  <script src="../assets/report.js?v=20260903-9"></script>
  <script>
    (function renderMifChannelPage() {
      'use strict';
      var payload = JSON.parse(document.getElementById('mif-report-data').textContent);
      var channel = payload.channel || {};
      document.getElementById('mif-channel-name').textContent = MifReport.formatChannelName(channel.channel_name || 'Perfil comercial');
      document.getElementById('mif-channel-hero-summary').textContent = MifReport.formatReportText((payload.recommendation && payload.recommendation.role) || channel.executive_highlight || 'Perfil consolidado do canal.', [channel.channel_name]);
      document.title = MifReport.formatChannelName(channel.channel_name || 'Dossiê de canal') + ' — Maratona de Floripa 2026';
      MifReport.renderChannel(document.getElementById('mif-report-root'), payload);
    })();
  </script>
</body>
</html>

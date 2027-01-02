<cfinclude template="includes/auth.cfm"/>
<cfinclude template="includes/data.cfm"/>

<cfset VARIABLES.mifGeneralPayload = {
    "general" = mifReadDataset("general.json"),
    "strategy" = mifReadDataset("strategy.json"),
    "channels" = mifReadDataset("channels/index.json")
}/>
<cfset VARIABLES.mifGeneralPayloadJson = serializeJson(VARIABLES.mifGeneralPayload)/>
<cfset VARIABLES.mifGeneralPayloadJson = replace(VARIABLES.mifGeneralPayloadJson, "</", "<\/", "all")/>

<cfheader name="Cache-Control" value="private, no-store, max-age=0"/>
<cfheader name="Pragma" value="no-cache"/>
<cfcontent type="text/html; charset=utf-8"/>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
  <meta charset="utf-8"/>
  <meta name="viewport" content="width=device-width, initial-scale=1"/>
  <meta name="robots" content="noindex,nofollow,noarchive"/>
  <title>Maratona de Floripa 2026 — estudo de vendas</title>
  <link rel="preconnect" href="https://fonts.googleapis.com"/>
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin/>
  <link href="https://fonts.googleapis.com/css2?family=Barlow+Condensed:ital,wght@0,600;0,700;0,800;0,900;1,700;1,800&amp;family=Inter:wght@400;500;600;700;800&amp;display=swap" rel="stylesheet"/>
  <link rel="stylesheet" href="assets/report.css?v=20260903-9"/>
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
        <a class="button button-current" aria-current="page" href="/relatorios/maratona-floripa-2026/">Visão geral</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/portfolio/">Portfólio 2027</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/estados/">Estados</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/canais/">Canais</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/portfolio/simulador.cfm">Simulador</a>
        <a class="button" href="/relatorios/maratona-floripa-2026/explorador/">Explorador</a>
        <button class="button button-pdf" type="button" onclick="window.print()">Gerar PDF</button>
      </nav>
    </header>

    <section class="report-hero">
      <span class="eyebrow">Maratona Internacional de Floripa 2026</span>
      <h1>Performance de vendas e estratégia de canais</h1>
      <p>Leitura fechada do ciclo comercial: quando as distâncias venderam, como lotes, estados, produtos e canais se combinaram e onde concentrar o portfólio do próximo ano.</p>
      <p id="mif-generated-at">Base final reconciliada · inscrições encerradas</p>
    </section>

    <nav class="chapter-nav no-print" aria-label="Capítulos do relatório">
      <a href="#resumo-executivo">Resumo</a>
      <a href="#ciclo-de-vendas">Ciclo</a>
      <a href="#distancias">Distâncias</a>
      <a href="#lotes-e-produtos">Lotes e produtos</a>
      <a href="#territorios">Territórios</a>
      <a href="#canais">Canais</a>
      <a href="#aprofundamento-canais">Top 6 canais</a>
      <a href="#recomendacoes-e-metodo">Recomendações</a>
    </nav>

    <main class="report-content" id="mif-report-root" aria-live="polite"></main>

    <footer class="report-footer">
      Agregados anônimos reconciliados de pedidos, inscrições e produtos · uso interno
    </footer>
  </div>

  <script type="application/json" id="mif-report-data"><cfoutput>#VARIABLES.mifGeneralPayloadJson#</cfoutput></script>
  <script src="assets/report.js?v=20260903-9"></script>
  <script>
    (function renderMifGeneralPage() {
      'use strict';
      var payloadNode = document.getElementById('mif-report-data');
      var payload = JSON.parse(payloadNode.textContent);
      MifReport.renderGeneral(document.getElementById('mif-report-root'), payload);
      var generatedAt = payload.general && payload.general.meta && payload.general.meta.generated_at;
      if (generatedAt) {
        document.getElementById('mif-generated-at').textContent = 'Base final gerada em ' + generatedAt + ' · inscrições encerradas';
      }
    })();
  </script>
</body>
</html>

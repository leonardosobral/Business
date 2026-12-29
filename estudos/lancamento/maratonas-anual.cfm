<!--- Somente o link do anual acompanha a nova edição. O endereço anterior continua no arquivo. --->
<cfset currentMarathon=structKeyExists(URL,"edicao")/>
<cfif currentMarathon>
  <cfif NOT isSimpleValue(URL.edicao) OR compare(URL.edicao,"atual") NEQ 0>
    <cfheader statuscode="400"/><cfabort/>
  </cfif>
  <cfset structDelete(URL,"edicao")/>
</cfif>
<cfinclude template="../../estudo/anual/_guard.cfm"/>
<cfif NOT structKeyExists(URL,'ano')>
  <cflocation url="/estudos/lancamento/maratonas-anual.cfm?ano=2026#currentMarathon ? '&edicao=atual' : ''#" addtoken="false"/>
</cfif>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="robots" content="noindex,nofollow">
  <title>Maratonas do Brasil · Desempenho em 2026<cfif NOT currentMarathon> · Até 16 de dezembro</cfif></title>
  <link rel="stylesheet" href="/estudos/leitor/estudo.css?v=anual-20261216-r2">
  <link rel="stylesheet" href="/estudo/anual/anual.css?v=20261217-5">
  <link rel="stylesheet" href="/estudo/anual/maratonas.css?v=20261217-2">
  <link rel="stylesheet" href="/estudos/lancamento/maratonas-anual.css?v=20261218-2">
  <script defer src="/estudos/leitor/assets/chart.umd.min.js"></script>
  <script defer src="/estudos/leitor/dados.js"></script>
  <script defer src="/estudos/leitor/graficos.js"></script>
  <script defer src="/estudos/leitor/parcial.js?v=anual-20261216-r2"></script>
  <script defer src="/estudo/anual/idades.js?v=20261216-r2"></script>
  <script defer src="/estudo/anual/maratonas.js?v=20261217-2"></script>
  <script defer src="/estudos/lancamento/maratonas-anual.js?v=20261218-auto"></script>
  <script defer src="/estudos/leitor/estudo.js?v=anual-20261216-r2"></script>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body data-endpoint="<cfif currentMarathon>/estudo/anual/dados.cfm<cfelse>/estudos/lancamento/maratonas-dados.cfm</cfif>" data-annual-draft="true" id="capa">
<a class="skip-link" href="#maratonas">Ir para os resultados</a>
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
<header class="folio marathon-cover">
  <div class="marathon-links">
    <a href="/estudos/lancamento/maratonas.cfm?ano=2026">← Maratonas do Brasil · Outras edições</a>
    <cfif currentMarathon><a href="/estudos/lancamento/maratonas-anual.cfm?ano=2026">Arquivo · Edição 733</a></cfif>
    <a href="/estudo/anual/?ano=2026#maratonas">Voltar ao estudo anual →</a>
  </div>
  <div class="overline">Maratonas do Brasil · 2026</div>
  <h1>Desempenho nos <em>42 km</em></h1>
  <p>As dez maiores provas por chegadas elegíveis <span data-period><cfif currentMarathon>na edição anual<cfelse>entre 1º de janeiro e 16 de dezembro</cfif></span>. Compare tempos, limites e grupos de chegada. Cada quadro traz a tabela de origem e o CSV.</p>
  <small>Uso interno · Edição anual em preparação<cfif NOT currentMarathon> · Execução 733 · Antes da revisão dos revezamentos</cfif></small>
</header>
<div class="reader-bar">
  <div class="folio">
    <nav class="chapter-nav" aria-label="Indicadores de maratonas">
      <a href="#maratonas">Dez maiores</a>
      <a href="#maratonas-2">Tempos</a>
      <a href="#maratonas-3">Sub 4h</a>
      <a href="#maratonas-4">Sub 3h</a>
      <a href="#maratonas-5">Sub 2h30</a>
      <a href="#maratonas-6">Grupos</a>
      <a href="#maratonas-7">Pódio</a>
    </nav>
    <button id="export-all" type="button" disabled aria-label="Baixar todas as séries de maratonas em CSV">CSV ↓</button>
  </div>
</div>
<input type="hidden" id="edition" value="2026">
<main id="content" aria-label="Maratonas do Brasil" aria-busy="true">
  <div class="folio loading-state">Carregando maratonas…</div>
</main>
<noscript><p class="folio">Ative o JavaScript para explorar o estudo.</p></noscript>
<footer class="colophon">
  <div class="folio">
    <strong>Maratonas do Brasil <span> / </span> 2026 · Rascunho interno</strong>
    <p id="source-description" role="status"></p>
    <a href="#capa">Voltar ao início ↑</a>
  </div>
</footer>
</body>
</html>

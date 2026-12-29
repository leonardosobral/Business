<cfinclude template="_guard.cfm"/>
<cfif NOT structKeyExists(URL,'ano') OR URL.ano NEQ '2026'><cflocation url="/estudo/anual/?ano=2026" addtoken="false"/></cfif>
<cfset emRevisaoAnual = structKeyExists(URL, 'revisao')/>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="robots" content="noindex,nofollow">
  <meta name="theme-color" content="#101010">
  <title>O Brasil que Corre Provas · Anual 2026<cfif emRevisaoAnual> · Revisão interna</cfif></title>
  <script src="/estudo/anual/leitura.js?v=20261227-leitura1"<cfif emRevisaoAnual> data-revisao="1"</cfif>></script>
  <link rel="preload" href="/assets/fonts/runpro-public/display.woff2" as="font" type="font/woff2" crossorigin>
  <link rel="preload" href="/assets/fonts/runpro-public/body.woff2" as="font" type="font/woff2" crossorigin>
  <link rel="stylesheet" href="/estudos/leitor/estudo.css?v=anual-20261216-r2">
  <link rel="stylesheet" href="/estudo/anual/anual.css?v=20261217-5">
  <link rel="stylesheet" href="/estudo/anual/crescimento.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/perfil-crescimento.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/territorio.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/concorrencia.css?v=20261218-et4">
  <link rel="stylesheet" href="/estudo/anual/impacto.css?v=20261219-et12">
  <link rel="stylesheet" href="/estudo/anual/organizadores.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/historico.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/publicos.css?v=20261219-et13">
  <link rel="stylesheet" href="/estudo/anual/mapa.css?v=20261217-3">
  <link rel="stylesheet" href="/estudo/anual/quem-corre.css?v=20261217-3">
  <link rel="stylesheet" href="/estudo/anual/distancias-ritmo.css?v=20261217-2">
  <link rel="stylesheet" href="/estudo/anual/calendario.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/maratonas.css?v=20261217-2">
  <link rel="stylesheet" href="/estudo/anual/panorama-maratonas.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/comportamento.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/precos.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/evolucao-distancias.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/meias.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/mulheres.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/representatividade.css?v=20261219-et9">
  <link rel="stylesheet" href="/estudo/anual/mercados.css?v=20261219-et10">
  <link rel="stylesheet" href="/estudo/anual/comparador.css?v=20261219-et11">
  <link rel="stylesheet" href="/estudo/anual/fontes.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/abertura.css?v=20261220-vis1">
  <link rel="stylesheet" href="/estudo/anual/confronto.css?v=20261219-et16">
  <link rel="stylesheet" href="/estudo/anual/exportacoes.css?v=20261219-et16">
  <link rel="stylesheet" href="/estudo/anual/guia.css?v=20261219-et16">
  <link rel="stylesheet" href="/estudo/anual/inscricoes-editorial.css?v=20261219-et17">
  <link rel="stylesheet" href="/estudo/anual/editorial.css?v=20261219-et17">
  <link rel="stylesheet" href="/estudo/anual/qualidade.css?v=20261219-q10">
  <link rel="stylesheet" href="/estudo/anual/visuais.css?v=20261220-vis1">
  <script defer src="/estudos/leitor/assets/chart.umd.min.js"></script>
  <script defer src="/estudos/leitor/dados.js"></script>
  <script defer src="/estudo/anual/visuais.js?v=20261220-vis1"></script>
  <script defer src="/estudos/leitor/graficos.js"></script>
  <script defer src="/estudos/leitor/parcial.js?v=anual-20261216-r2"></script>
  <script defer src="/estudo/anual/idades.js?v=20261216-r2"></script>
  <script defer src="/estudo/anual/cartografia.js?v=20261217-1"></script>
  <script defer src="/estudo/anual/mapa.js?v=20261217-3"></script>
  <script defer src="/estudo/anual/quem-corre.js?v=20261217-2"></script>
  <script defer src="/estudo/anual/distancias-ritmo.js?v=20261217-2"></script>
  <script defer src="/estudo/anual/calendario.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/maratonas.js?v=20261217-2"></script>
  <script defer src="/estudo/anual/panorama-maratonas.js?v=20261227-leitura1"></script>
  <script defer src="/estudo/anual/fontes.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/crescimento.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/perfil-crescimento.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/municipios.js?v=20261218-et4"></script>
  <script defer src="/estudo/anual/concorrencia.js?v=20261219-et17"></script>
  <script defer src="/estudo/anual/impacto.js?v=20261219-et12"></script>
  <script defer src="/estudo/anual/publicos.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/organizadores.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/historico.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/territorio.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/comportamento.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/precos.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/evolucao-distancias.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/meias.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/mulheres.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/representatividade.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/mercados.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/comparador.js?v=20261219-et11"></script>
  <script defer src="/estudo/anual/abertura.js?v=20261220-vis1"></script>
  <script defer src="/estudo/anual/confronto.js?v=20261219-et16"></script>
  <script defer src="/estudo/anual/exportacoes.js?v=20261219-et16"></script>
  <script defer src="/estudo/anual/guia.js?v=20261227-leitura1"></script>
  <script defer src="/estudo/anual/inscricoes-editorial.js?v=20261219-et17"></script>
  <script defer src="/estudo/anual/editorial.js?v=20261227-leitura1"></script>
  <cfif emRevisaoAnual>
  <script defer src="/estudo/anual/qualidade-provas.js?v=20261219-q10"></script>
  <script defer src="/estudo/anual/qualidade-publicos.js?v=20261219-q10"></script>
  </cfif>
  <script defer src="/estudo/anual/qualidade.js?v=20261227-leitura1"></script>
  <script defer src="/estudo/anual/anual.js?v=20261227-leitura1"></script>
  <script defer src="/estudos/leitor/estudo.js?v=20261219-et16"></script>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body data-endpoint="/estudo/anual/dados.cfm" data-annual-draft="true" data-guia-anual="true" id="capa">
<a class="skip-link" href="#estudo">Pular para os capítulos</a>
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
<header class="mast">
  <div class="folio">
    <a href="https://roadrunners.run/brasilquecorreprovas/" aria-label="Road Runners, página do estudo"><img src="/estudos/leitor/assets/road-runners.png" width="174" height="33" alt="Road Runners"></a>
    <span class="mast-series">Estudos</span>
    <cfif emRevisaoAnual>
    <a class="draft" data-central-anual href="/estudo/central/?aba=qualidade">← Central</a>
    <details class="team">
      <summary>Equipe <svg viewBox="0 0 16 16" aria-hidden="true"><path d="m3 6 5 5 5-5"/></svg></summary>
      <div style="max-height:calc(100dvh - 96px);overflow-y:auto">
        <a href="?ano=2026" data-voltar-leitura>Voltar à leitura →</a>
        <a href="/estudo/anual/tendencias-2027/">Tendências 2027 · Web ↗</a>
        <a href="/estudo/anual/tendencias-2027/pdf.cfm">Tendências 2027 · PDF ↓</a>
        <a href="/estudo/anual/editorial/?ano=2026">Edição ilustrada · 800/11 ↗</a>
        <a href="/estudo/anual/editorial/pdf.cfm?ano=2026">Baixar PDF · 800/11 ↓</a>
        <a href="/estudo/anual/resumo/?ano=2026">Revisar resumo gratuito ↗</a>
        <a href="/estudo/anual/resumo/pdf.cfm?ano=2026">PDF do resumo gratuito ↓</a>
        <a href="/estudo/anual/carga.cfm">Conferir carga anual ↗</a>
        <a href="/estudo/">Notebook e fontes ↗</a>
        <a href="#plano-anual">Pendências da edição</a>
        <a href="#maratonas-revisao">Auditoria dos 42 km</a>
        <a href="/estudos/lancamento/">Controle de lançamento ↗</a>
      </div>
    </details>
    <cfelse>
    <strong class="draft">Anual 2026</strong>
    </cfif>
  </div>
</header>
<section class="cover" aria-labelledby="cover-title">
  <img class="cover-shot" src="/estudo/anual/capa-2026.webp" fetchpriority="high" alt="">
  <div class="folio">
    <div class="cover-copy hero-copy">
      <div class="overline">Estudo anual <span>2026</span></div>
      <h1 id="cover-title">O Brasil que<br>corre <em>provas.</em></h1>
      <p>Quem corre, onde e em quais distâncias? O que muda quando comparamos as mesmas provas em dois anos?</p>
      <div class="cover-actions">
        <a href="#resumo">Explorar o estudo <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 4v16m-7-7 7 7 7-7"/></svg></a>
        <button type="button" data-index disabled>Ver sumário <span aria-hidden="true">↗</span></button>
      </div>
      <div id="cutoff">Edição em preparação</div>
      <div id="annual-update" role="status" hidden></div>
    </div>
    <div id="headlines" aria-label="Destaques do período"></div>
  </div>
</section>
<div class="reader-bar" id="estudo" tabindex="-1">
  <div class="folio">
    <a class="reader-brand" href="#capa" aria-label="Road Runners, voltar à capa">
      <picture>
        <source media="(max-width: 439px)" srcset="/assets/icons/rh_rr_favicon.png">
        <img src="/estudos/leitor/assets/road-runners.png" width="140" height="27" alt="Road Runners">
      </picture>
    </a>
    <button type="button" data-index disabled aria-label="Abrir sumário"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M2 5h3m4 0h13M2 12h3m4 0h13M2 19h3m4 0h13"/></svg><span>Sumário</span></button>
    <a class="turn-page" id="previous" aria-label="Capítulo anterior"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="m15 5-7 7 7 7"/></svg></a>
    <nav class="chapter-nav" aria-label="Capítulos do estudo"></nav>
    <a class="turn-page" id="following" aria-label="Próximo capítulo"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="m9 5 7 7-7 7"/></svg></a>
    <button type="button" id="guia-ferramentas" disabled aria-label="Ferramentas de leitura, filtros e links" aria-haspopup="dialog" title="Filtros e links"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M2 7h5m5 0h10M2 17h11m5 0h4"/><circle cx="9.5" cy="7" r="2.5"/><circle cx="15.5" cy="17" r="2.5"/></svg><span>Ferramentas</span></button>
    <button id="export-all" type="button" disabled aria-label="Exportar todas as séries em CSV"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2v13m-5-5 5 5 5-5M3 15v5h18v-5"/></svg><span>CSV</span></button>
  </div>
  <div class="reading-progress" aria-hidden="true"></div>
</div>
<input type="hidden" id="edition" value="2026">
<main id="content" aria-label="Estudo anual" aria-busy="true">
  <div class="folio loading-state">Carregando o estudo…</div>
</main>
<noscript><p class="folio">Ative o JavaScript para explorar o estudo.</p></noscript>
<footer class="colophon">
  <div class="folio">
    <strong>Road Runners <span> / </span> Anual 2026<cfif emRevisaoAnual> · Revisão interna</cfif></strong>
    <p id="source-description" role="status"></p>
    <a href="#capa">Voltar à capa ↑</a>
  </div>
</footer>
<dialog id="guia-painel" aria-labelledby="guia-titulo"></dialog>
<dialog id="summary" aria-labelledby="summary-title">
  <div class="index-head">
    <h2 id="summary-title">Sumário</h2>
    <button type="button" aria-label="Fechar sumário" autofocus>×</button>
  </div>
  <div class="ed17-index">
    <cfif emRevisaoAnual>
    <div class="ed17-views" role="group" aria-label="Filtrar sumário">
      <button type="button" data-ed17-view="tudo" aria-pressed="true">Tudo</button>
      <button type="button" data-ed17-view="leitura" aria-pressed="false">Leitura</button>
      <button type="button" data-ed17-view="equipe" aria-pressed="false">Equipe</button>
    </div>
    </cfif>
    <input type="search" id="ed17-busca" aria-label="Buscar quadro ou tema" placeholder="Buscar quadro ou tema" autocomplete="off">
    <span role="status" id="ed17-count"></span>
  </div>
  <label class="reading-mode"><input type="checkbox" id="continuous"> Leitura contínua de todos os capítulos</label>
  <div class="index-scroll">
    <nav aria-label="Seções do estudo"></nav>
    <cfif emRevisaoAnual>
    <aside id="ed17-team" hidden aria-label="Área da equipe">
      <h3>Operação do Business</h3>
      <p>A revisão dos resultados e as pendências permanecem disponíveis à equipe. A metodologia e as limitações de cada amostra acompanham a leitura.</p>
      <a href="/estudo/anual/carga.cfm">Carga e importações ↗</a>
      <a href="/estudo/">Notebook e execuções ↗</a>
      <a href="/estudos/lancamento/">Aprovação e lançamento ↗</a>
      <a href="#metodologia">Conferência editorial →</a>
      <a href="#edicoes">Histórico das fontes →</a>
    </aside>
    </cfif>
  </div>
</dialog>
</body>
</html>

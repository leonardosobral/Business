<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/ads/gorunners/"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../includes/access.cfm"/>
<cfif NOT adsAccessCanViewZones>
    <cfheader statuscode="403"/><cfcontent reset="true"/><p>Acesso restrito à publicidade.</p><cfabort/>
</cfif>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<!doctype html><html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
<cfinclude template="../../includes/estrutura/header.cfm"/>
<main id="zone-demo">
  <div class="container-fluid px-4 pb-5">
    <header class="zone-demo-head">
        <div><h1 class="h3">Simular zona patrocinada</h1><p class="text-muted">Seleção e cotação com dados fictícios.</p></div>
        <a href="/ads/gorunners/" class="text-muted">Voltar às zonas</a>
    </header>
    <noscript><p>Ative o JavaScript para usar o simulador.</p></noscript>
    <section id="demo-area">
        <cfset zoneMapDemo=true>
        <script defer src="/ads/gorunners/demo-traffic.js?v=1"></script>
        <cfinclude template="zone_map.cfm"/>
    </section>
    <section id="demo-order" class="card p-3 p-md-4" hidden>
        <h2 id="demo-title" class="h5" tabindex="-1"></h2>
        <p id="demo-period" class="mb-1"></p>
        <p id="demo-price" class="fw-bold"></p>
        <p id="demo-message"></p>
        <div id="demo-sponsor" hidden>
            <label class="mb-3">Marca de exemplo<input id="demo-brand" class="form-control" value="Marca de exemplo" maxlength="80" minlength="2" required></label>
        </div>
        <div class="d-flex gap-2 flex-wrap">
            <button type="button" id="demo-next" class="btn btn-warning"></button>
            <button type="button" id="demo-edit" class="btn btn-outline-light">Alterar área ou datas</button>
        </div>
    </section>
    <style>#zone-demo [hidden] { display: none !important; }</style>
  </div>
</main>
<script defer src="/ads/gorunners/demo.js?v=h3-1"></script>
<cfinclude template="../../includes/estrutura/footer.cfm"/>
</body></html>

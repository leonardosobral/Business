<cfif NOT structKeyExists(VARIABLES,"zoneGameMapAuthorized") OR NOT VARIABLES.zoneGameMapAuthorized><cfheader statuscode="404"/><cfabort/></cfif>
<cfscript>
gameZonesUnavailable=false;
try {
    gameZones=new ads.gorunners.GameMapZones().current();
} catch (any mapError) {
    gameZonesUnavailable=true;
    cfheader(statuscode=503);
    cflog(file="gorunners_zones",type="warning",text="Falha na consulta das zonas no mapa (#mapError.type#).");
}
</cfscript>
<section aria-labelledby="game-zones-title">
    <h2 id="game-zones-title" class="h5 mb-1">Patrocínios no mapa agora</h2>
    <p class="small text-muted mb-3">O jogo informa a marca, o logo e os hexágonos em exibição. Valores e períodos dos pedidos estão em <a href="/administracao/gorunners/zonas.cfm">Vendas do Business</a>.</p>
    <cfif gameZonesUnavailable>
        <div role="alert" class="card p-3">O GoRunners não retornou as zonas do mapa.
            <a class="align-self-start" href="/administracao/gorunners/zonas.cfm?origem=jogo">Tentar novamente</a>
        </div>
    <cfelseif !arrayLen(gameZones)>
        <p class="card p-3">Nenhuma zona patrocinada em exibição no mapa agora.</p>
    <cfelse>
        <div class="row g-3"><cfoutput><cfloop array="#gameZones#" item="gameZone">
            <div class="col-12 col-lg-6"><article class="card h-100 p-3">
                <div class="d-flex align-items-center gap-3 mb-3">
                    <cfif len(gameZone.logo)>
                        <img width="60" height="60" class="rounded border object-fit-contain flex-shrink-0" referrerpolicy="no-referrer" loading="lazy" src="#encodeForHTMLAttribute(gameZone.logo)#" alt="Logo de #encodeForHTMLAttribute(gameZone.sponsor)#">
                    </cfif>
                    <div class="text-break">
                        <h3 class="h6 mb-1">#encodeForHTML(len(gameZone.sponsor) ? gameZone.sponsor : "Patrocinador sem nome")#</h3>
                        <cfif len(gameZone.name) AND compareNoCase(gameZone.name,gameZone.sponsor) NEQ 0>
                            <div class="small">#encodeForHTML(gameZone.name)#</div>
                        </cfif>
                        <div class="small text-muted">Zona #encodeForHTML(gameZone.id)# · #gameZone.hexCount# #gameZone.hexCount==1 ? "hexágono" : "hexágonos"#</div>
                        <cfif !len(gameZone.logo)><div class="small">#gameZone.hasLogo ? "Logo indisponível" : "Sem logo"#</div></cfif>
                    </div>
                </div>
                <div class="small mb-2">Hexágono de referência <code>#encodeForHTML(gameZone.hex)#</code></div>
                <a class="align-self-start" target="_blank" rel="noopener noreferrer" href="#encodeForHTMLAttribute(gameZone.mapUrl)#">Ver esta zona no jogo<span class="visually-hidden"> (abre em nova aba)</span></a>
            </article></div>
        </cfloop></cfoutput></div>
    </cfif>
</section>

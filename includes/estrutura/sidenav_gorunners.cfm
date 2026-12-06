<cfinclude template="../backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed AND NOT structKeyExists(VARIABLES, "adsAccessCanViewZones")>
    <cfinclude template="../../ads/includes/access.cfm"/>
</cfif>
<cfif VARIABLES.goRunnersAdminAllowed>
    <li class="sidenav-item">
        <a class="sidenav-link" href="/administracao/gorunners/nova-zona.cfm" data-menu-aliases="go runners zonas patrocinadas mapa jogo anúncio">
            <i class="fa-solid fa-map-location-dot fa-fw me-3" aria-hidden="true"></i><span>GoRunners: nova zona</span>
        </a>
    </li>
<cfelseif VARIABLES.adsAccessCanViewZones AND VARIABLES.adsAccessHasAccount
    AND NOT (VARIABLES.businessAccountSimulationActive ?: false) AND NOT structKeyExists(SESSION,"businessSupportSession")>
    <li class="sidenav-item">
        <a class="sidenav-link <cfif VARIABLES.template EQ '/ads/gorunners/'>link-warning</cfif>" href="/ads/gorunners/"
           <cfif VARIABLES.template EQ "/ads/gorunners/">aria-current="page"</cfif> data-menu-aliases="zonas patrocinadas mapa jogo">
            <i class="fa-solid fa-map-location-dot fa-fw me-3" aria-hidden="true"></i><span>GoRunners</span>
        </a>
    </li>
</cfif>

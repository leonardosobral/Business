<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"rpEventsAdmin")>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<!--- Keep the current list context, never forward unrelated URL actions. --->
<form class="rp-event-filters" method="get" action="/eventos/" role="search" aria-label="Filtrar eventos">
    <cfloop list="preset,regiao,cidade,id_agrega_evento,agregador_tag,sessao" index="rpFilter">
        <cfif len(trim(URL[rpFilter]))>
            <cfoutput><input type="hidden" name="#rpFilter#" value="#encodeForHTMLAttribute(URL[rpFilter])#"></cfoutput>
        </cfif>
    </cfloop>
    <label class="rp-event-search" for="rp-event-search">Buscar evento
        <input id="rp-event-search" name="busca" type="search" placeholder="Nome ou identificador" value="<cfoutput>#encodeForHTMLAttribute(URL.busca)#</cfoutput>">
    </label>
    <label for="rp-event-period">Período
        <select id="rp-event-period" name="periodo">
            <option value=""<cfif URL.periodo EQ ""> selected</cfif>>Todos</option>
            <option value="semana"<cfif URL.periodo EQ "semana"> selected</cfif>>Desde 7 dias atrás</option>
            <option value="mes"<cfif URL.periodo EQ "mes"> selected</cfif>>Desde 30 dias atrás</option>
            <cfloop list="2027,2026,2025,2024,2023" index="rpYear">
                <cfoutput><option value="#rpYear#"<cfif URL.periodo EQ rpYear> selected</cfif>>#rpYear#</option></cfoutput>
            </cfloop>
            <option value="2022"<cfif URL.periodo EQ "2022"> selected</cfif>>Até 2022</option>
        </select>
    </label>
    <label for="rp-event-state">Estado
        <select id="rp-event-state" name="estado">
            <option value="">Todos</option>
            <cfoutput query="qEstados">
                <option value="#encodeForHTMLAttribute(qEstados.estado)#"<cfif URL.estado EQ qEstados.estado> selected</cfif>>#encodeForHTML(qEstados.estado)#</option>
            </cfoutput>
        </select>
    </label>
    <div class="rp-event-filter-actions">
        <button type="submit">Aplicar filtros</button>
        <a href="/eventos/?periodo=">Limpar filtros</a>
    </div>
</form>

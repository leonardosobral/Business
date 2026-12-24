<!--- INCLUIR CAMPANHA --->

<cfset VARIABLES.cuponsRestrictByConta = true/>
<cfset VARIABLES.cuponsEventosContaIds = "0"/>
<cfset VARIABLES.cuponsEventosOperacaoIds = "0"/>
<cfset VARIABLES.inscricoesEventos = "88278,72611,37071,72266,70020,72357"/>
<cfset VARIABLES.cuponsTicketSportsCodEvento = 88278/>
<cfif structKeyExists(URL, "cod_evento") AND isSimpleValue(URL.cod_evento) AND listFind(VARIABLES.inscricoesEventos, trim(URL.cod_evento))>
    <cfset VARIABLES.cuponsTicketSportsCodEvento = val(URL.cod_evento)/>
</cfif>
<cfset VARIABLES.cuponsEffectiveIsAdmin = false/>
<cfset VARIABLES.cuponsCanOperate = false/>

<cfif isDefined("VARIABLES.businessEffectiveIsAdmin")>
    <cfset VARIABLES.cuponsEffectiveIsAdmin = VARIABLES.businessEffectiveIsAdmin/>
<cfelseif isDefined("qPerfil") AND qPerfil.recordcount AND isDefined("qPerfil.is_admin") AND qPerfil.is_admin>
    <cfset VARIABLES.cuponsEffectiveIsAdmin = true/>
</cfif>

<cfif VARIABLES.cuponsEffectiveIsAdmin>
    <cfset VARIABLES.cuponsRestrictByConta = false/>
    <cfset VARIABLES.cuponsCanOperate = true/>
</cfif>

<cfif isDefined("qEventosConta") AND qEventosConta.recordcount AND len(trim(ValueList(qEventosConta.id_evento)))>
    <cfset VARIABLES.cuponsEventosContaIds = ValueList(qEventosConta.id_evento)/>
</cfif>

<cfif isDefined("qEventosContaOperacao") AND qEventosContaOperacao.recordcount AND len(trim(ValueList(qEventosContaOperacao.id_evento)))>
    <cfset VARIABLES.cuponsEventosOperacaoIds = ValueList(qEventosContaOperacao.id_evento)/>
    <cfset VARIABLES.cuponsCanOperate = true/>
</cfif>

<cfif isDefined("form.acao") AND form.acao EQ "incluir_campanha">

    <cfif NOT VARIABLES.cuponsCanOperate>
        <cflocation addtoken="false" url="/inscricoes/"/>
    </cfif>

    <cfquery name="qAdCheckEvento">
        select id_evento from tb_evento_corridas where tag ilike <cfqueryparam cfsqltype="cf_sql_varchar" value="#replace(replace(FORM.evento, 'https://roadrunners.run/evento/',''),'/','','ALL')#"/>
    </cfquery>

    <cfif NOT qAdCheckEvento.recordcount OR (VARIABLES.cuponsRestrictByConta AND NOT listFind(VARIABLES.cuponsEventosOperacaoIds, qAdCheckEvento.id_evento))>
        <cflocation addtoken="false" url="/inscricoes/"/>
    </cfif>

    <cfset VARIABLES.locais = {}/>
    <cfif isDefined("FORM.locais") and len(trim(FORM.locais))>
        <cfset arrEstados = listToArray(FORM.locais)/>
        <cfif arraylen(arrEstados) EQ 27>
            <cfset VARIABLES.locais["nacional"] = true/>
        <cfelse>
            <cfset VARIABLES.locais["nacional"] = false/>
        </cfif>
        <cfset VARIABLES.locais["estados"] = arrEstados/>
    </cfif>

    <cfset VARIABLES.escopo = ""/>
    <cfif isDefined("FORM.escopo") and len(trim(FORM.escopo))>
        <cfset VARIABLES.escopo = FORM.escopo/>
    </cfif>

    <cfset VARIABLES.inicio_ad = ""/>
    <cfset VARIABLES.final_ad = ""/>

    <cfif isDefined("FORM.datas") and len(trim(FORM.datas))>
        <cfset FORM.datas = listtoarray(FORM.datas, ' - ')/>
        <cfif arraylen(FORM.datas) GT 0>
            <cfset VARIABLES.inicio_ad = FORM.datas[1]/>
        </cfif>
        <cfif arraylen(FORM.datas) GT 1>
            <cfset VARIABLES.final_ad = FORM.datas[2]/>
        </cfif>
    </cfif>

    <cfquery name="qAdIncluirCampanha" datasource="runnerhub">
        insert into ads.tb_ad_eventos
        (id_evento, escopo, cpc_max, limite_diario, limite_ad, inicio_ad, final_ad, locais)
        values
        (
            <cfqueryparam cfsqltype="cf_sql_integer" value="#qAdCheckEvento.id_evento#"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.escopo#"/>,
            <cfqueryparam cfsqltype="cf_sql_decimal" value="#FORM.cpc_max#"/>,
            <cfqueryparam cfsqltype="cf_sql_decimal" value="#FORM.limite_diario#"/>,
            <cfqueryparam cfsqltype="cf_sql_decimal" value="#FORM.limite_ad#"/>,
            <cfqueryparam cfsqltype="cf_sql_date" value="#VARIABLES.inicio_ad#" null="#len(trim(VARIABLES.inicio_ad)) EQ 0#"/>,
            <cfqueryparam cfsqltype="cf_sql_date" value="#VARIABLES.final_ad#" null="#len(trim(VARIABLES.final_ad)) EQ 0#"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="#serializeJSON(VARIABLES.locais)#"/>::jsonb
        )
    </cfquery>

    <cflocation addtoken="false" url="/inscricoes/"/>

</cfif>

<!--- EDITAR CAMPANHA --->

<cfif isDefined("form.acao") AND form.acao EQ "editar_campanha">

    <cfif NOT VARIABLES.cuponsCanOperate>
        <cflocation addtoken="false" url="/inscricoes/"/>
    </cfif>

    <cfif NOT isDefined("FORM.id_ad_evento") OR NOT isNumeric(FORM.id_ad_evento)>
        <cflocation addtoken="false" url="/inscricoes/"/>
    </cfif>

    <cfset VARIABLES.locais = {}/>
    <cfif isDefined("FORM.locais") and len(trim(FORM.locais))>
        <cfset arrEstados = listToArray(FORM.locais)/>
        <cfif arraylen(arrEstados) EQ 27>
            <cfset VARIABLES.locais["nacional"] = true/>
        <cfelse>
            <cfset VARIABLES.locais["nacional"] = false/>
        </cfif>
        <cfset VARIABLES.locais["estados"] = arrEstados/>
    </cfif>

    <cfset VARIABLES.escopo = ""/>
    <cfif isDefined("FORM.escopo") and len(trim(FORM.escopo))>
        <cfset VARIABLES.escopo = FORM.escopo/>
    </cfif>

    <cfset VARIABLES.inicio_ad = ""/>
    <cfset VARIABLES.final_ad = ""/>

    <cfif isDefined("FORM.datas") and len(trim(FORM.datas))>
        <cfset FORM.datas = listtoarray(FORM.datas, ' - ')/>
        <cfif arraylen(FORM.datas) GT 0>
            <cfset VARIABLES.inicio_ad = FORM.datas[1]/>
        </cfif>
        <cfif arraylen(FORM.datas) GT 1>
            <cfset VARIABLES.final_ad = FORM.datas[2]/>
        </cfif>
    </cfif>

    <cfquery name="qAdIncluirCampanha" datasource="runnerhub">
        UPDATE ads.tb_ad_eventos
        SET escopo = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.escopo#"/>,
            cpc_max = <cfqueryparam cfsqltype="cf_sql_decimal" value="#FORM.cpc_max#"/>,
            limite_diario = <cfqueryparam cfsqltype="cf_sql_decimal" value="#FORM.limite_diario#"/>,
            limite_ad = <cfqueryparam cfsqltype="cf_sql_decimal" value="#FORM.limite_ad#"/>,
            inicio_ad = <cfqueryparam cfsqltype="cf_sql_date" value="#VARIABLES.inicio_ad#" null="#len(trim(VARIABLES.inicio_ad)) EQ 0#"/>,
            final_ad = <cfqueryparam cfsqltype="cf_sql_date" value="#VARIABLES.final_ad#" null="#len(trim(VARIABLES.final_ad)) EQ 0#"/>,
            locais = <cfqueryparam cfsqltype="cf_sql_varchar" value="#serializeJSON(VARIABLES.locais)#"/>::jsonb
        WHERE id_ad_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_ad_evento#"/>
        <cfif VARIABLES.cuponsRestrictByConta>
            AND id_evento IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.cuponsEventosOperacaoIds#" list="true"/>)
        </cfif>
    </cfquery>

    <cflocation addtoken="false" url="/inscricoes/"/>

</cfif>

<!--- ALTERAR STATUS DA CAMPANHA --->

<cfif isDefined("URL.acao") AND URL.acao EQ "status_campanha" AND isDefined("URL.campanha") AND isNumeric(URL.campanha) AND isDefined("URL.status") AND isNumeric(URL.status)>

    <cfif NOT VARIABLES.cuponsCanOperate>
        <cflocation addtoken="false" url="/inscricoes/"/>
    </cfif>

    <cfquery datasource="runnerhub">
        UPDATE ads.tb_ad_eventos
        SET status = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL.status#"/>
        WHERE id_ad_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL.campanha#"/>
        <cfif VARIABLES.cuponsRestrictByConta>
            AND id_evento IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.cuponsEventosOperacaoIds#" list="true"/>)
        </cfif>
    </cfquery>

    <cflocation addtoken="false" url="/inscricoes/"/>

</cfif>



<!--- QUERY BASE --->

<cfset VARIABLES.inscricoesFloripa2027Allowed = false/>
<cfif VARIABLES.cuponsTicketSportsCodEvento EQ 88278 AND isDefined("REQUEST.businessIdentity.id")
    AND len(trim(REQUEST.businessIdentity.id))
    AND NOT (structKeyExists(SESSION,"businessAccessSelectionInvalid") AND SESSION.businessAccessSelectionInvalid)
    AND structKeyExists(REQUEST,"businessBackendLoginLoaded") AND REQUEST.businessBackendLoginLoaded>
    <cfinclude template="/includes/backend/business_internal_privileges.cfm"/>
    <!--- Ticket 88278 corresponde à prova interna 47147. qEventosConta contém só vínculos ativos. --->
    <cfset VARIABLES.inscricoesFloripa2027Allowed =
        (VARIABLES.businessInternalPrivilegesAllowed AND (VARIABLES.businessEffectiveIsAdmin ?: false))
        OR (VARIABLES.cuponsRestrictByConta AND listFind(VARIABLES.cuponsEventosContaIds,"47147") GT 0)/>
</cfif>

<cfquery name="qCuponsBase">
    select case when (trim(tsorders.body ->> 'tituloCupom')) <> '' then (trim(tsorders.body ->> 'tituloCupom')) else 'MIF Orgânico' end as tituloCupom,
    sum(replace(tsorders.body ->> 'valorUnitario', ',', '.')::numeric) as vendas,
    count(*) as pedidos,
    count(DISTINCT tsorders.data_pedido::date) as dias,
    (sum(replace(tsorders.body ->> 'valorUnitario', ',', '.')::numeric)/count(*)) as ticket_medio,
    (sum(replace(tsorders.body ->> 'valorRepasse', ',', '.')::numeric)/count(*)) as ticket_medio_repasse,
    (sum(replace(tsorders.body ->> 'valorRepasse', ',', '.')::numeric))/(select nullif(count(DISTINCT internal.data_pedido::date), 0) from tb_ticketsports_participantes internal where (internal.body ->> 'tituloCupom') = '' and internal.data_pedido::date >= '2025-10-08' and internal.cod_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.cuponsTicketSportsCodEvento#"/>) as media_dia,
    sum(replace(tsorders.body ->> 'valorDescontoCupom', ',', '.')::numeric) as desconto_cupom,
    sum(replace(tsorders.body ->> 'valorTaxa', ',', '.')::numeric) as taxas,
    sum(replace(tsorders.body ->> 'valorRepasse', ',', '.')::numeric) as repasse,
    (sum(replace(tsorders.body ->> 'valorRepasse', ',', '.')::numeric)/10) as cashback
    from tb_ticketsports_participantes tsorders
    inner join public.tb_ticketsports_pedidos ttp on tsorders.numero_pedido = ttp.numero_pedido and tsorders.cod_evento = ttp.cod_evento
    where (tsorders.body ->> 'tituloCupom') <> '1'
    and tsorders.cod_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.cuponsTicketSportsCodEvento#"/>
    and trim(ttp.body ->> 'status') = 'Pago'
    <cfif VARIABLES.cuponsTicketSportsCodEvento EQ 88278>
        <cfif NOT VARIABLES.inscricoesFloripa2027Allowed>AND 1 = 0</cfif>
    <cfelseif VARIABLES.cuponsRestrictByConta>
        AND tsorders.cod_evento IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.cuponsEventosContaIds#" list="true"/>)
    </cfif>
    --and tsorders.data_pedido::date >= '2025-10-08'
    --and tsorders.data_pedido::date < '2025-04-09'
    group by (tsorders.body ->> 'tituloCupom')
    having sum(replace(tsorders.body ->> 'valorRepasse', ',', '.')::double precision) > 0
    order by vendas desc;
</cfquery>

<cfquery name="qCuponsInflu" dbtype="query">
    SELECT *
    FROM qCuponsBase
    WHERE titulocupom like '%Influ%'
    OR titulocupom like '%cashback%'
</cfquery>

<cfquery name="qCountCuponsInflu" dbtype="query">
    SELECT sum(pedidos) as total
    FROM qCuponsBase
    WHERE titulocupom like '%Influ%'
    OR titulocupom like '%cashback%'
</cfquery>

<cfquery name="qVendasCuponsInflu" dbtype="query">
    SELECT sum(vendas) as total
    FROM qCuponsBase
    WHERE titulocupom like '%Influ%'
    OR titulocupom like '%cashback%'
</cfquery>

<cfquery name="qCuponsAssessoria" dbtype="query">
    SELECT *
    FROM qCuponsBase
    WHERE titulocupom NOT like '%Influ%'
    AND titulocupom NOT like '%cashback%'
    AND titulocupom NOT like '%Orgânico%'
    AND titulocupom NOT like '%Sports Week%'
    AND titulocupom NOT like '%PCD%'
    AND titulocupom NOT like '%Benefício%'
</cfquery>

<cfquery name="qCountCuponsAssessoria" dbtype="query">
    SELECT sum(pedidos) as total
    FROM qCuponsBase
    WHERE titulocupom NOT like '%Influ%'
    AND titulocupom NOT like '%cashback%'
    AND titulocupom NOT like '%Orgânico%'
    AND titulocupom NOT like '%Sports Week%'
    AND titulocupom NOT like '%PCD%'
    AND titulocupom NOT like '%Benefício%'
</cfquery>

<cfquery name="qVendasCuponsAssessoria" dbtype="query">
    SELECT sum(vendas) as total
    FROM qCuponsBase
    WHERE titulocupom NOT like '%Influ%'
    AND titulocupom NOT like '%cashback%'
    AND titulocupom NOT like '%Orgânico%'
    AND titulocupom NOT like '%Sports Week%'
    AND titulocupom NOT like '%PCD%'
    AND titulocupom NOT like '%Benefício%'
</cfquery>


<!--- WIDGETS --->

<cfquery name="qAdValorTotal" dbtype="query">
    SELECT sum(vendas) as total
    FROM qCuponsBase
</cfquery>

<cfquery name="qAdValorMedio" dbtype="query">
    SELECT avg(ticket_medio) as total
    FROM qCuponsBase
</cfquery>

<cfquery name="qAdCountViews" dbtype="query">
    SELECT sum(pedidos) as total
    FROM qCuponsBase
</cfquery>

<cfquery name="qAdCountClicks" dbtype="query">
    SELECT sum(pedidos) as total
    FROM qCuponsBase
</cfquery>

<cfquery name="qAdCountAds" dbtype="query">
    SELECT sum(pedidos) as total
    FROM qCuponsBase
</cfquery>


<cfquery name="qEventosAds" dbtype="query">
    SELECT sum(pedidos) as total
    FROM qCuponsBase
</cfquery>

<cfquery name="qEventosAdsPausados" dbtype="query">
    SELECT sum(pedidos) as total
    FROM qCuponsBase
</cfquery>

<cfquery name="qEventosAdsFinalizados" dbtype="query">
    SELECT sum(pedidos) as total
    FROM qCuponsBase
</cfquery>

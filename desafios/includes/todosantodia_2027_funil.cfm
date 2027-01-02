<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT (VARIABLES.requireAdminAllowed ?: false) OR NOT (VARIABLES.isTsd2027Dashboard ?: false)>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfscript>
    tsdFunnelPeriods = {"1"="Hoje","7"="Últimos 7 dias","30"="Últimos 30 dias","90"="Últimos 90 dias"};
    tsdFunnelEntries = {all="Todas as entradas",logged="Chegou logado",guest="Chegou sem login",direct="Sem visita ao hotsite registrada"};
    tsdFunnelDays = isSimpleValue(URL.dias ?: "") && structKeyExists(tsdFunnelPeriods, URL.dias ?: "") ? val(URL.dias) : 30;
    tsdFunnelEntry = isSimpleValue(URL.entrada ?: "") && structKeyExists(tsdFunnelEntries, URL.entrada ?: "") ? lCase(URL.entrada) : "all";
    tsdFunnelAvailable = false;
    try {
        tsdReport = queryExecute(
            fileRead(getDirectoryFromPath(getCurrentTemplatePath()) & "todosantodia_2027_funil.sql", "utf-8"),
            {days={value=tsdFunnelDays,cfsqltype="cf_sql_integer"},entry={value=tsdFunnelEntry,cfsqltype="cf_sql_varchar"}},
            {datasource="runnerhub",timeout=9}
        );
        tsdSegments = {};
        for (segment in deserializeJSON(tsdReport.segments[1])) tsdSegments[segment.entry] = segment;
        tsdSelected = tsdSegments[tsdFunnelEntry] ?: {};
        tsdHandoff = deserializeJSON(tsdReport.handoff[1]);
        tsdChannels = deserializeJSON(tsdReport.channels[1]);
        tsdDays = deserializeJSON(tsdReport.days[1]);
        tsdFunnelAvailable = true;
    } catch (any unavailable) {
        writeLog(file="business-tsd",type="warning",text="Sem retorno da consulta de audiência do Todo Santo Dia 2027.");
    }
    tsdFunnelMetrics = [
        {key="visitors",label="Navegadores no hotsite"},{key="started",label="Iniciaram a inscrição"},
        {key="payment",label="Chegaram à etapa de pagamento"},{key="paid",label="Pagamentos vinculados ao funil"}
    ];
    tsdFunnelSteps = [
        {key="visit_only",label="Visitou o hotsite sem iniciar a inscrição"},
        {key="start_only",label="Iniciou a inscrição sem outra etapa registrada"},
        {key="stopped_account",label="Chegou à etapa da conta"},
        {key="stopped_payment",label="Chegou à etapa de pagamento, sem pedido vinculado"},
        {key="stopped_order",label="Gerou pedido, aguardando link da Pagar.me"},
        {key="stopped_provider",label="Recebeu link de pagamento, sem confirmação"},
        {key="paid",label="Pagamento confirmado e vinculado"},
        {key="already_enrolled",label="Consultou uma inscrição já confirmada"}
    ];
</cfscript>
<cfoutput>
<section aria-labelledby="tsd-funnel-heading">
    <h2 class="h5 mb-2" id="tsd-funnel-heading">Funil do hotsite</h2>
    <form method="get" action="#VARIABLES.tsdBase#" class="row g-2 align-items-end mb-3">
        <input type="hidden" name="tela" value="funil">
        <label class="col-sm-4 col-lg-3">Período
            <select class="form-select mt-1" name="dias">
                <cfloop list="1,7,30,90" index="period">
                    <option value="#period#"<cfif tsdFunnelDays EQ period> selected</cfif>>#tsdFunnelPeriods[period]#</option>
                </cfloop>
            </select>
        </label>
        <label class="col-sm-5 col-lg-4">Como chegou
            <select class="form-select mt-1" name="entrada">
                <cfloop list="all,logged,guest,direct" index="entryType">
                    <option value="#entryType#"<cfif tsdFunnelEntry EQ entryType> selected</cfif>>#tsdFunnelEntries[entryType]#</option>
                </cfloop>
            </select>
        </label>
        <div class="col-auto"><button type="submit" class="btn btn-warning">Filtrar</button></div>
    </form>
    <cfif NOT tsdFunnelAvailable>
        <p class="alert alert-warning" role="status">A medição do hotsite está indisponível agora. Consulte os pedidos na aba Inscrições.</p>
    <cfelse>
        <p class="small text-muted">#tsdReport.period_start[1]# a #tsdReport.period_end[1]# · horário de Brasília</p>
        <article class="card mb-3"><div class="card-body">
            <h3 class="h6">Do aplicativo ao navegador</h3>
            <dl class="mb-2">
                <div class="d-flex justify-content-between gap-2"><dt>Telas com a opção de continuar no navegador</dt><dd>#lsNumberFormat(tsdHandoff.offered)#</dd></div>
                <div class="d-flex justify-content-between gap-2"><dt>Navegadores que viram a orientação no hotsite</dt><dd>#lsNumberFormat(tsdHandoff.hotsite_browsers ?: 0)#</dd></div>
                <div class="d-flex justify-content-between gap-2"><dt>Toques em abrir no navegador</dt><dd>#lsNumberFormat(tsdHandoff.opened)#</dd></div>
                <div class="d-flex justify-content-between gap-2"><dt>Cópias pelo botão</dt><dd>#lsNumberFormat(tsdHandoff.copied)#</dd></div>
                <div class="d-flex justify-content-between gap-2"><dt>Tentativas pelos botões</dt><dd>#lsNumberFormat(tsdHandoff.attempted)#</dd></div>
                <div class="d-flex justify-content-between gap-2"><dt>Retomadas após usar um botão</dt>
                    <dd>#lsNumberFormat(tsdHandoff.resumed)#<cfif tsdHandoff.attempted GT 0> (#lsNumberFormat(100 * tsdHandoff.resumed / tsdHandoff.attempted, "0.0")#%)</cfif></dd></div>
                <div class="d-flex justify-content-between gap-2"><dt>Retomadas sem toque anterior registrado</dt><dd>#lsNumberFormat(tsdHandoff.resumed_without_action)#</dd></div>
            </dl>
            <p class="small text-muted mb-2">Cada botão é contado uma vez por tela. Abrir e copiar na mesma tela contam como uma tentativa. O filtro considera a entrada no aplicativo. A retomada pode ocorrer nas 24 horas seguintes, inclusive em outro navegador.</p>
            <details class="small"><summary>Histórico por navegador</summary>
                <ul class="mt-2 mb-1">
                    <li>#lsNumberFormat(tsdSelected.in_app ?: 0)# viram a orientação na tela de login do aplicativo</li>
                    <li>#lsNumberFormat(tsdSelected.copied ?: 0)# copiaram pelo botão</li>
                    <li>#lsNumberFormat(tsdSelected.resumed ?: 0)# abriram o link de retomada</li>
                    <li>#lsNumberFormat(tsdSelected.resumed_price ?: 0)# viram seu preço após retomar</li>
                </ul>
                <p class="text-muted mb-0">Estes totais incluem o período anterior à medição por tentativa. Use “Todas as entradas” para incluir navegadores que chegaram direto à inscrição.</p>
            </details>
        </div></article>
        <div class="row g-3 mb-3">
            <cfloop array="#tsdFunnelMetrics#" item="metric">
                <div class="col-6 col-xl-3">
                    <article class="card h-100"><div class="card-body">
                        <h3 class="h6 mb-2">#metric.label#</h3>
                        <strong class="fs-3">#lsNumberFormat(tsdSelected[metric.key] ?: 0)#</strong>
                    </div></article>
                </div>
            </cfloop>
        </div>
        <p class="small text-muted">#lsNumberFormat(tsdSelected.views ?: 0)# visualizações · #lsNumberFormat(tsdSelected.sessions ?: 0)# sessões no hotsite · #lsNumberFormat(tsdSelected.interest ?: 0)# navegadores clicaram em Quero participar · #lsNumberFormat(tsdSelected.google ?: 0)# seguiram para o Google · #lsNumberFormat(tsdSelected.clicked_payment ?: 0)# usaram o botão de pagamento.</p>

        <div class="card mb-3"><div class="card-body">
            <h3 class="h6 mb-1">Até onde avançaram</h3>
            <p class="small text-muted">Última etapa registrada por navegador no período. Uma pessoa pode concluir a inscrição mais tarde.</p>
            <div class="table-responsive"><table class="table table-sm align-middle mb-0">
                <thead><tr><th scope="col">Etapa</th><th scope="col" class="text-end">Navegadores</th></tr></thead>
                <tbody>
                    <cfloop array="#tsdFunnelSteps#" item="step">
                        <tr><th scope="row">#step.label#</th><td class="text-end">#lsNumberFormat(tsdSelected[step.key] ?: 0)#</td></tr>
                    </cfloop>
                </tbody>
            </table></div>
        </div></div>

        <div class="card mb-3"><div class="card-body">
            <h3 class="h6 mb-1">Comparação por chegada</h3>
            <div class="table-responsive"><table class="table table-sm align-middle mb-0">
                <thead><tr><th scope="col">Público</th><th scope="col" class="text-end">Visitou o hotsite</th><th scope="col" class="text-end">Só visitou</th><th scope="col" class="text-end">Iniciou inscrição</th><th scope="col" class="text-end">Passou pela conta</th><th scope="col" class="text-end">Chegou ao pagamento</th><th scope="col" class="text-end">Pagou</th></tr></thead>
                <tbody>
                    <cfloop list="logged,guest,direct" index="entryType">
                        <cfset segment = tsdSegments[entryType] ?: {}/>
                        <tr>
                            <th scope="row">#tsdFunnelEntries[entryType]#</th>
                            <td class="text-end"><cfif entryType EQ "direct">—<cfelse>#lsNumberFormat(segment.visitors ?: 0)#</cfif></td>
                            <td class="text-end"><cfif entryType EQ "direct">—<cfelse>#lsNumberFormat(segment.visit_only ?: 0)#</cfif></td>
                            <td class="text-end">#lsNumberFormat(segment.started ?: 0)#</td>
                            <td class="text-end">#lsNumberFormat(segment.account ?: 0)#</td>
                            <td class="text-end">#lsNumberFormat(segment.payment ?: 0)#</td>
                            <td class="text-end">#lsNumberFormat(segment.paid ?: 0)#</td>
                        </tr>
                    </cfloop>
                </tbody>
            </table></div>
        </div></div>

        <div class="row g-3 mb-3">
            <div class="col-lg-6">
                <article class="card h-100"><div class="card-body">
                    <h3 class="h6 mb-1">Pedidos e pagamentos registrados</h3>
                    <p class="small text-muted">Todos os pedidos de atletas no período, inclusive os que ficaram fora da medição de navegação.</p>
                    <dl class="mb-0">
                        <div class="d-flex justify-content-between gap-2"><dt>Pedidos registrados</dt><dd>#lsNumberFormat(tsdReport.operational_orders[1])#</dd></div>
                        <div class="d-flex justify-content-between gap-2"><dt>Pagamentos confirmados</dt><dd>#lsNumberFormat(tsdReport.operational_sales[1])#</dd></div>
                        <div class="d-flex justify-content-between gap-2"><dt>Pagamentos sem navegação vinculada</dt><dd>#lsNumberFormat(tsdReport.unmatched_sales[1])#</dd></div>
                    </dl>
                </div></article>
            </div>
            <div class="col-lg-6">
                <article class="card h-100"><div class="card-body">
                    <h3 class="h6 mb-1">Movimento diário</h3>
                    <cfif arrayLen(tsdDays)>
                        <div class="table-responsive" style="max-height: 17rem"><table class="table table-sm align-middle mb-0">
                            <thead><tr><th scope="col">Dia</th><th scope="col" class="text-end">Visitou</th><th scope="col" class="text-end">Iniciou</th><th scope="col" class="text-end">Pagou</th></tr></thead>
                            <tbody><cfloop array="#tsdDays#" item="day">
                                <tr><th scope="row">#encodeForHTML(day.day)#</th><td class="text-end">#lsNumberFormat(day.visitors)#</td><td class="text-end">#lsNumberFormat(day.started)#</td><td class="text-end">#lsNumberFormat(day.paid)#</td></tr>
                            </cfloop></tbody>
                        </table></div>
                    <cfelse><p class="small text-muted mb-0">Nenhum movimento registrado neste recorte.</p></cfif>
                </div></article>
            </div>
        </div>

        <div class="card mb-3"><div class="card-body">
            <h3 class="h6 mb-1">Principais canais e campanhas</h3>
            <cfif arrayLen(tsdChannels)>
                <div class="table-responsive"><table class="table table-sm align-middle mb-0">
                    <thead><tr><th scope="col">Canal</th><th scope="col">Campanha</th><th scope="col" class="text-end">Visitou</th><th scope="col" class="text-end">Iniciou</th><th scope="col" class="text-end">Pagou com vínculo</th><th scope="col" class="text-end">Desses, após retomada</th></tr></thead>
                    <tbody><cfloop array="#tsdChannels#" item="channel">
                        <tr><th scope="row">#encodeForHTML(channel.channel EQ 'direct' ? 'Direto' : (channel.channel EQ 'unknown' ? 'Sem origem' : channel.channel))#</th><td>#encodeForHTML(channel.campaign ?: '—')#</td><td class="text-end">#lsNumberFormat(channel.visitors)#</td><td class="text-end">#lsNumberFormat(channel.started)#</td><td class="text-end">#lsNumberFormat(channel.paid)#</td><td class="text-end">#lsNumberFormat(channel.resumed_paid ?: 0)#</td></tr>
                    </cfloop></tbody>
                </table></div>
                <p class="small text-muted mt-2 mb-1">Instagram reúne as origens ig, instagram, instagram.com, l.instagram.com e www.instagram.com. As campanhas aparecem em linhas separadas.</p>
                <p class="small text-muted mb-1">Visitas e inícios contam navegadores. Quem entra direto na inscrição ou troca de navegador pode iniciar sem visitar o hotsite naquele navegador.</p>
                <p class="small text-muted mb-0">Quando o link identifica a retomada e o pedido é criado em até 24 horas após a orientação, o pagamento conta uma vez no canal e na campanha de origem. A última coluna mostra quantos desses pagamentos já estão no total. O filtro de entrada considera o navegador do pagamento.</p>
            <cfelse><p class="small text-muted mb-0">Nenhum canal com visitas ou inscrições registradas neste recorte.</p></cfif>
        </div></div>
        <p class="small text-muted mb-0">A medição usa identificadores de navegador e exclui tráfego interno identificado. Login é a situação na primeira visita ao hotsite no recorte. As preferências de privacidade e o uso de outros navegadores limitam a vinculação. Pedidos e pagamentos fora do funil continuam disponíveis em Inscrições.</p>
    </cfif>
</section>
</cfoutput>

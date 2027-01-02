<cfprocessingdirective pageencoding="utf-8"/>
<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<cfscript>
    storyNumber = function(required numeric n) {
        return lsNumberFormat(arguments.n, ",0", "pt_BR");
    };
    storyRate = function(required numeric n, required numeric total) {
        if (arguments.total == 0) return "—";
        return lsNumberFormat(100 * arguments.n / arguments.total, "0.0", "pt_BR") & "%";
    };
    storyStamp = function(required date stamp) {
        return dateFormat(arguments.stamp, "dd/mm/yyyy") & " às " & timeFormat(arguments.stamp, "HH:mm");
    };
</cfscript>
<cfoutput>
<section id="story-funnel" class="business-page py-4" aria-labelledby="story-title">
    <a class="story-back" href="/portal/funil/"><i class="fa-solid fa-arrow-left" aria-hidden="true"></i> Funil</a>
    <header>
        <h1 id="story-title" class="business-page-title">Funil de campanhas</h1>
        <cfif storyCampaigns.recordCount>
            <form method="get" action="/portal/funil/campanhas/">
                <label for="story-campaign">Campanha</label>
                <select id="story-campaign" name="campanha" required>
                    <cfloop from="1" to="#storyCampaigns.recordCount#" index="storyOption">
                        <option value="#encodeForHTMLAttribute(storyCampaigns.slug[storyOption])#"<cfif storyCampaignRow EQ storyOption> selected</cfif>>#encodeForHTML(storyCampaigns.title[storyOption])#</option>
                    </cfloop>
                </select>
                <button class="btn btn-warning" type="submit"><i class="fa-solid fa-rotate-right me-2" aria-hidden="true"></i>Atualizar</button>
            </form>
        </cfif>
    </header>
    <cfif len(storyError)>
        <p class="business-panel" role="alert">#encodeForHTML(storyError)# <a href="/portal/funil/campanhas/">Voltar às campanhas</a></p>
    <cfelseif NOT storyCampaignRow>
        <p class="business-panel" role="status">Ainda não há campanhas disponíveis.</p>
    <cfelse>
        <cfset storyTracking = isDate(storyCampaigns.tracking_started_at[storyCampaignRow])/>
        <div class="story-period">
            <strong>#encodeForHTML(storyCampaigns.asset_label[storyCampaignRow])#</strong>
            <span>Envio em #storyStamp(storyCampaigns.starts_at[storyCampaignRow])#</span>
            <span><cfif storyTracking>Ações no Story desde #storyStamp(storyCampaigns.tracking_started_at[storyCampaignRow])#<cfelse>A medição das ações no Story ainda não começou.</cfif></span>
            <span>Horário de Brasília</span>
        </div>
        <cfset storyTotals = [
            {icon="paper-plane", title="Destinatários", n=storyReport.sent[1], detail="Atletas que receberam o aviso"},
            {icon="globe", title="Acessaram o portal", n=storyReport.visited[1], detail="Após o envio, com login"},
            {icon="arrow-pointer", title="Clicaram no aviso", n=storyReport.opened[1], detail="No sino ou no aviso flutuante"},
            {icon="image", title="Viram a prévia", n=storyReport.viewed[1], detail="Imagem pronta na tela"},
            {icon="arrow-up-from-bracket", title="Converteram", n=storyReport.converted[1], detail="Clique em baixar ou compartilhar"}
        ]/>
        <div class="story-kpis">
            <cfloop array="#storyTotals#" index="storyKpi" item="storyMetric">
                <article class="business-panel">
                    <h2><i class="fa-solid fa-#storyMetric.icon#" aria-hidden="true"></i>#storyMetric.title#</h2>
                    <div class="story-value">
                        <cfif storyKpi GT 3 AND NOT storyTracking>
                            <strong>—</strong>
                        <cfelse>
                            <strong>#storyNumber(storyMetric.n)#</strong>
                            <cfif storyKpi GT 1><span>#storyRate(storyMetric.n, storyReport.sent[1])#</span></cfif>
                        </cfif>
                    </div>
                    <p>#storyMetric.detail#</p>
                </article>
            </cfloop>
        </div>
        <p class="story-base">Cada indicador conta o atleta uma vez. Os percentuais acima usam todos os destinatários como base.</p>
        <cfset storyNoClick = storyReport.visited[1] - storyReport.opened[1]/>
        <section class="story-reach business-panel" aria-labelledby="story-reach-title">
            <div>
                <h2 id="story-reach-title">Abertura entre quem acessou o portal</h2>
                <cfif storyReport.visited[1] GT 0>
                    <p><strong>#storyNumber(storyReport.opened[1])# de #storyNumber(storyReport.visited[1])#</strong> <cfif storyReport.opened[1] EQ 1>abriu<cfelse>abriram</cfif> o aviso.
                        <cfif storyNoClick GT 0>#storyNumber(storyNoClick)# <cfif storyNoClick EQ 1>acessou<cfelse>acessaram</cfif> o portal sem clicar no aviso.</cfif>
                    </p>
                <cfelse>
                    <p>Ainda não há acessos identificados desde o envio.</p>
                </cfif>
            </div>
            <strong>#storyRate(storyReport.opened[1], storyReport.visited[1])#</strong>
        </section>
        <p class="story-base">Só entram acessos identificados no site a partir do envio, inclusive pelo próprio aviso. O histórico de visitas cobre até 90 dias e pode ser parcial. Acessar o portal não garante que o atleta viu o aviso.</p>
        <section class="story-bell business-panel" aria-labelledby="story-bell-title">
            <h2 id="story-bell-title"><i class="fa-solid fa-bell me-2" aria-hidden="true"></i>Visibilidade no sino</h2>
            <cfif isDate(storyCampaigns.bell_started_at[storyCampaignRow])>
                <p>Medição desde #storyStamp(storyCampaigns.bell_started_at[storyCampaignRow])#. Sem dados do sino antes desse horário.</p>
                <table>
                    <caption class="visually-hidden">Atletas únicos por etapa no sino do site</caption>
                    <thead>
                        <tr><th scope="col">Etapa</th><th scope="col">Total</th><th scope="col">Sem clique no aviso</th></tr>
                    </thead>
                    <tbody>
                        <tr>
                            <th scope="row">Abriram o sino</th>
                            <td>#storyNumber(storyReport.bell_opened[1])#</td>
                            <td>#storyNumber(storyReport.bell_unclicked[1])#</td>
                        </tr>
                        <tr>
                            <th scope="row">Tiveram o aviso visível</th>
                            <td>#storyNumber(storyReport.bell_visible[1])#</td>
                            <td>#storyNumber(storyReport.visible_unclicked[1])#</td>
                        </tr>
                    </tbody>
                </table>
                <cfif storyNoClick GT 0>
                    <p><strong>#storyNumber(storyReport.monitored_unclicked[1])# de #storyNumber(storyNoClick)#</strong>
                        visitantes sem clique tiveram acesso identificado desde o início desta medição.</p>
                </cfif>
                <p>Contamos uma exibição quando pelo menos 50% do aviso fica na tela por 1 segundo contínuo com o sino aberto e a aba ativa. Isso não confirma leitura. O aviso flutuante fica fora dessas etapas.</p>
            <cfelse>
                <p>A medição do sino ainda não começou. Visitas e cliques anteriores não comprovam exibição no menu.</p>
            </cfif>
        </section>
        <cfif storyTracking>
            <cfset storyActions = [
                {title="Clicaram em baixar PNG", n=storyReport.downloaded[1]},
                {title="Clicaram em compartilhar", n=storyReport.shared[1]},
                {title="Compartilhamento confirmado pelo sistema", n=storyReport.share_done[1]},
                {title="Clicaram em baixar e em compartilhar", n=storyReport.both[1]},
                {title="Copiaram o link", n=storyReport.copied[1]}
            ]/>
            <cfif storyCampaigns.has_shuffle[storyCampaignRow]>
                <cfset arrayAppend(storyActions, {title="Sortearam novos vizinhos na lupa", n=storyReport.shuffled[1]})/>
            </cfif>
            <div class="story-panels">
                <article class="business-panel">
                    <h2>Ações no Story</h2>
                    <p>Percentual dos destinatários que fizeram cada ação, por qualquer caminho de acesso ao Story.</p>
                    <dl class="story-actions">
                        <cfloop array="#storyActions#" index="storyAction">
                            <div>
                                <dt>#storyAction.title#</dt>
                                <dd>
                                    <strong>#storyNumber(storyAction.n)#</strong>
                                    <span>#storyRate(storyAction.n, storyReport.sent[1])#</span>
                                </dd>
                                <cfif storyReport.sent[1] GT 0>
                                    <progress aria-hidden="true" value="#storyAction.n#" max="#storyReport.sent[1]#"></progress>
                                </cfif>
                            </div>
                        </cfloop>
                    </dl>
                </article>
                <aside class="business-panel">
                    <h2>Entre quem abriu o aviso</h2>
                    <p>Base de #storyNumber(storyReport.opened[1])# <cfif storyReport.opened[1] EQ 1>atleta<cfelse>atletas</cfif> com clique confirmado na notificação.</p>
                    <dl class="story-cross">
                        <div>
                            <dt>Também viram a prévia</dt>
                            <dd><strong>#storyNumber(storyReport.opened_viewed[1])#</strong> <span>#storyRate(storyReport.opened_viewed[1], storyReport.opened[1])#</span></dd>
                        </div>
                        <div>
                            <dt>Também clicaram em baixar ou compartilhar</dt>
                            <dd><strong>#storyNumber(storyReport.opened_converted[1])#</strong> <span>#storyRate(storyReport.opened_converted[1], storyReport.opened[1])#</span></dd>
                        </div>
                    </dl>
                    <p>O atleta pode ter acessado o Story antes ou depois de abrir o aviso. Marcar todos os avisos como lidos não conta como abertura.</p>
                </aside>
            </div>
            <p class="story-note">Ações anteriores ao início da medição do Story ficam fora das contagens. O navegador registra o clique em baixar e o dispositivo pode confirmar o compartilhamento. Não há confirmação de que o arquivo foi salvo ou publicado nas redes sociais.</p>
        </cfif>
    </cfif>
</section>
</cfoutput>

<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT isDefined("VARIABLES.rpSettings") OR NOT isDefined("VARIABLES.goRunnersAdminAllowed") OR NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="404"/><cfabort/>
</cfif>
<cfoutput>
    <cfif rpSettings.status NEQ "ready">
        <p class="alert alert-warning" role="alert">Não foi possível consultar os parâmetros de Run Points.
            <a class="alert-link" href="#encodeForHTMLAttribute(rpSettingsUrl)#">Tentar novamente</a></p>
    <cfelse>
        <cfloop array="#rpSettings.groups#" item="rpSettingsGroup">
            <cfset rpSettingsSectionId = "rp-settings-" & rpSettingsGroup.id/>
            <details class="business-panel mb-3"<cfif rpSettingsGroup.id EQ "general"> open</cfif>>
                <summary class="h5 mb-0" id="#encodeForHTMLAttribute(rpSettingsSectionId)#">#encodeForHTML(rpSettingsGroup.label)#</summary>
                <div class="table-responsive mt-3" role="region" aria-labelledby="#encodeForHTMLAttribute(rpSettingsSectionId)#" tabindex="0">
                    <table class="table table-sm business-table align-middle mb-0">
                        <thead><tr><th scope="col">Parâmetro</th><th scope="col">Valor em uso</th>
                            <th scope="col">Padrão</th><th scope="col">Origem</th></tr></thead>
                        <tbody><cfloop array="#rpSettingsGroup.settings#" item="rpSetting">
                            <tr>
                                <th scope="row">#encodeForHTML(rpSetting.label)#</th>
                                <td>#encodeForHTML(rpSetting.valueLabel)#</td>
                                <td>#encodeForHTML(rpSetting.defaultLabel)#</td>
                                <td><cfif rpSetting.source EQ "default">Padrão do GoRunners<cfelse>Configuração do jogo</cfif></td>
                            </tr>
                        </cfloop></tbody>
                    </table>
                </div>
                <cfif rpSettingsGroup.id EQ "flags">
                    <p class="small mt-3 mb-0">Consulte o limite de bandeiras por plano em
                        <a href="/administracao/gorunners/gates.cfm">Permissões por nível</a>.</p>
                </cfif>
            </details>
        </cfloop>
    </cfif>
</cfoutput>

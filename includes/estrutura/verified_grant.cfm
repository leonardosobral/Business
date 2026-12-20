<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"verifiedGrantPanel") OR NOT structKeyExists(VARIABLES,"businessInternalPrivilegesAllowed")
    OR NOT VARIABLES.businessInternalPrivilegesAllowed OR NOT isDefined("qPerfil") OR NOT qPerfil.recordcount OR NOT qPerfil.is_admin>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfset grantView=VARIABLES.verifiedGrantPanel/>
<cfset grantState=grantView.status/>
<cfset grantFromUsers=grantView.linkedUserId GT 0/>
<!--- Portal already has its own revocation form. Only show this one in Users. --->
<cfset userCanRevokeVerified=grantFromUsers AND grantState.active AND grantState.eligible/>
<cfoutput>
<cfif grantFromUsers OR NOT grantState.active OR arrayLen(grantState.history)>
    <section class="rr-verified-grant" aria-label="Selo de Atleta Verificado">
        <cfif grantFromUsers OR NOT grantState.active>
            <div class="rr-verified-grant-summary">
                <div>
                    <strong>Atleta Verificado</strong>
                    <small><cfif grantState.permanent>Selo ativo sem vencimento<cfelseif grantState.active>Selo com prazo de validade<cfelse>Cortesia sem vencimento</cfif></small>
                </div>
                <cfif grantFromUsers>
                    <a href="/portal/verificados/?page_id=#grantView.profileId###detalhes" class="rr-verified-link">Ver origens do selo</a>
                </cfif>
            </div>
            <cfif grantState.canGrant OR userCanRevokeVerified>
                <details class="rr-verified-grant-action">
                    <summary class="btn btn-sm #userCanRevokeVerified ? 'btn-outline-danger' : 'btn-warning'#">
                        <span>#userCanRevokeVerified ? 'Revogar selo' : 'Conceder selo grátis'#</span><span>Cancelar</span>
                        <span class="visually-hidden"> · Atleta Verificado · #encodeForHTML(grantView.name)#</span>
                    </summary>
                    <form method="post" action="#encodeForHTMLAttribute(grantView.url)#">
                        <cfif grantFromUsers>
                            <input type="hidden" name="user_manager_action" value="#userCanRevokeVerified ? 'revogar_verificado' : 'conceder_verificado'#"/>
                            <input type="hidden" name="user_manager_csrf" value="#encodeForHTMLAttribute(grantView.token)#"/>
                            <input type="hidden" name="user_id" value="#grantView.linkedUserId#"/>
                            <input type="hidden" name="return_tab" value="paginas"/>
                        <cfelse>
                            <input type="hidden" name="verified_action" value="grant_permanent"/>
                            <input type="hidden" name="verified_csrf" value="#encodeForHTMLAttribute(grantView.token)#"/>
                        </cfif>
                        <input type="hidden" name="profile_id" value="#grantView.profileId#"/>
                        <cfif userCanRevokeVerified>
                            <input type="hidden" name="revoke_token" value="#encodeForHTMLAttribute(grantState.signature)#"/>
                            <h3>Revogar o selo de #encodeForHTML(grantView.name)#?</h3>
                            <p>O perfil perderá a verificação permanente e os benefícios vinculados a ela. Os demais selos serão mantidos.</p>
                        <cfelse>
                            <input type="hidden" name="grant_token" value="#encodeForHTMLAttribute(grantState.grantToken)#"/>
                            <h3>Conceder o selo de Atleta Verificado a #encodeForHTML(grantView.name)#?</h3>
                            <p>O perfil receberá os benefícios da verificação sem cobrança e sem vencimento. A concessão ficará registrada como cortesia.</p>
                        </cfif>
                        <cfif grantFromUsers AND grantView.linkedUserId NEQ grantState.user_id>
                            <p class="text-warning">Esta página pertence ao usuário #grantState.user_id#. A alteração vale para o perfil inteiro.</p>
                        </cfif>
                        <label for="verified-grant-reason-#grantView.profileId#">Motivo da #userCanRevokeVerified ? 'revogação' : 'concessão'#</label>
                        <textarea class="form-control" id="verified-grant-reason-#grantView.profileId#" name="reason" required minlength="5" maxlength="1000" rows="3" aria-describedby="verified-grant-hint-#grantView.profileId#"></textarea>
                        <small id="verified-grant-hint-#grantView.profileId#">De 5 a 1.000 caracteres. Seu nome e o motivo ficarão no histórico administrativo.</small>
                        <label class="rr-verified-confirm">
                            <input type="checkbox" name="#userCanRevokeVerified ? 'confirm_revoke' : 'confirm_grant'#" value="1" required/>
                            <span>Confirmo a #userCanRevokeVerified ? 'revogação' : 'concessão gratuita'# para o perfil #grantView.profileId#<cfif len(grantView.tag)> (@#encodeForHTML(grantView.tag)#)</cfif>.</span>
                        </label>
                        <button type="submit" class="btn btn-sm #userCanRevokeVerified ? 'btn-danger' : 'btn-warning'#">Confirmar #userCanRevokeVerified ? 'revogação' : 'concessão'#</button>
                    </form>
                </details>
            <cfelseif grantFromUsers AND grantState.active>
                <small class="rr-verified-blocked"><strong>Revogação bloqueada.</strong> #encodeForHTML(grantState.blocked)#</small>
            <cfelseif NOT grantState.permanent>
                <small class="rr-verified-blocked">#encodeForHTML(grantState.grantBlocked)#</small>
            </cfif>
        </cfif>
        <cfif arrayLen(grantState.history)>
            <details class="rr-verified-grant-history" <cfif grantView.showHistory>open</cfif>>
                <summary>Histórico de concessões e revogações (#arrayLen(grantState.history)#)</summary>
                <ol>
                    <cfloop array="#grantState.history#" index="grantEvent">
                        <li>
                            <strong>#grantEvent.action_code EQ 'atleta_verificado_conceder' ? 'Cortesia concedida' : 'Selo revogado'#</strong>
                            <span> · #encodeForHTML(grantEvent.recorded_at)# · #encodeForHTML(grantEvent.actor)# · #grantEvent.source EQ 'usuarios' ? 'Usuários' : 'Atletas Verificados'#</span>
                            <p>#encodeForHTML(len(trim(grantEvent.reason)) ? grantEvent.reason : 'Motivo não registrado.')#</p>
                        </li>
                    </cfloop>
                </ol>
            </details>
        </cfif>
    </section>
</cfif>
</cfoutput>

<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"contributorPanel") OR NOT structKeyExists(VARIABLES,"businessInternalPrivilegesAllowed")
    OR NOT VARIABLES.businessInternalPrivilegesAllowed OR NOT isDefined("qPerfil") OR NOT qPerfil.recordcount OR NOT qPerfil.is_admin>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfset contributorItem=contributorPanel.athlete/>
<cfset contributorActive=contributorItem.badge_id GT 0/>
<cfoutput>
<div class="rr-contributor-state">
    <cfif contributorActive>
        <strong><img src="https://roadrunners.run/assets/icons/atleta-colaborador.svg?v=2" width="18" height="18" alt=""/> #contributorPanel.linkedUserId GT 0 ? 'Selo ativo' : 'Atleta Colaborador'#</strong>
        <small>Desde #encodeForHTML(contributorItem.granted_on)#</small>
    <cfelse>
        <span>Sem selo de colaborador</span>
    </cfif>
</div>
<cfif contributorPanel.canChange AND (contributorActive OR contributorItem.can_grant)>
    <details class="rr-contributor-action">
        <summary class="btn btn-sm #contributorActive ? 'btn-outline-secondary' : 'btn-warning'#">
            <span>#contributorActive ? 'Revogar selo' : 'Conceder selo grátis'#</span><span>Cancelar</span>
            <span class="visually-hidden"> · #encodeForHTML(contributorItem.name)#</span>
        </summary>
        <form method="post" action="#encodeForHTMLAttribute(contributorPanel.url)#">
            <cfif contributorPanel.linkedUserId GT 0>
                <input type="hidden" name="user_manager_action" value="selo_colaborador"/>
                <input type="hidden" name="user_manager_csrf" value="#encodeForHTMLAttribute(contributorPanel.token)#"/>
                <input type="hidden" name="user_id" value="#contributorPanel.linkedUserId#"/>
                <input type="hidden" name="profile_owner_id" value="#contributorItem.user_id#"/>
                <input type="hidden" name="return_tab" value="paginas"/>
            <cfelse>
                <input type="hidden" name="verified_csrf" value="#encodeForHTMLAttribute(contributorPanel.token)#"/>
                <input type="hidden" name="user_id" value="#contributorItem.user_id#"/>
            </cfif>
            <input type="hidden" name="contributor_action" value="#contributorActive ? 'revogar' : 'conceder'#"/>
            <input type="hidden" name="profile_id" value="#contributorItem.profile_id#"/>
            <input type="hidden" name="badge_id" value="#contributorItem.badge_id#"/>
            <input type="hidden" name="revision" value="#contributorItem.revision#"/>
            <h3>#contributorActive ? 'Revogar o selo de' : 'Conceder o selo a'# #encodeForHTML(contributorItem.name)#?</h3>
            <p>O selo é gratuito. A verificação do atleta e os demais benefícios permanecem como estão.</p>
            <cfif contributorPanel.linkedUserId GT 0 AND contributorPanel.linkedUserId NEQ contributorItem.user_id>
                <p class="text-warning">Esta página pertence ao usuário #contributorItem.user_id#. A alteração vale para o perfil inteiro.</p>
            </cfif>
            <label for="contributor-reason-#contributorItem.profile_id#">Motivo da #contributorActive ? 'revogação' : 'concessão'#</label>
            <textarea class="form-control" name="note" id="contributor-reason-#contributorItem.profile_id#" rows="3" minlength="5" maxlength="500" required aria-describedby="contributor-hint-#contributorItem.profile_id#"></textarea>
            <small id="contributor-hint-#contributorItem.profile_id#">De 5 a 500 caracteres. O motivo e seu nome ficarão no histórico administrativo.</small>
            <label class="rr-contributor-confirm">
                <input type="checkbox" name="confirm_contributor" value="1" required/>
                <span>Confirmo a #contributorActive ? 'revogação' : 'concessão gratuita'# para o perfil #contributorItem.profile_id#<cfif len(contributorItem.tag)> (@#encodeForHTML(contributorItem.tag)#)</cfif>.</span>
            </label>
            <button type="submit" class="btn btn-sm #contributorActive ? 'btn-danger' : 'btn-warning'#">Confirmar #contributorActive ? 'revogação' : 'concessão'#</button>
        </form>
    </details>
<cfelse>
    <small class="rr-contributor-readonly">Perfil ou conta inativa. Somente leitura.</small>
</cfif>
<cfif arrayLen(contributorItem.history)>
    <details class="rr-contributor-history" <cfif contributorPanel.showHistory>open</cfif>>
        <summary>Histórico do selo (#arrayLen(contributorItem.history)#)</summary>
        <ol>
            <cfloop array="#contributorItem.history#" index="contributorEvent">
                <li>
                    <strong>#contributorEvent.action_code EQ 'atleta_colaborador_conceder' ? 'Selo concedido' : 'Selo revogado'#</strong>
                    <span> · #encodeForHTML(contributorEvent.recorded_at)# · #encodeForHTML(contributorEvent.actor)#<cfif contributorEvent.source EQ "usuarios"> · Usuários<cfelseif contributorEvent.source EQ "verificados"> · Colaboradores</cfif></span>
                    <p>#encodeForHTML(len(trim(contributorEvent.reason)) ? contributorEvent.reason : 'Motivo não registrado.')#</p>
                </li>
            </cfloop>
        </ol>
    </details>
<cfelseif contributorActive>
    <small class="rr-contributor-empty">Selo ativo sem histórico administrativo.</small>
</cfif>
</cfoutput>

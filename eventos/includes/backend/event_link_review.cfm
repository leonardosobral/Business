<cfprocessingdirective pageencoding="utf-8"/>
<cfif compareNoCase(CGI.request_method,"POST") NEQ 0>
    <cfheader statuscode="405"/><cfheader name="Allow" value="POST"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Use o formulário de <a href="/eventos/">solicitações de eventos</a>.</p><cfabort/>
</cfif>
<cfset eventPost = {}/>
<cfset eventPost.action = structKeyExists(FORM,"evento_solicitacao_action")
    AND isSimpleValue(FORM.evento_solicitacao_action) ? FORM.evento_solicitacao_action : ""/>
<cfset eventPost.requesting = compare(eventPost.action,"solicitar") EQ 0/>
<cfset eventPost.delegated = isDefined("REQUEST.businessAccessContext.accessMode")
    AND REQUEST.businessAccessContext.accessMode EQ "DELEGATED"/>
<cfif NOT structKeyExists(VARIABLES,"eventLinkReviewer")
    OR NOT isDefined("REQUEST.businessIdentity.id") OR NOT structKeyExists(VARIABLES,"qPerfil")
    OR NOT qPerfil.recordcount OR compare(qPerfil.id[1],REQUEST.businessIdentity.id) NEQ 0
    OR (NOT eventPost.requesting AND NOT VARIABLES.eventLinkReviewer)>
    <cfheader statuscode="403"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Seu perfil não permite esta ação. <a href="/eventos/">Voltar a eventos</a></p><cfabort/>
</cfif>
<!--- Delegated submissions go through the signed context in eventDelegationMutation.
      Direct and provisional requests and internal decisions require the session token. --->
<cfif (structKeyExists(REQUEST,"businessAccessContext") AND NOT structKeyExists(FORM,"business_access_token"))
    OR (NOT eventPost.delegated AND (
        NOT structKeyExists(VARIABLES,"businessAccountContextCsrf") OR NOT len(trim(VARIABLES.businessAccountContextCsrf))
        OR NOT structKeyExists(FORM,"business_account_access_csrf") OR NOT isSimpleValue(FORM.business_account_access_csrf)
        OR NOT createObject("java","java.security.MessageDigest").isEqual(
            charsetDecode(VARIABLES.businessAccountContextCsrf,"UTF-8"),
            charsetDecode(FORM.business_account_access_csrf,"UTF-8"))))>
    <cfheader statuscode="403"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Não foi possível validar o formulário. Reabra <a href="/eventos/">eventos</a> e tente novamente.</p><cfabort/>
</cfif>
<cfscript>
eventPost.valid = listFind("solicitar,aprovar,negar", eventPost.action) > 0;
eventPost.ids = eventPost.requesting ? "id_conta_solicitacao,id_evento,event_previous_request"
                                    : "id_solicitacao,event_request_version,event_link_version";
eventPost.fields = "fieldnames,evento_solicitacao_action,business_account_access_csrf," & eventPost.ids
    & (eventPost.requesting ? ",evento_referencia,mensagem" : ",observacao_revisor");
for (eventField in URL) {
    if (listFindNoCase(eventPost.fields,eventField) || reFindNoCase("(^business_access_|action$|^acao$)",eventField))
        eventPost.valid = false;
}
for (eventField in FORM) {
    if (!isSimpleValue(FORM[eventField]) || (!listFindNoCase(eventPost.fields,eventField)
        && !(eventPost.requesting && structKeyExists(REQUEST,"businessAccessContext") && reFindNoCase("^business_access_",eventField))))
        eventPost.valid = false;
}
for (eventField in listToArray(eventPost.ids)) {
    if (!structKeyExists(FORM,eventField) || !isSimpleValue(FORM[eventField])) {
        eventPost.valid = false;
        continue;
    }
    eventValue = FORM[eventField];
    if (listFind("event_previous_request,event_link_version",eventField) && compare(eventValue,"0")==0) continue;
    if (!reFind("^[1-9][0-9]{0,18}$",eventValue) || reFind("[^0-9]",eventValue)
        || (len(eventValue)==19 && compare(eventValue,"9223372036854775807")>0)
        || (eventField=="id_evento" && val(eventValue)>2147483647)) eventPost.valid = false;
}
</cfscript>
<cfif NOT eventPost.valid>
    <cfheader statuscode="400"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Solicitação inválida. Reabra <a href="/eventos/">eventos</a> e confira os dados.</p><cfabort/>
</cfif>
<cfif eventPost.requesting>
    <cfset VARIABLES.eventLinkRequestValidated = true/>
    <cfexit method="exittemplate"/>
</cfif>

<cfset eventPost.approve = eventPost.action EQ "aprovar"/>
<cfset eventPost.note = structKeyExists(FORM,"observacao_revisor") ? trim(FORM.observacao_revisor) : ""/>
<cftry>
    <cftransaction>
        <cfquery name="qEventSource" datasource="runnerhub">
            SELECT s.id_conta, s.id_evento, a.status, evt.ativo
            FROM tb_conta_evento_solicitacoes s
            JOIN tb_contas a ON a.id_conta = s.id_conta
            JOIN tb_evento_corridas evt ON evt.id_evento = s.id_evento
            WHERE s.id_solicitacao = <cfqueryparam value="#FORM.id_solicitacao#" cfsqltype="cf_sql_bigint"/>
              AND s.status = 'PENDENTE'
            FOR SHARE OF a, evt
        </cfquery>
        <cfif NOT qEventSource.recordcount OR (eventPost.approve AND (
            NOT listFind("ATIVA,PENDENTE",qEventSource.status[1]) OR NOT qEventSource.ativo[1]))>
            <cfthrow type="RunPro.EventLinkConflict"/>
        </cfif>
        <cfquery name="qEventLink" datasource="runnerhub">
            SELECT id_conta_evento, status, xmin::text AS link_version
            FROM tb_conta_eventos
            WHERE id_conta = <cfqueryparam value="#qEventSource.id_conta#" cfsqltype="cf_sql_bigint"/>
              AND id_evento = <cfqueryparam value="#qEventSource.id_evento#" cfsqltype="cf_sql_integer"/>
            FOR NO KEY UPDATE
        </cfquery>
        <cfset eventPost.currentVersion = qEventLink.recordcount ? qEventLink.link_version[1] : "0"/>
        <cfset eventPost.pendingLink = qEventLink.recordcount AND qEventLink.status EQ "PENDENTE"/>
        <cfif compare(eventPost.currentVersion, FORM.event_link_version) NEQ 0
            OR (eventPost.approve AND NOT eventPost.pendingLink)>
            <cfthrow type="RunPro.EventLinkConflict"/>
        </cfif>
        <cfquery name="qEventReviewer" datasource="runnerhub">
            SELECT id FROM tb_usuarios
            WHERE id = <cfqueryparam value="#REQUEST.businessIdentity.id#" cfsqltype="cf_sql_bigint"/>
              AND is_admin = true
            FOR SHARE
        </cfquery>
        <cfif NOT qEventReviewer.recordcount><cfthrow type="RunPro.EventLinkDenied"/></cfif>

        <!--- Claim exactly the version shown in the queue, before any downstream writes. --->
        <cfquery name="qEventDecision" datasource="runnerhub">
            UPDATE tb_conta_evento_solicitacoes
            SET status = <cfif eventPost.approve>'APROVADA'<cfelse>'NEGADA'</cfif>,
                id_usuario_revisor = <cfqueryparam value="#REQUEST.businessIdentity.id#" cfsqltype="cf_sql_bigint"/>,
                observacao_revisor = <cfqueryparam value="#eventPost.note#" cfsqltype="cf_sql_longvarchar" null="#NOT len(eventPost.note)#"/>,
                data_revisao = now()
            WHERE id_solicitacao = <cfqueryparam value="#FORM.id_solicitacao#" cfsqltype="cf_sql_bigint"/>
              AND id_conta = <cfqueryparam value="#qEventSource.id_conta#" cfsqltype="cf_sql_bigint"/>
              AND id_evento = <cfqueryparam value="#qEventSource.id_evento#" cfsqltype="cf_sql_integer"/>
              AND xmin::text = <cfqueryparam value="#FORM.event_request_version#" cfsqltype="cf_sql_varchar"/>
              AND status = 'PENDENTE'
            RETURNING id_solicitacao
        </cfquery>
        <cfif NOT qEventDecision.recordcount><cfthrow type="RunPro.EventLinkConflict"/></cfif>
        <!--- Closing a superseded request must never remove or recreate a manually changed link. --->
        <cfif eventPost.pendingLink>
            <cfquery name="qEventChanged" datasource="runnerhub">
                UPDATE tb_conta_eventos
                SET status = <cfif eventPost.approve>'ATIVO'<cfelse>'INATIVO'</cfif>,
                    data_atualizacao = now()
                WHERE id_conta_evento = <cfqueryparam value="#qEventLink.id_conta_evento#" cfsqltype="cf_sql_bigint"/>
                  AND status = 'PENDENTE'
                RETURNING id_conta_evento
            </cfquery>
            <cfif NOT qEventChanged.recordcount><cfthrow type="RunPro.EventLinkConflict"/></cfif>
        </cfif>
        <cfquery name="qEventRefresh" datasource="runnerhub">
            SELECT ads.refresh_campaign_review_prerequisites(
                CAST(<cfqueryparam value="#qEventSource.id_conta#" cfsqltype="cf_sql_bigint"/> AS bigint),
                CAST(<cfqueryparam value="#qEventSource.id_evento#" cfsqltype="cf_sql_integer"/> AS integer),
                CAST(<cfqueryparam value="#REQUEST.businessIdentity.id#" cfsqltype="cf_sql_integer"/> AS integer)
            )
        </cfquery>
    </cftransaction>
    <cfcatch type="RunPro.EventLinkConflict">
        <cfheader statuscode="409"/>
        <cfcontent type="text/html; charset=utf-8" reset="true"/>
        <p>A solicitação ou o vínculo mudou. Confira a lista em <a href="/eventos/">eventos</a>.</p><cfabort/>
    </cfcatch>
    <cfcatch type="RunPro.EventLinkDenied">
        <cfheader statuscode="403"/>
        <cfcontent type="text/html; charset=utf-8" reset="true"/>
        <p>Seu acesso à análise mudou. <a href="/eventos/">Voltar a eventos</a></p><cfabort/>
    </cfcatch>
    <cfcatch type="any">
        <cflog file="application" type="error" text="RunPro event_link_review request=#FORM.id_solicitacao# failure=#cfcatch.type#"/>
        <cfheader statuscode="503"/>
        <cfcontent type="text/html; charset=utf-8" reset="true"/>
        <p>Não foi possível concluir a decisão. Reabra <a href="/eventos/">eventos</a> e tente novamente.</p><cfabort/>
    </cfcatch>
</cftry>
<cfset eventPost.result = eventPost.approve ? "aprovada" : "negada"/>
<cflocation addtoken="false" url="/eventos/?solicitacao=#eventPost.result#"/>

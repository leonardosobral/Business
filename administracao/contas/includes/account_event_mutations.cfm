<cfprocessingdirective pageencoding="utf-8"/>
<!--- Validate before dispatching any account action. Tokens only travel in the POST body. --->
<cfif compareNoCase(CGI.request_method,"POST") NEQ 0>
    <cfheader statuscode="405"/>
    <cfheader name="Allow" value="POST"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Use o formulário de <a href="/administracao/contas/">contas</a>.</p>
    <cfabort/>
</cfif>
<cfif NOT structKeyExists(VARIABLES,"businessAccountContextCsrf")
    OR NOT isSimpleValue(VARIABLES.businessAccountContextCsrf)
    OR NOT len(trim(VARIABLES.businessAccountContextCsrf))
    OR NOT structKeyExists(FORM,"business_account_access_csrf")
    OR NOT isSimpleValue(FORM.business_account_access_csrf)
    OR NOT createObject("java","java.security.MessageDigest").isEqual(
        charsetDecode(VARIABLES.businessAccountContextCsrf,"UTF-8"),
        charsetDecode(FORM.business_account_access_csrf,"UTF-8"))>
    <cfheader statuscode="403"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Não foi possível validar o formulário. Reabra as <a href="/administracao/contas/">contas</a> e tente novamente.</p>
    <cfabort/>
</cfif>

<cfscript>
eventPost = {valid=true, ids=""};
eventPost.fields = "fieldnames,business_account_access_csrf,account_event_action,id_conta,id_evento,status";
eventPost.action = structKeyExists(FORM,"account_event_action") && isSimpleValue(FORM.account_event_action)
    ? FORM.account_event_action : "";
eventPost.add = eventPost.action == "vincular";
eventPost.fields &= eventPost.add ? ",event_batch_token" : ",id_conta_evento,event_version";
for (eventField in URL) {
    if (reFindNoCase("_action$",eventField) || listFindNoCase(eventPost.fields,eventField)
        || listFindNoCase("event_batch_token,id_conta_evento,event_version",eventField)) eventPost.valid = false;
}
for (eventField in FORM) {
    if (!listFindNoCase(eventPost.fields,eventField) || !isSimpleValue(FORM[eventField])) eventPost.valid = false;
}
for (eventField in listToArray(eventPost.add ? "id_conta" : "id_conta,id_conta_evento,event_version")) {
    if (!structKeyExists(FORM,eventField) || !isSimpleValue(FORM[eventField])
        || !reFind("^[1-9][0-9]{0,18}$",FORM[eventField]) || reFind("[^0-9]",FORM[eventField])
        || (len(FORM[eventField]) == 19 && compare(FORM[eventField],"9223372036854775807") > 0))
        eventPost.valid = false;
}
if (eventPost.valid) {
    eventPost.raw = FORM.id_evento ?: "";
    if (len(eventPost.raw) > 600 || !len(eventPost.raw)
        || listLen(eventPost.raw,",",true) > (eventPost.add ? 50 : 1)) eventPost.valid = false;
    else {
        for (eventId in listToArray(eventPost.raw,",",true)) {
            if (!reFind("^[1-9][0-9]{0,9}$",eventId) || reFind("[^0-9]",eventId) || val(eventId) > 2147483647)
                eventPost.valid = false;
            else if (!listFind(eventPost.ids,eventId)) eventPost.ids = listAppend(eventPost.ids,eventId);
        }
    }
}
</cfscript>
<cfif NOT eventPost.valid OR NOT listFind("vincular,salvar,remover",eventPost.action)
    OR NOT structKeyExists(URL,"conta_id") OR NOT isSimpleValue(URL.conta_id) OR compare(URL.conta_id,FORM.id_conta) NEQ 0
    OR (eventPost.action NEQ "remover" AND NOT listFind("ATIVO,INATIVO,PENDENTE",FORM.status ?: ""))>
    <cfheader statuscode="400"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Confira os eventos selecionados e reabra a <a href="/administracao/contas/">gestão da conta</a>.</p>
    <cfabort/>
</cfif>
<cfif NOT VARIABLES.businessAccountsTablesReady OR NOT VARIABLES.businessAccountsCanManageEvents
    OR NOT VARIABLES.businessAccountsCanAdminAll OR VARIABLES.businessAccountsSimulationActive
    OR structKeyExists(REQUEST,"businessAccessContext")
    OR NOT isDefined("REQUEST.businessIdentity.id") OR NOT structKeyExists(VARIABLES,"qPerfil")
    OR NOT qPerfil.recordcount OR compare(REQUEST.businessIdentity.id,qPerfil.id[1]) NEQ 0>
    <cfheader statuscode="403"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Seu acesso não permite gerenciar vínculos de eventos. <a href="/">Voltar ao painel</a></p>
    <cfabort/>
</cfif>

<cfset VARIABLES.accountsNoticeMessage = ""/>
<cfset eventPost.actor = REQUEST.businessIdentity.id/>
<cftry>
    <cfif eventPost.add>
        <cfset eventPost.available = ""/>
        <cflock scope="session" type="exclusive" timeout="5">
            <cfif structKeyExists(SESSION,"runProEventBatches") AND structKeyExists(FORM,"event_batch_token")>
                <cfloop from="1" to="#arrayLen(SESSION.runProEventBatches)#" index="batchIndex">
                    <cfset batch = SESSION.runProEventBatches[batchIndex]/>
                    <cfif compare(batch.token,FORM.event_batch_token) EQ 0 AND batch.expires GT now()
                        AND compare(batch.actor,eventPost.actor) EQ 0 AND compare(batch.account,FORM.id_conta) EQ 0>
                        <cfset eventPost.available = batch.events/>
                        <cfset arrayDeleteAt(SESSION.runProEventBatches,batchIndex)/>
                        <cfbreak/>
                    </cfif>
                </cfloop>
            </cfif>
        </cflock>
        <cfloop list="#eventPost.ids#" item="eventId">
            <cfif NOT listFind(eventPost.available,eventId)>
                <cfthrow type="RunPro.EventLink" message="Esta seleção expirou, mudou ou já foi enviada. Confira a busca e selecione os eventos novamente."/>
            </cfif>
        </cfloop>
    </cfif>
    <cftransaction>
        <cfquery name="qLinkAccount">
            SELECT id_conta FROM tb_contas
            WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#FORM.id_conta#"/>
            FOR NO KEY UPDATE
        </cfquery>
        <cfquery name="qLinkAdmin">
            SELECT id FROM tb_usuarios
            WHERE id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#eventPost.actor#"/> AND is_admin = true
            FOR SHARE
        </cfquery>
        <cfif NOT qLinkAdmin.recordcount OR NOT qLinkAccount.recordcount>
            <cfthrow type="RunPro.EventLink" message="A conta ou sua permissão mudou. Atualize a página."/>
        </cfif>
        <cfif eventPost.add>
            <cfquery name="qLinkEvents">
                SELECT id_evento FROM tb_evento_corridas
                WHERE id_evento IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#eventPost.ids#" list="true"/>)
                  AND ativo = true
                ORDER BY id_evento FOR SHARE
            </cfquery>
            <cfif qLinkEvents.recordcount NEQ listLen(eventPost.ids)>
                <cfthrow type="RunPro.EventLink" message="Um dos eventos não está mais disponível. Nenhum vínculo foi criado."/>
            </cfif>
            <cfquery name="qLinkAdded">
                INSERT INTO tb_conta_eventos (id_conta,id_evento,status,usuario_cadastro)
                SELECT <cfqueryparam cfsqltype="cf_sql_bigint" value="#FORM.id_conta#"/>, id_evento,
                       CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.status#"/> AS status_conta_evento),
                       <cfqueryparam cfsqltype="cf_sql_bigint" value="#eventPost.actor#"/>
                FROM tb_evento_corridas
                WHERE id_evento IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#eventPost.ids#" list="true"/>)
                ORDER BY id_evento
                ON CONFLICT (id_conta,id_evento) DO NOTHING
                RETURNING id_conta_evento
            </cfquery>
            <cfif qLinkAdded.recordcount NEQ listLen(eventPost.ids)>
                <cfthrow type="RunPro.EventLink" message="Um evento já foi vinculado. Nenhum item deste lote foi alterado. Confira a seleção."/>
            </cfif>
        <cfelse>
            <!--- Compare both identity and revision. A stale tab cannot remove a
                  replacement link or overwrite a status changed by another reviewer. --->
            <cfquery name="qLinkChanged">
                <cfif eventPost.action EQ "remover">
                    DELETE FROM tb_conta_eventos
                <cfelse>
                    UPDATE tb_conta_eventos
                    SET status = CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.status#"/> AS status_conta_evento),
                        data_atualizacao = now()
                </cfif>
                WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#FORM.id_conta#"/>
                  AND id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#eventPost.ids#"/>
                  AND id_conta_evento = <cfqueryparam cfsqltype="cf_sql_bigint" value="#FORM.id_conta_evento#"/>
                  AND xmin::text = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.event_version#"/>
                <cfif eventPost.action EQ "salvar">
                  AND status::text <> <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.status#"/>
                </cfif>
                RETURNING id_conta_evento
            </cfquery>
            <cfif qLinkChanged.recordcount NEQ 1>
                <cfthrow type="RunPro.EventLink" message="Nenhuma alteração. O vínculo mudou, foi removido ou já tem o status escolhido. Confira a lista atualizada."/>
            </cfif>
        </cfif>
    </cftransaction>
    <cfset eventPost.search = len(URL.evento_busca ?: "") ? "&evento_busca=" & urlEncodedFormat(URL.evento_busca) : ""/>
    <cfset eventPost.notice = eventPost.action EQ "remover" ? "evento_removido" : "evento"/>
    <cflocation addtoken="false" url="./?conta_id=#FORM.id_conta#&tab=eventos#eventPost.search#&sucesso=#eventPost.notice###conta-gerenciamento"/>
    <cfcatch type="RunPro.EventLink">
        <cfset VARIABLES.accountsEventSaveErrorMessage = cfcatch.message/>
    </cfcatch>
    <cfcatch type="any">
        <cfset VARIABLES.accountsEventSaveErrorMessage = "Não foi possível concluir a operação. Atualize os eventos e tente novamente."/>
        <cflog file="business_accounts" type="error" text="event_link actor=#eventPost.actor# account=#FORM.id_conta# action=#eventPost.action# type=#cfcatch.type#"/>
    </cfcatch>
</cftry>

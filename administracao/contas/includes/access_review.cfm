<cfprocessingdirective pageencoding="utf-8"/>
<!--- Validate before dispatching any account action. Tokens only travel in the POST body. --->
<cfif compareNoCase(CGI.request_method,"POST") NEQ 0>
    <cfheader statuscode="405"/>
    <cfheader name="Allow" value="POST"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Use o formulário de <a href="/administracao/contas/">solicitações de acesso</a>.</p>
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
    <p>Não foi possível validar o formulário. Reabra as <a href="/administracao/contas/">solicitações de acesso</a> e tente novamente.</p>
    <cfabort/>
</cfif>

<cfscript>
reviewPost = {};
reviewPost.medical = structKeyExists(FORM,"medical_access_action");
reviewPost.actionField = reviewPost.medical ? "medical_access_action" : "account_registration_action";
reviewPost.idField = reviewPost.medical ? "id_solicitacao_medica" : "id_solicitacao";
reviewPost.fields = "fieldnames,business_account_access_csrf," & reviewPost.actionField & "," & reviewPost.idField & ","
    & (reviewPost.medical ? "observacao_revisor_medica" : "observacao_revisor,id_conta_existente,papel_solicitacao,expectedVersion,capabilities");
reviewPost.valid = true;
// Account maintenance can also change the status of a provisional workspace.
reviewPost.maintenance = structKeyExists(FORM,"account_action");
if (reviewPost.maintenance) {
    reviewPost.actionField = "account_action";
    reviewPost.idField = "id_conta";
    reviewPost.fields = "fieldnames,business_account_access_csrf,account_action,id_conta,nome_conta,tipo_titular,status,documento,nome_titular,email_principal,telefone_principal";
}
for (reviewField in URL) {
    if (reFindNoCase("_action$",reviewField) || listFindNoCase(reviewPost.fields,reviewField)
        || listFindNoCase("id_solicitacao,id_solicitacao_medica",reviewField)) reviewPost.valid = false;
}
for (reviewField in FORM) {
    if (!listFindNoCase(reviewPost.fields,reviewField) || !isSimpleValue(FORM[reviewField])) reviewPost.valid = false;
}
if (!structKeyExists(FORM,reviewPost.actionField) || !isSimpleValue(FORM[reviewPost.actionField])
    || !listFind(reviewPost.maintenance ? "salvar,excluir" : "aprovar,recusar",FORM[reviewPost.actionField])) reviewPost.valid = false;
reviewPost.ids = reviewPost.idField;
if (reviewPost.maintenance && reviewPost.valid && FORM.account_action == "salvar"
    && structKeyExists(FORM,"id_conta") && !len(FORM.id_conta)) reviewPost.ids = "";
if (structKeyExists(FORM,"id_conta_existente") && isSimpleValue(FORM.id_conta_existente) && len(FORM.id_conta_existente))
    reviewPost.ids &= ",id_conta_existente";
if (structKeyExists(FORM,"expectedVersion")) reviewPost.ids &= ",expectedVersion";
for (reviewField in listToArray(reviewPost.ids)) {
    if (!structKeyExists(FORM,reviewField) || !isSimpleValue(FORM[reviewField])
        || !reFind("^[1-9][0-9]{0,18}$",FORM[reviewField]) || reFind("[^0-9]",FORM[reviewField])
        || (len(FORM[reviewField]) == 19 && compare(FORM[reviewField],"9223372036854775807") > 0))
        reviewPost.valid = false;
}
</cfscript>
<cfif NOT reviewPost.valid>
    <cfheader statuscode="400"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Decisão inválida. Reabra as <a href="/administracao/contas/">solicitações de acesso</a>.</p>
    <cfabort/>
</cfif>
<cfif NOT VARIABLES.businessAccountsTablesReady OR NOT VARIABLES.businessAccountsCanReviewExistingRequests
    OR (reviewPost.medical AND NOT VARIABLES.businessMedicalAccessTableReady)
    OR (NOT reviewPost.maintenance AND NOT reviewPost.medical AND NOT VARIABLES.businessAccountRegistrationTableReady)
    OR (reviewPost.maintenance AND NOT VARIABLES.businessAccountsCanAdminAll)
    OR NOT isDefined("REQUEST.businessIdentity.id") OR NOT structKeyExists(VARIABLES,"qPerfil")
    OR NOT qPerfil.recordcount OR compare(REQUEST.businessIdentity.id,qPerfil.id[1]) NEQ 0>
    <cfheader statuscode="403"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Seu acesso não permite revisar esta solicitação. <a href="/">Voltar ao painel</a></p>
    <cfabort/>
</cfif>
<cfset VARIABLES.accountsNoticeMessage = ""/>
<cfif reviewPost.maintenance>
    <cfexit method="exittemplate"/>
</cfif>
<cfset VARIABLES.reviewActorId = REQUEST.businessIdentity.id/>
<cfif reviewPost.medical>
    <cfinclude template="medical_review.cfm"/>
<cfelse>
    <cfinclude template="registration_review.cfm"/>
</cfif>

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
voucherPost = {valid=true};
voucherPost.action = structKeyExists(FORM,"account_voucher_action") && isSimpleValue(FORM.account_voucher_action)
    ? FORM.account_voucher_action : "";
voucherPost.creating = voucherPost.action == "salvar";
voucherPost.fields = "fieldnames,account_voucher_action,business_account_access_csrf,id_conta,"
    & (voucherPost.creating ? "voucher_create_token,codigo,credito,papel_resgate,data_expiracao,observacao"
                            : "id_ad_voucher,voucher_version");
for (voucherField in URL) {
    if (reFindNoCase("_action$",voucherField) || listFindNoCase(voucherPost.fields,voucherField)
        || listFindNoCase("voucher_create_token,id_ad_voucher,voucher_version",voucherField)) voucherPost.valid = false;
}
for (voucherField in FORM) {
    if (!listFindNoCase(voucherPost.fields,voucherField) || !isSimpleValue(FORM[voucherField])) voucherPost.valid = false;
}
for (voucherField in listToArray(voucherPost.creating ? "id_conta" : "id_conta,id_ad_voucher,voucher_version")) {
    if (!structKeyExists(FORM,voucherField) || !isSimpleValue(FORM[voucherField])
        || !reFind("^[1-9][0-9]{0,18}$",FORM[voucherField]) || reFind("[^0-9]",FORM[voucherField])
        || (len(FORM[voucherField]) == 19 && compare(FORM[voucherField],"9223372036854775807") > 0))
        voucherPost.valid = false;
}
</cfscript>
<cfif NOT voucherPost.valid OR NOT listFind("salvar,cancelar,reativar",voucherPost.action)
    OR NOT structKeyExists(URL,"conta_id") OR NOT isSimpleValue(URL.conta_id) OR compare(URL.conta_id,FORM.id_conta) NEQ 0
    OR (NOT voucherPost.creating AND val(FORM.id_ad_voucher) GT 2147483647)>
    <cfheader statuscode="400"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Formulário inválido. Reabra os vouchers na <a href="/administracao/contas/">gestão da conta</a>.</p>
    <cfabort/>
</cfif>
<cfif NOT VARIABLES.businessAccountsTablesReady OR NOT VARIABLES.businessAccountVoucherColumnsReady
    OR NOT VARIABLES.businessAccountsCanAdminAll OR VARIABLES.businessAccountsSimulationActive
    OR structKeyExists(REQUEST,"businessAccessContext")
    OR NOT isDefined("REQUEST.businessIdentity.id") OR NOT structKeyExists(VARIABLES,"qPerfil")
    OR NOT qPerfil.recordcount OR compare(REQUEST.businessIdentity.id,qPerfil.id[1]) NEQ 0>
    <cfheader statuscode="403"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Seu acesso não permite gerenciar vouchers. <a href="/">Voltar ao painel</a></p>
    <cfabort/>
</cfif>
<cfset VARIABLES.accountsNoticeMessage = ""/>
<cftry>
    <cfif voucherPost.creating>
        <cfset VARIABLES.voucherInput = {
            actor=REQUEST.businessIdentity.id, context="account:" & FORM.id_conta, scope="ACCOUNT",
            account=FORM.id_conta, code=FORM.codigo ?: "", amount=FORM.credito ?: "",
            role=FORM.papel_resgate ?: "", expires=FORM.data_expiracao ?: "",
            note=FORM.observacao ?: "", ticket=FORM.voucher_create_token ?: ""
        }/>
        <cfinclude template="voucher_create.cfm"/>
    <cfelse>
        <cfset VARIABLES.voucherStateAccount = FORM.id_conta/>
        <cfset VARIABLES.voucherStateId = FORM.id_ad_voucher/>
        <cfset voucherPost.source = voucherPost.action EQ "cancelar" ? 1 : 3/>
        <cfset voucherPost.target = voucherPost.action EQ "cancelar" ? 3 : 1/>
        <cftransaction isolation="read_committed">
            <cfquery name="qVoucherAdmin" datasource="runnerhub">
                SELECT id FROM public.tb_usuarios
                WHERE id = <cfqueryparam cfsqltype="cf_sql_integer" value="#REQUEST.businessIdentity.id#"/>
                  AND is_admin = true FOR SHARE
            </cfquery>
            <cfif NOT qVoucherAdmin.recordcount>
                <cfthrow type="RunPro.Voucher" message="Sua permissão para alterar vouchers mudou."/>
            </cfif>
            <!--- The application cannot lock ADS tables directly. Asking the canonical
                  function to preserve the current status obtains its FOR UPDATE lock.
                  A competing transition must roll back if the first call is not a no-op.
                  Re-read under the lock: reservations can change without changing xmin. --->
            <cfloop from="1" to="2" index="voucherStep">
                <cfinclude template="voucher_state.cfm"/>
                <cfif qBusinessAccountVouchers.recordcount NEQ 1 OR qBusinessAccountVouchers.status_locked[1]
                    OR qBusinessAccountVouchers.status[1] NEQ voucherPost.source
                    OR compare(qBusinessAccountVouchers.voucher_version[1],FORM.voucher_version) NEQ 0>
                    <cfthrow type="RunPro.Voucher" message="O voucher mudou ou não permite esta ação. Confira o status e o saldo na lista atualizada."/>
                </cfif>
                <cfset voucherPost.nextStatus = voucherStep EQ 1 ? voucherPost.source : voucherPost.target/>
                <cfquery name="qVoucherTransition" datasource="runnerhub">
                    SELECT * FROM ads.change_voucher_status(
                        CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_ad_voucher#"/> AS integer),
                        CAST(<cfqueryparam cfsqltype="cf_sql_bigint" value="#FORM.id_conta#"/> AS bigint),
                        CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#voucherPost.nextStatus#"/> AS integer),
                        CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#REQUEST.businessIdentity.id#"/> AS integer)
                    )
                </cfquery>
                <cfif qVoucherTransition.recordcount NEQ 1 OR qVoucherTransition.status[1] NEQ voucherPost.nextStatus
                    OR qVoucherTransition.result_status[1] NEQ (voucherStep EQ 1 ? "already_recorded" : "updated")>
                    <cfthrow type="RunPro.Voucher" message="O voucher mudou. Confira o status atualizado antes de continuar."/>
                </cfif>
            </cfloop>
        </cftransaction>
    </cfif>
    <cflocation addtoken="false" url="./?conta_id=#FORM.id_conta#&tab=vouchers&sucesso=voucher##conta-gerenciamento"/>
    <cfcatch type="RunPro.Voucher">
        <cfset VARIABLES.accountsVoucherSaveErrorMessage = cfcatch.message/>
    </cfcatch>
    <cfcatch type="any">
        <cfset VARIABLES.accountsVoucherSaveErrorMessage = "Não foi possível concluir a operação. Atualize a lista e confira o voucher."/>
        <cflog file="business_accounts" type="error" text="voucher actor=#REQUEST.businessIdentity.id# account=#FORM.id_conta# action=#voucherPost.action# type=#cfcatch.type#"/>
    </cfcatch>
</cftry>

<cfprocessingdirective pageencoding="utf-8"/>
<!--- Called before the other account actions. Never accept a mutation from a link. --->
<cfif compareNoCase(CGI.request_method, "POST") NEQ 0>
    <cfheader statuscode="405"/>
    <cfheader name="Allow" value="POST"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Use o formulário da <a href="/administracao/contas/">gestão da conta</a> para alterar a equipe.</p>
    <cfabort/>
</cfif>

<!--- Compare the exact session token with the POST body, never with URL parameters. --->
<cfif NOT structKeyExists(VARIABLES, "businessAccountContextCsrf")
    OR NOT isSimpleValue(VARIABLES.businessAccountContextCsrf)
    OR NOT len(trim(VARIABLES.businessAccountContextCsrf))
    OR NOT structKeyExists(FORM, "business_account_access_csrf")
    OR NOT isSimpleValue(FORM.business_account_access_csrf)
    OR NOT createObject("java", "java.security.MessageDigest").isEqual(
        charsetDecode(VARIABLES.businessAccountContextCsrf, "UTF-8"),
        charsetDecode(FORM.business_account_access_csrf, "UTF-8"))>
    <cfheader statuscode="403"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Não foi possível validar o formulário. Reabra a <a href="/administracao/contas/">gestão da conta</a> e tente novamente.</p>
    <cfabort/>
</cfif>

<cfscript>
teamPost = {};
teamPost.valid = true;
for (teamField in URL) {
    if (reFindNoCase("_action$", teamField) || listFindNoCase("business_account_access_csrf,id_conta,id_usuario,id_conta_usuario", teamField))
        teamPost.valid = false;
}
for (teamField in FORM) {
    if (reFindNoCase("_action$", teamField) && compareNoCase(teamField, "account_user_action") != 0)
        teamPost.valid = false;
}
for (teamField in listToArray("account_user_action,id_conta,id_usuario,id_conta_usuario,papel,status,email_usuario,nome_usuario")) {
    if (structKeyExists(FORM,teamField) && !isSimpleValue(FORM[teamField])) teamPost.valid = false;
    teamPost[teamField] = structKeyExists(FORM,teamField) && isSimpleValue(FORM[teamField]) ? trim(FORM[teamField]) : "";
}
teamPost.action = teamPost.account_user_action;
teamPost.add = listFind("convidar,vincular",teamPost.action) > 0;
teamPost.status = teamPost.action == "convidar" ? "ATIVO" : uCase(teamPost.status);
teamPost.papel = uCase(teamPost.papel);
teamPost.email_usuario = lCase(teamPost.email_usuario);
teamPost.requiredIds = "id_conta";
if (teamPost.action != "convidar") teamPost.requiredIds &= ",id_usuario";
if (!teamPost.add) teamPost.requiredIds &= ",id_conta_usuario";
for (teamField in listToArray(teamPost.requiredIds)) {
    if (!reFind("^[1-9][0-9]{0,18}$",teamPost[teamField]) ||
        (len(teamPost[teamField]) == 19 && compare(teamPost[teamField],"9223372036854775807") > 0))
        teamPost.valid = false;
}
</cfscript>
<cfif NOT teamPost.valid OR NOT listFind("convidar,vincular,salvar,remover",teamPost.action)
    OR NOT structKeyExists(URL,"conta_id") OR NOT isSimpleValue(URL.conta_id)
    OR compare(URL.conta_id,teamPost.id_conta) NEQ 0>
    <cfheader statuscode="400"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Formulário inválido. Reabra a <a href="/administracao/contas/">gestão da conta</a>.</p>
    <cfabort/>
</cfif>

<cfif NOT VARIABLES.businessAccountsTablesReady OR NOT VARIABLES.businessAccountsCanManageUsers
    OR NOT isDefined("REQUEST.businessIdentity.id") OR NOT isDefined("qPerfil") OR NOT qPerfil.recordcount
    OR compare(REQUEST.businessIdentity.id, qPerfil.id[1]) NEQ 0
    OR (NOT VARIABLES.businessAccountsCanAdminAll AND NOT listFind(VARIABLES.businessAccountsManageUserAccountIds,teamPost.id_conta))>
    <cfheader statuscode="403"/>
    <cfcontent type="text/html; charset=utf-8" reset="true"/>
    <p>Seu acesso não permite alterar a equipe desta conta. <a href="/">Voltar ao painel</a></p>
    <cfabort/>
</cfif>
<cfset teamPost.actor = REQUEST.businessIdentity.id/>
<cfset VARIABLES.accountsNoticeMessage = ""/>
<cfif teamPost.action NEQ "remover" AND (
    NOT listFind(VARIABLES.accountUserAssignablePapelList,teamPost.papel)
    OR NOT listFind(VARIABLES.accountUserStatusList,teamPost.status)
    OR (NOT VARIABLES.businessAccountsCanAdminAll AND teamPost.papel EQ "OWNER"))>
    <cfset VARIABLES.accountsUserSaveErrorMessage = "Escolha um perfil e um status permitidos para esta conta."/>
    <cfexit method="exittemplate"/>
</cfif>
<cfif teamPost.action EQ "convidar" AND (NOT len(teamPost.nome_usuario)
    OR len(teamPost.nome_usuario) GT 256 OR len(teamPost.email_usuario) GT 256
    OR NOT isValid("email",teamPost.email_usuario))>
    <cfset VARIABLES.accountsUserSaveErrorMessage = "Confira o nome e o e-mail da pessoa que deseja adicionar."/>
    <cfexit method="exittemplate"/>
</cfif>

<cftry>
    <cftransaction>
        <!--- Serialize team writes within this account. Recheck the actor under lock. --->
        <cfquery name="qTeamAccount">
            SELECT id_conta FROM tb_contas
            WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.id_conta#"/>
            <cfif NOT VARIABLES.businessAccountsCanAdminAll>AND status = 'ATIVA'</cfif>
            FOR NO KEY UPDATE
        </cfquery>
        <cfif NOT qTeamAccount.recordcount>
            <cfthrow type="RunPro.Team" message="Conta indisponível. Reabra a gestão da conta."/>
        </cfif>
        <cfquery name="qTeamAuthority">
            <cfif VARIABLES.businessAccountsCanAdminAll OR VARIABLES.businessAccountsSimulationActive>
                SELECT id FROM tb_usuarios
                WHERE id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.actor#"/>
                  AND is_admin = true
            <cfelse>
                SELECT id_usuario FROM tb_conta_usuarios
                WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.id_conta#"/>
                  AND id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.actor#"/>
                  AND status = 'ATIVO' AND papel IN ('OWNER', 'ADMIN')
            </cfif>
            FOR SHARE
        </cfquery>
        <cfif NOT qTeamAuthority.recordcount>
            <cfthrow type="RunPro.Team" message="Seu acesso à gestão desta equipe mudou. Reabra a conta."/>
        </cfif>

        <cfif teamPost.action EQ "convidar">
            <!--- Existing identities, including older mixed-case emails, are read-only.
                  A concurrent creation may win the unique email constraint. --->
            <cfquery name="qTeamUser">
                SELECT id FROM tb_usuarios
                WHERE lower(btrim(email)) = <cfqueryparam cfsqltype="cf_sql_varchar" value="#teamPost.email_usuario#"/>
                LIMIT 2 FOR SHARE
            </cfquery>
            <cfif NOT qTeamUser.recordcount>
                <cfquery name="qTeamUser">
                    INSERT INTO tb_usuarios (name, email, password, verification_key, is_email_verified,
                                             optin_usuario, is_partner, fonte_lead)
                    VALUES (
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#ucase(teamPost.nome_usuario)#" maxlength="256"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#teamPost.email_usuario#" maxlength="256"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#hash(generateSecretKey('AES',256), 'SHA-256')#"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#hash(generateSecretKey('AES',256), 'SHA-256')#"/>,
                        false, true, false, 'business_convite'
                    )
                    ON CONFLICT (email) DO NOTHING
                    RETURNING id
                </cfquery>
                <cfif NOT qTeamUser.recordcount>
                    <cfquery name="qTeamUser">
                        SELECT id FROM tb_usuarios
                        WHERE lower(btrim(email)) = <cfqueryparam cfsqltype="cf_sql_varchar" value="#teamPost.email_usuario#"/>
                        LIMIT 2 FOR SHARE
                    </cfquery>
                </cfif>
            </cfif>
            <cfif qTeamUser.recordcount NEQ 1>
                <cfthrow type="RunPro.Team" message="Não foi possível identificar um único usuário. Confira o e-mail ou busque pelo ID."/>
            </cfif>
            <cfset teamPost.id_usuario = qTeamUser.id[1]/>
        <cfelseif teamPost.action EQ "vincular">
            <cfquery name="qTeamUser">
                SELECT id FROM tb_usuarios
                WHERE id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.id_usuario#"/>
                FOR KEY SHARE
            </cfquery>
            <cfif NOT qTeamUser.recordcount>
                <cfthrow type="RunPro.Team" message="Usuário não encontrado. Faça uma nova busca."/>
            </cfif>
        </cfif>

        <cfif teamPost.add>
            <!--- Only an explicit edit can modify an existing membership. --->
            <cfquery name="qTeamWrite">
                INSERT INTO tb_conta_usuarios (id_conta, id_usuario, papel, status, usuario_convite, data_convite, data_aceite)
                VALUES (
                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.id_conta#"/>,
                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.id_usuario#"/>,
                    CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#teamPost.papel#"/> AS papel_usuario_conta),
                    CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#teamPost.status#"/> AS status_usuario_conta),
                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.actor#"/>,
                    now(), <cfif teamPost.status EQ "ATIVO">now()<cfelse>NULL</cfif>
                )
                ON CONFLICT (id_conta, id_usuario) DO NOTHING
                RETURNING id_conta_usuario
            </cfquery>
            <cfif NOT qTeamWrite.recordcount>
                <cfthrow type="RunPro.Team" message="Esta pessoa já está vinculada à conta. O perfil e o status foram mantidos. Consulte o vínculo na lista da equipe."/>
            </cfif>
        <cfelse>
            <cfif NOT VARIABLES.businessAccountsCanAdminAll AND compare(teamPost.id_usuario,teamPost.actor) EQ 0
                AND (teamPost.action EQ "remover" OR teamPost.papel NEQ "ADMIN" OR teamPost.status NEQ "ATIVO")>
                <cfthrow type="RunPro.Team" message="Você não pode remover seu próprio acesso à gestão da conta."/>
            </cfif>
            <!--- Scope the write itself to the original membership. A stale form
                  cannot recreate a removed link or change a newly appointed owner. --->
            <cfquery name="qTeamWrite">
                <cfif teamPost.action EQ "salvar">
                    UPDATE tb_conta_usuarios
                    SET papel = CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#teamPost.papel#"/> AS papel_usuario_conta),
                        status = CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#teamPost.status#"/> AS status_usuario_conta),
                        <cfif teamPost.status EQ "ATIVO">data_aceite = coalesce(data_aceite, now()),</cfif>
                        data_atualizacao = now()
                <cfelse>
                    DELETE FROM tb_conta_usuarios
                </cfif>
                WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.id_conta#"/>
                  AND id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.id_usuario#"/>
                  AND id_conta_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#teamPost.id_conta_usuario#"/>
                  <cfif NOT VARIABLES.businessAccountsCanAdminAll>AND papel <> 'OWNER'</cfif>
                RETURNING id_conta_usuario
            </cfquery>
            <cfif NOT qTeamWrite.recordcount>
                <cfthrow type="RunPro.Team" message="Este vínculo mudou ou está protegido. Confira a lista da equipe antes de continuar."/>
            </cfif>
        </cfif>
    </cftransaction>
    <cfcatch type="RunPro.Team">
        <cfset VARIABLES.accountsUserSaveErrorMessage = cfcatch.message/>
    </cfcatch>
    <cfcatch type="any">
        <cflog file="application" type="error" text="RunPro equipe: #teamPost.action# falhou (#cfcatch.type#)."/>
        <cfset VARIABLES.accountsUserSaveErrorMessage = "Não foi possível concluir a alteração. Confira a equipe e tente novamente."/>
    </cfcatch>
</cftry>
<cfif NOT len(VARIABLES.accountsUserSaveErrorMessage)>
    <cfset teamPost.notice = teamPost.action EQ "remover" ? "removido" : "usuario"/>
    <cflocation addtoken="false" url="./?conta_id=#teamPost.id_conta#&tab=usuarios&sucesso=#teamPost.notice###conta-gerenciamento"/>
</cfif>

<cfheader name="Cache-Control" value="no-store, private"/>
<cfparam name="URL.pagina" default="1" type="numeric"/>
<cfparam name="URL.busca" default=""/>
<cfparam name="URL.user_busca" default=""/>
<cfparam name="URL.evento_busca" default=""/>
<cfparam name="URL.conta_id" default=""/>
<cfparam name="URL.tab" default=""/>
<cfparam name="VARIABLES.accountsSaveErrorMessage" default=""/>
<cfparam name="VARIABLES.accountsUserSaveErrorMessage" default=""/>
<cfparam name="VARIABLES.accountsEventSaveErrorMessage" default=""/>
<cfparam name="VARIABLES.accountsRegistrationSaveErrorMessage" default=""/>
<cfparam name="VARIABLES.accountsVoucherSaveErrorMessage" default=""/>
<cfparam name="VARIABLES.accountsAccessSaveErrorMessage" default=""/>
<cfparam name="VARIABLES.accountsMedicalAccessErrorMessage" default=""/>
<cfparam name="VARIABLES.accountsNoticeMessage" default=""/>

<cfset VARIABLES.accountsPage = max(1, int(URL.pagina))/>
<cfset VARIABLES.accountsPerPage = 25/>
<cfset VARIABLES.accountTipoTitularList = "PF,PJ"/>
<cfset VARIABLES.accountStatusList = "ATIVA,SUSPENSA,CANCELADA,PENDENTE"/>
<cfset VARIABLES.accountUserPapelList = "OWNER,ADMIN,OPERADOR,MEDICO,VISUALIZADOR"/>
<cfset VARIABLES.accountUserPapelLabels = {
    OWNER = "Dono",
    ADMIN = "Administrador",
    OPERADOR = "Operador",
    MEDICO = "Médico",
    VISUALIZADOR = "Auditor"
}/>
<cfset VARIABLES.accountUserAssignablePapelList = VARIABLES.accountUserPapelList/>
<cfset VARIABLES.accountUserStatusList = "ATIVO,INATIVO,CONVIDADO,BLOQUEADO"/>
<cfset VARIABLES.accountEventStatusList = "ATIVO,INATIVO,PENDENTE"/>
<cfset VARIABLES.businessAccountsRealIsAdmin = false/>
<cfset VARIABLES.businessAccountsSimulationActive = isDefined("VARIABLES.businessAccountSimulationActive") AND VARIABLES.businessAccountSimulationActive/>
<cfset VARIABLES.businessAccountsScopedAccountIds = "0"/>
<cfset VARIABLES.businessAccountsManageUserAccountIds = "0"/>
<cfset VARIABLES.businessAccountsOperateAccountIds = "0"/>
<cfset VARIABLES.businessAccountsCanAccess = false/>
<cfset VARIABLES.businessAccountsCanAdminAll = false/>
<cfset VARIABLES.businessAccountsCanManageUsers = false/>
<cfset VARIABLES.businessAccountsCanManageEvents = false/>
<cfset VARIABLES.businessAccountsCanReviewExistingRequests = false/>
<cfset VARIABLES.businessAccountRegistrationTableReady = false/>
<cfset VARIABLES.businessAccountVoucherTableReady = false/>
<cfset VARIABLES.businessAccountVoucherColumnsReady = false/>
<cfset VARIABLES.businessAccountAccessTablesReady = false/>
<cfset VARIABLES.businessMedicalAccessTableReady = false/>

<cfif isDefined("VARIABLES.businessRealIsAdmin")>
    <cfset VARIABLES.businessAccountsRealIsAdmin = VARIABLES.businessRealIsAdmin/>
<cfelseif isDefined("qPerfil") AND qPerfil.recordcount AND isDefined("qPerfil.is_admin") AND qPerfil.is_admin>
    <cfset VARIABLES.businessAccountsRealIsAdmin = true/>
</cfif>

<cfif isDefined("VARIABLES.businessEffectiveAccountIds")
    AND len(trim(VARIABLES.businessEffectiveAccountIds))
    AND VARIABLES.businessEffectiveAccountIds NEQ "0">
    <cfset VARIABLES.businessAccountsScopedAccountIds = VARIABLES.businessEffectiveAccountIds/>
</cfif>

<cfif isDefined("VARIABLES.businessEffectiveAccountManagerIds")
    AND len(trim(VARIABLES.businessEffectiveAccountManagerIds))
    AND VARIABLES.businessEffectiveAccountManagerIds NEQ "0">
    <cfset VARIABLES.businessAccountsManageUserAccountIds = VARIABLES.businessEffectiveAccountManagerIds/>
</cfif>

<cfif isDefined("VARIABLES.businessEffectiveAccountOperatorIds")
    AND len(trim(VARIABLES.businessEffectiveAccountOperatorIds))
    AND VARIABLES.businessEffectiveAccountOperatorIds NEQ "0">
    <cfset VARIABLES.businessAccountsOperateAccountIds = VARIABLES.businessEffectiveAccountOperatorIds/>
</cfif>

<cfif VARIABLES.businessAccountsRealIsAdmin AND NOT VARIABLES.businessAccountsSimulationActive
    AND (VARIABLES.businessEffectiveIsAdmin ?: false)
    AND NOT structKeyExists(REQUEST, "businessAccessContext")>
    <cfset VARIABLES.businessAccountsCanAccess = true/>
    <cfset VARIABLES.businessAccountsCanAdminAll = true/>
    <cfset VARIABLES.businessAccountsCanManageUsers = true/>
    <cfset VARIABLES.businessAccountsCanManageEvents = true/>
<cfelseif VARIABLES.businessAccountsScopedAccountIds NEQ "0">
    <cfset VARIABLES.businessAccountsCanAccess = true/>
    <cfif VARIABLES.businessAccountsManageUserAccountIds NEQ "0">
        <cfset VARIABLES.businessAccountsCanManageUsers = true/>
    </cfif>
    <cfset VARIABLES.accountUserAssignablePapelList = "ADMIN,OPERADOR,MEDICO,VISUALIZADOR"/>
</cfif>

<cfset VARIABLES.businessAccountsCanReviewExistingRequests = VARIABLES.businessAccountsCanAdminAll
    OR (
        VARIABLES.businessAccountsScopedAccountIds NEQ "0"
        AND isDefined("VARIABLES.businessCurrentAccountRole")
        AND VARIABLES.businessCurrentAccountRole EQ "OWNER"
    )/>

<cfquery name="qBusinessAccountTableCheck">
    SELECT table_name
    FROM information_schema.tables
    WHERE (
      table_schema = 'public'
      AND table_name IN (
        <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_contas"/>,
        <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_usuarios"/>,
        <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_eventos"/>,
        <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_cadastro_solicitacoes"/>,
        <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_evento_saude_acesso_solicitacoes"/>,
        <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_business_permissoes"/>,
        <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_permissoes"/>,
        <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_integracoes_resultados"/>
      )) OR (
        table_schema = 'ads'
        AND table_name = <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_ad_vouchers"/>
      )
</cfquery>

<cfquery name="qBusinessAccountColumnCheck">
    SELECT table_name,
           column_name
    FROM information_schema.columns
    WHERE (
        table_schema = 'ads'
        AND
        (
          table_name = <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_ad_vouchers"/>
          AND column_name IN (
            <cfqueryparam cfsqltype="cf_sql_varchar" value="id_conta"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="id_usuario_resgate"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="papel_resgate"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="data_resgate"/>
          )
        )
      ) OR (
        table_schema = 'public'
        AND
        (
          table_name = <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_cadastro_solicitacoes"/>
          AND column_name IN (
            <cfqueryparam cfsqltype="cf_sql_varchar" value="id_ad_voucher"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="voucher_codigo"/>
          )
        )
      )
</cfquery>

<cfset VARIABLES.businessAccountTableNames = ValueList(qBusinessAccountTableCheck.table_name)/>
<cfset VARIABLES.businessAccountColumnNames = ""/>
<cfloop query="qBusinessAccountColumnCheck">
    <cfset VARIABLES.businessAccountColumnNames = ListAppend(VARIABLES.businessAccountColumnNames, qBusinessAccountColumnCheck.table_name & "." & qBusinessAccountColumnCheck.column_name)/>
</cfloop>
<cfset VARIABLES.businessAccountsTablesReady = ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_contas")
    AND ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_conta_usuarios")
    AND ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_conta_eventos")/>
<cfset VARIABLES.businessAccountRegistrationTableReady = ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_conta_cadastro_solicitacoes")/>
<cfset VARIABLES.businessMedicalAccessTableReady = ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_evento_saude_acesso_solicitacoes")/>
<cfset VARIABLES.businessAccountAccessTablesReady = ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_business_permissoes")
    AND ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_conta_permissoes")
    AND ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_conta_integracoes_resultados")/>
<cfset VARIABLES.businessAccountVoucherTableReady = ListFindNoCase(VARIABLES.businessAccountTableNames, "tb_ad_vouchers")/>
<cfset VARIABLES.businessAccountVoucherColumnsReady = VARIABLES.businessAccountVoucherTableReady
    AND ListFindNoCase(VARIABLES.businessAccountColumnNames, "tb_ad_vouchers.id_conta")
    AND ListFindNoCase(VARIABLES.businessAccountColumnNames, "tb_ad_vouchers.id_usuario_resgate")
    AND ListFindNoCase(VARIABLES.businessAccountColumnNames, "tb_ad_vouchers.papel_resgate")
    AND ListFindNoCase(VARIABLES.businessAccountColumnNames, "tb_ad_vouchers.data_resgate")
    AND ListFindNoCase(VARIABLES.businessAccountColumnNames, "tb_conta_cadastro_solicitacoes.id_ad_voucher")
    AND ListFindNoCase(VARIABLES.businessAccountColumnNames, "tb_conta_cadastro_solicitacoes.voucher_codigo")/>

<cfif isDefined("URL.sucesso")>
    <cfif URL.sucesso EQ "conta">
        <cfset VARIABLES.accountsNoticeMessage = "Conta salva com sucesso."/>
    <cfelseif URL.sucesso EQ "excluida">
        <cfset VARIABLES.accountsNoticeMessage = "Conta excluida com sucesso."/>
    <cfelseif URL.sucesso EQ "usuario">
        <cfset VARIABLES.accountsNoticeMessage = "Vinculo de usuario salvo com sucesso."/>
    <cfelseif URL.sucesso EQ "removido">
        <cfset VARIABLES.accountsNoticeMessage = "Vinculo de usuario removido."/>
    <cfelseif URL.sucesso EQ "evento">
        <cfset VARIABLES.accountsNoticeMessage = "Vinculo de evento salvo com sucesso."/>
    <cfelseif URL.sucesso EQ "evento_removido">
        <cfset VARIABLES.accountsNoticeMessage = "Vinculo de evento removido."/>
    <cfelseif URL.sucesso EQ "solicitacao_aprovada">
        <cfset VARIABLES.accountsNoticeMessage = "Solicitacao aprovada e conta vinculada com sucesso."/>
    <cfelseif URL.sucesso EQ "solicitacao_recusada">
        <cfset VARIABLES.accountsNoticeMessage = "Solicitacao recusada com sucesso."/>
    <cfelseif URL.sucesso EQ "acesso_medico_aprovado">
        <cfset VARIABLES.accountsNoticeMessage = "Acesso médico aprovado. O usuário já pode abrir e operar a Central de Saúde do evento."/>
    <cfelseif URL.sucesso EQ "acesso_medico_recusado">
        <cfset VARIABLES.accountsNoticeMessage = "Solicitação de acesso médico recusada."/>
    <cfelseif URL.sucesso EQ "solicitacao_eliminada">
        <cfset VARIABLES.accountsResetDeletedTotal = isDefined("URL.removidos") AND isNumeric(URL.removidos) ? max(0, int(URL.removidos)) : 0/>
        <cfset VARIABLES.accountsNoticeMessage = "Solicitação e dados de teste eliminados com sucesso."/>
        <cfif VARIABLES.accountsResetDeletedTotal GT 0>
            <cfset VARIABLES.accountsNoticeMessage &= " " & VARIABLES.accountsResetDeletedTotal & " registros relacionados foram removidos; o usuário global foi preservado."/>
        </cfif>
    <cfelseif URL.sucesso EQ "voucher">
        <cfset VARIABLES.accountsNoticeMessage = "Voucher salvo com sucesso."/>
    <cfelseif URL.sucesso EQ "acessos">
        <cfset VARIABLES.accountsNoticeMessage = "Permissoes da conta salvas com sucesso."/>
    <cfelseif URL.sucesso EQ "integracao">
        <cfset VARIABLES.accountsNoticeMessage = "Integracao de resultados salva com sucesso."/>
    <cfelseif URL.sucesso EQ "integracao_removida">
        <cfset VARIABLES.accountsNoticeMessage = "Integracao de resultados removida."/>
    </cfif>
</cfif>

<cfif isDefined("URL.voucher") AND URL.voucher EQ "resgatado">
    <cfset VARIABLES.accountsNoticeMessage = "Voucher resgatado e usuario vinculado a conta com sucesso."/>
</cfif>

<cfset qBusinessAccountList = QueryNew("id_conta,nome_conta,tipo_titular,documento,nome_titular,email_principal,telefone_principal,status,data_criacao,data_atualizacao,total_usuarios,usuarios_ativos,total_eventos,eventos_ativos")/>
<cfset qBusinessAccountEdit = QueryNew("id_conta,nome_conta,tipo_titular,documento,nome_titular,email_principal,telefone_principal,status,data_criacao,data_atualizacao,total_usuarios,usuarios_ativos,total_eventos,eventos_ativos")/>
<cfset qBusinessAccountUsers = QueryNew("id_conta_usuario,id_conta,id_usuario,papel,status,data_convite,data_aceite,data_criacao,data_atualizacao,name,email,is_admin,is_partner")/>
<cfset qBusinessAccountUserSearch = QueryNew("id,name,email,is_admin,is_partner,papel,status")/>
<cfset qBusinessAccountEvents = QueryNew("id_conta_evento,id_conta,id_evento,status,data_criacao,data_atualizacao,nome_evento,tag,data_inicial,data_final,cidade,estado")/>
<cfset qBusinessAccountEventSearch = QueryNew("id_evento,nome_evento,tag,data_inicial,data_final,cidade,estado,status")/>
<cfset qBusinessAccountRegistrationRequests = QueryNew("id_solicitacao,nome_empresa,tipo_titular,documento,nome_responsavel,email_responsavel,telefone_responsavel,site,cidade,estado,tipo_prestador,mensagem,id_usuario,id_conta,status,status_conta,data_criacao,nome_conta,usuario_nome,id_ad_voucher,voucher_codigo,voucher_credito,voucher_status,voucher_conta_id")/>
<cfset qBusinessMedicalAccessRequests = QueryNew("id_solicitacao,id_evento,id_conta,id_usuario_solicitante,papel_solicitado,status,mensagem,data_criacao,nome_conta,nome_evento,usuario_nome,usuario_email")/>
<cfset qBusinessAccountRegistrationAccountOptions = QueryNew("id_conta,nome_conta,documento,status")/>
<cfset qBusinessAccountVouchers = QueryNew("id_ad_voucher,codigo,credito,credito_disponivel,status,data_criacao,data_expiracao,data_resgate,papel_resgate,observacao,id_usuario_resgate,usuario_resgate_nome,usuario_resgate_email")/>
<cfset qBusinessAccountPermissionCatalog = QueryNew("id_permissao,codigo,descricao")/>
<cfset qBusinessAccountPermissionGrants = QueryNew("id_permissao,codigo,papel")/>
<cfset qBusinessAccountResultIntegrations = QueryNew("id_conta_integracao_resultado,id_conta,client_id,cod_timer,external_account_id,abrange_contas_externas,ativo,data_criacao,data_atualizacao")/>

<cfset VARIABLES.accountsTotal = 0/>
<cfset VARIABLES.accountsFilteredTotal = 0/>
<cfset VARIABLES.accountsActiveTotal = 0/>
<cfset VARIABLES.accountsPendingTotal = 0/>
<cfset VARIABLES.accountsLinkedUsersTotal = 0/>
<cfset VARIABLES.accountsLinkedEventsTotal = 0/>
<cfset VARIABLES.accountsRegistrationPendingTotal = 0/>
<cfset VARIABLES.accountsRegistrationTotal = 0/>
<cfset VARIABLES.accountsMedicalAccessPendingTotal = 0/>
<cfset VARIABLES.accountsTotalPages = 1/>
<cfset VARIABLES.accountsOffset = (VARIABLES.accountsPage - 1) * VARIABLES.accountsPerPage/>
<cfset VARIABLES.accountSearchTerm = trim(URL.busca)/>
<cfset VARIABLES.accountSearchDocument = REReplace(VARIABLES.accountSearchTerm, "[^0-9]", "", "all")/>
<cfset VARIABLES.accountsEditId = ""/>

<cfif NOT VARIABLES.businessAccountsTablesReady>
    <cfset VARIABLES.accountsSaveErrorMessage = "As tabelas tb_contas, tb_conta_usuarios e tb_conta_eventos ainda nao foram encontradas no banco. Aplique a DDL antes de usar este CRUD."/>
<cfelseif NOT VARIABLES.businessAccountsCanAccess>
    <cflocation addtoken="false" url="/"/>
</cfif>

<cfif structKeyExists(FORM, "account_registration_action") OR structKeyExists(URL, "account_registration_action")
    OR structKeyExists(FORM, "account_action") OR structKeyExists(URL, "account_action")
    OR structKeyExists(FORM, "medical_access_action") OR structKeyExists(URL, "medical_access_action")>
    <cfinclude template="access_review.cfm"/>
</cfif>

<cfif structKeyExists(FORM, "account_user_action") OR structKeyExists(URL, "account_user_action")>
    <cfinclude template="account_user_mutations.cfm"/>
</cfif>

<!--- BEGIN BUSINESS PENDING RESET: toda a limpeza vive na funcao transacional do banco. --->
<cfif VARIABLES.businessAccountsTablesReady
    AND VARIABLES.businessAccountRegistrationTableReady
    AND isDefined("FORM.account_pending_reset_action")
    AND FORM.account_pending_reset_action EQ "reset">

    <cfset VARIABLES.accountPendingResetRequestId = isDefined("FORM.id_solicitacao") ? trim(FORM.id_solicitacao) : ""/>
    <cfset VARIABLES.accountPendingResetEmail = isDefined("FORM.account_pending_reset_email") ? trim(FORM.account_pending_reset_email) : ""/>
    <cfset VARIABLES.accountPendingResetReason = isDefined("FORM.account_pending_reset_reason") ? trim(FORM.account_pending_reset_reason) : ""/>
    <cfset VARIABLES.accountPendingResetCsrf = isDefined("FORM.business_account_access_csrf") ? trim(FORM.business_account_access_csrf) : ""/>
    <cfset VARIABLES.accountPendingResetErrors = []/>

    <cfif NOT VARIABLES.businessAccountsCanAdminAll>
        <cfset arrayAppend(VARIABLES.accountPendingResetErrors, "Apenas administradores RunnerHub podem eliminar dados de teste.")/>
    </cfif>
    <cfif NOT len(VARIABLES.accountPendingResetRequestId) OR NOT isNumeric(VARIABLES.accountPendingResetRequestId) OR val(VARIABLES.accountPendingResetRequestId) LTE 0>
        <cfset arrayAppend(VARIABLES.accountPendingResetErrors, "Solicitação inválida.")/>
    </cfif>
    <cfif NOT len(VARIABLES.accountPendingResetEmail)>
        <cfset arrayAppend(VARIABLES.accountPendingResetErrors, "Digite o e-mail do solicitante para confirmar.")/>
    </cfif>
    <cfif len(VARIABLES.accountPendingResetReason) LT 5>
        <cfset arrayAppend(VARIABLES.accountPendingResetErrors, "Informe um motivo com pelo menos 5 caracteres.")/>
    </cfif>
    <cfif NOT len(VARIABLES.accountPendingResetCsrf)
        OR NOT isDefined("VARIABLES.businessAccountContextCsrf")
        OR compare(VARIABLES.accountPendingResetCsrf, VARIABLES.businessAccountContextCsrf) NEQ 0>
        <cfset arrayAppend(VARIABLES.accountPendingResetErrors, "A sessão de segurança expirou. Recarregue a página.")/>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountPendingResetErrors)>
        <cftry>
            <cfquery name="qBusinessAccountPendingReset" datasource="runnerhub">
                SELECT reset_result.reset_audit_id,
                       reset_result.account_id,
                       reset_result.subject_user_id,
                       reset_result.deleted_counts::text AS deleted_counts
                FROM public.reset_business_pending_registration(
                    CAST(<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountPendingResetRequestId#"/> AS bigint),
                    CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/> AS integer),
                    CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountPendingResetEmail#" maxlength="255"/> AS text),
                    CAST(<cfqueryparam cfsqltype="cf_sql_longvarchar" value="#VARIABLES.accountPendingResetReason#"/> AS text)
                ) reset_result
            </cfquery>

            <cfset VARIABLES.accountPendingResetDeletedTotal = 0/>
            <cfif qBusinessAccountPendingReset.recordcount AND len(trim(qBusinessAccountPendingReset.deleted_counts & ""))>
                <cftry>
                    <cfset VARIABLES.accountPendingResetCounts = deserializeJSON(qBusinessAccountPendingReset.deleted_counts & "")/>
                    <cfloop collection="#VARIABLES.accountPendingResetCounts#" item="VARIABLES.accountPendingResetCountKey">
                        <cfif isNumeric(VARIABLES.accountPendingResetCounts[VARIABLES.accountPendingResetCountKey])>
                            <cfset VARIABLES.accountPendingResetDeletedTotal += val(VARIABLES.accountPendingResetCounts[VARIABLES.accountPendingResetCountKey])/>
                        </cfif>
                    </cfloop>
                    <cfcatch type="any">
                        <cfset VARIABLES.accountPendingResetDeletedTotal = 0/>
                    </cfcatch>
                </cftry>
            </cfif>

            <cflocation addtoken="false" url="./?sucesso=solicitacao_eliminada&removidos=#VARIABLES.accountPendingResetDeletedTotal#"/>
            <cfcatch type="any">
                <cfset VARIABLES.accountsRegistrationSaveErrorMessage = "Não foi possível eliminar os dados de teste. " & cfcatch.message/>
                <cflog file="business_accounts" type="error" text="pending_reset actor=#qPerfil.id# request=#VARIABLES.accountPendingResetRequestId# message=#left(cfcatch.message & '', 1000)# detail=#left(cfcatch.detail & '', 2000)#"/>
            </cfcatch>
        </cftry>
    <cfelse>
        <cfset VARIABLES.accountsRegistrationSaveErrorMessage = arrayToList(VARIABLES.accountPendingResetErrors, " ")/>
    </cfif>
</cfif>
<!--- END BUSINESS PENDING RESET --->

<cfif VARIABLES.businessAccountsTablesReady
    AND isDefined("FORM.account_action")
    AND FORM.account_action EQ "excluir"
    AND isDefined("FORM.id_conta")
    AND len(trim(FORM.id_conta))
    AND isNumeric(FORM.id_conta)>

    <cfif NOT VARIABLES.businessAccountsCanAdminAll>
        <cfset VARIABLES.accountsSaveErrorMessage = "Apenas administradores internos podem excluir contas."/>
    <cfelse>
        <cftry>
            <cfquery>
                DELETE FROM tb_contas
                WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#FORM.id_conta#"/>
            </cfquery>

            <cflocation addtoken="false" url="./?sucesso=excluida"/>
            <cfcatch type="any">
                <cfset VARIABLES.accountsSaveErrorMessage = "Nao foi possivel excluir a conta. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountsTablesReady
    AND isDefined("FORM.account_action")
    AND FORM.account_action EQ "salvar">

    <cfset VARIABLES.accountFormId = isDefined("FORM.id_conta") ? trim(FORM.id_conta) : ""/>
    <cfset VARIABLES.accountNome = isDefined("FORM.nome_conta") ? trim(FORM.nome_conta) : ""/>
    <cfset VARIABLES.accountTipoTitular = isDefined("FORM.tipo_titular") ? uCase(trim(FORM.tipo_titular)) : ""/>
    <cfset VARIABLES.accountDocumento = isDefined("FORM.documento") ? REReplace(trim(FORM.documento), "[^0-9]", "", "all") : ""/>
    <cfset VARIABLES.accountNomeTitular = isDefined("FORM.nome_titular") ? trim(FORM.nome_titular) : ""/>
    <cfset VARIABLES.accountEmail = isDefined("FORM.email_principal") ? lCase(trim(FORM.email_principal)) : ""/>
    <cfset VARIABLES.accountTelefone = isDefined("FORM.telefone_principal") ? trim(FORM.telefone_principal) : ""/>
    <cfset VARIABLES.accountStatus = isDefined("FORM.status") ? uCase(trim(FORM.status)) : ""/>
    <cfset VARIABLES.accountSaveErrors = []/>

    <cfif NOT VARIABLES.businessAccountsCanAdminAll>
        <cfset arrayAppend(VARIABLES.accountSaveErrors, "Apenas administradores internos podem criar ou editar dados cadastrais da conta.")/>
    </cfif>

    <cfif len(VARIABLES.accountFormId) AND NOT isNumeric(VARIABLES.accountFormId)>
        <cfset arrayAppend(VARIABLES.accountSaveErrors, "Conta invalida.")/>
    </cfif>

    <cfif NOT len(VARIABLES.accountNome)>
        <cfset arrayAppend(VARIABLES.accountSaveErrors, "Informe o nome da conta.")/>
    </cfif>

    <cfif NOT listFindNoCase(VARIABLES.accountTipoTitularList, VARIABLES.accountTipoTitular)>
        <cfset arrayAppend(VARIABLES.accountSaveErrors, "Informe se o titular e PF ou PJ.")/>
    </cfif>

    <cfif NOT len(VARIABLES.accountDocumento) AND NOT (VARIABLES.accountTipoTitular EQ "PJ" AND VARIABLES.accountStatus EQ "PENDENTE")>
        <cfset arrayAppend(VARIABLES.accountSaveErrors, "Documento obrigatório, exceto para pré-cadastro PJ com status PENDENTE.")/>
    </cfif>

    <cfif NOT len(VARIABLES.accountNomeTitular)>
        <cfset arrayAppend(VARIABLES.accountSaveErrors, "Informe o nome do titular.")/>
    </cfif>

    <cfif NOT listFindNoCase(VARIABLES.accountStatusList, VARIABLES.accountStatus)>
        <cfset arrayAppend(VARIABLES.accountSaveErrors, "Informe um status valido.")/>
    </cfif>

    <cfif len(VARIABLES.accountEmail) AND NOT isValid("email", VARIABLES.accountEmail)>
        <cfset arrayAppend(VARIABLES.accountSaveErrors, "Informe um e-mail principal valido.")/>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountSaveErrors)>
        <cfquery name="qBusinessAccountDuplicate">
            SELECT id_conta
            FROM tb_contas
            WHERE documento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountDocumento#" maxlength="20"/>
              <cfif len(VARIABLES.accountFormId)>
                AND id_conta <> <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountFormId#"/>
              </cfif>
            LIMIT 1
        </cfquery>

        <cfif qBusinessAccountDuplicate.recordcount>
            <cfset arrayAppend(VARIABLES.accountSaveErrors, "Ja existe uma conta com este documento.")/>
        </cfif>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountSaveErrors)>
        <cftry>
            <cfif len(VARIABLES.accountFormId)>
                <cfquery name="qBusinessAccountSave">
                    UPDATE tb_contas
                    SET nome_conta = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountNome#" maxlength="160"/>,
                        tipo_titular = CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountTipoTitular#"/> AS tipo_titular_conta),
                        documento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountDocumento#" maxlength="20" null="#NOT len(VARIABLES.accountDocumento)#"/>,
                        documento_pendente = <cfqueryparam cfsqltype="cf_sql_bit" value="#NOT len(VARIABLES.accountDocumento)#"/>,
                        nome_titular = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountNomeTitular#" maxlength="200"/>,
                        email_principal = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountEmail#" maxlength="255" null="#NOT len(VARIABLES.accountEmail)#"/>,
                        telefone_principal = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountTelefone#" maxlength="30" null="#NOT len(VARIABLES.accountTelefone)#"/>,
                        status = CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountStatus#"/> AS status_conta),
                        data_atualizacao = now()
                    WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountFormId#"/>
                    RETURNING id_conta
                </cfquery>
            <cfelse>
                <cfquery name="qBusinessAccountSave">
                    INSERT INTO tb_contas
                    (
                        nome_conta,
                        tipo_titular,
                        documento,
                        documento_pendente,
                        nome_titular,
                        email_principal,
                        telefone_principal,
                        status
                    )
                    VALUES
                    (
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountNome#" maxlength="160"/>,
                        CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountTipoTitular#"/> AS tipo_titular_conta),
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountDocumento#" maxlength="20" null="#NOT len(VARIABLES.accountDocumento)#"/>,
                        <cfqueryparam cfsqltype="cf_sql_bit" value="#NOT len(VARIABLES.accountDocumento)#"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountNomeTitular#" maxlength="200"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountEmail#" maxlength="255" null="#NOT len(VARIABLES.accountEmail)#"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountTelefone#" maxlength="30" null="#NOT len(VARIABLES.accountTelefone)#"/>,
                        CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountStatus#"/> AS status_conta)
                    )
                    RETURNING id_conta
                </cfquery>
            </cfif>

            <cfif qBusinessAccountSave.recordcount>
                <cfset VARIABLES.accountSaveRedirectTab = len(VARIABLES.accountFormId) ? "dados" : "usuarios"/>
                <cflocation addtoken="false" url="./?conta_id=#qBusinessAccountSave.id_conta#&tab=#VARIABLES.accountSaveRedirectTab#&sucesso=conta##conta-gerenciamento"/>
            <cfelse>
                <cfset VARIABLES.accountsSaveErrorMessage = "Nao foi possivel salvar a conta informada."/>
            </cfif>

            <cfcatch type="any">
                <cfset VARIABLES.accountsSaveErrorMessage = "Nao foi possivel salvar a conta. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    <cfelse>
        <cfset VARIABLES.accountsSaveErrorMessage = arrayToList(VARIABLES.accountSaveErrors, " ")/>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountsTablesReady
    AND VARIABLES.businessAccountVoucherColumnsReady
    AND isDefined("FORM.account_voucher_action")
    AND FORM.account_voucher_action EQ "salvar">

    <cfset VARIABLES.accountVoucherAccountId = isDefined("FORM.id_conta") ? trim(FORM.id_conta) : ""/>
    <cfset VARIABLES.accountVoucherCode = isDefined("FORM.codigo") ? uCase(trim(FORM.codigo)) : ""/>
    <cfset VARIABLES.accountVoucherCode = REReplace(VARIABLES.accountVoucherCode, "[^A-Z0-9-]", "", "all")/>
    <cfset VARIABLES.accountVoucherCredit = isDefined("FORM.credito") ? val(REReplace(FORM.credito, ",", ".", "all")) : 0/>
    <cfset VARIABLES.accountVoucherExpiration = isDefined("FORM.data_expiracao") ? trim(FORM.data_expiracao) : ""/>
    <cfset VARIABLES.accountVoucherPapel = isDefined("FORM.papel_resgate") ? uCase(trim(FORM.papel_resgate)) : "OWNER"/>
    <cfset VARIABLES.accountVoucherObservation = isDefined("FORM.observacao") ? trim(FORM.observacao) : ""/>
    <cfset VARIABLES.accountVoucherErrors = []/>

    <cfif NOT VARIABLES.businessAccountsCanAdminAll>
        <cfset arrayAppend(VARIABLES.accountVoucherErrors, "Apenas administradores internos podem criar vouchers.")/>
    </cfif>

    <cfif NOT len(VARIABLES.accountVoucherAccountId) OR NOT isNumeric(VARIABLES.accountVoucherAccountId)>
        <cfset arrayAppend(VARIABLES.accountVoucherErrors, "Conta invalida para o voucher.")/>
    </cfif>

    <cfif NOT len(VARIABLES.accountVoucherCode)>
        <cfset VARIABLES.accountVoucherCode = "RUNPRO-" & left(uCase(hash(createUUID(), "SHA-256")), 10)/>
    </cfif>

    <cfif VARIABLES.accountVoucherCredit LTE 0>
        <cfset arrayAppend(VARIABLES.accountVoucherErrors, "Informe um credito maior que zero.")/>
    </cfif>

    <cfif NOT listFindNoCase(VARIABLES.accountUserPapelList, VARIABLES.accountVoucherPapel)>
        <cfset arrayAppend(VARIABLES.accountVoucherErrors, "Informe um papel valido para o resgate.")/>
    </cfif>

    <cfif len(VARIABLES.accountVoucherExpiration) AND NOT isDate(VARIABLES.accountVoucherExpiration)>
        <cfset arrayAppend(VARIABLES.accountVoucherErrors, "Informe uma data de expiracao valida.")/>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountVoucherErrors)>
        <cfquery name="qBusinessAccountVoucherAccountCheck">
            SELECT id_conta
            FROM tb_contas
            WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountVoucherAccountId#"/>
            LIMIT 1
        </cfquery>

        <cfif NOT qBusinessAccountVoucherAccountCheck.recordcount>
            <cfset arrayAppend(VARIABLES.accountVoucherErrors, "Conta nao encontrada para o voucher.")/>
        </cfif>

        <cfquery name="qBusinessAccountVoucherDuplicate" datasource="runnerhub">
            SELECT id_ad_voucher
            FROM ads.tb_ad_vouchers
            WHERE lower(codigo) = lower(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountVoucherCode#"/>)
            LIMIT 1
        </cfquery>

        <cfif qBusinessAccountVoucherDuplicate.recordcount>
            <cfset arrayAppend(VARIABLES.accountVoucherErrors, "Ja existe um voucher com este codigo.")/>
        </cfif>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountVoucherErrors)>
        <cftry>
            <cfquery name="qBusinessAccountVoucherCreate" datasource="runnerhub">
                SELECT *
                FROM ads.create_voucher(
                    CAST(<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountVoucherAccountId#"/> AS bigint),
                    CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountVoucherCode#" maxlength="80"/> AS text),
                    CAST(<cfqueryparam cfsqltype="cf_sql_decimal" value="#VARIABLES.accountVoucherCredit#" scale="2"/> AS numeric),
                    CAST(<cfqueryparam cfsqltype="cf_sql_date" value="#VARIABLES.accountVoucherExpiration#" null="#NOT len(VARIABLES.accountVoucherExpiration)#"/> AS date),
                    CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountVoucherPapel#"/> AS text),
                    CAST(<cfqueryparam cfsqltype="cf_sql_longvarchar" value="#VARIABLES.accountVoucherObservation#" null="#NOT len(VARIABLES.accountVoucherObservation)#"/> AS text),
                    CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/> AS integer)
                )
            </cfquery>

            <cflocation addtoken="false" url="./?conta_id=#VARIABLES.accountVoucherAccountId#&tab=vouchers&sucesso=voucher##conta-gerenciamento"/>
            <cfcatch type="any">
                <cfset VARIABLES.accountsVoucherSaveErrorMessage = "Nao foi possivel salvar o voucher. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    <cfelse>
        <cfset VARIABLES.accountsVoucherSaveErrorMessage = arrayToList(VARIABLES.accountVoucherErrors, " ")/>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountsTablesReady
    AND VARIABLES.businessAccountVoucherColumnsReady
    AND isDefined("URL.account_voucher_action")
    AND listFindNoCase("cancelar,reativar", URL.account_voucher_action)
    AND isDefined("URL.conta_id")
    AND len(trim(URL.conta_id))
    AND isNumeric(URL.conta_id)
    AND isDefined("URL.id_ad_voucher")
    AND len(trim(URL.id_ad_voucher))
    AND isNumeric(URL.id_ad_voucher)>

    <cfif NOT VARIABLES.businessAccountsCanAdminAll>
        <cfset VARIABLES.accountsVoucherSaveErrorMessage = "Apenas administradores internos podem alterar vouchers."/>
    <cfelse>
        <cftry>
            <cfset VARIABLES.accountVoucherNewStatus = URL.account_voucher_action EQ "reativar" ? 1 : 3/>

            <cfquery name="qBusinessAccountVoucherStatusCheck" datasource="runnerhub">
                SELECT id_ad_voucher,
                       status,
                       id_usuario_resgate
                FROM ads.tb_ad_vouchers
                WHERE id_ad_voucher = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL.id_ad_voucher#"/>
                  AND id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#URL.conta_id#"/>
                LIMIT 1
            </cfquery>

            <cfif NOT qBusinessAccountVoucherStatusCheck.recordcount>
                <cfset VARIABLES.accountsVoucherSaveErrorMessage = "Voucher nao encontrado para esta conta."/>
            <cfelseif len(trim(qBusinessAccountVoucherStatusCheck.id_usuario_resgate))>
                <cfset VARIABLES.accountsVoucherSaveErrorMessage = "Voucher ja resgatado nao pode ser cancelado ou reativado por esta tela."/>
            <cfelse>
                <cfquery name="qBusinessAccountVoucherStatusResult" datasource="runnerhub">
                    SELECT *
                    FROM ads.change_voucher_status(
                        CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#URL.id_ad_voucher#"/> AS integer),
                        CAST(<cfqueryparam cfsqltype="cf_sql_bigint" value="#URL.conta_id#"/> AS bigint),
                        CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.accountVoucherNewStatus#"/> AS integer),
                        CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/> AS integer)
                    )
                </cfquery>

                <cflocation addtoken="false" url="./?conta_id=#URL.conta_id#&tab=vouchers&sucesso=voucher##conta-gerenciamento"/>
            </cfif>

            <cfcatch type="any">
                <cfset VARIABLES.accountsVoucherSaveErrorMessage = "Nao foi possivel alterar o voucher. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountsTablesReady
    AND isDefined("URL.account_event_action")
    AND URL.account_event_action EQ "remover"
    AND isDefined("URL.conta_id")
    AND len(trim(URL.conta_id))
    AND isNumeric(URL.conta_id)
    AND isDefined("URL.id_evento")
    AND len(trim(URL.id_evento))
    AND isNumeric(URL.id_evento)>

    <cfif NOT VARIABLES.businessAccountsCanManageEvents>
        <cfset VARIABLES.accountsEventSaveErrorMessage = "Apenas administradores internos podem remover vinculos de eventos."/>
    <cfelse>
        <cftry>
            <cfquery>
                DELETE FROM tb_conta_eventos
                WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#URL.conta_id#"/>
                  AND id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL.id_evento#"/>
            </cfquery>

            <cflocation addtoken="false" url="./?conta_id=#URL.conta_id#&tab=eventos&sucesso=evento_removido##conta-gerenciamento"/>
            <cfcatch type="any">
                <cfset VARIABLES.accountsEventSaveErrorMessage = "Nao foi possivel remover o vinculo de evento. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountsTablesReady
    AND isDefined("FORM.account_event_action")
    AND FORM.account_event_action EQ "salvar">

    <cfset VARIABLES.accountEventAccountId = isDefined("FORM.id_conta") ? trim(FORM.id_conta) : ""/>
    <cfset VARIABLES.accountEventIdRaw = isDefined("FORM.id_evento") ? trim(FORM.id_evento) : ""/>
    <cfset VARIABLES.accountEventIdList = ""/>
    <cfset VARIABLES.accountEventStatus = isDefined("FORM.status") ? uCase(trim(FORM.status)) : ""/>
    <cfset VARIABLES.accountEventSaveErrors = []/>

    <cfif NOT VARIABLES.businessAccountsCanManageEvents>
        <cfset arrayAppend(VARIABLES.accountEventSaveErrors, "Apenas administradores internos podem salvar vinculos de eventos.")/>
    </cfif>

    <cfif NOT len(VARIABLES.accountEventAccountId) OR NOT isNumeric(VARIABLES.accountEventAccountId)>
        <cfset arrayAppend(VARIABLES.accountEventSaveErrors, "Conta invalida para o vinculo de evento.")/>
    </cfif>

    <cfloop list="#VARIABLES.accountEventIdRaw#" item="accountEventIdItem">
        <cfset VARIABLES.accountEventIdItem = trim(accountEventIdItem)/>
        <cfif len(VARIABLES.accountEventIdItem) AND isNumeric(VARIABLES.accountEventIdItem)>
            <cfif NOT listFind(VARIABLES.accountEventIdList, VARIABLES.accountEventIdItem)>
                <cfset VARIABLES.accountEventIdList = listAppend(VARIABLES.accountEventIdList, VARIABLES.accountEventIdItem)/>
            </cfif>
        <cfelseif len(VARIABLES.accountEventIdItem)>
            <cfset arrayAppend(VARIABLES.accountEventSaveErrors, "Evento invalido para o vinculo.")/>
        </cfif>
    </cfloop>

    <cfif NOT len(VARIABLES.accountEventIdList)>
        <cfset arrayAppend(VARIABLES.accountEventSaveErrors, "Selecione pelo menos um evento para vincular.")/>
    </cfif>

    <cfif NOT listFindNoCase(VARIABLES.accountEventStatusList, VARIABLES.accountEventStatus)>
        <cfset arrayAppend(VARIABLES.accountEventSaveErrors, "Informe um status valido para o evento.")/>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountEventSaveErrors)>
        <cfquery name="qBusinessAccountEventAccountCheck">
            SELECT id_conta
            FROM tb_contas
            WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountEventAccountId#"/>
            LIMIT 1
        </cfquery>

        <cfif NOT qBusinessAccountEventAccountCheck.recordcount>
            <cfset arrayAppend(VARIABLES.accountEventSaveErrors, "Conta nao encontrada.")/>
        </cfif>

        <cfquery name="qBusinessAccountEventCheck">
            SELECT id_evento
            FROM tb_evento_corridas
            WHERE id_evento IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.accountEventIdList#" list="true"/>)
        </cfquery>

        <cfif qBusinessAccountEventCheck.recordcount NEQ listLen(VARIABLES.accountEventIdList)>
            <cfset arrayAppend(VARIABLES.accountEventSaveErrors, "Um ou mais eventos selecionados nao foram encontrados.")/>
        </cfif>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountEventSaveErrors)>
        <cftry>
            <cfquery>
                INSERT INTO tb_conta_eventos
                (
                    id_conta,
                    id_evento,
                    status,
                    usuario_cadastro
                )
                SELECT
                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountEventAccountId#"/>,
                    evt.id_evento,
                    CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountEventStatus#"/> AS status_conta_evento),
                    <cfif isDefined("COOKIE.id") AND isNumeric(COOKIE.id)>
                        <cfqueryparam cfsqltype="cf_sql_bigint" value="#COOKIE.id#"/>
                    <cfelse>
                        NULL
                    </cfif>
                FROM tb_evento_corridas evt
                WHERE evt.id_evento IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.accountEventIdList#" list="true"/>)
                ON CONFLICT (id_conta, id_evento)
                DO UPDATE SET
                    status = EXCLUDED.status,
                    data_atualizacao = now()
            </cfquery>

            <cfset VARIABLES.accountEventRedirectSearch = len(trim(URL.evento_busca)) ? "&evento_busca=#urlEncodedFormat(URL.evento_busca)#" : ""/>
            <cflocation addtoken="false" url="./?conta_id=#VARIABLES.accountEventAccountId#&tab=eventos#VARIABLES.accountEventRedirectSearch#&sucesso=evento##conta-gerenciamento"/>
            <cfcatch type="any">
                <cfset VARIABLES.accountsEventSaveErrorMessage = "Nao foi possivel salvar o vinculo de evento. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    <cfelse>
        <cfset VARIABLES.accountsEventSaveErrorMessage = arrayToList(VARIABLES.accountEventSaveErrors, " ")/>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountAccessTablesReady
    AND isDefined("FORM.account_access_action")
    AND FORM.account_access_action EQ "salvar_permissoes">

    <cfset VARIABLES.accountAccessAccountId = isDefined("FORM.id_conta") ? trim(FORM.id_conta) : ""/>
    <cfset VARIABLES.accountAccessCsrf = isDefined("FORM.business_account_access_csrf") ? trim(FORM.business_account_access_csrf) : ""/>
    <cfset VARIABLES.accountAccessErrors = []/>

    <cfif NOT VARIABLES.businessAccountsCanAdminAll>
        <cfset arrayAppend(VARIABLES.accountAccessErrors, "Apenas administradores internos podem alterar permissoes da conta.")/>
    </cfif>
    <cfif NOT len(VARIABLES.accountAccessAccountId) OR NOT isNumeric(VARIABLES.accountAccessAccountId)>
        <cfset arrayAppend(VARIABLES.accountAccessErrors, "Conta invalida para as permissoes.")/>
    </cfif>
    <cfif NOT len(VARIABLES.accountAccessCsrf)
        OR NOT isDefined("VARIABLES.businessAccountContextCsrf")
        OR compare(VARIABLES.accountAccessCsrf, VARIABLES.businessAccountContextCsrf) NEQ 0>
        <cfset arrayAppend(VARIABLES.accountAccessErrors, "A sessao de seguranca expirou. Recarregue a pagina.")/>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountAccessErrors)>
        <cfquery name="qBusinessAccountAccessTarget">
            SELECT id_conta
            FROM public.tb_contas
            WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountAccessAccountId#"/>
            LIMIT 1
        </cfquery>
        <cfif NOT qBusinessAccountAccessTarget.recordcount>
            <cfset arrayAppend(VARIABLES.accountAccessErrors, "Conta nao encontrada.")/>
        </cfif>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountAccessErrors)>
        <cftry>
            <cfquery name="qBusinessAccountAccessCatalogSave">
                SELECT id_permissao, codigo
                FROM public.tb_business_permissoes
                WHERE ativo = true
                ORDER BY codigo
            </cfquery>

            <!--- Processar implica visualizar para o mesmo papel. --->
            <cfset VARIABLES.accountAccessViewPermissionId = 0/>
            <cfset VARIABLES.accountAccessProcessPermissionId = 0/>
            <cfloop query="qBusinessAccountAccessCatalogSave">
                <cfif qBusinessAccountAccessCatalogSave.codigo EQ "result_imports.view">
                    <cfset VARIABLES.accountAccessViewPermissionId = qBusinessAccountAccessCatalogSave.id_permissao/>
                <cfelseif qBusinessAccountAccessCatalogSave.codigo EQ "result_imports.process">
                    <cfset VARIABLES.accountAccessProcessPermissionId = qBusinessAccountAccessCatalogSave.id_permissao/>
                </cfif>
            </cfloop>

            <cfloop list="#VARIABLES.accountUserPapelList#" item="accountAccessRole">
                <cfif VARIABLES.accountAccessViewPermissionId GT 0
                    AND VARIABLES.accountAccessProcessPermissionId GT 0
                    AND structKeyExists(FORM, "permission_#VARIABLES.accountAccessProcessPermissionId#_#accountAccessRole#")>
                    <cfset FORM["permission_#VARIABLES.accountAccessViewPermissionId#_#accountAccessRole#"] = "1"/>
                </cfif>
            </cfloop>

            <cftransaction>
                <cfquery>
                    DELETE FROM public.tb_conta_permissoes
                    WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountAccessAccountId#"/>
                </cfquery>

                <cfloop query="qBusinessAccountAccessCatalogSave">
                    <cfloop list="#VARIABLES.accountUserPapelList#" item="accountAccessRole">
                        <cfif structKeyExists(FORM, "permission_#qBusinessAccountAccessCatalogSave.id_permissao#_#accountAccessRole#")>
                            <cfquery>
                                INSERT INTO public.tb_conta_permissoes
                                (
                                    id_conta,
                                    id_permissao,
                                    papel,
                                    ativo,
                                    usuario_concessao
                                )
                                VALUES
                                (
                                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountAccessAccountId#"/>,
                                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#qBusinessAccountAccessCatalogSave.id_permissao#"/>,
                                    CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#accountAccessRole#"/> AS papel_usuario_conta),
                                    true,
                                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#qPerfil.id#"/>
                                )
                            </cfquery>
                        </cfif>
                    </cfloop>
                </cfloop>
            </cftransaction>

            <cflocation addtoken="false" url="./?conta_id=#VARIABLES.accountAccessAccountId#&tab=acessos&sucesso=acessos##conta-gerenciamento"/>
            <cfcatch type="any">
                <cfset VARIABLES.accountsAccessSaveErrorMessage = "Nao foi possivel salvar as permissoes. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    <cfelse>
        <cfset VARIABLES.accountsAccessSaveErrorMessage = arrayToList(VARIABLES.accountAccessErrors, " ")/>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountAccessTablesReady
    AND isDefined("FORM.account_integration_action")
    AND FORM.account_integration_action EQ "salvar">

    <cfset VARIABLES.accountIntegrationAccountId = isDefined("FORM.id_conta") ? trim(FORM.id_conta) : ""/>
    <cfset VARIABLES.accountIntegrationClientId = isDefined("FORM.client_id") ? lCase(trim(FORM.client_id)) : ""/>
    <cfset VARIABLES.accountIntegrationTimerCode = isDefined("FORM.cod_timer") ? lCase(trim(FORM.cod_timer)) : ""/>
    <cfset VARIABLES.accountIntegrationExternalAccountId = isDefined("FORM.external_account_id") ? trim(FORM.external_account_id) : ""/>
    <cfset VARIABLES.accountIntegrationAllExternal = isDefined("FORM.abrange_contas_externas") AND FORM.abrange_contas_externas EQ "1"/>
    <cfset VARIABLES.accountIntegrationCsrf = isDefined("FORM.business_account_access_csrf") ? trim(FORM.business_account_access_csrf) : ""/>
    <cfset VARIABLES.accountIntegrationErrors = []/>

    <cfif NOT VARIABLES.businessAccountsCanAdminAll>
        <cfset arrayAppend(VARIABLES.accountIntegrationErrors, "Apenas administradores internos podem alterar integracoes da conta.")/>
    </cfif>
    <cfif NOT len(VARIABLES.accountIntegrationAccountId) OR NOT isNumeric(VARIABLES.accountIntegrationAccountId)>
        <cfset arrayAppend(VARIABLES.accountIntegrationErrors, "Conta invalida para a integracao.")/>
    </cfif>
    <cfif NOT reFind("^[a-z0-9][a-z0-9_-]{0,127}$", VARIABLES.accountIntegrationClientId)>
        <cfset arrayAppend(VARIABLES.accountIntegrationErrors, "Informe um client_id valido.")/>
    </cfif>
    <cfif NOT reFind("^[a-z0-9][a-z0-9_-]{0,63}$", VARIABLES.accountIntegrationTimerCode)>
        <cfset arrayAppend(VARIABLES.accountIntegrationErrors, "Informe um cod_timer valido.")/>
    </cfif>
    <cfif len(VARIABLES.accountIntegrationExternalAccountId) GT 128>
        <cfset arrayAppend(VARIABLES.accountIntegrationErrors, "O external_account_id aceita ate 128 caracteres.")/>
    </cfif>
    <cfif VARIABLES.accountIntegrationAllExternal>
        <cfset VARIABLES.accountIntegrationExternalAccountId = ""/>
    </cfif>
    <cfif NOT len(VARIABLES.accountIntegrationCsrf)
        OR NOT isDefined("VARIABLES.businessAccountContextCsrf")
        OR compare(VARIABLES.accountIntegrationCsrf, VARIABLES.businessAccountContextCsrf) NEQ 0>
        <cfset arrayAppend(VARIABLES.accountIntegrationErrors, "A sessao de seguranca expirou. Recarregue a pagina.")/>
    </cfif>

    <cfif NOT arrayLen(VARIABLES.accountIntegrationErrors)>
        <cftry>
            <cfquery name="qBusinessAccountIntegrationDuplicate">
                SELECT integration.id_conta_integracao_resultado,
                       integration.id_conta,
                       account.nome_conta
                FROM public.tb_conta_integracoes_resultados integration
                INNER JOIN public.tb_contas account ON account.id_conta = integration.id_conta
                WHERE lower(trim(integration.client_id)) = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountIntegrationClientId#"/>
                  AND lower(trim(integration.cod_timer)) = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountIntegrationTimerCode#"/>
                  AND coalesce(trim(integration.external_account_id), '') = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountIntegrationExternalAccountId#"/>
                  AND integration.abrange_contas_externas = <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.accountIntegrationAllExternal#"/>
                  AND integration.ativo = true
                LIMIT 1
            </cfquery>

            <cfif qBusinessAccountIntegrationDuplicate.recordcount>
                <cfif qBusinessAccountIntegrationDuplicate.id_conta EQ VARIABLES.accountIntegrationAccountId>
                    <cfset VARIABLES.accountIntegrationErrors = ["Esta integracao ja esta cadastrada para a conta."]/>
                <cfelse>
                    <cfset VARIABLES.accountIntegrationErrors = ["Este escopo ja esta vinculado a conta " & qBusinessAccountIntegrationDuplicate.nome_conta & "."]/>
                </cfif>
            <cfelse>
                <cfquery>
                    INSERT INTO public.tb_conta_integracoes_resultados
                    (
                        id_conta,
                        client_id,
                        cod_timer,
                        external_account_id,
                        abrange_contas_externas,
                        ativo,
                        usuario_cadastro
                    )
                    VALUES
                    (
                        <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountIntegrationAccountId#"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountIntegrationClientId#" maxlength="128"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountIntegrationTimerCode#" maxlength="64"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.accountIntegrationExternalAccountId#" maxlength="128" null="#NOT len(VARIABLES.accountIntegrationExternalAccountId)#"/>,
                        <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.accountIntegrationAllExternal#"/>,
                        true,
                        <cfqueryparam cfsqltype="cf_sql_bigint" value="#qPerfil.id#"/>
                    )
                </cfquery>

                <cflocation addtoken="false" url="./?conta_id=#VARIABLES.accountIntegrationAccountId#&tab=acessos&sucesso=integracao##conta-gerenciamento"/>
            </cfif>

            <cfcatch type="any">
                <cfset VARIABLES.accountsAccessSaveErrorMessage = "Nao foi possivel salvar a integracao. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    </cfif>

    <cfif arrayLen(VARIABLES.accountIntegrationErrors)>
        <cfset VARIABLES.accountsAccessSaveErrorMessage = arrayToList(VARIABLES.accountIntegrationErrors, " ")/>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountAccessTablesReady
    AND isDefined("FORM.account_integration_action")
    AND FORM.account_integration_action EQ "remover">

    <cfset VARIABLES.accountIntegrationRemoveAccountId = isDefined("FORM.id_conta") ? trim(FORM.id_conta) : ""/>
    <cfset VARIABLES.accountIntegrationRemoveId = isDefined("FORM.id_conta_integracao_resultado") ? trim(FORM.id_conta_integracao_resultado) : ""/>
    <cfset VARIABLES.accountIntegrationRemoveCsrf = isDefined("FORM.business_account_access_csrf") ? trim(FORM.business_account_access_csrf) : ""/>

    <cfif NOT VARIABLES.businessAccountsCanAdminAll>
        <cfset VARIABLES.accountsAccessSaveErrorMessage = "Apenas administradores internos podem remover integracoes."/>
    <cfelseif NOT isNumeric(VARIABLES.accountIntegrationRemoveAccountId) OR NOT isNumeric(VARIABLES.accountIntegrationRemoveId)>
        <cfset VARIABLES.accountsAccessSaveErrorMessage = "Integracao invalida."/>
    <cfelseif NOT len(VARIABLES.accountIntegrationRemoveCsrf)
        OR NOT isDefined("VARIABLES.businessAccountContextCsrf")
        OR compare(VARIABLES.accountIntegrationRemoveCsrf, VARIABLES.businessAccountContextCsrf) NEQ 0>
        <cfset VARIABLES.accountsAccessSaveErrorMessage = "A sessao de seguranca expirou. Recarregue a pagina."/>
    <cfelse>
        <cftry>
            <cfquery>
                DELETE FROM public.tb_conta_integracoes_resultados
                WHERE id_conta_integracao_resultado = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountIntegrationRemoveId#"/>
                  AND id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountIntegrationRemoveAccountId#"/>
            </cfquery>
            <cflocation addtoken="false" url="./?conta_id=#VARIABLES.accountIntegrationRemoveAccountId#&tab=acessos&sucesso=integracao_removida##conta-gerenciamento"/>
            <cfcatch type="any">
                <cfset VARIABLES.accountsAccessSaveErrorMessage = "Nao foi possivel remover a integracao. " & cfcatch.message/>
            </cfcatch>
        </cftry>
    </cfif>
</cfif>

<cfif len(trim(URL.conta_id)) AND isNumeric(URL.conta_id)>
    <cfset VARIABLES.accountsEditId = trim(URL.conta_id)/>
<cfelseif isDefined("FORM.account_action")
    AND FORM.account_action EQ "salvar"
    AND isDefined("FORM.id_conta")
    AND len(trim(FORM.id_conta))
    AND isNumeric(FORM.id_conta)>
    <cfset VARIABLES.accountsEditId = trim(FORM.id_conta)/>
<cfelseif isDefined("FORM.account_event_action")
    AND FORM.account_event_action EQ "salvar"
    AND isDefined("FORM.id_conta")
    AND len(trim(FORM.id_conta))
    AND isNumeric(FORM.id_conta)>
    <cfset VARIABLES.accountsEditId = trim(FORM.id_conta)/>
<cfelseif isDefined("FORM.account_voucher_action")
    AND FORM.account_voucher_action EQ "salvar"
    AND isDefined("FORM.id_conta")
    AND len(trim(FORM.id_conta))
    AND isNumeric(FORM.id_conta)>
    <cfset VARIABLES.accountsEditId = trim(FORM.id_conta)/>
<cfelseif (isDefined("FORM.account_access_action") OR isDefined("FORM.account_integration_action"))
    AND isDefined("FORM.id_conta")
    AND len(trim(FORM.id_conta))
    AND isNumeric(FORM.id_conta)>
    <cfset VARIABLES.accountsEditId = trim(FORM.id_conta)/>
</cfif>

<cfif VARIABLES.businessAccountsTablesReady
    AND NOT VARIABLES.businessAccountsCanAdminAll
    AND VARIABLES.businessAccountsScopedAccountIds NEQ "0">
    <cfset VARIABLES.accountsDefaultScopedAccountId = listFirst(VARIABLES.businessAccountsScopedAccountIds)/>
    <cfif NOT len(VARIABLES.accountsEditId)>
        <cfset VARIABLES.accountsEditId = VARIABLES.accountsDefaultScopedAccountId/>
    <cfelseif NOT ListFind(VARIABLES.businessAccountsScopedAccountIds, VARIABLES.accountsEditId)>
        <cflocation addtoken="false" url="./?conta_id=#VARIABLES.accountsDefaultScopedAccountId###conta-gerenciamento"/>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountsTablesReady>
    <cfquery name="qBusinessAccountStats">
        SELECT count(*) AS total_contas,
               count(*) FILTER (WHERE status = 'ATIVA'::status_conta) AS total_ativas,
               count(*) FILTER (WHERE status = 'PENDENTE'::status_conta) AS total_pendentes,
               (
                   SELECT count(DISTINCT id_usuario)
                   FROM tb_conta_usuarios
                   <cfif NOT VARIABLES.businessAccountsCanAdminAll>
                       WHERE id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
                   </cfif>
               ) AS total_usuarios,
               (
                   SELECT count(DISTINCT id_evento)
                   FROM tb_conta_eventos
                   WHERE status = 'ATIVO'::status_conta_evento
                   <cfif NOT VARIABLES.businessAccountsCanAdminAll>
                       AND id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
                   </cfif>
               ) AS total_eventos
        FROM tb_contas
        WHERE 1 = 1
        <cfif NOT VARIABLES.businessAccountsCanAdminAll>
            AND id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
        </cfif>
    </cfquery>

    <cfset VARIABLES.accountsTotal = val(qBusinessAccountStats.total_contas)/>
    <cfset VARIABLES.accountsActiveTotal = val(qBusinessAccountStats.total_ativas)/>
    <cfset VARIABLES.accountsPendingTotal = val(qBusinessAccountStats.total_pendentes)/>
    <cfset VARIABLES.accountsLinkedUsersTotal = val(qBusinessAccountStats.total_usuarios)/>
    <cfset VARIABLES.accountsLinkedEventsTotal = val(qBusinessAccountStats.total_eventos)/>

    <cfquery name="qBusinessAccountCount">
        SELECT count(*) AS total_contas
        FROM tb_contas tc
        WHERE 1 = 1
        <cfif NOT VARIABLES.businessAccountsCanAdminAll>
            AND tc.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
        </cfif>
        <cfif len(VARIABLES.accountSearchTerm)>
            AND (
                unaccent(upper(coalesce(tc.nome_conta, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountSearchTerm#%"/>))
                OR unaccent(upper(coalesce(tc.nome_titular, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountSearchTerm#%"/>))
                OR unaccent(upper(coalesce(tc.email_principal, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountSearchTerm#%"/>))
                <cfif len(VARIABLES.accountSearchDocument)>
                    OR tc.documento LIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountSearchDocument#%"/>
                </cfif>
            )
        </cfif>
    </cfquery>

    <cfset VARIABLES.accountsFilteredTotal = val(qBusinessAccountCount.total_contas)/>
    <cfset VARIABLES.accountsTotalPages = max(1, ceiling(VARIABLES.accountsFilteredTotal / VARIABLES.accountsPerPage))/>

    <cfquery name="qBusinessAccountList">
        SELECT tc.id_conta,
               tc.nome_conta,
               tc.tipo_titular::text AS tipo_titular,
               tc.documento,
               tc.nome_titular,
               tc.email_principal,
               tc.telefone_principal,
               tc.status::text AS status,
               tc.data_criacao,
               tc.data_atualizacao,
               coalesce(users_count.total_usuarios, 0) AS total_usuarios,
               coalesce(users_count.usuarios_ativos, 0) AS usuarios_ativos,
               coalesce(events_count.total_eventos, 0) AS total_eventos,
               coalesce(events_count.eventos_ativos, 0) AS eventos_ativos
        FROM tb_contas tc
        LEFT JOIN (
            SELECT id_conta,
                   count(*) AS total_usuarios,
                   count(*) FILTER (WHERE status = 'ATIVO'::status_usuario_conta) AS usuarios_ativos
            FROM tb_conta_usuarios
            GROUP BY id_conta
        ) users_count ON users_count.id_conta = tc.id_conta
        LEFT JOIN (
            SELECT id_conta,
                   count(*) AS total_eventos,
                   count(*) FILTER (WHERE status = 'ATIVO'::status_conta_evento) AS eventos_ativos
            FROM tb_conta_eventos
            GROUP BY id_conta
        ) events_count ON events_count.id_conta = tc.id_conta
        WHERE 1 = 1
        <cfif NOT VARIABLES.businessAccountsCanAdminAll>
            AND tc.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
        </cfif>
        <cfif len(VARIABLES.accountSearchTerm)>
            AND (
                unaccent(upper(coalesce(tc.nome_conta, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountSearchTerm#%"/>))
                OR unaccent(upper(coalesce(tc.nome_titular, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountSearchTerm#%"/>))
                OR unaccent(upper(coalesce(tc.email_principal, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountSearchTerm#%"/>))
                <cfif len(VARIABLES.accountSearchDocument)>
                    OR tc.documento LIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountSearchDocument#%"/>
                </cfif>
            )
        </cfif>
        ORDER BY tc.data_atualizacao DESC, tc.nome_conta
        LIMIT <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.accountsPerPage#"/>
        OFFSET <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.accountsOffset#"/>
    </cfquery>

    <cfif len(VARIABLES.accountsEditId)>
        <cfquery name="qBusinessAccountEdit">
            SELECT tc.id_conta,
                   tc.nome_conta,
                   tc.tipo_titular::text AS tipo_titular,
                   tc.documento,
                   tc.nome_titular,
                   tc.email_principal,
                   tc.telefone_principal,
                   tc.status::text AS status,
                   tc.data_criacao,
                   tc.data_atualizacao,
                   coalesce(users_count.total_usuarios, 0) AS total_usuarios,
                   coalesce(users_count.usuarios_ativos, 0) AS usuarios_ativos,
                   coalesce(events_count.total_eventos, 0) AS total_eventos,
                   coalesce(events_count.eventos_ativos, 0) AS eventos_ativos
            FROM tb_contas tc
            LEFT JOIN (
                SELECT id_conta,
                       count(*) AS total_usuarios,
                       count(*) FILTER (WHERE status = 'ATIVO'::status_usuario_conta) AS usuarios_ativos
                FROM tb_conta_usuarios
                GROUP BY id_conta
            ) users_count ON users_count.id_conta = tc.id_conta
            LEFT JOIN (
                SELECT id_conta,
                       count(*) AS total_eventos,
                       count(*) FILTER (WHERE status = 'ATIVO'::status_conta_evento) AS eventos_ativos
                FROM tb_conta_eventos
                GROUP BY id_conta
            ) events_count ON events_count.id_conta = tc.id_conta
            WHERE tc.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountsEditId#"/>
            <cfif NOT VARIABLES.businessAccountsCanAdminAll>
                AND tc.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
            </cfif>
            LIMIT 1
        </cfquery>

        <cfif qBusinessAccountEdit.recordcount>
            <cfquery name="qBusinessAccountUsers">
                SELECT cu.id_conta_usuario,
                       cu.id_conta,
                       cu.id_usuario,
                       cu.papel::text AS papel,
                       cu.status::text AS status,
                       cu.data_convite,
                       cu.data_aceite,
                       cu.data_criacao,
                       cu.data_atualizacao,
                       usr.name,
                       usr.email,
                       coalesce(usr.is_admin, false) AS is_admin,
                       coalesce(usr.is_partner, false) AS is_partner
                FROM tb_conta_usuarios cu
                INNER JOIN tb_usuarios usr ON usr.id = cu.id_usuario
                WHERE cu.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qBusinessAccountEdit.id_conta#"/>
                ORDER BY CASE cu.papel
                    WHEN 'OWNER'::papel_usuario_conta THEN 1
                    WHEN 'ADMIN'::papel_usuario_conta THEN 2
                    WHEN 'OPERADOR'::papel_usuario_conta THEN 3
                    WHEN 'MEDICO'::papel_usuario_conta THEN 4
                    ELSE 5
                END,
                usr.name,
                usr.email
            </cfquery>

            <cfif VARIABLES.businessAccountsCanManageUsers AND len(trim(URL.user_busca))>
                <cfset VARIABLES.accountUserSearchTerm = trim(URL.user_busca)/>
                <cfquery name="qBusinessAccountUserSearch">
                    SELECT usr.id,
                           usr.name,
                           usr.email,
                           coalesce(usr.is_admin, false) AS is_admin,
                           coalesce(usr.is_partner, false) AS is_partner,
                           cu.papel::text AS papel,
                           cu.status::text AS status
                    FROM tb_usuarios usr
                    LEFT JOIN tb_conta_usuarios cu
                        ON cu.id_usuario = usr.id
                       AND cu.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qBusinessAccountEdit.id_conta#"/>
                    WHERE
                        <cfif isNumeric(VARIABLES.accountUserSearchTerm)>
                            usr.id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.accountUserSearchTerm#"/>
                            OR
                        </cfif>
                        unaccent(upper(coalesce(usr.name, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountUserSearchTerm#%"/>))
                        OR unaccent(upper(coalesce(usr.email, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountUserSearchTerm#%"/>))
                    ORDER BY usr.name, usr.email
                    LIMIT 50
                </cfquery>
            </cfif>

            <cfif VARIABLES.businessAccountsCanAdminAll AND VARIABLES.businessAccountAccessTablesReady>
                <cfquery name="qBusinessAccountPermissionCatalog">
                    SELECT id_permissao, codigo, descricao
                    FROM public.tb_business_permissoes
                    WHERE ativo = true
                    ORDER BY codigo
                </cfquery>

                <cfquery name="qBusinessAccountPermissionGrants">
                    SELECT grant_account.id_permissao,
                           perm.codigo,
                           grant_account.papel::text AS papel
                    FROM public.tb_conta_permissoes grant_account
                    INNER JOIN public.tb_business_permissoes perm
                        ON perm.id_permissao = grant_account.id_permissao
                    WHERE grant_account.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qBusinessAccountEdit.id_conta#"/>
                      AND grant_account.ativo = true
                    ORDER BY perm.codigo, grant_account.papel
                </cfquery>

                <cfquery name="qBusinessAccountResultIntegrations">
                    SELECT id_conta_integracao_resultado,
                           id_conta,
                           client_id,
                           cod_timer,
                           external_account_id,
                           abrange_contas_externas,
                           ativo,
                           data_criacao,
                           data_atualizacao
                    FROM public.tb_conta_integracoes_resultados
                    WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qBusinessAccountEdit.id_conta#"/>
                    ORDER BY ativo DESC, client_id, cod_timer, external_account_id NULLS FIRST
                </cfquery>
            </cfif>

            <cfquery name="qBusinessAccountEvents">
                SELECT ce.id_conta_evento,
                       ce.id_conta,
                       ce.id_evento,
                       ce.status::text AS status,
                       ce.data_criacao,
                       ce.data_atualizacao,
                       evt.nome_evento,
                       evt.tag,
                       evt.data_inicial,
                       evt.data_final,
                       evt.cidade,
                       evt.estado
                FROM tb_conta_eventos ce
                INNER JOIN tb_evento_corridas evt ON evt.id_evento = ce.id_evento
                WHERE ce.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qBusinessAccountEdit.id_conta#"/>
                ORDER BY CASE ce.status
                    WHEN 'ATIVO'::status_conta_evento THEN 1
                    WHEN 'PENDENTE'::status_conta_evento THEN 2
                    ELSE 3
                END,
                evt.data_final DESC NULLS LAST,
                evt.nome_evento
            </cfquery>

            <cfif VARIABLES.businessAccountVoucherColumnsReady>
                <cfquery name="qBusinessAccountVouchers" datasource="runnerhub">
                    SELECT vou.id_ad_voucher,
                           vou.codigo,
                           coalesce(vou.credito, 0) AS credito,
                           coalesce(vou.credito_disponivel, vou.credito, 0) AS credito_disponivel,
                           vou.status,
                           vou.data_criacao,
                           vou.data_expiracao,
                           vou.data_resgate,
                           vou.papel_resgate::text AS papel_resgate,
                           vou.observacao,
                           vou.id_usuario_resgate,
                           usr.name AS usuario_resgate_nome,
                           usr.email AS usuario_resgate_email
                    FROM ads.tb_ad_vouchers vou
                    LEFT JOIN tb_usuarios usr ON usr.id = vou.id_usuario_resgate
                    WHERE vou.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qBusinessAccountEdit.id_conta#"/>
                    ORDER BY CASE vou.status
                        WHEN 1 THEN 1
                        WHEN 2 THEN 2
                        ELSE 3
                    END,
                    vou.data_criacao DESC,
                    vou.id_ad_voucher DESC
                </cfquery>
            </cfif>

            <cfif VARIABLES.businessAccountsCanManageEvents AND len(trim(URL.evento_busca))>
                <cfset VARIABLES.accountEventSearchTerm = trim(URL.evento_busca)/>
                <cfquery name="qBusinessAccountEventSearch">
                    SELECT evt.id_evento,
                           evt.nome_evento,
                           evt.tag,
                           evt.data_inicial,
                           evt.data_final,
                           evt.cidade,
                           evt.estado,
                           ce.status::text AS status
                    FROM tb_evento_corridas evt
                    LEFT JOIN tb_conta_eventos ce
                        ON ce.id_evento = evt.id_evento
                       AND ce.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qBusinessAccountEdit.id_conta#"/>
                    WHERE evt.ativo = true
                      AND (
                        <cfif isNumeric(VARIABLES.accountEventSearchTerm)>
                            evt.id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.accountEventSearchTerm#"/>
                            OR
                        </cfif>
                        unaccent(upper(coalesce(evt.nome_evento, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountEventSearchTerm#%"/>))
                        OR unaccent(upper(coalesce(evt.tag, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountEventSearchTerm#%"/>))
                        OR unaccent(upper(coalesce(evt.cidade, ''))) LIKE unaccent(upper(<cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.accountEventSearchTerm#%"/>))
                      )
                    ORDER BY evt.data_final DESC NULLS LAST, evt.nome_evento
                    LIMIT 50
                </cfquery>
            </cfif>
        </cfif>
    </cfif>
</cfif>

<cfif VARIABLES.businessAccountsTablesReady
    AND VARIABLES.businessAccountRegistrationTableReady
    AND VARIABLES.businessAccountsCanReviewExistingRequests>
    <cfif VARIABLES.businessAccountsCanAdminAll>
        <cfquery name="qBusinessAccountRegistrationAccountOptions">
            SELECT id_conta,
                   nome_conta,
                   documento,
                   status::text AS status
            FROM tb_contas
            WHERE status = 'ATIVA'::status_conta
            ORDER BY nome_conta
            LIMIT 250
        </cfquery>
    </cfif>

    <cfquery name="qBusinessAccountRegistrationStats">
        SELECT count(*) AS total_solicitacoes,
               count(*) FILTER (WHERE sol.status = 'PENDENTE'::status_conta_cadastro_solicitacao) AS total_pendentes
        FROM tb_conta_cadastro_solicitacoes sol
        <cfif NOT VARIABLES.businessAccountsCanAdminAll>
            INNER JOIN tb_contas cont ON cont.id_conta = sol.id_conta
            WHERE sol.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
              AND cont.status = 'ATIVA'::status_conta
        </cfif>
    </cfquery>

    <cfset VARIABLES.accountsRegistrationTotal = val(qBusinessAccountRegistrationStats.total_solicitacoes)/>
    <cfset VARIABLES.accountsRegistrationPendingTotal = val(qBusinessAccountRegistrationStats.total_pendentes)/>

    <cfquery name="qBusinessAccountRegistrationRequests" datasource="runnerhub">
        SELECT sol.id_solicitacao,
               sol.nome_empresa,
               sol.tipo_titular::text AS tipo_titular,
               sol.documento,
               sol.nome_responsavel,
               sol.email_responsavel,
               sol.telefone_responsavel,
               sol.site,
               sol.cidade,
               sol.estado,
               sol.tipo_prestador,
               sol.mensagem,
               sol.id_usuario,
               sol.id_conta,
               sol.status::text AS status,
               cont.status::text AS status_conta,
               sol.data_criacao,
               cont.nome_conta,
               usr.name AS usuario_nome,
               <cfif VARIABLES.businessAccountVoucherColumnsReady>
                   sol.id_ad_voucher,
                   sol.voucher_codigo,
                   vou.credito AS voucher_credito,
                   vou.status AS voucher_status,
                   vou.id_conta AS voucher_conta_id
               <cfelse>
                   NULL::integer AS id_ad_voucher,
                   NULL::varchar AS voucher_codigo,
                   NULL::numeric AS voucher_credito,
                   NULL::integer AS voucher_status,
                   NULL::bigint AS voucher_conta_id
               </cfif>
        FROM tb_conta_cadastro_solicitacoes sol
        LEFT JOIN tb_contas cont ON cont.id_conta = sol.id_conta
        LEFT JOIN tb_usuarios usr ON usr.id = sol.id_usuario
        <cfif VARIABLES.businessAccountVoucherColumnsReady>
            LEFT JOIN ads.tb_ad_vouchers vou ON vou.id_ad_voucher = sol.id_ad_voucher
        </cfif>
        WHERE sol.status = 'PENDENTE'::status_conta_cadastro_solicitacao
        <cfif structKeyExists(APPLICATION,"businessAccountDelegationEnabled") AND APPLICATION.businessAccountDelegationEnabled>
          AND sol.origem_gestora_id IS NULL
        </cfif>
        <cfif NOT VARIABLES.businessAccountsCanAdminAll>
          AND sol.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
          AND cont.status = 'ATIVA'::status_conta
        </cfif>
        ORDER BY sol.data_criacao ASC
        LIMIT 25
    </cfquery>
</cfif>
<cfinclude template="delegation_workspace_backend.cfm"/>

<cfif VARIABLES.businessAccountsTablesReady
    AND VARIABLES.businessMedicalAccessTableReady
    AND VARIABLES.businessAccountsCanReviewExistingRequests>
    <cfquery name="qBusinessMedicalAccessRequests" datasource="runnerhub">
        SELECT req.id_solicitacao,
               req.id_evento,
               req.id_conta,
               req.id_usuario_solicitante,
               req.papel_solicitado::text AS papel_solicitado,
               req.status,
               req.mensagem,
               req.data_criacao,
               cont.nome_conta,
               evt.nome_evento,
               usr.name AS usuario_nome,
               usr.email AS usuario_email
        FROM tb_evento_saude_acesso_solicitacoes req
        INNER JOIN tb_contas cont ON cont.id_conta = req.id_conta
        INNER JOIN tb_evento_corridas evt ON evt.id_evento = req.id_evento
        INNER JOIN tb_usuarios usr ON usr.id = req.id_usuario_solicitante
        WHERE req.status = 'PENDENTE'
        <cfif NOT VARIABLES.businessAccountsCanAdminAll>
            AND req.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountsScopedAccountIds#" list="true"/>)
        </cfif>
        ORDER BY req.data_criacao ASC
        LIMIT 50
    </cfquery>
    <cfset VARIABLES.accountsMedicalAccessPendingTotal = qBusinessMedicalAccessRequests.recordcount/>
</cfif>

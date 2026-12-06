<cfprocessingdirective pageencoding="utf-8"/>
<!--- Internal include. The request guard validates the session, POST fields and actor. --->
<cfif NOT structKeyExists(VARIABLES,"reviewActorId") OR NOT VARIABLES.businessAccountsCanReviewExistingRequests>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>

<cfset VARIABLES.accountRegistrationAction = trim(FORM.account_registration_action)/>
<cfset VARIABLES.accountRegistrationRequestId = trim(FORM.id_solicitacao)/>
<cfset VARIABLES.accountRegistrationErrors = []/>
<cfset VARIABLES.accountRegistrationRedirectUrl = ""/>
<cfinclude template="delegation_backend.cfm"/>
<cfif VARIABLES.accountRegistrationDelegationHandled>
    <cfif NOT arrayLen(VARIABLES.accountRegistrationErrors) AND len(VARIABLES.accountRegistrationRedirectUrl)>
        <cflocation addtoken="false" url="#VARIABLES.accountRegistrationRedirectUrl#"/>
    </cfif>
    <cfset VARIABLES.accountsRegistrationSaveErrorMessage = arrayToList(VARIABLES.accountRegistrationErrors, " ")/>
    <cfexit method="exittemplate"/>
</cfif>

<cfset registration = {
    approve = VARIABLES.accountRegistrationAction EQ "aprovar",
    selectedAccount = structKeyExists(FORM,"id_conta_existente") ? trim(FORM.id_conta_existente) : "",
    role = structKeyExists(FORM,"papel_solicitacao") ? uCase(trim(FORM.papel_solicitacao)) : "OPERADOR",
    note = structKeyExists(FORM,"observacao_revisor") ? trim(FORM.observacao_revisor) : "",
    provisional = false,
    existingAccess = false
}/>
<cftry>
    <cftransaction>
        <!--- Lock the request before checking its state or performing any side effects.
              Take a separate account lock so its status is fresh after a concurrent review. --->
        <cfquery name="qRegistration" datasource="runnerhub">
            SELECT * FROM tb_conta_cadastro_solicitacoes
            WHERE id_solicitacao = <cfqueryparam value="#VARIABLES.accountRegistrationRequestId#" cfsqltype="cf_sql_bigint"/>
            FOR UPDATE
        </cfquery>
        <cfif NOT qRegistration.recordcount OR qRegistration.status NEQ "PENDENTE">
            <cfthrow type="RunPro.Review" message="Esta solicitação já foi revisada ou não está mais disponível. Atualize a página."/>
        </cfif>
        <!--- Recheck provenance after acquiring the lock, including older schemas. --->
        <cfif structKeyExists(FORM,"expectedVersion") OR structKeyExists(FORM,"capabilities")
            OR (listFindNoCase(qRegistration.columnList,"origem_gestora_id") AND len(qRegistration.origem_gestora_id[1] & ""))
            OR (listFindNoCase(qRegistration.columnList,"gestao_vinculo_id") AND len(qRegistration.gestao_vinculo_id[1] & ""))>
            <cfthrow type="RunPro.Review" message="Revise este cadastro na área de gestoras."/>
        </cfif>
        <cfset registration.sourceId = trim(qRegistration.id_conta[1] & "")/>
        <cfset registration.userId = trim(qRegistration.id_usuario[1] & "")/>
        <cfif NOT VARIABLES.businessAccountsCanAdminAll AND (
            NOT len(registration.sourceId)
            OR NOT listFind(VARIABLES.businessAccountsScopedAccountIds, registration.sourceId)
            OR len(registration.selectedAccount))>
            <cfthrow type="RunPro.Review" message="Seu acesso não permite revisar esta solicitação."/>
        </cfif>
        <cfif len(registration.sourceId)>
            <cfquery name="qReviewSource" datasource="runnerhub">
                SELECT status FROM tb_contas
                WHERE id_conta = <cfqueryparam value="#registration.sourceId#" cfsqltype="cf_sql_bigint"/>
                FOR NO KEY UPDATE
            </cfquery>
            <cfif NOT qReviewSource.recordcount OR NOT listFind("ATIVA,PENDENTE", qReviewSource.status[1])>
                <cfthrow type="RunPro.Review" message="A conta desta solicitação está indisponível. Confira o cadastro da conta."/>
            </cfif>
            <cfset registration.existingAccess = qReviewSource.status EQ "ATIVA"/>
            <cfset registration.provisional = qReviewSource.status EQ "PENDENTE"/>
        </cfif>

        <!--- An account owner can only decide access to that active account. --->
        <cfif NOT VARIABLES.businessAccountsCanAdminAll AND NOT registration.existingAccess>
            <cfthrow type="RunPro.Review" message="A análise de contas novas exige um administrador RunnerHub."/>
        </cfif>
        <cfquery name="qReviewAuthority" datasource="runnerhub">
            <cfif VARIABLES.businessAccountsCanAdminAll>
                SELECT id FROM tb_usuarios
                WHERE id = <cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_bigint"/>
                  AND is_admin = true
            <cfelse>
                SELECT id_usuario FROM tb_conta_usuarios
                WHERE id_conta = <cfqueryparam value="#registration.sourceId#" cfsqltype="cf_sql_bigint"/>
                  AND id_usuario = <cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_bigint"/>
                  AND status = 'ATIVO' AND papel = 'OWNER'
            </cfif>
            FOR SHARE
        </cfquery>
        <cfif NOT qReviewAuthority.recordcount>
            <cfthrow type="RunPro.Review" message="Sua permissão para revisar esta solicitação mudou. Reabra a gestão da conta."/>
        </cfif>
        <cfif registration.existingAccess AND len(registration.selectedAccount)>
            <cfthrow type="RunPro.Review" message="A solicitação já pertence a uma conta ativa. Atualize a página."/>
        </cfif>
        <cfif registration.provisional>
            <!--- Only the registration that owns the provisional workspace can activate or cancel it. --->
            <cfquery name="qProvisionalOwner" datasource="runnerhub">
                SELECT id_usuario FROM tb_conta_usuarios
                WHERE id_conta = <cfqueryparam value="#registration.sourceId#" cfsqltype="cf_sql_bigint"/>
                  AND id_usuario = <cfqueryparam value="#registration.userId#" cfsqltype="cf_sql_bigint" null="#NOT len(registration.userId)#"/>
                  AND papel = 'OWNER' AND status = 'ATIVO'
                FOR NO KEY UPDATE
            </cfquery>
            <cfif NOT qProvisionalOwner.recordcount>
                <cfthrow type="RunPro.Review" message="Confira o vínculo do responsável pela conta provisória antes de decidir."/>
            </cfif>
        </cfif>

        <cfif registration.approve>
            <cfif NOT listFind("ADMIN,OPERADOR,VISUALIZADOR", registration.role)>
                <cfthrow type="RunPro.Review" message="Selecione um perfil permitido para esta solicitação."/>
            </cfif>
            <cfset registration.targetId = registration.sourceId/>
            <cfif len(registration.selectedAccount) OR NOT len(registration.sourceId)>
                <cfquery name="qReviewTarget" datasource="runnerhub">
                    SELECT id_conta, status FROM tb_contas
                    <cfif len(registration.selectedAccount)>
                        WHERE id_conta = <cfqueryparam value="#registration.selectedAccount#" cfsqltype="cf_sql_bigint"/>
                    <cfelse>
                        WHERE documento = <cfqueryparam value="#qRegistration.documento#" cfsqltype="cf_sql_varchar" maxlength="20"/>
                    </cfif>
                    LIMIT 2 FOR NO KEY UPDATE
                </cfquery>
                <cfif qReviewTarget.recordcount EQ 1 AND qReviewTarget.status EQ "ATIVA">
                    <cfset registration.targetId = qReviewTarget.id_conta[1]/>
                <cfelseif len(registration.selectedAccount) OR qReviewTarget.recordcount>
                    <cfthrow type="RunPro.Review" message="Selecione uma conta ativa para associar a solicitação."/>
                <cfelse>
                    <!--- Older registrations can predate the provisional workspace. --->
                    <cfquery name="qReviewNewAccount" datasource="runnerhub">
                        INSERT INTO tb_contas (nome_conta, tipo_titular, documento, nome_titular, email_principal, telefone_principal, status)
                        VALUES (
                            <cfqueryparam value="#qRegistration.nome_empresa#" cfsqltype="cf_sql_varchar" maxlength="160"/>,
                            CAST(<cfqueryparam value="#qRegistration.tipo_titular#" cfsqltype="cf_sql_varchar"/> AS tipo_titular_conta),
                            <cfqueryparam value="#qRegistration.documento#" cfsqltype="cf_sql_varchar" maxlength="20"/>,
                            <cfqueryparam value="#qRegistration.nome_responsavel#" cfsqltype="cf_sql_varchar" maxlength="200"/>,
                            <cfqueryparam value="#qRegistration.email_responsavel#" cfsqltype="cf_sql_varchar" maxlength="255"/>,
                            <cfqueryparam value="#qRegistration.telefone_responsavel#" cfsqltype="cf_sql_varchar" maxlength="30" null="#NOT len(trim(qRegistration.telefone_responsavel))#"/>,
                            'ATIVA'
                        )
                        RETURNING id_conta
                    </cfquery>
                    <cfset registration.targetId = qReviewNewAccount.id_conta[1]/>
                    <cfset registration.role = "OWNER"/>
                </cfif>
            </cfif>

            <!--- Never transfer an authenticated request to a different user through email reuse. --->
            <cfset registration.email = lCase(trim(qRegistration.email_responsavel[1]))/>
            <cfquery name="qReviewUser" datasource="runnerhub">
                SELECT id FROM tb_usuarios
                WHERE lower(btrim(email)) = <cfqueryparam value="#registration.email#" cfsqltype="cf_sql_varchar"/>
                LIMIT 2 FOR SHARE
            </cfquery>
            <cfif NOT len(registration.userId) AND NOT qReviewUser.recordcount>
                <cfquery name="qReviewUser" datasource="runnerhub">
                    INSERT INTO tb_usuarios (name, email, password, verification_key, is_email_verified, optin_usuario,
                                             telefone_usuario, cidade, estado, is_partner, fonte_lead)
                    VALUES (
                        <cfqueryparam value="#uCase(qRegistration.nome_responsavel)#" cfsqltype="cf_sql_varchar" maxlength="256"/>,
                        <cfqueryparam value="#registration.email#" cfsqltype="cf_sql_varchar" maxlength="256"/>,
                        <cfqueryparam value="#hash(generateSecretKey('AES',256), 'SHA-256')#" cfsqltype="cf_sql_varchar"/>,
                        <cfqueryparam value="#hash(generateSecretKey('AES',256), 'SHA-256')#" cfsqltype="cf_sql_varchar"/>,
                        false, true,
                        <cfqueryparam value="#left(trim(qRegistration.telefone_responsavel),24)#" cfsqltype="cf_sql_varchar" null="#NOT len(trim(qRegistration.telefone_responsavel))#"/>,
                        <cfqueryparam value="#qRegistration.cidade#" cfsqltype="cf_sql_varchar" null="#NOT len(trim(qRegistration.cidade))#"/>,
                        <cfqueryparam value="#qRegistration.estado#" cfsqltype="cf_sql_varchar" maxlength="2" null="#NOT len(trim(qRegistration.estado))#"/>,
                        false, 'business_cadastro'
                    )
                    ON CONFLICT (email) DO NOTHING
                    RETURNING id
                </cfquery>
            </cfif>
            <cfif qReviewUser.recordcount NEQ 1 OR (len(registration.userId) AND compare(registration.userId,qReviewUser.id[1]) NEQ 0)>
                <cfthrow type="RunPro.Review" message="Confira a identidade e o e-mail de quem solicitou o acesso antes de aprovar."/>
            </cfif>
            <cfset registration.userId = qReviewUser.id[1]/>

            <cfif registration.provisional AND len(registration.selectedAccount)>
                <cfquery name="qReviewReassignment" datasource="runnerhub">
                    SELECT * FROM public.reassign_business_pending_registration(
                        CAST(<cfqueryparam value="#VARIABLES.accountRegistrationRequestId#" cfsqltype="cf_sql_bigint"/> AS bigint),
                        CAST(<cfqueryparam value="#registration.targetId#" cfsqltype="cf_sql_bigint"/> AS bigint),
                        CAST(<cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_integer"/> AS integer)
                    )
                </cfquery>
            </cfif>
            <cfif NOT registration.provisional OR len(registration.selectedAccount)>
                <cfquery name="qReviewMembership" datasource="runnerhub">
                    INSERT INTO tb_conta_usuarios (id_conta, id_usuario, papel, status, usuario_convite, data_convite, data_aceite)
                    VALUES (
                        <cfqueryparam value="#registration.targetId#" cfsqltype="cf_sql_bigint"/>,
                        <cfqueryparam value="#registration.userId#" cfsqltype="cf_sql_bigint"/>,
                        CAST(<cfqueryparam value="#registration.role#" cfsqltype="cf_sql_varchar"/> AS papel_usuario_conta),
                        'ATIVO',
                        <cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_bigint"/>,
                        now(), now()
                    )
                    ON CONFLICT (id_conta, id_usuario) DO NOTHING
                    RETURNING id_usuario
                </cfquery>
                <cfif NOT qReviewMembership.recordcount>
                    <cfthrow type="RunPro.Review" message="Esta pessoa já tem um vínculo com a conta. Confira o perfil e o status na lista da equipe."/>
                </cfif>
            </cfif>
        </cfif>

        <cfif registration.provisional AND (NOT registration.approve OR NOT len(registration.selectedAccount))>
            <cfquery name="qReviewAccountStatus" datasource="runnerhub">
                UPDATE tb_contas
                SET status = <cfif registration.approve>'ATIVA'<cfelse>'CANCELADA'</cfif>, data_atualizacao = now()
                WHERE id_conta = <cfqueryparam value="#registration.sourceId#" cfsqltype="cf_sql_bigint"/>
                  AND status = 'PENDENTE'
                RETURNING id_conta
            </cfquery>
            <cfif qReviewAccountStatus.recordcount NEQ 1>
                <cfthrow type="RunPro.Review" message="A conta provisória mudou. Atualize a página antes de decidir."/>
            </cfif>
            <cfif NOT registration.approve>
                <cfquery datasource="runnerhub">
                    UPDATE tb_conta_usuarios
                    SET status = 'INATIVO', data_atualizacao = now()
                    WHERE id_conta = <cfqueryparam value="#registration.sourceId#" cfsqltype="cf_sql_bigint"/>
                      AND id_usuario = <cfqueryparam value="#registration.userId#" cfsqltype="cf_sql_bigint"/>
                      AND status = 'ATIVO' AND papel = 'OWNER'
                </cfquery>
            </cfif>
        </cfif>

        <cfquery name="qReviewDecision" datasource="runnerhub">
            UPDATE tb_conta_cadastro_solicitacoes
            SET <cfif registration.approve>
                    status = 'APROVADA',
                    id_conta = <cfqueryparam value="#registration.targetId#" cfsqltype="cf_sql_bigint"/>,
                    id_usuario = <cfqueryparam value="#registration.userId#" cfsqltype="cf_sql_bigint"/>,
                <cfelse>
                    status = 'RECUSADA',
                </cfif>
                id_usuario_revisor = <cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_bigint"/>,
                observacao_revisor = <cfqueryparam value="#registration.note#" cfsqltype="cf_sql_longvarchar" null="#NOT len(registration.note)#"/>,
                data_revisao = now()
            WHERE id_solicitacao = <cfqueryparam value="#VARIABLES.accountRegistrationRequestId#" cfsqltype="cf_sql_bigint"/>
              AND status = 'PENDENTE'
            RETURNING id_solicitacao
        </cfquery>
        <cfif qReviewDecision.recordcount NEQ 1>
            <cfthrow type="RunPro.Review" message="Esta solicitação já foi revisada. Atualize a página."/>
        </cfif>

        <cfif registration.approve AND NOT registration.existingAccess>
            <cfquery name="qReviewVoucher" datasource="runnerhub">
                SELECT * FROM ads.apply_voucher_reservation(
                    CAST(<cfqueryparam value="#VARIABLES.accountRegistrationRequestId#" cfsqltype="cf_sql_bigint"/> AS bigint),
                    CAST(<cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_integer"/> AS integer)
                )
            </cfquery>
            <cfquery name="qReviewCampaigns" datasource="runnerhub">
                SELECT ads.refresh_campaign_review_prerequisites(
                    CAST(<cfqueryparam value="#registration.targetId#" cfsqltype="cf_sql_bigint"/> AS bigint),
                    NULL::integer,
                    CAST(<cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_integer"/> AS integer)
                )
            </cfquery>
        <cfelseif NOT registration.approve AND registration.provisional>
            <cfquery name="qReviewVoucher" datasource="runnerhub">
                SELECT * FROM ads.release_voucher_reservation(
                    CAST(<cfqueryparam value="#VARIABLES.accountRegistrationRequestId#" cfsqltype="cf_sql_bigint"/> AS bigint),
                    CAST(<cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_integer"/> AS integer),
                    'Conta recusada'::text
                )
            </cfquery>
            <cfquery name="qReviewCampaigns" datasource="runnerhub">
                SELECT ads.cancel_open_campaign_reviews(
                    CAST(<cfqueryparam value="#registration.sourceId#" cfsqltype="cf_sql_bigint"/> AS bigint),
                    CAST(<cfqueryparam value="#VARIABLES.reviewActorId#" cfsqltype="cf_sql_integer"/> AS integer),
                    'Conta recusada'::text
                )
            </cfquery>
        </cfif>
    </cftransaction>
    <cfcatch type="RunPro.Review">
        <cfset VARIABLES.accountsRegistrationSaveErrorMessage = cfcatch.message/>
    </cfcatch>
    <cfcatch type="any">
        <cflog file="application" type="error" text="RunPro registration_review request=#VARIABLES.accountRegistrationRequestId# action=#VARIABLES.accountRegistrationAction# type=#cfcatch.type#"/>
        <cfset VARIABLES.accountsRegistrationSaveErrorMessage = "Não foi possível concluir a decisão. Confira a solicitação e tente novamente."/>
    </cfcatch>
</cftry>
<cfif NOT len(VARIABLES.accountsRegistrationSaveErrorMessage)>
    <cfif registration.approve>
        <cflocation addtoken="false" url="./?conta_id=#registration.targetId#&sucesso=solicitacao_aprovada##conta-gerenciamento"/>
    <cfelse>
        <cflocation addtoken="false" url="./?sucesso=solicitacao_recusada"/>
    </cfif>
</cfif>

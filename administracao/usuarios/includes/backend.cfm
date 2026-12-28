<cfscript>
function userManagerBoolean(any value = "", boolean fallback = false) {
    if (isBoolean(arguments.value)) {
        return arguments.value;
    }

    if (isNull(arguments.value)) {
        return arguments.fallback;
    }

    return listFindNoCase("1,true,yes,on,sim", trim(arguments.value & "")) GT 0;
}

function userManagerFormValue(required string fieldName, string fallback = "") {
    return structKeyExists(FORM, arguments.fieldName) ? trim(FORM[arguments.fieldName] & "") : arguments.fallback;
}

function userManagerFormBoolean(required string fieldName, boolean fallback = false) {
    if (!structKeyExists(FORM, arguments.fieldName)) {
        return arguments.fallback;
    }

    return userManagerBoolean(FORM[arguments.fieldName], arguments.fallback);
}

function userManagerSlugify(required string value) {
    var slugValue = lCase(trim(arguments.value));

    slugValue = replaceList(slugValue, "à,á,â,ã,ä,é,è,ë,ê,í,ì,ï,î,ó,ò,õ,ö,ô,ú,ù,ü,û,ç", "a,a,a,a,a,e,e,e,e,i,i,i,i,o,o,o,o,o,u,u,u,u,c");
    slugValue = reReplace(slugValue, "[^a-z0-9]+", "-", "all");
    slugValue = reReplace(slugValue, "^-+|-+$", "", "all");

    return len(slugValue) ? slugValue : "atleta";
}

function userManagerPlaceholderEmail() {
    return "atleta-manual-" & left(lCase(replace(createUUID(), "-", "", "all")), 12) & "@temporario.roadrunners.invalid";
}

numeric function userManagerAudit(
    required string actionName,
    required numeric targetUserId,
    required numeric targetPageId,
    required struct beforeData,
    required struct afterData
) {
    if (!VARIABLES.userManagerSchemaReady) {
        return 0;
    }

    var audit = queryExecute(
        "INSERT INTO tb_usuarios_gestao_auditoria
            (id_usuario_alvo, id_pagina_alvo, id_usuario_autor, acao, dados_anteriores, dados_novos, endereco_ip, user_agent)
         VALUES
            (:target_user_id, :target_page_id, :actor_user_id, :action_name, cast(:before_json AS jsonb), cast(:after_json AS jsonb), :remote_ip, :user_agent)
         RETURNING id_auditoria",
        {
            target_user_id = { value = arguments.targetUserId GT 0 ? arguments.targetUserId : 0, cfsqltype = "cf_sql_integer", null = arguments.targetUserId LTE 0 },
            target_page_id = { value = arguments.targetPageId GT 0 ? arguments.targetPageId : 0, cfsqltype = "cf_sql_integer", null = arguments.targetPageId LTE 0 },
            actor_user_id = { value = VARIABLES.userManagerActorId, cfsqltype = "cf_sql_integer" },
            action_name = { value = left(arguments.actionName, 64), cfsqltype = "cf_sql_varchar" },
            before_json = { value = serializeJSON(arguments.beforeData), cfsqltype = "cf_sql_longvarchar" },
            after_json = { value = serializeJSON(arguments.afterData), cfsqltype = "cf_sql_longvarchar" },
            remote_ip = { value = left(structKeyExists(CGI, "remote_addr") ? CGI.remote_addr : "", 64), cfsqltype = "cf_sql_varchar" },
            user_agent = { value = left(structKeyExists(CGI, "http_user_agent") ? CGI.http_user_agent : "", 512), cfsqltype = "cf_sql_varchar" }
        }
    );
    return audit.id_auditoria[1];
}

function userManagerMutationAccess(required numeric targetUserId, boolean destructive = false, boolean allowDeleted = false, boolean lockTarget = false) {
    var result = { allowed = false, message = "Usuário não encontrado." };
    var targetQuery = queryExecute(
        "SELECT usr.id, usr.name, usr.email,
                coalesce(usr.is_admin, false) AS is_admin,
                coalesce(usr.is_dev, false) AS is_dev,
                coalesce(gest.excluido, false) AS gestao_excluido
         FROM tb_usuarios usr
         LEFT JOIN tb_usuarios_gestao gest ON gest.id_usuario = usr.id
         WHERE usr.id = :target_user_id" & (arguments.lockTarget ? " FOR UPDATE OF usr" : ""),
        { target_user_id = { value = arguments.targetUserId, cfsqltype = "cf_sql_integer" } }
    );

    if (!targetQuery.recordcount) {
        return result;
    }

    result.target = queryGetRow(targetQuery, 1);

    if (arguments.destructive && arguments.targetUserId EQ VARIABLES.userManagerActorId) {
        result.message = "Você não pode desativar ou excluir a própria conta por este painel.";
        return result;
    }

    if (!arguments.allowDeleted && userManagerBoolean(targetQuery.gestao_excluido)) {
        result.message = "Restaure a conta excluída antes de realizar esta operação.";
        return result;
    }

    result.allowed = true;
    result.message = "";
    return result;
}

struct function userManagerDeletionMailState(required numeric userId) {
    // Match both older single-row records and results linked to a specific attempt.
    var attempt = queryExecute(
        "WITH events AS (
             SELECT a.id_auditoria, a.data_criacao, a.acao,
                    coalesce(a.dados_novos->>'status', a.dados_novos->>'STATUS', '') AS status,
                    coalesce(a.dados_novos->>'tentativa_id', a.dados_novos->>'TENTATIVA_ID') AS attempt_id,
                    coalesce(a.dados_novos->>'message_id', a.dados_novos->>'MESSAGE_ID') AS message_id,
                    coalesce(a.dados_novos->>'resultado_id', a.dados_novos->>'RESULTADO_ID') AS result_id
             FROM tb_usuarios_gestao_auditoria a
             JOIN tb_usuarios_gestao g ON g.id_usuario = a.id_usuario_alvo
             WHERE g.id_usuario = :userId AND g.excluido AND a.data_criacao >= g.data_exclusao
               AND a.acao IN ('usuario_exclusao_email_tentativa', 'usuario_exclusao_email', 'usuario_exclusao_email_entrega')
         )
         SELECT coalesce(d.status, r.status, t.status) AS status,
                coalesce(r.id_auditoria,t.id_auditoria) AS receipt_id,
                coalesce(r.message_id,t.message_id,'') AS message_id,
                t.data_criacao < now() - interval '5 minutes' AS expired,
                coalesce(r.data_criacao,t.data_criacao) >= now() - interval '90 days' AS in_provider_window
         FROM events t
         LEFT JOIN events r ON r.acao='usuario_exclusao_email' AND r.attempt_id = cast(t.id_auditoria AS text)
         LEFT JOIN events d ON d.acao='usuario_exclusao_email_entrega' AND d.result_id = cast(coalesce(r.id_auditoria,t.id_auditoria) AS text)
         WHERE t.acao <> 'usuario_exclusao_email_entrega' AND t.attempt_id IS NULL
         ORDER BY (coalesce(d.status, r.status, t.status) IN ('aceito','entregue')) DESC, t.id_auditoria DESC, d.id_auditoria DESC
         LIMIT 1",
        {userId={value=arguments.userId, cfsqltype="cf_sql_integer"}}
    );
    return attempt.recordcount ? queryGetRow(attempt, 1) : {status="", expired=false};
}

boolean function userManagerCanRetryDeletionMail(required struct attempt) {
    return listFindNoCase("falhou,endereco_invalido,devolvido", arguments.attempt.status) GT 0
        || (arguments.attempt.status EQ "enviando" && userManagerBoolean(arguments.attempt.expired));
}

struct function userManagerRefreshDeletionMail(required numeric userId) {
    var attempt = userManagerDeletionMailState(arguments.userId);
    if (attempt.status NEQ "aceito" || !len(attempt.message_id) || !userManagerBoolean(attempt.in_provider_window)) return attempt;

    var delivery = new services.TransactionalMail().deliveryStatus(attempt.message_id);
    if (delivery EQ "pendente") return attempt;

    // Read the provider outside the lock. Record a terminal result only if the
    // same receipt is still current after acquiring the retry/restore lock.
    try {
        transaction {
            queryExecute("SELECT id FROM tb_usuarios WHERE id=:userId FOR UPDATE",
                {userId={value=arguments.userId, cfsqltype="cf_sql_integer"}});
            var current = userManagerDeletionMailState(arguments.userId);
            if (current.status EQ "aceito" && current.receipt_id EQ attempt.receipt_id) {
                userManagerAudit("usuario_exclusao_email_entrega", arguments.userId, 0, {},
                    {"status"=delivery, "resultado_id"=toString(attempt.receipt_id)});
            }
        }
    } catch (any auditUnavailable) {
        writeLog(file="application", type="error", text="Falha ao registrar a entrega do e-mail de exclusão para o usuário #arguments.userId# (#auditUnavailable.type#).");
        return attempt;
    }
    return userManagerDeletionMailState(arguments.userId);
}

struct function userManagerSendDeletionMail(required numeric attemptId, required numeric userId, required string email, boolean retry = false) {
    var address = trim(arguments.email);
    var outcome = {"status"="falhou", "reenvio"=arguments.retry};
    var feedback = {level="aviso", message="Conta excluída. Não foi possível confirmar o envio do e-mail."};
    if (isValid("email", address) && !reFind("[,;<>[:space:]]", address) && !reFindNoCase("[.]invalid$", address)) {
        try {
            var receipt = new services.TransactionalMail().send({
                to=address,
                subject="Road Runners | Confirmação de exclusão da conta",
                body="Sua conta Road Runners foi excluída. O perfil associado foi desativado e o acesso à conta foi bloqueado."
                    & chr(10) & chr(10) & "Se você não reconhece esta exclusão ou tem dúvidas, escreva para privacidade@runnerhub.run."
                    & chr(10) & chr(10) & "Equipe Road Runners",
                text=true
            });
            outcome.status = "aceito";
            outcome["message_id"] = receipt.messageId;
            feedback = {level="sucesso", message=arguments.retry ? "A confirmação de exclusão foi reenviada." : "Conta excluída. O e-mail de confirmação foi encaminhado para entrega."};
        } catch (any failure) {
            writeLog(file="application", type="error", text="Falha no e-mail de exclusão para o usuário #arguments.userId# (#failure.type#).");
        }
    } else {
        outcome.status = "endereco_invalido";
        feedback.message = "Conta excluída. Não há um e-mail válido cadastrado para enviar a confirmação.";
    }

    try {
        outcome["tentativa_id"] = toString(arguments.attemptId);
        userManagerAudit("usuario_exclusao_email", arguments.userId, 0, {}, outcome);
    } catch (any failure) {
        writeLog(file="application", type="error", text="Falha ao auditar o e-mail de exclusão para o usuário #arguments.userId# (#failure.type#).");
    }
    return feedback;
}
</cfscript>

<cfparam name="URL.pagina" default="1"/>
<cfparam name="URL.busca" default=""/>
<cfparam name="URL.status" default="ativos"/>
<cfparam name="URL.papel" default="todos"/>
<cfparam name="URL.user_id" default="0"/>
<cfparam name="URL.novo" default="0"/>
<cfparam name="URL.aba" default="conta"/>
<cfparam name="URL.feedback" default=""/>
<cfparam name="URL.mensagem" default=""/>
<cfparam name="URL.merge" default="0"/>
<cfparam name="URL.merge_manter" default="0"/>
<cfparam name="URL.merge_migrar" default="0"/>
<cfparam name="URL.busca_manter" default=""/>
<cfparam name="URL.busca_migrar" default=""/>

<cfset VARIABLES.userManagerActorId = val(qPerfil.id)/>
<cfset VARIABLES.userManagerActorIsAdmin = userManagerBoolean(qPerfil.is_admin)/>
<cfset VARIABLES.userManagerActorIsDev = userManagerBoolean(qPerfil.is_dev)/>
<cfset VARIABLES.userManagerActorCanManageAll = VARIABLES.userManagerActorIsAdmin OR VARIABLES.userManagerActorIsDev/>
<cfset VARIABLES.userManagerPage = max(1, val(URL.pagina))/>
<cfset VARIABLES.userManagerPerPage = 30/>
<cfset VARIABLES.userManagerOffset = (VARIABLES.userManagerPage - 1) * VARIABLES.userManagerPerPage/>
<cfset VARIABLES.userManagerSearch = trim(URL.busca & "")/>
<cfset VARIABLES.userManagerStatus = listFindNoCase("ativos,inativos,excluidos,todos", URL.status & "") ? lCase(URL.status) : "ativos"/>
<cfset VARIABLES.userManagerRole = listFindNoCase("todos,admin,dev,partner,com_strava,strava_reconectar,sem_pagina", URL.papel & "") ? lCase(URL.papel) : "todos"/>
<cfset VARIABLES.userManagerUserId = isValid("integer", URL.user_id) ? val(URL.user_id) : 0/>
<cfset VARIABLES.userManagerIsNew = userManagerBoolean(URL.novo)/>
<cfset VARIABLES.userManagerTab = listFindNoCase("conta,paginas,agendas,resultados,social,auditoria", URL.aba & "") ? lCase(URL.aba) : "conta"/>
<cfset VARIABLES.userManagerFeedback = trim(URL.feedback & "")/>
<cfset VARIABLES.userManagerMessage = trim(URL.mensagem & "")/>
<cfset VARIABLES.userManagerMergeMode = userManagerBoolean(URL.merge)/>
<cfset VARIABLES.userManagerMergeKeepId = val(URL.merge_manter)/>
<cfset VARIABLES.userManagerMergeSourceId = val(URL.merge_migrar)/>
<cfset VARIABLES.userManagerMergeKeepSearch = trim(URL.busca_manter & "")/>
<cfset VARIABLES.userManagerMergeSourceSearch = trim(URL.busca_migrar & "")/>

<cfquery name="qUserManagerSchema">
    SELECT
        to_regclass('public.tb_usuarios_gestao') IS NOT NULL AS has_user_state,
        to_regclass('public.tb_paginas_gestao') IS NOT NULL AS has_page_state,
        to_regclass('public.tb_usuarios_gestao_auditoria') IS NOT NULL AS has_audit,
        to_regclass('public.tb_agendas') IS NOT NULL AS has_agendas,
        to_regclass('public.tb_strava_batch_attempts') IS NOT NULL AS has_strava_batch,
        to_regprocedure('public.user_manager_merge_users(integer,integer,integer)') IS NOT NULL AS has_merge
</cfquery>
<cfset VARIABLES.userManagerSchemaReady = userManagerBoolean(qUserManagerSchema.has_user_state) AND userManagerBoolean(qUserManagerSchema.has_page_state) AND userManagerBoolean(qUserManagerSchema.has_audit)/>
<cfset VARIABLES.userManagerHasAgendas = userManagerBoolean(qUserManagerSchema.has_agendas)/>
<cfset VARIABLES.userManagerHasMerge = userManagerBoolean(qUserManagerSchema.has_merge)/>
<cfset VARIABLES.userManagerHasStravaBatch = userManagerBoolean(qUserManagerSchema.has_strava_batch)/>
<cfset VARIABLES.businessStravaHasBatchTable = VARIABLES.userManagerHasStravaBatch/>
<cfinclude template="../../../includes/backend/business_strava_status_sql.cfm"/>

<cfset VARIABLES.userManagerStravaAllowed = false/>
<cfset VARIABLES.userManagerStravaBatchAllowed = false/>
<cfset VARIABLES.userManagerListMode = VARIABLES.userManagerUserId EQ 0 AND NOT VARIABLES.userManagerIsNew AND NOT VARIABLES.userManagerMergeMode/>
<cfset VARIABLES.userManagerInactiveTab = VARIABLES.userManagerListMode AND URL.aba EQ "strava_inativos"/>
<cfset qUserManagerStravaChallenges = queryNew("tag,titulo")/>
<cfif (VARIABLES.userManagerUserId EQ 0 OR (VARIABLES.userManagerUserId GT 0 AND VARIABLES.userManagerTab EQ "conta"))
    AND NOT VARIABLES.userManagerIsNew AND NOT VARIABLES.userManagerMergeMode
    AND VARIABLES.userManagerActorCanManageAll AND VARIABLES.userManagerSchemaReady>
    <cfinclude template="../../../includes/backend/business_internal_privileges.cfm"/>
    <cfset VARIABLES.userManagerStravaBatchAllowed = VARIABLES.userManagerListMode AND VARIABLES.businessInternalPrivilegesAllowed AND VARIABLES.userManagerHasStravaBatch/>
    <cfset VARIABLES.userManagerStravaAllowed = NOT VARIABLES.userManagerListMode AND VARIABLES.businessInternalPrivilegesAllowed/>
    <cfif VARIABLES.userManagerStravaAllowed>
        <cfinclude template="strava_sync.cfm"/>
    </cfif>
</cfif>

<cfif NOT structKeyExists(SESSION, "businessUserManagerCsrf") OR !len(trim(SESSION.businessUserManagerCsrf & ""))>
    <cfset SESSION.businessUserManagerCsrf = hash(createUUID() & now() & VARIABLES.userManagerActorId, "SHA-256")/>
</cfif>
<cfset VARIABLES.userManagerCsrf = SESSION.businessUserManagerCsrf/>

<cfset VARIABLES.userManagerBatchRequest = userManagerFormValue("user_manager_action") EQ "desvincular_strava_lote"/>
<cfset VARIABLES.userManagerBatchPreview = userManagerFormValue("user_manager_action") EQ "preparar_strava_lote"/>
<cfif VARIABLES.userManagerInactiveTab OR VARIABLES.userManagerBatchRequest OR VARIABLES.userManagerBatchPreview>
    <cfsetting showdebugoutput="false"/>
    <cfheader name="Cache-Control" value="private, no-store"/>
    <cfif NOT VARIABLES.userManagerInactiveTab OR NOT VARIABLES.userManagerStravaBatchAllowed
        OR (CGI.request_method NEQ "GET" AND NOT VARIABLES.userManagerBatchRequest AND NOT VARIABLES.userManagerBatchPreview)>
        <cfheader statuscode="403"/><cfabort/>
    </cfif>
    <cfinclude template="strava_inativos.cfm"/>
    <cflock scope="session" type="exclusive" timeout="5">
        <cfif NOT structKeyExists(SESSION,"stravaBatchSigningSeed")>
            <cfset SESSION.stravaBatchSigningSeed = generateSecretKey("AES",256)/>
        </cfif>
        <cfset VARIABLES.siSigningKey = hmac("strava-batch:" & VARIABLES.userManagerActorId,SESSION.stravaBatchSigningSeed,"HmacSHA256")/>
    </cflock>
    <cfif VARIABLES.userManagerBatchRequest OR VARIABLES.userManagerBatchPreview>
        <cfif CGI.request_method NEQ "POST"
            OR compare(userManagerFormValue("user_manager_csrf"),VARIABLES.userManagerCsrf) NEQ 0
            OR NOT reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$",userManagerFormValue("batch_id"))>
            <cfheader statuscode="403"/><cfabort/>
        </cfif>
        <cftry>
            <cfset VARIABLES.siBatchContext = userManagerFormValue("strava_context")/>
            <cfset VARIABLES.siView = userManagerStravaReadView(VARIABLES.siBatchContext)/>
            <cfset VARIABLES.siPreviewKey = hmac("preview:" & userManagerFormValue("batch_id") & ":" & VARIABLES.siBatchContext,VARIABLES.siSigningKey,"HmacSHA256")/>
            <cfcatch type="any">
                <cfheader statuscode="403"/><cfabort/>
            </cfcatch>
        </cftry>
        <cfif VARIABLES.userManagerBatchPreview>
            <cfsetting requesttimeout="55"/>
            <cftry>
                <cfset VARIABLES.siPreview = userManagerStravaPreview(VARIABLES.siView,userManagerFormValue("strava_scope"),userManagerFormValue("strava_selection"))/>
                <cfcatch type="any">
                    <cfset VARIABLES.siPreview = {"status"="error","message"="Não foi possível verificar a seleção. Atualize a lista e tente novamente."}/>
                    <cflog file="application" type="warning" text="Falha ao preparar lote do Strava (#cfcatch.type#)."/>
                </cfcatch>
            </cftry>
            <cfcontent type="application/json; charset=utf-8" reset="true"/>
            <cfoutput>#serializeJSON(VARIABLES.siPreview)#</cfoutput><cfabort/>
        </cfif>
        <cfif NOT reFind("^[1-9][0-9]{0,9}$",userManagerFormValue("user_id"))
            OR NOT isValid("integer",userManagerFormValue("user_id"))
            OR compare(listFirst(userManagerFormValue("strava_revision"),":"),userManagerFormValue("user_id")) NEQ 0
            OR compare(userManagerFormValue("strava_ticket"),userManagerStravaTicket(userManagerFormValue("strava_revision"))) NEQ 0>
            <cfheader statuscode="403"/><cfabort/>
        </cfif>
    </cfif>
</cfif>

<cfset VARIABLES.userManagerContributors = {}/>
<cfset VARIABLES.userManagerVerifiedProfiles = {}/>
<cfset VARIABLES.userManagerCanManageContributor = false/>
<cfif VARIABLES.userManagerTab EQ "paginas" AND VARIABLES.userManagerUserId GT 0 AND VARIABLES.userManagerActorIsAdmin AND VARIABLES.userManagerSchemaReady>
    <cfinclude template="../../../includes/backend/business_internal_privileges.cfm"/>
    <cfset VARIABLES.userManagerCanManageContributor = VARIABLES.businessInternalPrivilegesAllowed
        AND (NOT structKeyExists(VARIABLES,"businessEffectiveIsAdmin") OR userManagerBoolean(VARIABLES.businessEffectiveIsAdmin))/>
    <cfif VARIABLES.userManagerCanManageContributor>
        <cfset VARIABLES.userContributorService = new services.ContributorAdmin()/>
        <cfset VARIABLES.userVerifiedService = new services.VerifiedRevocation()/>
        <cflock scope="session" type="exclusive" timeout="5">
            <cfif NOT structKeyExists(SESSION,"verifiedAdminCsrfSeed")>
                <cfset SESSION.verifiedAdminCsrfSeed = generateSecretKey("AES",256)/>
            </cfif>
            <cfset VARIABLES.userVerifiedSigningKey = hmac(VARIABLES.userManagerActorId & ":grant-permanent:usuarios:" & VARIABLES.userManagerUserId,SESSION.verifiedAdminCsrfSeed,"HmacSHA256")/>
        </cflock>
    </cfif>
</cfif>

<cfif structKeyExists(FORM, "user_manager_action") AND len(trim(FORM.user_manager_action & ""))>
    <cfset VARIABLES.userManagerAction = lCase(trim(FORM.user_manager_action & ""))/>
    <cfset VARIABLES.userManagerPostedToken = userManagerFormValue("user_manager_csrf")/>
    <cfset VARIABLES.userManagerActionUserId = val(userManagerFormValue("user_id", "0"))/>
    <cfset VARIABLES.userManagerActionPageId = val(userManagerFormValue("page_id", "0"))/>
    <cfset VARIABLES.userManagerRedirectTab = userManagerFormValue("return_tab", "conta")/>
    <cfset VARIABLES.userManagerRedirectTab = listFindNoCase("conta,paginas,agendas,resultados,social,auditoria", VARIABLES.userManagerRedirectTab) ? lCase(VARIABLES.userManagerRedirectTab) : "conta"/>

    <cfif !len(VARIABLES.userManagerPostedToken) OR VARIABLES.userManagerPostedToken NEQ VARIABLES.userManagerCsrf>
        <cflocation addtoken="false" url="./?feedback=erro&mensagem=#urlEncodedFormat('A sessão do formulário expirou. Recarregue a página e tente novamente.')#"/>
    </cfif>

    <cfif !VARIABLES.userManagerSchemaReady>
        <cflocation addtoken="false" url="./?feedback=erro&mensagem=#urlEncodedFormat('Aplique user_management_schema.sql antes de usar as ações do gerenciador.')#"/>
    </cfif>

    <cftry>
        <cfswitch expression="#VARIABLES.userManagerAction#">
            <cfcase value="conceder_verificado,revogar_verificado">
                <cfif CGI.request_method NEQ "POST" OR NOT VARIABLES.userManagerCanManageContributor
                    OR compare(VARIABLES.userManagerPostedToken,VARIABLES.userManagerCsrf) NEQ 0
                    OR NOT structKeyExists(FORM,"user_id") OR NOT isSimpleValue(FORM.user_id)
                    OR compare(FORM.user_id,VARIABLES.userManagerUserId & "") NEQ 0>
                    <cfheader statuscode="403"/><cfabort/>
                </cfif>
                <cfset VARIABLES.userVerifiedPageId = 0/>
                <cftry>
                    <cfif NOT structKeyExists(FORM,"profile_id") OR NOT isSimpleValue(FORM.profile_id)
                        OR NOT reFind("^[1-9][0-9]{0,9}$",FORM.profile_id) OR val(FORM.profile_id) GT 2147483647>
                        <cfthrow type="VerifiedRevocation.Invalid" message="Confira o perfil e tente novamente."/>
                    </cfif>
                    <cfset VARIABLES.userVerifiedPageId = val(FORM.profile_id)/>
                    <cfif VARIABLES.userManagerAction EQ "revogar_verificado">
                        <cfif NOT structKeyExists(FORM,"confirm_revoke") OR NOT isSimpleValue(FORM.confirm_revoke)
                            OR compare(FORM.confirm_revoke,"1") NEQ 0 OR NOT structKeyExists(FORM,"revoke_token")
                            OR NOT isSimpleValue(FORM.revoke_token) OR NOT reFind("^[A-F0-9]{64}$",FORM.revoke_token)
                            OR NOT structKeyExists(FORM,"reason") OR NOT isSimpleValue(FORM.reason)>
                            <cfthrow type="VerifiedRevocation.Invalid" message="Confira o perfil, informe o motivo e confirme a revogação."/>
                        </cfif>
                        <cfset VARIABLES.userVerifiedService.revoke(VARIABLES.userVerifiedPageId,VARIABLES.userManagerActorId,
                            FORM.reason,FORM.revoke_token,VARIABLES.userVerifiedSigningKey,VARIABLES.userManagerUserId)/>
                        <cfset VARIABLES.userVerifiedMessage = "Selo de Atleta Verificado revogado. A revogação foi registrada no histórico."/>
                    <cfelse>
                        <cfset VARIABLES.userVerifiedService.grant(FORM,VARIABLES.userVerifiedPageId,VARIABLES.userManagerActorId,VARIABLES.userVerifiedSigningKey,VARIABLES.userManagerUserId)/>
                        <cfset VARIABLES.userVerifiedMessage = "Selo de Atleta Verificado concedido gratuitamente. A concessão foi registrada no histórico."/>
                    </cfif>
                    <cfset VARIABLES.userVerifiedFeedback = "sucesso"/>
                    <cfcatch type="VerifiedRevocation.Forbidden">
                        <cfheader statuscode="403"/><cfabort/>
                    </cfcatch>
                    <cfcatch type="VerifiedRevocation">
                        <cfset VARIABLES.userVerifiedFeedback = "erro"/>
                        <cfset VARIABLES.userVerifiedMessage = cfcatch.message/>
                    </cfcatch>
                    <cfcatch type="any">
                        <cflog type="error" file="application" text="Falha em #VARIABLES.userManagerAction# no perfil #VARIABLES.userVerifiedPageId# em Usuários (#cfcatch.type#)."/>
                        <cfset VARIABLES.userVerifiedFeedback = "erro"/>
                        <cfset VARIABLES.userVerifiedMessage = "Não foi possível alterar o selo. Confira o perfil e tente novamente."/>
                    </cfcatch>
                </cftry>
                <cflocation addtoken="false" statuscode="303" url="./?user_id=#VARIABLES.userManagerUserId#&aba=paginas&verificado=#VARIABLES.userVerifiedPageId#&feedback=#VARIABLES.userVerifiedFeedback#&mensagem=#urlEncodedFormat(VARIABLES.userVerifiedMessage)#"/>
            </cfcase>

            <cfcase value="selo_colaborador">
                <cfif CGI.request_method NEQ "POST" OR NOT VARIABLES.userManagerCanManageContributor
                    OR compare(VARIABLES.userManagerPostedToken,VARIABLES.userManagerCsrf) NEQ 0
                    OR VARIABLES.userManagerActionUserId NEQ VARIABLES.userManagerUserId>
                    <cfheader statuscode="403"/><cfabort/>
                </cfif>
                <cftry>
                    <cfset VARIABLES.userContributorService.submit(FORM,VARIABLES.userManagerActorId,VARIABLES.userManagerUserId)/>
                    <cfset VARIABLES.contributorFeedback = "sucesso"/>
                    <cfset VARIABLES.contributorMessage = (FORM.contributor_action EQ "conceder" ? "Selo Atleta Colaborador concedido gratuitamente." : "Selo Atleta Colaborador revogado.") & " A alteração foi registrada no histórico."/>
                    <cfcatch type="ContributorAdmin.Forbidden">
                        <cfheader statuscode="403"/><cfabort/>
                    </cfcatch>
                    <cfcatch type="ContributorAdmin">
                        <cfset VARIABLES.contributorFeedback = "erro"/>
                        <cfset VARIABLES.contributorMessage = cfcatch.message/>
                    </cfcatch>
                    <cfcatch type="any">
                        <cflog type="error" file="application" text="Falha ao alterar o selo Atleta Colaborador em Usuários (#cfcatch.type#)."/>
                        <cfset VARIABLES.contributorFeedback = "erro"/>
                        <cfset VARIABLES.contributorMessage = "Não foi possível atualizar o selo. Confira o perfil e tente novamente."/>
                    </cfcatch>
                </cftry>
                <cfset VARIABLES.contributorPageId = reFind("^[1-9][0-9]{0,9}$",userManagerFormValue("profile_id")) ? userManagerFormValue("profile_id") : "0"/>
                <cflocation addtoken="false" statuscode="303" url="./?user_id=#VARIABLES.userManagerUserId#&aba=paginas&colaborador=#VARIABLES.contributorPageId#&feedback=#VARIABLES.contributorFeedback#&mensagem=#urlEncodedFormat(VARIABLES.contributorMessage)#"/>
            </cfcase>

            <cfcase value="mesclar_usuarios">
                <cfset VARIABLES.userManagerMergeKeepId = val(userManagerFormValue("keep_user_id", "0"))/>
                <cfset VARIABLES.userManagerMergeSourceId = val(userManagerFormValue("source_user_id", "0"))/>
                <cfset VARIABLES.userManagerMergeConfirmation = userManagerFormValue("merge_confirmation")/>

                <cfif !VARIABLES.userManagerHasMerge>
                    <cfthrow message="A função de merge ainda não foi instalada. Reaplique user_management_schema.sql."/>
                </cfif>
                <cfif VARIABLES.userManagerMergeKeepId LTE 0 OR VARIABLES.userManagerMergeSourceId LTE 0 OR VARIABLES.userManagerMergeKeepId EQ VARIABLES.userManagerMergeSourceId>
                    <cfthrow message="Selecione duas contas diferentes para realizar o merge."/>
                </cfif>
                <cfif VARIABLES.userManagerMergeSourceId EQ VARIABLES.userManagerActorId>
                    <cfthrow message="A conta usada nesta sessão não pode ser removida pelo merge."/>
                </cfif>
                <cfif VARIABLES.userManagerMergeConfirmation NEQ "MESCLAR #VARIABLES.userManagerMergeSourceId# EM #VARIABLES.userManagerMergeKeepId#">
                    <cfthrow message="A frase de confirmação não confere."/>
                </cfif>

                <cfquery name="qUserManagerMergeResult">
                    SELECT user_manager_merge_users(
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerMergeKeepId#"/>,
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerMergeSourceId#"/>,
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                    ) AS resumo
                </cfquery>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerMergeKeepId#&aba=auditoria&feedback=sucesso&mensagem=#urlEncodedFormat('Contas mescladas com sucesso. Todos os vínculos foram processados e a conta duplicada foi removida.')#"/>
            </cfcase>

            <cfcase value="logar_como_dev">
                <cfif NOT reFind("^[1-9][0-9]{0,9}$", userManagerFormValue("user_id")) OR val(userManagerFormValue("user_id")) GT 2147483647>
                    <cfthrow message="Selecione um usuário válido para abrir no DEV."/>
                </cfif>
                <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(VARIABLES.userManagerActionUserId)/>
                <cfif !VARIABLES.userManagerAccess.allowed>
                    <cfthrow message="#VARIABLES.userManagerAccess.message#"/>
                </cfif>

                <cfquery name="qUserManagerHandoffUsers">
                    SELECT usr.id,
                           usr.email,
                           coalesce(usr.is_admin, false) AS is_admin,
                           coalesce(usr.is_dev, false) AS is_dev,
                           coalesce(gest.ativo, true) AS gestao_ativo,
                           coalesce(gest.excluido, false) AS gestao_excluido,
                           EXISTS (
                               SELECT 1
                               FROM tb_paginas_usuarios pu
                               INNER JOIN tb_paginas pag ON pag.id_pagina = pu.id_pagina
                               LEFT JOIN tb_paginas_gestao paggest ON paggest.id_pagina = pag.id_pagina
                               WHERE pu.id_usuario = usr.id
                                 AND coalesce(paggest.ativo, true) = true
                                 AND coalesce(paggest.excluido, false) = false
                           ) AS has_active_page
                    FROM tb_usuarios usr
                    LEFT JOIN tb_usuarios_gestao gest ON gest.id_usuario = usr.id
                    WHERE usr.id IN (
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>,
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                    )
                </cfquery>

                <cfquery name="qUserManagerHandoffActor" dbtype="query">
                    SELECT * FROM qUserManagerHandoffUsers
                    WHERE id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                </cfquery>
                <cfquery name="qUserManagerHandoffTarget" dbtype="query">
                    SELECT * FROM qUserManagerHandoffUsers
                    WHERE id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                </cfquery>

                <cfif !qUserManagerHandoffActor.recordcount OR !qUserManagerHandoffTarget.recordcount>
                    <cfthrow message="Não foi possível validar o administrador e a conta escolhida."/>
                </cfif>
                <cfif !structKeyExists(APPLICATION, "notificationDispatch")
                    OR !isStruct(APPLICATION.notificationDispatch)
                    OR !structKeyExists(APPLICATION.notificationDispatch, "secret")
                    OR !len(trim(APPLICATION.notificationDispatch.secret & ""))>
                    <cfthrow message="O segredo compartilhado de handoff não está configurado no Business."/>
                </cfif>

                <cfset VARIABLES.userManagerDevHandoff = new services.BusinessDevLogin().createHandoff(
                    actor=queryGetRow(qUserManagerHandoffActor,1),
                    target=queryGetRow(qUserManagerHandoffTarget,1),
                    secret=APPLICATION.notificationDispatch.secret,
                    method=CGI.request_method,
                    expectedCsrf=VARIABLES.userManagerCsrf,
                    postedCsrf=userManagerFormValue("user_manager_csrf"),
                    confirmed=userManagerFormValue("dev_login_confirmed"),
                    simulationActive=isDefined("VARIABLES.businessAccountSimulationActive") AND userManagerBoolean(VARIABLES.businessAccountSimulationActive)
                )/>
                <cfset VARIABLES.userManagerHandoffUrl = VARIABLES.userManagerDevHandoff.url/>

                <cfset userManagerAudit(
                    "usuario_impersonado_dev",
                    VARIABLES.userManagerActionUserId,
                    0,
                    {},
                    { ambiente = "dev", operador = VARIABLES.userManagerActorId, usuario = VARIABLES.userManagerActionUserId,
                        finalidade = "suporte_tecnico", expira_em = VARIABLES.userManagerDevHandoff.expiresAt }
                )/>
                <cflocation addtoken="false" url="#VARIABLES.userManagerHandoffUrl#"/>
            </cfcase>

            <cfcase value="salvar_usuario">
                <cfset VARIABLES.userManagerSaveName = userManagerFormValue("name")/>
                <cfset VARIABLES.userManagerSaveEmail = lCase(userManagerFormValue("email"))/>
                <cfset VARIABLES.userManagerSaveUserId = VARIABLES.userManagerActionUserId/>

                <cfif !len(VARIABLES.userManagerSaveName)>
                    <cfthrow message="Informe o nome do usuário."/>
                </cfif>
                <cfif !len(VARIABLES.userManagerSaveEmail)>
                    <cfset VARIABLES.userManagerSaveEmail = userManagerPlaceholderEmail()/>
                </cfif>
                <cfif !isValid("email", VARIABLES.userManagerSaveEmail)>
                    <cfthrow message="Informe um e-mail válido ou deixe o campo vazio para gerar um endereço temporário."/>
                </cfif>

                <cfquery name="qUserManagerDuplicateEmail">
                    SELECT id
                    FROM tb_usuarios
                    WHERE lower(email) = lower(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerSaveEmail#"/>)
                    <cfif VARIABLES.userManagerSaveUserId GT 0>
                        AND id <> <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerSaveUserId#"/>
                    </cfif>
                    LIMIT 1
                </cfquery>
                <cfif qUserManagerDuplicateEmail.recordcount>
                    <cfthrow message="Já existe uma conta com este e-mail."/>
                </cfif>

                <cfif VARIABLES.userManagerSaveUserId GT 0>
                    <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(VARIABLES.userManagerSaveUserId)/>
                    <cfif !VARIABLES.userManagerAccess.allowed>
                        <cfthrow message="#VARIABLES.userManagerAccess.message#"/>
                    </cfif>
                    <cfif VARIABLES.userManagerSaveUserId EQ VARIABLES.userManagerActorId
                        AND NOT userManagerFormBoolean("is_admin")
                        AND NOT userManagerFormBoolean("is_dev")>
                        <cfthrow message="Mantenha pelo menos uma permissão ADMIN ou DEV na própria conta para não perder o acesso administrativo."/>
                    </cfif>

                    <cfquery name="qUserManagerBeforeSave">
                        SELECT id, name, email, username, aka, genero, pais, estado, cidade, cbat, assessoria,
                               is_admin, is_dev, is_partner, is_email_verified, optin_usuario
                        FROM tb_usuarios
                        WHERE id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerSaveUserId#"/>
                    </cfquery>

                    <cfquery>
                        UPDATE tb_usuarios
                        SET name = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerSaveName#"/>,
                            email = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerSaveEmail#"/>,
                            username = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('username')#" null="#!len(userManagerFormValue('username'))#"/>,
                            aka = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('aka')#" null="#!len(userManagerFormValue('aka'))#"/>,
                            genero = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('genero')#" null="#!len(userManagerFormValue('genero'))#"/>,
                            pais = <cfqueryparam cfsqltype="cf_sql_varchar" value="#uCase(userManagerFormValue('pais', 'BR'))#"/>,
                            estado = <cfqueryparam cfsqltype="cf_sql_varchar" value="#uCase(userManagerFormValue('estado'))#" null="#!len(userManagerFormValue('estado'))#"/>,
                            cidade = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('cidade')#" null="#!len(userManagerFormValue('cidade'))#"/>,
                            cep = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('cep')#" null="#!len(userManagerFormValue('cep'))#"/>,
                            endereco = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('endereco')#" null="#!len(userManagerFormValue('endereco'))#"/>,
                            data_nascimento = <cfqueryparam cfsqltype="cf_sql_date" value="#len(userManagerFormValue('data_nascimento')) ? userManagerFormValue('data_nascimento') : now()#" null="#!len(userManagerFormValue('data_nascimento'))#"/>,
                            ano_nascimento = <cfqueryparam cfsqltype="cf_sql_integer" value="#val(userManagerFormValue('ano_nascimento'))#" null="#val(userManagerFormValue('ano_nascimento')) LTE 0#"/>,
                            cbat = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('cbat')#" null="#!len(userManagerFormValue('cbat'))#"/>,
                            assessoria = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('assessoria')#" null="#!len(userManagerFormValue('assessoria'))#"/>,
                            ddi_usuario = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('ddi_usuario')#" null="#!len(userManagerFormValue('ddi_usuario'))#"/>,
                            ddd_usuario = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('ddd_usuario')#" null="#!len(userManagerFormValue('ddd_usuario'))#"/>,
                            telefone_usuario = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('telefone_usuario')#" null="#!len(userManagerFormValue('telefone_usuario'))#"/>,
                            imagem_usuario = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('imagem_usuario')#" null="#!len(userManagerFormValue('imagem_usuario'))#"/>,
                            tag_usuario = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('tag_usuario')#" null="#!len(userManagerFormValue('tag_usuario'))#"/>,
                            url_usuario = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('url_usuario')#" null="#!len(userManagerFormValue('url_usuario'))#"/>,
                            fonte_lead = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('fonte_lead')#" null="#!len(userManagerFormValue('fonte_lead'))#"/>,
                            manychat_subscriber_id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#val(userManagerFormValue('manychat_subscriber_id'))#" null="#val(userManagerFormValue('manychat_subscriber_id')) LTE 0#"/>,
                            is_email_verified = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('is_email_verified')#"/>,
                            optin_usuario = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('optin_usuario')#"/>,
                            <cfif VARIABLES.userManagerActorCanManageAll>
                                is_admin = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('is_admin')#"/>,
                                is_dev = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('is_dev')#"/>,
                                is_partner = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('is_partner')#"/>,
                            </cfif>
                            data_alteracao = now()
                        WHERE id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerSaveUserId#"/>
                    </cfquery>

                    <cfquery name="qUserManagerAfterSave">
                        SELECT id, name, email, username, aka, genero, pais, estado, cidade, cbat, assessoria,
                               is_admin, is_dev, is_partner, is_email_verified, optin_usuario
                        FROM tb_usuarios
                        WHERE id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerSaveUserId#"/>
                    </cfquery>
                    <cfset userManagerAudit("usuario_atualizado", VARIABLES.userManagerSaveUserId, 0, queryGetRow(qUserManagerBeforeSave, 1), queryGetRow(qUserManagerAfterSave, 1))/>
                <cfelse>
                    <cfset VARIABLES.userManagerVerificationKey = lCase(replace(createUUID(), "-", "", "all"))/>
                    <cftransaction>
                        <cfquery name="qUserManagerCreatedUser">
                            INSERT INTO tb_usuarios
                            (
                                name, email, password, verification_key, is_email_verified, optin_usuario,
                                genero, pais, estado, cidade, data_nascimento, ano_nascimento, cbat, assessoria,
                                ddi_usuario, ddd_usuario, telefone_usuario, imagem_usuario,
                                <cfif VARIABLES.userManagerActorCanManageAll>is_admin, is_dev, is_partner,</cfif>
                                fonte_lead
                            )
                            VALUES
                            (
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerSaveName#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerSaveEmail#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerVerificationKey#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerVerificationKey#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('is_email_verified', true)#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('optin_usuario', true)#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('genero')#" null="#!len(userManagerFormValue('genero'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#uCase(userManagerFormValue('pais', 'BR'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#uCase(userManagerFormValue('estado'))#" null="#!len(userManagerFormValue('estado'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('cidade')#" null="#!len(userManagerFormValue('cidade'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_date" value="#len(userManagerFormValue('data_nascimento')) ? userManagerFormValue('data_nascimento') : now()#" null="#!len(userManagerFormValue('data_nascimento'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#val(userManagerFormValue('ano_nascimento'))#" null="#val(userManagerFormValue('ano_nascimento')) LTE 0#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('cbat')#" null="#!len(userManagerFormValue('cbat'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('assessoria')#" null="#!len(userManagerFormValue('assessoria'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('ddi_usuario')#" null="#!len(userManagerFormValue('ddi_usuario'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('ddd_usuario')#" null="#!len(userManagerFormValue('ddd_usuario'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('telefone_usuario')#" null="#!len(userManagerFormValue('telefone_usuario'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('imagem_usuario')#" null="#!len(userManagerFormValue('imagem_usuario'))#"/>,
                                <cfif VARIABLES.userManagerActorCanManageAll>
                                    <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('is_admin')#"/>,
                                    <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('is_dev')#"/>,
                                    <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('is_partner')#"/>,
                                </cfif>
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="business_user_manager"/>
                            )
                            RETURNING id
                        </cfquery>
                        <cfset VARIABLES.userManagerSaveUserId = val(qUserManagerCreatedUser.id)/>

                        <cfquery>
                            INSERT INTO tb_usuarios_gestao (id_usuario, ativo, excluido, id_usuario_alteracao)
                            VALUES (
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerSaveUserId#"/>,
                                true,
                                false,
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                            )
                        </cfquery>

                        <cfif userManagerFormBoolean("criar_pagina", true)>
                            <cfset VARIABLES.userManagerCreatedTag = userManagerSlugify(VARIABLES.userManagerSaveName)/>
                            <cfquery name="qUserManagerCreatedTagCheck">
                                SELECT id_pagina FROM tb_paginas
                                WHERE tag = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerCreatedTag#"/>
                            </cfquery>
                            <cfif qUserManagerCreatedTagCheck.recordcount>
                                <cfset VARIABLES.userManagerCreatedTag &= "-" & VARIABLES.userManagerSaveUserId/>
                            </cfif>

                            <cfquery name="qUserManagerCreatedPage">
                                INSERT INTO tb_paginas (id_usuario_cadastro, nome, tag, tag_prefix, perfil_publico)
                                VALUES (
                                    <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerSaveUserId#"/>,
                                    <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerSaveName#"/>,
                                    <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerCreatedTag#"/>,
                                    <cfqueryparam cfsqltype="cf_sql_varchar" value="atleta"/>,
                                    true
                                )
                                RETURNING id_pagina
                            </cfquery>
                            <cfquery>
                                INSERT INTO tb_paginas_usuarios (id_pagina, id_usuario)
                                VALUES (
                                    <cfqueryparam cfsqltype="cf_sql_integer" value="#qUserManagerCreatedPage.id_pagina#"/>,
                                    <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerSaveUserId#"/>
                                )
                            </cfquery>
                            <cfquery>
                                INSERT INTO tb_paginas_gestao (id_pagina, ativo, excluido, id_usuario_alteracao)
                                VALUES (
                                    <cfqueryparam cfsqltype="cf_sql_integer" value="#qUserManagerCreatedPage.id_pagina#"/>,
                                    true,
                                    false,
                                    <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                                )
                            </cfquery>
                        </cfif>
                    </cftransaction>

                    <cfset userManagerAudit("usuario_criado", VARIABLES.userManagerSaveUserId, 0, {}, { name = VARIABLES.userManagerSaveName, email = VARIABLES.userManagerSaveEmail })/>
                </cfif>

                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerSaveUserId#&aba=conta&feedback=sucesso&mensagem=#urlEncodedFormat('Dados da conta salvos com sucesso.')#"/>
            </cfcase>

            <cfcase value="alternar_usuario">
                <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(VARIABLES.userManagerActionUserId, true)/>
                <cfif !VARIABLES.userManagerAccess.allowed><cfthrow message="#VARIABLES.userManagerAccess.message#"/></cfif>
                <cfset VARIABLES.userManagerNextActive = userManagerFormBoolean("ativo")/>

                <cfquery name="qUserManagerCurrentState">
                    SELECT coalesce(gest.ativo, true) AS ativo, coalesce(gest.excluido, false) AS excluido
                    FROM tb_usuarios usr
                    LEFT JOIN tb_usuarios_gestao gest ON gest.id_usuario = usr.id
                    WHERE usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                </cfquery>
                <cfif userManagerBoolean(qUserManagerCurrentState.excluido)>
                    <cfthrow message="Restaure a conta excluída antes de ativá-la."/>
                </cfif>

                <cfquery>
                    INSERT INTO tb_usuarios_gestao (id_usuario, ativo, excluido, motivo, data_alteracao, id_usuario_alteracao)
                    VALUES (
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>,
                        <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.userManagerNextActive#"/>,
                        false,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('motivo')#" null="#!len(userManagerFormValue('motivo'))#"/>,
                        now(),
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                    )
                    ON CONFLICT (id_usuario)
                    DO UPDATE SET ativo = excluded.ativo,
                                  motivo = excluded.motivo,
                                  data_alteracao = now(),
                                  id_usuario_alteracao = excluded.id_usuario_alteracao
                </cfquery>
                <cfset userManagerAudit(VARIABLES.userManagerNextActive ? "usuario_ativado" : "usuario_desativado", VARIABLES.userManagerActionUserId, 0, { ativo = userManagerBoolean(qUserManagerCurrentState.ativo) }, { ativo = VARIABLES.userManagerNextActive })/>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&aba=conta&feedback=sucesso&mensagem=#urlEncodedFormat(VARIABLES.userManagerNextActive ? 'Conta ativada.' : 'Conta desativada e o acesso à plataforma foi bloqueado.')#"/>
            </cfcase>

            <cfcase value="sincronizar_strava">
                <cfif CGI.request_method NEQ "POST" OR NOT VARIABLES.userManagerStravaAllowed
                    OR compare(VARIABLES.userManagerPostedToken,VARIABLES.userManagerCsrf) NEQ 0
                    OR compare(userManagerFormValue("user_id"),VARIABLES.userManagerUserId & "") NEQ 0>
                    <cfheader statuscode="403"/><cfabort/>
                </cfif>
                <cfsetting requesttimeout="205" showdebugoutput="false"/>
                <cftry>
                    <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(VARIABLES.userManagerActionUserId)/>
                    <cfif NOT VARIABLES.userManagerAccess.allowed>
                        <cfset VARIABLES.syncResult = {"level"="erro","message"=VARIABLES.userManagerAccess.message}/>
                    <cfelse>
                        <cfset VARIABLES.syncResult = userManagerStravaSync(VARIABLES.userManagerActionUserId,userManagerFormValue("strava_sync_mode"))/>
                    </cfif>
                    <cfcatch type="UserStrava.InvalidMode">
                        <cfset VARIABLES.syncResult = {"level"="erro","message"="Escolha uma opção de sincronização."}/>
                    </cfcatch>
                    <cfcatch type="any">
                        <cfset VARIABLES.syncResult = {"level"="erro","message"="Não foi possível confirmar a sincronização. Confira as atividades antes de tentar novamente."}/>
                    </cfcatch>
                </cftry>
                <cfif findNoCase("application/json", CGI.http_accept & "")>
                    <cfheader name="Cache-Control" value="no-store"/>
                    <cfcontent type="application/json; charset=utf-8" reset="true"/>
                    <cfoutput>#serializeJSON(VARIABLES.syncResult)#</cfoutput><cfabort/>
                </cfif>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&aba=conta&feedback=#VARIABLES.syncResult.level#&mensagem=#urlEncodedFormat(VARIABLES.syncResult.message)#"/>
            </cfcase>

            <cfcase value="desvincular_strava,desvincular_strava_lote">
                <cfif CGI.request_method NEQ "POST"
                    OR (NOT VARIABLES.userManagerBatchRequest AND NOT VARIABLES.userManagerStravaAllowed)
                    OR compare(VARIABLES.userManagerPostedToken,VARIABLES.userManagerCsrf) NEQ 0
                    OR (NOT VARIABLES.userManagerBatchRequest AND compare(userManagerFormValue("user_id"),VARIABLES.userManagerUserId & "") NEQ 0)
                    OR compare(userManagerFormValue("strava_confirmed"),"1") NEQ 0
                    OR NOT len(userManagerFormValue("strava_revision"))>
                    <cfheader statuscode="403"/><cfabort/>
                </cfif>
                <cfsetting showdebugoutput="false" requesttimeout="30"/>
                <cfset VARIABLES.userManagerRevocationAccepted = false/>
                <cfset VARIABLES.unlinkLevel = "erro"/>
                <cfset VARIABLES.unlinkStatus = "error"/>
                <cftry>
                    <cfinclude template="strava_revoke.cfm"/>
                    <cflock name="rr-strava-oauth-#VARIABLES.userManagerActionUserId#" timeout="3" type="exclusive" throwontimeout="true">
                        <cftransaction>
                            <cfquery name="qUserManagerStravaLock">
                                SELECT pg_try_advisory_xact_lock(
                                    941100000::bigint + <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                                ) AS acquired
                            </cfquery>
                            <cfif NOT userManagerBoolean(qUserManagerStravaLock.acquired)>
                                <cfthrow type="UserStrava.Unlink" message="Há uma sincronização em andamento. Aguarde e tente novamente."/>
                            </cfif>
                            <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(targetUserId=VARIABLES.userManagerActionUserId, lockTarget=true)/>
                            <cfif NOT VARIABLES.userManagerAccess.allowed>
                                <cfif VARIABLES.userManagerBatchRequest>
                                    <cfthrow type="UserStrava.Skip" message="Conta indisponível para desvinculação."/>
                                </cfif>
                                <cfthrow type="UserStrava.Unlink" message="#VARIABLES.userManagerAccess.message#"/>
                            </cfif>
                            <cfif VARIABLES.userManagerBatchRequest>
                                <cfset qEligibleStrava = userManagerStravaInactive(VARIABLES.userManagerActionUserId,VARIABLES.siView.filters)/>
                                <cfif qEligibleStrava.recordCount NEQ 1 OR qEligibleStrava.id NEQ VARIABLES.userManagerActionUserId
                                    OR compare(qEligibleStrava.strava_revision,userManagerFormValue("strava_revision")) NEQ 0>
                                    <cfthrow type="UserStrava.Skip" message="A conta mudou ou deixou de atender aos critérios. Vínculo preservado."/>
                                </cfif>
                            </cfif>
                            <cfset VARIABLES.userManagerPreviousStravaId = userManagerStravaRevoke(VARIABLES.userManagerActionUserId,userManagerFormValue("strava_revision"))/>
                            <cfset VARIABLES.userManagerRevocationAccepted = true/>
                            <cfquery name="qUserManagerUnlinked">
                                UPDATE tb_usuarios
                                SET strava_code = NULL,
                                    strava_scope = NULL,
                                    strava_access_token = NULL,
                                    strava_expires_at = NULL,
                                    strava_expires_in = NULL,
                                    strava_refresh_token = NULL,
                                    strava_token_type = NULL,
                                    strava_id = NULL,
                                    strava_bio = NULL,
                                    strava_city = NULL,
                                    strava_country = NULL,
                                    strava_created_at = NULL,
                                    strava_firstname = NULL,
                                    strava_follower = NULL,
                                    strava_friend = NULL,
                                    strava_badge_type_id = NULL,
                                    strava_lastname = NULL,
                                    strava_premium = NULL,
                                    strava_profile = NULL,
                                    strava_profile_medium = NULL,
                                    strava_resource_state = NULL,
                                    strava_sex = NULL,
                                    strava_state = NULL,
                                    strava_summit = NULL,
                                    strava_updated_at = NULL,
                                    strava_username = NULL,
                                    strava_weight = NULL,
                                    strava_full_athlete_type = NULL,
                                    strava_full_can_follow = NULL,
                                    strava_full_blocked = NULL,
                                    strava_full_date_preference = NULL,
                                    strava_full_follower_count = NULL,
                                    strava_full_friend_count = NULL,
                                    strava_full_ftp = NULL,
                                    strava_full_is_winback_via_upload = NULL,
                                    strava_full_is_winback_via_view = NULL,
                                    strava_full_measurement_preference = NULL,
                                    strava_full_mutual_friend_count = NULL,
                                    strava_full_clubs = NULL,
                                    strava_full_shoes = NULL,
                                    strava_full_bikes = NULL,
                                    data_alteracao = now()
                                WHERE id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                                  AND strava_id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerPreviousStravaId#"/>
                                RETURNING id
                            </cfquery>
                            <cfif qUserManagerUnlinked.recordCount NEQ 1>
                                <cfthrow message="Falha ao concluir a desvinculação local."/>
                            </cfif>

                            <cfif VARIABLES.userManagerHasStravaBatch>
                                <cfquery>
                                    DELETE FROM public.tb_strava_batch_attempts
                                    WHERE id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                                </cfquery>
                            </cfif>
                            <cfset VARIABLES.unlinkAudit = { conectado=false, revogacao_aceita=true }/>
                            <cfif VARIABLES.userManagerBatchRequest>
                                <cfset VARIABLES.unlinkAudit.lote_id = userManagerFormValue("batch_id")/>
                                <cfset VARIABLES.unlinkAudit.filtros = duplicate(VARIABLES.siView.filters)/>
                                <cfset VARIABLES.unlinkAudit.busca_aplicada = len(VARIABLES.unlinkAudit.filtros.busca) GT 0/>
                                <cfset structDelete(VARIABLES.unlinkAudit.filtros,"busca")/>
                                <cfset VARIABLES.unlinkAudit.corte_seis_meses = qEligibleStrava.cutoff[1]/>
                            </cfif>
                            <cfset userManagerAudit(
                                "integracao_strava_desvinculada", VARIABLES.userManagerActionUserId, 0,
                                { conectado=true, strava_id=VARIABLES.userManagerPreviousStravaId },
                                VARIABLES.unlinkAudit
                            )/>
                        </cftransaction>
                    </cflock>
                    <cfset VARIABLES.unlinkLevel = "sucesso"/>
                    <cfset VARIABLES.unlinkStatus = "ok"/>
                    <cfset VARIABLES.unlinkMessage = "O Strava aceitou a revogação e a conta foi desvinculada. A atualização das vagas pode demorar."/>
                    <cfcatch type="UserStrava.Skip">
                        <cfset VARIABLES.unlinkStatus = "skipped"/>
                        <cfset VARIABLES.unlinkMessage = cfcatch.message/>
                    </cfcatch>
                    <cfcatch type="UserStrava.Unlink">
                        <cfset VARIABLES.unlinkMessage = cfcatch.message/>
                    </cfcatch>
                    <cfcatch type="any">
                        <!--- HTTP exceptions may contain credentials. Never forward them to the browser or logs. --->
                        <cfset VARIABLES.unlinkStatus = "uncertain"/>
                        <cfset VARIABLES.unlinkMessage = VARIABLES.userManagerRevocationAccepted
                            ? "O Strava aceitou a revogação, mas a limpeza local não foi confirmada. Recarregue a ficha e tente novamente."
                            : "Não foi possível confirmar a revogação no Strava. Os dados locais foram preservados. Tente novamente."/>
                        <cflog file="application" type="error" text="Falha ao desvincular Strava do usuário #VARIABLES.userManagerActionUserId#. Revogação aceita pelo provedor = #VARIABLES.userManagerRevocationAccepted#."/>
                    </cfcatch>
                </cftry>
                <cfif VARIABLES.userManagerBatchRequest>
                    <cfcontent type="application/json; charset=utf-8" reset="true"/>
                    <cfset VARIABLES.unlinkReply = {"status"=VARIABLES.unlinkStatus,"message"=VARIABLES.unlinkMessage}/>
                    <cfoutput>#serializeJSON(VARIABLES.unlinkReply)#</cfoutput><cfabort/>
                </cfif>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&aba=conta&feedback=#VARIABLES.unlinkLevel#&mensagem=#urlEncodedFormat(VARIABLES.unlinkMessage)#"/>
            </cfcase>

            <cfcase value="excluir_usuario">
                <cfif CGI.request_method NEQ "POST" OR NOT VARIABLES.userManagerActorCanManageAll>
                    <cfheader statuscode="403"/><cfabort/>
                </cfif>
                <cftransaction>
                    <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(targetUserId=VARIABLES.userManagerActionUserId, destructive=true, lockTarget=true)/>
                    <cfif !VARIABLES.userManagerAccess.allowed><cfthrow message="#VARIABLES.userManagerAccess.message#"/></cfif>
                    <cfquery name="qUserManagerDeleted">
                        INSERT INTO tb_usuarios_gestao
                            (id_usuario, ativo, excluido, motivo, data_alteracao, id_usuario_alteracao, data_exclusao, id_usuario_exclusao)
                        VALUES (
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>,
                            false,
                            true,
                            <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('motivo', 'Exclusão administrativa')#"/>,
                            now(),
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>,
                            now(),
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                        )
                        ON CONFLICT (id_usuario)
                        DO UPDATE SET ativo = false,
                                      excluido = true,
                                      motivo = excluded.motivo,
                                      data_alteracao = now(),
                                      id_usuario_alteracao = excluded.id_usuario_alteracao,
                                      data_exclusao = now(),
                                      id_usuario_exclusao = excluded.id_usuario_exclusao
                        WHERE NOT tb_usuarios_gestao.excluido
                        RETURNING id_usuario
                    </cfquery>
                    <cfif NOT qUserManagerDeleted.recordcount><cfthrow message="Esta conta já foi excluída."/></cfif>
                    <cfquery>
                        INSERT INTO tb_paginas_gestao
                            (id_pagina, ativo, excluido, motivo, data_alteracao, id_usuario_alteracao, data_exclusao, id_usuario_exclusao)
                        SELECT DISTINCT pu.id_pagina, false, true,
                               <cfqueryparam cfsqltype="cf_sql_varchar" value="Conta proprietária excluída"/>,
                               now(),
                               <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>,
                               now(),
                               <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                        FROM tb_paginas_usuarios pu
                        WHERE pu.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                        ON CONFLICT (id_pagina)
                        DO UPDATE SET ativo = false,
                                      excluido = true,
                                      motivo = excluded.motivo,
                                      data_alteracao = now(),
                                      id_usuario_alteracao = excluded.id_usuario_alteracao,
                                      data_exclusao = now(),
                                      id_usuario_exclusao = excluded.id_usuario_exclusao
                    </cfquery>
                    <cfset userManagerAudit("usuario_excluido", VARIABLES.userManagerActionUserId, 0, {}, { excluido = true, preservou_historico = true })/>
                    <cfset VARIABLES.userManagerMailAttempt = userManagerAudit("usuario_exclusao_email_tentativa", VARIABLES.userManagerActionUserId, 0, {}, {"status"="enviando"})/>
                </cftransaction>

                <cfset VARIABLES.userManagerMailFeedback = userManagerSendDeletionMail(VARIABLES.userManagerMailAttempt,
                    VARIABLES.userManagerActionUserId, VARIABLES.userManagerAccess.target.email ?: "")/>
                <cfset VARIABLES.userManagerDeletionRedirect = VARIABLES.userManagerMailFeedback.level EQ "sucesso"
                    ? "./?status=excluidos" : "./?user_id=" & VARIABLES.userManagerActionUserId & "&aba=conta"/>
                <cflocation addtoken="false" url="#VARIABLES.userManagerDeletionRedirect#&feedback=#VARIABLES.userManagerMailFeedback.level#&mensagem=#urlEncodedFormat(VARIABLES.userManagerMailFeedback.message)#"/>
            </cfcase>

            <cfcase value="reenviar_email_exclusao">
                <cfif CGI.request_method NEQ "POST" OR NOT VARIABLES.userManagerActorCanManageAll>
                    <cfheader statuscode="403"/><cfabort/>
                </cfif>
                <cftransaction>
                    <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(targetUserId=VARIABLES.userManagerActionUserId,
                        destructive=true, allowDeleted=true, lockTarget=true)/>
                    <cfif NOT VARIABLES.userManagerAccess.allowed><cfthrow message="#VARIABLES.userManagerAccess.message#"/></cfif>
                    <cfif NOT userManagerCanRetryDeletionMail(userManagerDeletionMailState(VARIABLES.userManagerActionUserId))>
                        <cfthrow message="A conta não tem um e-mail de exclusão pendente de reenvio."/>
                    </cfif>
                    <cfset VARIABLES.userManagerMailAttempt = userManagerAudit("usuario_exclusao_email_tentativa", VARIABLES.userManagerActionUserId, 0, {}, {"status"="enviando", "reenvio"=true})/>
                </cftransaction>
                <cfset VARIABLES.userManagerMailFeedback = userManagerSendDeletionMail(VARIABLES.userManagerMailAttempt,
                    VARIABLES.userManagerActionUserId, VARIABLES.userManagerAccess.target.email ?: "", true)/>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&aba=conta&feedback=#VARIABLES.userManagerMailFeedback.level#&mensagem=#urlEncodedFormat(VARIABLES.userManagerMailFeedback.message)#"/>
            </cfcase>

            <cfcase value="restaurar_usuario">
                <cftransaction>
                    <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(targetUserId=VARIABLES.userManagerActionUserId, allowDeleted=true, lockTarget=true)/>
                    <cfif !VARIABLES.userManagerAccess.allowed><cfthrow message="#VARIABLES.userManagerAccess.message#"/></cfif>
                    <cfquery>
                        UPDATE tb_usuarios_gestao
                        SET ativo = true,
                            excluido = false,
                            motivo = null,
                            data_alteracao = now(),
                            id_usuario_alteracao = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>,
                            data_exclusao = null,
                            id_usuario_exclusao = null
                        WHERE id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                    </cfquery>
                    <cfset userManagerAudit("usuario_restaurado", VARIABLES.userManagerActionUserId, 0, { excluido = true }, { ativo = true, excluido = false })/>
                </cftransaction>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&feedback=sucesso&mensagem=#urlEncodedFormat('Conta restaurada. Reative os perfis desejados na aba Páginas.')#"/>
            </cfcase>

            <cfcase value="salvar_pagina">
                <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(VARIABLES.userManagerActionUserId)/>
                <cfif !VARIABLES.userManagerAccess.allowed><cfthrow message="#VARIABLES.userManagerAccess.message#"/></cfif>
                <cfset VARIABLES.userManagerPageName = userManagerFormValue("nome")/>
                <cfset VARIABLES.userManagerPagePrefix = userManagerFormValue("tag_prefix","atleta")/>
                <cfset VARIABLES.userManagerPageIsAthlete = VARIABLES.userManagerPagePrefix EQ "atleta"/>
                <cfif VARIABLES.userManagerPageIsAthlete><cfset VARIABLES.userManagerPagePrefix = "atleta"/></cfif>
                <cfset VARIABLES.userManagerPageVerified = NOT VARIABLES.userManagerPageIsAthlete AND userManagerFormBoolean("verificado")/>
                <cfset VARIABLES.userManagerPageTag = userManagerSlugify(userManagerFormValue("tag", VARIABLES.userManagerPageName))/>
                <cfset VARIABLES.userManagerPageImageTempFile = ""/>
                <cfif !len(VARIABLES.userManagerPageName)><cfthrow message="Informe o nome da página."/></cfif>

                <cfif structKeyExists(FORM, "pagina_imagem") AND len(trim(FORM.pagina_imagem & ""))>
                    <cfset VARIABLES.userManagerPageImageSecret = APPLICATION.notificationDispatch.secret/>
                    <cfif NOT len(VARIABLES.userManagerPageImageSecret)
                        OR compareNoCase(VARIABLES.userManagerPageImageSecret, hash("RoadRunners::handoff::roadrunners.run::v1", "SHA-256")) EQ 0>
                        <cfthrow message="Configure o segredo de integração com o Road Runners para enviar fotos de perfil."/>
                    </cfif>
                    <cfset VARIABLES.userManagerPageImageTempDirectory = getTempDirectory() & "business-profile-images/"/>
                    <cfif NOT directoryExists(VARIABLES.userManagerPageImageTempDirectory)>
                        <cfdirectory action="create" directory="#VARIABLES.userManagerPageImageTempDirectory#"/>
                    </cfif>
                    <cffile action="upload"
                            filefield="pagina_imagem"
                            destination="#VARIABLES.userManagerPageImageTempDirectory#"
                            nameconflict="makeunique"
                            accept="image/jpeg,image/png,image/webp"
                            allowedextensions=".jpg,.jpeg,.png,.webp"
                            strict="true"
                            result="userManagerPageImageUpload"/>
                    <cfset VARIABLES.userManagerPageImageTempFile = userManagerPageImageUpload.serverDirectory & "/" & userManagerPageImageUpload.serverFile/>
                    <cfif val(userManagerPageImageUpload.fileSize) GT 5242880>
                        <cffile action="delete" file="#VARIABLES.userManagerPageImageTempFile#"/>
                        <cfthrow message="A imagem deve ter no máximo 5 MB."/>
                    </cfif>
                </cfif>

                <cfquery name="qUserManagerTagDuplicate">
                    SELECT id_pagina FROM tb_paginas
                    WHERE lower(tag) = lower(<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerPageTag#"/>)
                    <cfif VARIABLES.userManagerActionPageId GT 0>
                        AND id_pagina <> <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>
                    </cfif>
                    LIMIT 1
                </cfquery>
                <cfif qUserManagerTagDuplicate.recordcount><cfthrow message="Já existe uma página com este slug."/></cfif>

                <cfif VARIABLES.userManagerActionPageId GT 0>
                    <cfquery name="qUserManagerOwnedPage">
                        SELECT pag.*
                        FROM tb_paginas pag
                        INNER JOIN tb_paginas_usuarios pu ON pu.id_pagina = pag.id_pagina
                        WHERE pag.id_pagina = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>
                          AND pu.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                    </cfquery>
                    <cfif !qUserManagerOwnedPage.recordcount><cfthrow message="Página não vinculada a este usuário."/></cfif>

                    <!--- A edição comum não concede nem retira o selo de atleta, inclusive nas trocas de tipo. --->
                    <cfquery name="qUserManagerUpdatedPage">
                        UPDATE tb_paginas
                        SET nome = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerPageName#"/>,
                            apelido = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('apelido')#" null="#!len(userManagerFormValue('apelido'))#"/>,
                            tag = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerPageTag#"/>,
                            tag_prefix = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerPagePrefix#"/>,
                            descricao = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('descricao')#" null="#!len(userManagerFormValue('descricao'))#"/>,
                            cidade = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('pagina_cidade')#" null="#!len(userManagerFormValue('pagina_cidade'))#"/>,
                            uf = <cfqueryparam cfsqltype="cf_sql_varchar" value="#uCase(userManagerFormValue('pagina_uf'))#" null="#!len(userManagerFormValue('pagina_uf'))#"/>,
                            id_cidade = <cfqueryparam cfsqltype="cf_sql_integer" value="#val(userManagerFormValue('id_cidade'))#" null="#val(userManagerFormValue('id_cidade')) LTE 0#"/>,
                            path_imagem = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('path_imagem')#" null="#!len(userManagerFormValue('path_imagem'))#"/>,
                            verificado = CASE WHEN lower(trim(tag_prefix))='atleta' THEN verificado
                                ELSE <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.userManagerPageVerified#"/> END,
                            profissional = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('profissional')#"/>,
                            perfil_publico = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('perfil_publico')#"/>,
                            instagram = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('instagram')#" null="#!len(userManagerFormValue('instagram'))#"/>,
                            instagram_publico = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('instagram_publico')#"/>,
                            facebook = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('facebook')#" null="#!len(userManagerFormValue('facebook'))#"/>,
                            facebook_publico = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('facebook_publico')#"/>,
                            whatsapp = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('whatsapp')#" null="#!len(userManagerFormValue('whatsapp'))#"/>,
                            whatsapp_publico = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('whatsapp_publico')#"/>,
                            website = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('website')#" null="#!len(userManagerFormValue('website'))#"/>,
                            website_publico = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('website_publico')#"/>,
                            youtube = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('youtube')#" null="#!len(userManagerFormValue('youtube'))#"/>,
                            youtube_publico = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('youtube_publico')#"/>,
                            tiktok = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('tiktok')#" null="#!len(userManagerFormValue('tiktok'))#"/>,
                            tiktok_publico = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('tiktok_publico')#"/>,
                            loja = <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('loja')#" null="#!len(userManagerFormValue('loja'))#"/>,
                            loja_publico = <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('loja_publico')#"/>
                        WHERE id_pagina = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>
                          AND ((lower(trim(tag_prefix))='atleta') = <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.userManagerPageIsAthlete#"/>
                               OR (NOT verificado AND NOT EXISTS (
                                   SELECT 1 FROM rr_verified.profile_status(tb_paginas.id_pagina) WHERE active
                               )))
                        RETURNING id_pagina
                    </cfquery>
                    <cfif NOT qUserManagerUpdatedPage.recordcount>
                        <cfthrow message="Não é possível mudar o tipo de uma página com verificação ativa entre atleta e outro perfil."/>
                    </cfif>
                    <cfset userManagerAudit("pagina_atualizada", VARIABLES.userManagerActionUserId, VARIABLES.userManagerActionPageId, queryGetRow(qUserManagerOwnedPage, 1), { nome = VARIABLES.userManagerPageName, tag = VARIABLES.userManagerPageTag })/>
                <cfelse>
                    <cftransaction>
                        <cfquery name="qUserManagerInsertedPage">
                            INSERT INTO tb_paginas
                                (
                                    id_usuario_cadastro, nome, apelido, tag, tag_prefix, descricao, cidade, uf, id_cidade,
                                    path_imagem, verificado, profissional, perfil_publico,
                                    instagram, instagram_publico, facebook, facebook_publico,
                                    whatsapp, whatsapp_publico, website, website_publico,
                                    youtube, youtube_publico, tiktok, tiktok_publico, loja, loja_publico
                                )
                            VALUES (
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerPageName#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('apelido')#" null="#!len(userManagerFormValue('apelido'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerPageTag#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.userManagerPagePrefix#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('descricao')#" null="#!len(userManagerFormValue('descricao'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('pagina_cidade')#" null="#!len(userManagerFormValue('pagina_cidade'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#uCase(userManagerFormValue('pagina_uf'))#" null="#!len(userManagerFormValue('pagina_uf'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#val(userManagerFormValue('id_cidade'))#" null="#val(userManagerFormValue('id_cidade')) LTE 0#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('path_imagem')#" null="#!len(userManagerFormValue('path_imagem'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.userManagerPageVerified#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('profissional')#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('perfil_publico', true)#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('instagram')#" null="#!len(userManagerFormValue('instagram'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('instagram_publico')#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('facebook')#" null="#!len(userManagerFormValue('facebook'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('facebook_publico')#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('whatsapp')#" null="#!len(userManagerFormValue('whatsapp'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('whatsapp_publico')#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('website')#" null="#!len(userManagerFormValue('website'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('website_publico')#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('youtube')#" null="#!len(userManagerFormValue('youtube'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('youtube_publico')#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('tiktok')#" null="#!len(userManagerFormValue('tiktok'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('tiktok_publico')#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('loja')#" null="#!len(userManagerFormValue('loja'))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('loja_publico')#"/>
                            )
                            RETURNING id_pagina
                        </cfquery>
                        <cfset VARIABLES.userManagerActionPageId = val(qUserManagerInsertedPage.id_pagina)/>
                        <cfquery>
                            INSERT INTO tb_paginas_usuarios (id_pagina, id_usuario)
                            VALUES (
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>,
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                            )
                        </cfquery>
                        <cfquery>
                            INSERT INTO tb_paginas_gestao (id_pagina, ativo, excluido, id_usuario_alteracao)
                            VALUES (
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>,
                                true,
                                false,
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                            )
                        </cfquery>
                    </cftransaction>
                    <cfset userManagerAudit("pagina_criada", VARIABLES.userManagerActionUserId, VARIABLES.userManagerActionPageId, {}, { nome = VARIABLES.userManagerPageName, tag = VARIABLES.userManagerPageTag })/>
                </cfif>

                <cfif len(VARIABLES.userManagerPageImageTempFile) AND fileExists(VARIABLES.userManagerPageImageTempFile)>
                    <cfset VARIABLES.userManagerPageImageEndpoint = "https://roadrunners.run/api/upload_foto_atleta.cfm"/>
                    <cfset VARIABLES.userManagerPageImageTimestamp = numberFormat(createObject("java", "java.time.Instant").now().getEpochSecond(), "0")/>
                    <cfset VARIABLES.userManagerPageImageActorId = numberFormat(VARIABLES.userManagerActorId, "0")/>
                    <cfset VARIABLES.userManagerPageImagePageId = numberFormat(VARIABLES.userManagerActionPageId, "0")/>
                    <cfset VARIABLES.userManagerPageImageTargetId = numberFormat(VARIABLES.userManagerActionUserId, "0")/>
                    <cfset VARIABLES.userManagerPageImageDigest = lCase(hash(fileReadBinary(VARIABLES.userManagerPageImageTempFile), "SHA-256"))/>
                    <cfset VARIABLES.userManagerPageImagePayload = "profile-photo-v1."
                        & VARIABLES.userManagerPageImageTimestamp & "."
                        & VARIABLES.userManagerPageImageActorId & "."
                        & VARIABLES.userManagerPageImagePageId & "."
                        & VARIABLES.userManagerPageImageTargetId & "."
                        & VARIABLES.userManagerPageImageDigest/>
                    <cfset VARIABLES.userManagerPageImageSignature = lCase(hmac(VARIABLES.userManagerPageImagePayload, VARIABLES.userManagerPageImageSecret, "HmacSHA256", "UTF-8"))/>
                    <cfhttp url="#VARIABLES.userManagerPageImageEndpoint#"
                            method="post"
                            timeout="30"
                            throwonerror="false"
                            redirect="false"
                            result="userManagerPageImageHttpResult">
                        <cfhttpparam type="header" name="X-RR-Profile-Photo-Timestamp" value="#VARIABLES.userManagerPageImageTimestamp#"/>
                        <cfhttpparam type="header" name="X-RR-Profile-Photo-Signature" value="#VARIABLES.userManagerPageImageSignature#"/>
                        <cfhttpparam type="formfield" name="actor_id" value="#VARIABLES.userManagerPageImageActorId#"/>
                        <cfhttpparam type="formfield" name="id_pagina" value="#VARIABLES.userManagerPageImagePageId#"/>
                        <cfhttpparam type="formfield" name="id_usuario" value="#VARIABLES.userManagerPageImageTargetId#"/>
                        <cfhttpparam type="file" name="croppedImage" file="#VARIABLES.userManagerPageImageTempFile#" mimetype="#userManagerPageImageUpload.contentType#/#userManagerPageImageUpload.contentSubType#"/>
                    </cfhttp>
                    <cffile action="delete" file="#VARIABLES.userManagerPageImageTempFile#"/>
                    <cfset VARIABLES.userManagerPageImageHttpStatus = structKeyExists(userManagerPageImageHttpResult, "statusCode")
                        ? trim(userManagerPageImageHttpResult.statusCode & "")
                        : ""/>
                    <cfset VARIABLES.userManagerPageImageHttpStatusNumber = len(VARIABLES.userManagerPageImageHttpStatus) GTE 3
                        ? val(left(VARIABLES.userManagerPageImageHttpStatus, 3))
                        : 0/>
                    <cfset VARIABLES.userManagerPageImageResponse = structKeyExists(userManagerPageImageHttpResult, "fileContent")
                        AND isJSON(toString(userManagerPageImageHttpResult.fileContent))
                        ? deserializeJSON(toString(userManagerPageImageHttpResult.fileContent))
                        : {
                            success=false,
                            message=VARIABLES.userManagerPageImageHttpStatusNumber EQ 404
                                ? "O endpoint de upload de imagem não foi encontrado no Road Runners (HTTP 404)."
                                : (VARIABLES.userManagerPageImageHttpStatusNumber GTE 500
                                    ? "O Road Runners encontrou um erro ao processar a imagem (HTTP #VARIABLES.userManagerPageImageHttpStatusNumber#)."
                                    : (VARIABLES.userManagerPageImageHttpStatusNumber GT 0
                                        ? "O Road Runners respondeu HTTP #VARIABLES.userManagerPageImageHttpStatusNumber# sem uma confirmação válida."
                                        : "Não foi possível obter uma resposta válida do Road Runners."))
                        }/>
                    <cfif NOT structKeyExists(VARIABLES.userManagerPageImageResponse, "success") OR NOT VARIABLES.userManagerPageImageResponse.success>
                        <cfthrow message="#structKeyExists(VARIABLES.userManagerPageImageResponse, 'message') ? VARIABLES.userManagerPageImageResponse.message : 'Não foi possível enviar a imagem ao Road Runners.'#"/>
                    </cfif>
                    <cfset userManagerAudit("pagina_imagem_atualizada", VARIABLES.userManagerActionUserId, VARIABLES.userManagerActionPageId, {}, { url = structKeyExists(VARIABLES.userManagerPageImageResponse, "url") ? VARIABLES.userManagerPageImageResponse.url : "" })/>
                </cfif>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&aba=paginas&feedback=sucesso&mensagem=#urlEncodedFormat('Página salva com sucesso.')#"/>
            </cfcase>

            <cfcase value="alternar_pagina,excluir_pagina,restaurar_pagina">
                <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(VARIABLES.userManagerActionUserId, false, VARIABLES.userManagerAction EQ "restaurar_pagina")/>
                <cfif !VARIABLES.userManagerAccess.allowed><cfthrow message="#VARIABLES.userManagerAccess.message#"/></cfif>
                <cfquery name="qUserManagerPageOwnership">
                    SELECT pag.id_pagina, pag.nome, coalesce(gest.ativo, true) AS ativo, coalesce(gest.excluido, false) AS excluido
                    FROM tb_paginas pag
                    INNER JOIN tb_paginas_usuarios pu ON pu.id_pagina = pag.id_pagina
                    LEFT JOIN tb_paginas_gestao gest ON gest.id_pagina = pag.id_pagina
                    WHERE pag.id_pagina = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>
                      AND pu.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                </cfquery>
                <cfif !qUserManagerPageOwnership.recordcount><cfthrow message="Página não vinculada a este usuário."/></cfif>

                <cfif VARIABLES.userManagerAction EQ "alternar_pagina">
                    <cfset VARIABLES.userManagerNextActive = userManagerFormBoolean("ativo")/>
                    <cfif userManagerBoolean(qUserManagerPageOwnership.excluido)><cfthrow message="Restaure a página antes de ativá-la."/></cfif>
                    <cfquery>
                        INSERT INTO tb_paginas_gestao (id_pagina, ativo, excluido, motivo, data_alteracao, id_usuario_alteracao)
                        VALUES (
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>,
                            <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.userManagerNextActive#"/>,
                            false,
                            <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('motivo')#" null="#!len(userManagerFormValue('motivo'))#"/>,
                            now(),
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                        )
                        ON CONFLICT (id_pagina)
                        DO UPDATE SET ativo = excluded.ativo, motivo = excluded.motivo,
                                      data_alteracao = now(), id_usuario_alteracao = excluded.id_usuario_alteracao
                    </cfquery>
                    <cfset VARIABLES.userManagerPageActionName = VARIABLES.userManagerNextActive ? "pagina_ativada" : "pagina_desativada"/>
                <cfelseif VARIABLES.userManagerAction EQ "excluir_pagina">
                    <cfquery>
                        INSERT INTO tb_paginas_gestao
                            (id_pagina, ativo, excluido, motivo, data_alteracao, id_usuario_alteracao, data_exclusao, id_usuario_exclusao)
                        VALUES (
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>, false, true,
                            <cfqueryparam cfsqltype="cf_sql_varchar" value="#userManagerFormValue('motivo', 'Exclusão administrativa')#"/>, now(),
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>, now(),
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                        )
                        ON CONFLICT (id_pagina)
                        DO UPDATE SET ativo = false, excluido = true, motivo = excluded.motivo,
                                      data_alteracao = now(), id_usuario_alteracao = excluded.id_usuario_alteracao,
                                      data_exclusao = now(), id_usuario_exclusao = excluded.id_usuario_exclusao
                    </cfquery>
                    <cfset VARIABLES.userManagerPageActionName = "pagina_excluida"/>
                <cfelse>
                    <cfquery>
                        UPDATE tb_paginas_gestao
                        SET ativo = true, excluido = false, motivo = null, data_alteracao = now(),
                            id_usuario_alteracao = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>,
                            data_exclusao = null, id_usuario_exclusao = null
                        WHERE id_pagina = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionPageId#"/>
                    </cfquery>
                    <cfset VARIABLES.userManagerPageActionName = "pagina_restaurada"/>
                </cfif>

                <cfset userManagerAudit(VARIABLES.userManagerPageActionName, VARIABLES.userManagerActionUserId, VARIABLES.userManagerActionPageId, queryGetRow(qUserManagerPageOwnership, 1), { acao = VARIABLES.userManagerPageActionName })/>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&aba=paginas&feedback=sucesso&mensagem=#urlEncodedFormat('Status da página atualizado.')#"/>
            </cfcase>

            <cfcase value="vincular_resultado,desvincular_resultado">
                <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(VARIABLES.userManagerActionUserId)/>
                <cfif !VARIABLES.userManagerAccess.allowed><cfthrow message="#VARIABLES.userManagerAccess.message#"/></cfif>
                <cfset VARIABLES.userManagerResultId = val(userManagerFormValue("result_id", "0"))/>
                <cfif VARIABLES.userManagerResultId LTE 0><cfthrow message="Informe um ID de resultado válido."/></cfif>
                <cfquery name="qUserManagerResult">
                    SELECT id_resultado, id_usuario, nome, id_evento
                    FROM tb_resultados
                    WHERE id_resultado = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerResultId#"/>
                </cfquery>
                <cfif !qUserManagerResult.recordcount><cfthrow message="Resultado não encontrado."/></cfif>

                <cfif VARIABLES.userManagerAction EQ "vincular_resultado">
                    <cfif val(qUserManagerResult.id_usuario) GT 0 AND val(qUserManagerResult.id_usuario) NEQ VARIABLES.userManagerActionUserId>
                        <cfthrow message="Este resultado já está vinculado a outro usuário."/>
                    </cfif>
                    <cftransaction>
                        <cfquery>
                            UPDATE tb_resultados
                            SET id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                            WHERE id_resultado = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerResultId#"/>
                        </cfquery>
                        <cfquery>
                            INSERT INTO tb_resultados_vinculo
                                (id_resultado, id_usuario, vinculo_resultado, id_usuario_responsavel, vinculo_aprovado, data_aprovacao)
                            VALUES (
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerResultId#"/>,
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>,
                                true,
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>,
                                true,
                                now()
                            )
                            ON CONFLICT (id_resultado, id_usuario)
                            DO UPDATE SET vinculo_resultado = true, id_usuario_responsavel = excluded.id_usuario_responsavel,
                                          vinculo_aprovado = true, data_aprovacao = now()
                        </cfquery>
                    </cftransaction>
                    <cfset VARIABLES.userManagerResultActionName = "resultado_vinculado"/>
                <cfelse>
                    <cftransaction>
                        <cfquery>
                            UPDATE tb_resultados SET id_usuario = null
                            WHERE id_resultado = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerResultId#"/>
                              AND id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                        </cfquery>
                        <cfquery>
                            UPDATE tb_resultados_vinculo
                            SET vinculo_resultado = false, vinculo_aprovado = false, data_aprovacao = now(),
                                id_usuario_responsavel = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                            WHERE id_resultado = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerResultId#"/>
                              AND id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                        </cfquery>
                    </cftransaction>
                    <cfset VARIABLES.userManagerResultActionName = "resultado_desvinculado"/>
                </cfif>
                <cfset userManagerAudit(VARIABLES.userManagerResultActionName, VARIABLES.userManagerActionUserId, 0, queryGetRow(qUserManagerResult, 1), { id_resultado = VARIABLES.userManagerResultId })/>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&aba=resultados&feedback=sucesso&mensagem=#urlEncodedFormat('Vínculo do resultado atualizado.')#"/>
            </cfcase>

            <cfcase value="adicionar_vinculo_social,aprovar_vinculo_social,remover_vinculo_social">
                <cfset VARIABLES.userManagerAccess = userManagerMutationAccess(VARIABLES.userManagerActionUserId)/>
                <cfif !VARIABLES.userManagerAccess.allowed><cfthrow message="#VARIABLES.userManagerAccess.message#"/></cfif>
                <cfset VARIABLES.userManagerOriginPageId = val(userManagerFormValue("origin_page_id", "0"))/>
                <cfset VARIABLES.userManagerDestinationPageId = val(userManagerFormValue("destination_page_id", "0"))/>
                <cfif VARIABLES.userManagerOriginPageId LTE 0 OR VARIABLES.userManagerDestinationPageId LTE 0 OR VARIABLES.userManagerOriginPageId EQ VARIABLES.userManagerDestinationPageId>
                    <cfthrow message="Informe páginas de origem e destino válidas."/>
                </cfif>

                <cfquery name="qUserManagerSocialOwnership">
                    SELECT count(*) AS total
                    FROM tb_paginas_usuarios
                    WHERE id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActionUserId#"/>
                      AND id_pagina IN (
                          <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerOriginPageId#"/>,
                          <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerDestinationPageId#"/>
                      )
                </cfquery>
                <cfif val(qUserManagerSocialOwnership.total) LTE 0><cfthrow message="O vínculo não envolve uma página deste usuário."/></cfif>

                <cfquery name="qUserManagerSocialPages">
                    SELECT count(*) AS total FROM tb_paginas
                    WHERE id_pagina IN (
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerOriginPageId#"/>,
                        <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerDestinationPageId#"/>
                    )
                </cfquery>
                <cfif val(qUserManagerSocialPages.total) NEQ 2><cfthrow message="Uma das páginas informadas não existe."/></cfif>

                <cfif VARIABLES.userManagerAction EQ "adicionar_vinculo_social">
                    <cfquery>
                        INSERT INTO tb_paginas_vinculos
                            (id_pagina_origem, id_pagina_destino, tipo_vinculo, vinculo_validado, id_usuario_cadastro)
                        VALUES (
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerOriginPageId#"/>,
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerDestinationPageId#"/>,
                            1,
                            <cfqueryparam cfsqltype="cf_sql_bit" value="#userManagerFormBoolean('vinculo_validado', true)#"/>,
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerActorId#"/>
                        )
                        ON CONFLICT (id_pagina_origem, id_pagina_destino, tipo_vinculo)
                        DO UPDATE SET vinculo_validado = excluded.vinculo_validado,
                                      id_usuario_cadastro = excluded.id_usuario_cadastro
                    </cfquery>
                    <cfset VARIABLES.userManagerSocialActionName = "vinculo_social_adicionado"/>
                <cfelseif VARIABLES.userManagerAction EQ "aprovar_vinculo_social">
                    <cfquery>
                        UPDATE tb_paginas_vinculos SET vinculo_validado = true
                        WHERE id_pagina_origem = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerOriginPageId#"/>
                          AND id_pagina_destino = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerDestinationPageId#"/>
                          AND tipo_vinculo = 1
                    </cfquery>
                    <cfset VARIABLES.userManagerSocialActionName = "vinculo_social_aprovado"/>
                <cfelse>
                    <cfquery>
                        DELETE FROM tb_paginas_vinculos
                        WHERE id_pagina_origem = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerOriginPageId#"/>
                          AND id_pagina_destino = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerDestinationPageId#"/>
                          AND tipo_vinculo = 1
                    </cfquery>
                    <cfset VARIABLES.userManagerSocialActionName = "vinculo_social_removido"/>
                </cfif>
                <cfset userManagerAudit(VARIABLES.userManagerSocialActionName, VARIABLES.userManagerActionUserId, 0, {}, { origem = VARIABLES.userManagerOriginPageId, destino = VARIABLES.userManagerDestinationPageId })/>
                <cflocation addtoken="false" url="./?user_id=#VARIABLES.userManagerActionUserId#&aba=social&feedback=sucesso&mensagem=#urlEncodedFormat('Relacionamento atualizado.')#"/>
            </cfcase>

            <cfdefaultcase>
                <cfthrow message="Ação não reconhecida."/>
            </cfdefaultcase>
        </cfswitch>
        <cfcatch type="any">
            <cfif structKeyExists(VARIABLES, "userManagerPageImageTempFile")
                AND len(VARIABLES.userManagerPageImageTempFile)
                AND fileExists(VARIABLES.userManagerPageImageTempFile)>
                <cftry>
                    <cffile action="delete" file="#VARIABLES.userManagerPageImageTempFile#"/>
                    <cfcatch type="any">
                        <cflog type="warning" text="Não foi possível remover um arquivo temporário do envio de foto de perfil."/>
                    </cfcatch>
                </cftry>
            </cfif>
            <cfif VARIABLES.userManagerAction EQ "mesclar_usuarios">
                <cfset VARIABLES.userManagerErrorTarget = "&merge=1&merge_manter=" & VARIABLES.userManagerMergeKeepId & "&merge_migrar=" & VARIABLES.userManagerMergeSourceId/>
            <cfelse>
                <cfset VARIABLES.userManagerErrorTarget = VARIABLES.userManagerActionUserId GT 0 ? "&user_id=" & VARIABLES.userManagerActionUserId & "&aba=" & VARIABLES.userManagerRedirectTab : ""/>
            </cfif>
            <cfset VARIABLES.userManagerErrorUrl = "./?feedback=erro&mensagem=" & urlEncodedFormat(len(trim(cfcatch.message & "")) ? cfcatch.message : "Não foi possível concluir a operação.") & VARIABLES.userManagerErrorTarget/>
            <cflocation addtoken="false" url="#VARIABLES.userManagerErrorUrl#"/>
        </cfcatch>
    </cftry>
</cfif>

<cfquery name="qUserManagerCountries">
    SELECT cod_alpha2, coalesce(nome_pais_br, nome_pais) AS nome_pais
    FROM tb_paises_iso3166
    ORDER BY coalesce(nome_pais_br, nome_pais)
</cfquery>

<cfquery name="qUserManagerStates">
    SELECT uf, nome_uf FROM tb_uf ORDER BY nome_uf
</cfquery>

<cfset qUserManagerUser = queryNew("id")/>
<cfset qUserManagerPages = queryNew("id_pagina")/>
<cfset qUserManagerAgendas = queryNew("id_agenda")/>
<cfset qUserManagerResults = queryNew("id_resultado")/>
<cfset qUserManagerSocial = queryNew("id_pagina_origem")/>
<cfset qUserManagerAudit = queryNew("id_auditoria")/>
<cfset qUserManagerMergeKeepCandidates = queryNew("id")/>
<cfset qUserManagerMergeSourceCandidates = queryNew("id")/>
<cfset qUserManagerMergePreview = queryNew("keep_id")/>

<cfif VARIABLES.userManagerMergeMode>
    <cfif len(VARIABLES.userManagerMergeKeepSearch)>
        <cfquery name="qUserManagerMergeKeepCandidates">
            SELECT usr.id, usr.name, usr.email, usr.imagem_usuario,
                   count(DISTINCT pu.id_pagina) AS paginas,
                   count(DISTINCT res.id_resultado) AS resultados
            FROM tb_usuarios usr
            LEFT JOIN tb_paginas_usuarios pu ON pu.id_usuario = usr.id
            LEFT JOIN tb_resultados res ON res.id_usuario = usr.id
            WHERE usr.name ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerMergeKeepSearch#%"/>
               OR usr.email ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerMergeKeepSearch#%"/>
               <cfif isValid("integer", VARIABLES.userManagerMergeKeepSearch)>
                   OR usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#val(VARIABLES.userManagerMergeKeepSearch)#"/>
               </cfif>
            GROUP BY usr.id, usr.name, usr.email, usr.imagem_usuario
            ORDER BY usr.id DESC LIMIT 12
        </cfquery>
    </cfif>
    <cfif len(VARIABLES.userManagerMergeSourceSearch)>
        <cfquery name="qUserManagerMergeSourceCandidates">
            SELECT usr.id, usr.name, usr.email, usr.imagem_usuario,
                   count(DISTINCT pu.id_pagina) AS paginas,
                   count(DISTINCT res.id_resultado) AS resultados
            FROM tb_usuarios usr
            LEFT JOIN tb_paginas_usuarios pu ON pu.id_usuario = usr.id
            LEFT JOIN tb_resultados res ON res.id_usuario = usr.id
            WHERE usr.name ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerMergeSourceSearch#%"/>
               OR usr.email ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerMergeSourceSearch#%"/>
               <cfif isValid("integer", VARIABLES.userManagerMergeSourceSearch)>
                   OR usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#val(VARIABLES.userManagerMergeSourceSearch)#"/>
               </cfif>
            GROUP BY usr.id, usr.name, usr.email, usr.imagem_usuario
            ORDER BY usr.id DESC LIMIT 12
        </cfquery>
    </cfif>
    <cfif VARIABLES.userManagerMergeKeepId GT 0 AND VARIABLES.userManagerMergeSourceId GT 0 AND VARIABLES.userManagerMergeKeepId NEQ VARIABLES.userManagerMergeSourceId>
        <cfquery name="qUserManagerMergePreview">
            SELECT keep_usr.id AS keep_id, keep_usr.name AS keep_name, keep_usr.email AS keep_email,
                   source_usr.id AS source_id, source_usr.name AS source_name, source_usr.email AS source_email,
                   (SELECT count(DISTINCT id_pagina) FROM tb_paginas_usuarios WHERE id_usuario = source_usr.id) AS source_pages,
                   (
                       SELECT count(*)
                       FROM (
                           SELECT id_resultado FROM tb_resultados WHERE id_usuario = source_usr.id
                           UNION
                           SELECT id_resultado FROM tb_resultados_vinculo WHERE id_usuario = source_usr.id
                       ) source_resultados_unicos
                   ) AS source_results_total,
                   <cfif VARIABLES.userManagerHasAgendas>(SELECT count(*) FROM tb_agendas WHERE id_usuario = source_usr.id)<cfelse>0</cfif> AS source_agendas,
                   (SELECT count(*) FROM tb_paginas_vinculos WHERE id_pagina_origem IN (SELECT id_pagina FROM tb_paginas_usuarios WHERE id_usuario = source_usr.id)
                                                        OR id_pagina_destino IN (SELECT id_pagina FROM tb_paginas_usuarios WHERE id_usuario = source_usr.id)) AS source_social
            FROM tb_usuarios keep_usr CROSS JOIN tb_usuarios source_usr
            WHERE keep_usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerMergeKeepId#"/>
              AND source_usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerMergeSourceId#"/>
        </cfquery>
    </cfif>
</cfif>

<cfif VARIABLES.userManagerUserId GT 0>
    <cfquery name="qUserManagerUser">
        SELECT usr.id, usr.name, usr.email, usr.is_email_verified, usr.data_criacao,
               usr.ddd_usuario, usr.telefone_usuario, usr.imagem_usuario, usr.is_admin, usr.optin_usuario,
               usr.strava_id, usr.strava_profile, usr.data_alteracao, usr.username, usr.tag_usuario,
               (
                   usr.strava_id IS NOT NULL
                   OR nullif(trim(usr.strava_code), '') IS NOT NULL
                   OR nullif(trim(usr.strava_access_token), '') IS NOT NULL
                   OR nullif(trim(usr.strava_refresh_token), '') IS NOT NULL
               ) AS strava_conectado,
               concat(usr.id,':',usr.strava_id,':',usr.xmin) AS strava_revision,
               EXISTS (SELECT 1 FROM tb_usuarios other
                       WHERE other.strava_id=usr.strava_id AND other.id<>usr.id) AS strava_shared,
               (coalesce(usr.strava_id,0)>0 AND (
                   nullif(trim(usr.strava_refresh_token),'') IS NOT NULL OR
                   (nullif(trim(usr.strava_access_token),'') IS NOT NULL
                    AND coalesce(usr.strava_expires_at,0)>extract(epoch FROM now()))
               )) AS strava_revocable,
               #preserveSingleQuotes(VARIABLES.businessStravaStatusSql)# AS strava_status,
               usr.url_usuario, usr.fonte_lead, usr.cidade, usr.estado, usr.data_nascimento, usr.aka,
               usr.assessoria, usr.is_dev, usr.is_partner, usr.genero, usr.cbat, usr.pais, usr.cep,
               usr.ddi_usuario, usr.endereco, usr.manychat_subscriber_id, usr.ano_nascimento,
               <cfif VARIABLES.userManagerSchemaReady>
                   coalesce(gest.ativo, true) AS gestao_ativo,
                   coalesce(gest.excluido, false) AS gestao_excluido,
                   gest.motivo AS gestao_motivo,
                   gest.data_alteracao AS gestao_data_alteracao,
                   gest.data_exclusao AS gestao_data_exclusao,
               <cfelse>
                   true AS gestao_ativo,
                   false AS gestao_excluido,
                   null::text AS gestao_motivo,
                   null::timestamp AS gestao_data_alteracao,
                   null::timestamp AS gestao_data_exclusao,
               </cfif>
               (SELECT count(*) FROM tb_paginas_usuarios pu WHERE pu.id_usuario = usr.id) AS total_paginas,
               (
                   SELECT count(*)
                   FROM (
                       SELECT res.id_resultado
                       FROM tb_resultados res
                       WHERE res.id_usuario = usr.id

                       UNION

                       SELECT vin.id_resultado
                       FROM tb_resultados_vinculo vin
                       WHERE vin.id_usuario = usr.id
                         AND vin.vinculo_resultado = true
                   ) resultados_usuario
               ) AS total_resultados,
               <cfif VARIABLES.userManagerHasAgendas>
                   (SELECT count(*) FROM tb_agendas age WHERE age.id_usuario = usr.id) AS total_agendas
               <cfelse>
                   0::bigint AS total_agendas
               </cfif>
        FROM tb_usuarios usr
        <cfif VARIABLES.userManagerSchemaReady>
            LEFT JOIN tb_usuarios_gestao gest ON gest.id_usuario = usr.id
        </cfif>
        WHERE usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>
    </cfquery>

    <cfif NOT qUserManagerUser.recordcount>
        <cflocation addtoken="false" url="./?feedback=erro&mensagem=#urlEncodedFormat('Usuário não encontrado.')#"/>
    </cfif>
    <cfif VARIABLES.userManagerSchemaReady AND VARIABLES.userManagerTab EQ "conta" AND VARIABLES.userManagerActorCanManageAll
        AND userManagerBoolean(qUserManagerUser.gestao_excluido)>
        <cfset VARIABLES.userManagerDeletionMailView = userManagerRefreshDeletionMail(VARIABLES.userManagerUserId)/>
        <cfset VARIABLES.userManagerDeletionMailRetry = userManagerCanRetryDeletionMail(VARIABLES.userManagerDeletionMailView)/>
    </cfif>

    <cfif VARIABLES.userManagerStravaAllowed AND qUserManagerUser.strava_status EQ "ativo"
        AND userManagerBoolean(qUserManagerUser.gestao_ativo) AND NOT userManagerBoolean(qUserManagerUser.gestao_excluido)>
        <cfset qUserManagerStravaChallenges = userManagerStravaChallenges(VARIABLES.userManagerUserId)/>
    </cfif>

    <cfif qUserManagerUser.recordcount>
        <cfquery name="qUserManagerPages">
            SELECT pag.*,
                   <cfif VARIABLES.userManagerTab EQ "paginas" AND NOT VARIABLES.userManagerCanManageContributor>
                       CASE WHEN pag.tag_prefix='atleta' THEN (SELECT active FROM rr_verified.profile_status(pag.id_pagina))
                            ELSE pag.verificado END AS verified_active,
                   </cfif>
                   <cfif VARIABLES.userManagerSchemaReady>
                       coalesce(gest.ativo, true) AS gestao_ativo,
                       coalesce(gest.excluido, false) AS gestao_excluido,
                       gest.motivo AS gestao_motivo,
                   <cfelse>
                       true AS gestao_ativo,
                       false AS gestao_excluido,
                       null::text AS gestao_motivo,
                   </cfif>
                   (SELECT count(*) FROM tb_paginas_vinculos vin WHERE vin.id_pagina_destino = pag.id_pagina AND vin.tipo_vinculo = 1 AND vin.vinculo_validado = true) AS seguidores,
                   (SELECT count(*) FROM tb_paginas_vinculos vin WHERE vin.id_pagina_origem = pag.id_pagina AND vin.tipo_vinculo = 1 AND vin.vinculo_validado = true) AS seguindo
            FROM tb_paginas pag
            INNER JOIN tb_paginas_usuarios pu ON pu.id_pagina = pag.id_pagina
            <cfif VARIABLES.userManagerSchemaReady>
                LEFT JOIN tb_paginas_gestao gest ON gest.id_pagina = pag.id_pagina
            </cfif>
            WHERE pu.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>
            ORDER BY <cfif VARIABLES.userManagerSchemaReady>coalesce(gest.excluido, false), coalesce(gest.ativo, true) DESC,</cfif> pag.id_pagina
        </cfquery>

        <cfif VARIABLES.userManagerCanManageContributor AND qUserManagerPages.recordcount>
            <cfset VARIABLES.userManagerContributors = VARIABLES.userContributorService.forUser(VARIABLES.userManagerUserId)/>
            <cfloop query="qUserManagerPages">
                <cfif compare(qUserManagerPages.tag_prefix,"atleta") EQ 0>
                    <cfset VARIABLES.userManagerVerifiedProfiles[qUserManagerPages.id_pagina & ""] = VARIABLES.userVerifiedService.detail(
                        qUserManagerPages.id_pagina,VARIABLES.userVerifiedSigningKey,VARIABLES.userManagerUserId)/>
                </cfif>
            </cfloop>
        </cfif>

        <cfif VARIABLES.userManagerTab EQ "agendas" AND VARIABLES.userManagerHasAgendas>
            <cfquery name="qUserManagerAgendas">
                SELECT age.id_agenda, age.nome, age.descricao, age.modo, age.status, age.dominio_permitido,
                       age.data_criacao, age.data_atualizacao,
                       (SELECT count(*) FROM tb_agenda_eventos evt WHERE evt.id_agenda = age.id_agenda) AS eventos_manuais,
                       (SELECT count(*) FROM tb_agenda_filtros fil WHERE fil.id_agenda = age.id_agenda) AS filtros
                FROM tb_agendas age
                WHERE age.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>
                ORDER BY age.data_atualizacao DESC, age.id_agenda DESC
                LIMIT 100
            </cfquery>
        </cfif>

        <cfif VARIABLES.userManagerTab EQ "resultados">
            <cfquery name="qUserManagerResults">
                WITH resultados_usuario AS (
                    SELECT res.id_resultado, true AS vinculo_direto
                    FROM tb_resultados res
                    WHERE res.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>

                    UNION ALL

                    SELECT vin.id_resultado, false AS vinculo_direto
                    FROM tb_resultados_vinculo vin
                    WHERE vin.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>
                      AND vin.vinculo_resultado = true
                      AND NOT EXISTS (
                          SELECT 1
                          FROM tb_resultados res_direto
                          WHERE res_direto.id_resultado = vin.id_resultado
                            AND res_direto.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>
                      )
                )
                SELECT res.id_resultado, res.id_evento, res.nome, res.num_peito, res.modalidade, res.percurso,
                       res.tempo_total, res.classificacao_total, res.data_nascimento,
                       evt.nome_evento, evt.data_final, evt.cidade, evt.estado, evt.tag,
                       usrres.vinculo_direto
                FROM resultados_usuario usrres
                INNER JOIN tb_resultados res ON res.id_resultado = usrres.id_resultado
                INNER JOIN tb_evento_corridas evt ON evt.id_evento = res.id_evento
                ORDER BY evt.data_final DESC, res.id_resultado DESC
                LIMIT 200
            </cfquery>
        </cfif>

        <cfif VARIABLES.userManagerTab EQ "social">
            <cfquery name="qUserManagerSocial">
                SELECT vin.id_pagina_origem, vin.id_pagina_destino, vin.vinculo_validado, vin.data_cadastramento,
                       origem.nome AS origem_nome, origem.tag AS origem_tag, origem.tag_prefix AS origem_prefix,
                       destino.nome AS destino_nome, destino.tag AS destino_tag, destino.tag_prefix AS destino_prefix,
                       EXISTS (
                           SELECT 1 FROM tb_paginas_usuarios own_origin
                           WHERE own_origin.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>
                             AND own_origin.id_pagina = vin.id_pagina_origem
                       ) AS usuario_seguindo
                FROM tb_paginas_vinculos vin
                INNER JOIN tb_paginas origem ON origem.id_pagina = vin.id_pagina_origem
                INNER JOIN tb_paginas destino ON destino.id_pagina = vin.id_pagina_destino
                WHERE vin.tipo_vinculo = 1
                  AND (
                      vin.id_pagina_origem IN (SELECT id_pagina FROM tb_paginas_usuarios WHERE id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>)
                      OR vin.id_pagina_destino IN (SELECT id_pagina FROM tb_paginas_usuarios WHERE id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>)
                  )
                ORDER BY vin.data_cadastramento DESC
                LIMIT 300
            </cfquery>
        </cfif>

        <cfif VARIABLES.userManagerTab EQ "auditoria" AND VARIABLES.userManagerSchemaReady>
            <cfquery name="qUserManagerAudit">
                SELECT aud.*, autor.name AS autor_nome, pag.nome AS pagina_nome
                FROM tb_usuarios_gestao_auditoria aud
                LEFT JOIN tb_usuarios autor ON autor.id = aud.id_usuario_autor
                LEFT JOIN tb_paginas pag ON pag.id_pagina = aud.id_pagina_alvo
                WHERE aud.id_usuario_alvo = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerUserId#"/>
                ORDER BY aud.data_criacao DESC, aud.id_auditoria DESC
                LIMIT 150
            </cfquery>
        </cfif>
    </cfif>
<cfelseif VARIABLES.userManagerInactiveTab>
    <cfsetting requesttimeout="50"/>
    <cfset VARIABLES.stravaListError = false/>
    <cfset VARIABLES.stravaCutoff = ""/>
    <cfset VARIABLES.siPage = 1/>
    <cfset VARIABLES.siPages = 1/>
    <cfset VARIABLES.siTotal = 0/>
    <cfset VARIABLES.siEligibleTotal = 0/>
    <cfset VARIABLES.siBatchContext = ""/>
    <cfset VARIABLES.siFilters = userManagerStravaFilters({})/>
    <cftry>
        <cfset VARIABLES.siFilters = userManagerStravaFilters(URL)/>
        <cfset VARIABLES.siRequestedPage = structKeyExists(URL,"si_pagina") AND reFind("^[1-9][0-9]{0,5}$",URL.si_pagina) ? val(URL.si_pagina) : 1/>
        <cfset qStravaInativos = userManagerStravaInactive(filters=VARIABLES.siFilters,requestedPage=VARIABLES.siRequestedPage)/>
        <cfif qStravaInativos.recordCount>
            <cfset VARIABLES.stravaCutoff = qStravaInativos.cutoff[1]/>
            <cfset VARIABLES.siTotal = qStravaInativos.total_rows[1]/>
            <cfset VARIABLES.siEligibleTotal = qStravaInativos.eligible_total[1]/>
            <cfset VARIABLES.siPage = qStravaInativos.page_no[1]/>
            <cfset VARIABLES.siPages = qStravaInativos.pages[1]/>
            <cfset VARIABLES.siBatchContext = userManagerStravaView(VARIABLES.siFilters,VARIABLES.siPage)/>
        </cfif>
        <cfcatch type="any">
            <cfset VARIABLES.stravaListError = true/>
            <cfset qStravaInativos = queryNew("id")/>
            <cflog file="application" type="error" text="Falha na consulta de inativos do Strava (#cfcatch.type#)."/>
        </cfcatch>
    </cftry>
    <cfset VARIABLES.siPageHref = "./?aba=strava_inativos&pagina=" & VARIABLES.userManagerPage
        & "&busca=" & urlEncodedFormat(VARIABLES.userManagerSearch) & "&status=" & VARIABLES.userManagerStatus
        & "&papel=" & VARIABLES.userManagerRole & "&aquisicao_dias=" & (structKeyExists(URL,"aquisicao_dias") ? val(URL.aquisicao_dias) : 30)/>
    <cfloop list="desafios,go,atividade,cadastro,vinculo,busca" index="VARIABLES.siKey">
        <cfset VARIABLES.siPageHref &= "&si_" & VARIABLES.siKey & "=" & urlEncodedFormat(VARIABLES.siFilters[VARIABLES.siKey])/>
    </cfloop>
    <cfset VARIABLES.siPageHref &= "&si_pagina="/>
    <cfset VARIABLES.siCurrentHref = VARIABLES.siPageHref & VARIABLES.siPage/>
<cfelseif !VARIABLES.userManagerIsNew>
    <cfquery name="qUserManagerStats">
        SELECT count(*) AS total,
               count(*) FILTER (WHERE <cfif VARIABLES.userManagerSchemaReady>coalesce(gest.ativo, true) AND NOT coalesce(gest.excluido, false)<cfelse>true</cfif>) AS ativos,
               count(*) FILTER (WHERE <cfif VARIABLES.userManagerSchemaReady>NOT coalesce(gest.ativo, true) AND NOT coalesce(gest.excluido, false)<cfelse>false</cfif>) AS inativos,
               count(*) FILTER (WHERE <cfif VARIABLES.userManagerSchemaReady>coalesce(gest.excluido, false)<cfelse>false</cfif>) AS excluidos,
               count(*) FILTER (WHERE usr.strava_id IS NOT NULL) AS com_strava
        FROM tb_usuarios usr
        <cfif VARIABLES.userManagerSchemaReady>
            LEFT JOIN tb_usuarios_gestao gest ON gest.id_usuario = usr.id
        </cfif>
    </cfquery>

    <cfset VARIABLES.userAcquisitionReady = false/>
    <cfset VARIABLES.userAcquisitionMetrics = new services.UserAcquisitionMetrics()/>
    <cfset VARIABLES.userAcquisitionDays = VARIABLES.userAcquisitionMetrics.period(structKeyExists(URL,"aquisicao_dias") ? URL.aquisicao_dias : 30)/>
    <cftry>
        <cfset VARIABLES.userAcquisition = VARIABLES.userAcquisitionMetrics.load(VARIABLES.userAcquisitionDays)/>
        <cfset VARIABLES.userAcquisitionReady = true/>
        <cfcatch type="any">
            <!--- Metrics are read-only and optional; a failure must not block user operations. --->
            <cflog file="business-user-acquisition" type="warning" text="acquisition_metrics_unavailable"/>
        </cfcatch>
    </cftry>

    <cfquery name="qUserManagerTotal">
        SELECT count(*) AS total
        FROM tb_usuarios usr
        <cfif VARIABLES.userManagerSchemaReady>
            LEFT JOIN tb_usuarios_gestao gest ON gest.id_usuario = usr.id
        </cfif>
        WHERE 1 = 1
        <cfif len(VARIABLES.userManagerSearch)>
            AND (
                usr.name ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerSearch#%"/>
                OR usr.email ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerSearch#%"/>
                OR usr.username ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerSearch#%"/>
                <cfif isValid("integer", VARIABLES.userManagerSearch)>
                    OR usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#val(VARIABLES.userManagerSearch)#"/>
                </cfif>
            )
        </cfif>
        <cfif VARIABLES.userManagerSchemaReady>
            <cfswitch expression="#VARIABLES.userManagerStatus#">
                <cfcase value="ativos">AND coalesce(gest.ativo, true) = true AND coalesce(gest.excluido, false) = false</cfcase>
                <cfcase value="inativos">AND coalesce(gest.ativo, true) = false AND coalesce(gest.excluido, false) = false</cfcase>
                <cfcase value="excluidos">AND coalesce(gest.excluido, false) = true</cfcase>
            </cfswitch>
        </cfif>
        <cfswitch expression="#VARIABLES.userManagerRole#">
            <cfcase value="admin">AND usr.is_admin = true</cfcase>
            <cfcase value="dev">AND usr.is_dev = true</cfcase>
            <cfcase value="partner">AND usr.is_partner = true</cfcase>
            <cfcase value="com_strava">AND usr.strava_id IS NOT NULL</cfcase>
            <cfcase value="strava_reconectar">AND (#preserveSingleQuotes(VARIABLES.businessStravaStatusSql)#) IN ('sem_permissao', 'reconectar')</cfcase>
            <cfcase value="sem_pagina">AND NOT EXISTS (SELECT 1 FROM tb_paginas_usuarios pu WHERE pu.id_usuario = usr.id)</cfcase>
        </cfswitch>
    </cfquery>
    <cfset VARIABLES.userManagerTotal = val(qUserManagerTotal.total)/>
    <cfset VARIABLES.userManagerPagesTotal = max(1, ceiling(VARIABLES.userManagerTotal / VARIABLES.userManagerPerPage))/>
    <cfif VARIABLES.userManagerPage GT VARIABLES.userManagerPagesTotal>
        <cfset VARIABLES.userManagerPage = VARIABLES.userManagerPagesTotal/>
        <cfset VARIABLES.userManagerOffset = (VARIABLES.userManagerPage - 1) * VARIABLES.userManagerPerPage/>
    </cfif>

    <cfquery name="qUserManagerUsers">
        SELECT usr.id, usr.name, usr.email, usr.username, usr.imagem_usuario, usr.strava_profile, usr.strava_id,
               #preserveSingleQuotes(VARIABLES.businessStravaStatusSql)# AS strava_status,
               usr.is_admin, usr.is_dev, usr.is_partner, usr.data_criacao, usr.data_alteracao,
               <cfif VARIABLES.userManagerSchemaReady>
                   coalesce(gest.ativo, true) AS gestao_ativo,
                   coalesce(gest.excluido, false) AS gestao_excluido,
                   gest.motivo AS gestao_motivo,
               <cfelse>
                   true AS gestao_ativo,
                   false AS gestao_excluido,
                   null::text AS gestao_motivo,
               </cfif>
               page_info.total_paginas,
               page_info.pagina_principal,
               page_info.pagina_tag,
               (SELECT count(*) FROM tb_resultados res WHERE res.id_usuario = usr.id) AS total_resultados
        FROM tb_usuarios usr
        <cfif VARIABLES.userManagerSchemaReady>
            LEFT JOIN tb_usuarios_gestao gest ON gest.id_usuario = usr.id
        </cfif>
        LEFT JOIN LATERAL (
            SELECT count(*) AS total_paginas,
                   min(pag.nome) AS pagina_principal,
                   min(pag.tag) AS pagina_tag
            FROM tb_paginas_usuarios pu
            INNER JOIN tb_paginas pag ON pag.id_pagina = pu.id_pagina
            WHERE pu.id_usuario = usr.id
        ) page_info ON true
        WHERE 1 = 1
        <cfif len(VARIABLES.userManagerSearch)>
            AND (
                usr.name ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerSearch#%"/>
                OR usr.email ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerSearch#%"/>
                OR usr.username ILIKE <cfqueryparam cfsqltype="cf_sql_varchar" value="%#VARIABLES.userManagerSearch#%"/>
                <cfif isValid("integer", VARIABLES.userManagerSearch)>
                    OR usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#val(VARIABLES.userManagerSearch)#"/>
                </cfif>
            )
        </cfif>
        <cfif VARIABLES.userManagerSchemaReady>
            <cfswitch expression="#VARIABLES.userManagerStatus#">
                <cfcase value="ativos">AND coalesce(gest.ativo, true) = true AND coalesce(gest.excluido, false) = false</cfcase>
                <cfcase value="inativos">AND coalesce(gest.ativo, true) = false AND coalesce(gest.excluido, false) = false</cfcase>
                <cfcase value="excluidos">AND coalesce(gest.excluido, false) = true</cfcase>
            </cfswitch>
        </cfif>
        <cfswitch expression="#VARIABLES.userManagerRole#">
            <cfcase value="admin">AND usr.is_admin = true</cfcase>
            <cfcase value="dev">AND usr.is_dev = true</cfcase>
            <cfcase value="partner">AND usr.is_partner = true</cfcase>
            <cfcase value="com_strava">AND usr.strava_id IS NOT NULL</cfcase>
            <cfcase value="strava_reconectar">AND (#preserveSingleQuotes(VARIABLES.businessStravaStatusSql)#) IN ('sem_permissao', 'reconectar')</cfcase>
            <cfcase value="sem_pagina">AND NOT EXISTS (SELECT 1 FROM tb_paginas_usuarios pu WHERE pu.id_usuario = usr.id)</cfcase>
        </cfswitch>
        ORDER BY usr.id DESC
        LIMIT <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerPerPage#"/>
        OFFSET <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.userManagerOffset#"/>
    </cfquery>
</cfif>

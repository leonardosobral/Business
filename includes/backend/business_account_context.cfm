<cfset VARIABLES.businessRealIsAdmin = false/>
<cfset VARIABLES.businessEffectiveIsAdmin = false/>
<cfset VARIABLES.businessDirectCompanyContext = structKeyExists(REQUEST,"businessAccessContext")
    AND (REQUEST.businessAccessContext.accessMode ?: "") EQ "DIRECT"
    AND val(REQUEST.businessAccessContext.accountId ?: 0) GT 0/>
<cfset VARIABLES.businessAccountSimulationActive = false/>
<cfset VARIABLES.businessSimulatedAccountId = ""/>
<cfset VARIABLES.businessActiveAccountId = ""/>
<cfset VARIABLES.businessActiveAccountName = ""/>
<cfset VARIABLES.businessAccountSelectionRequired = false/>
<cfset VARIABLES.businessAccountSwitchAvailable = false/>
<cfset VARIABLES.businessAccountContextCsrf = ""/>
<cfset VARIABLES.businessEffectiveAccountIds = "0"/>
<cfset VARIABLES.businessEffectiveAccountManagerIds = "0"/>
<cfset VARIABLES.businessEffectiveAccountOperatorIds = "0"/>
<cfset VARIABLES.businessEffectiveAccountViewerIds = "0"/>
<cfset VARIABLES.businessCurrentAccountRole = ""/>
<cfset VARIABLES.businessCurrentAccountIsMedical = false/>
<cfset VARIABLES.businessPendingAccountId = ""/>
<cfset VARIABLES.businessPendingAccountName = ""/>
<cfset VARIABLES.businessPendingAccountRole = ""/>
<cfset VARIABLES.businessPendingRegistrationId = ""/>
<cfset VARIABLES.businessEffectiveUserIds = isDefined("REQUEST.businessIdentity.id") ? trim(REQUEST.businessIdentity.id) : "0"/>
<cfset VARIABLES.businessEffectivePaginaIds = "0"/>
<cfset VARIABLES.businessAccountContextTablesReady = false/>

<cfset qBusinessAccountContextOptions = QueryNew("id_conta,nome_conta,status,total_usuarios")/>
<cfset qBusinessAccountContextAccounts = QueryNew("id_conta,nome_conta,status,papel")/>
<cfset qBusinessSimulatedAccount = QueryNew("id_conta,nome_conta,status")/>
<cfset qBusinessAccountContextMemberships = QueryNew("id_conta,papel,status")/>
<cfset qBusinessAccountContextUsers = QueryNew("id_usuario,name,email,papel,status")/>
<cfset qBusinessAccountContextPages = QueryNew("id_pagina")/>
<cfset qBusinessPendingAccount = QueryNew("id_conta,nome_conta,papel,id_solicitacao")/>

<cfif structKeyExists(REQUEST,"businessAccessContext") AND REQUEST.businessAccessContext.accessMode EQ "DELEGATED">
    <cfset VARIABLES.businessAccountContextTablesReady=true/>
    <cfset VARIABLES.businessAccountSwitchAvailable=true/>
    <cfset VARIABLES.businessEffectiveUserIds="0"/>
    <cfset VARIABLES.businessEffectivePaginaIds="0"/>
    <cfset VARIABLES.businessActiveAccountId=REQUEST.businessAccessContext.accountId/>
    <cfset VARIABLES.businessEffectiveAccountIds=REQUEST.businessAccessContext.accountId/>
    <cfset VARIABLES.businessEffectiveAccountViewerIds=REQUEST.businessAccessContext.accountId/>
    <cfset VARIABLES.businessCurrentAccountRole="DELEGATED"/>
    <cfquery name="qBusinessDelegatedAccount" datasource="runnerhub">
        SELECT nome_conta FROM tb_contas WHERE id_conta=<cfqueryparam cfsqltype="cf_sql_bigint" value="#REQUEST.businessAccessContext.accountId#"/>
    </cfquery>
    <cfset VARIABLES.businessActiveAccountName=qBusinessDelegatedAccount.nome_conta/>
    <cfexit method="exittemplate"/>
</cfif>

<cfif isDefined("qPerfil") AND qPerfil.recordcount>
    <cfif isDefined("qPerfil.is_admin")>
        <cfif IsBoolean(qPerfil.is_admin)>
            <cfset VARIABLES.businessRealIsAdmin = qPerfil.is_admin/>
        <cfelseif ListFindNoCase("true,1,yes,sim", trim(qPerfil.is_admin))>
            <cfset VARIABLES.businessRealIsAdmin = true/>
        </cfif>
    </cfif>

    <cfset VARIABLES.businessEffectiveIsAdmin = VARIABLES.businessRealIsAdmin AND NOT VARIABLES.businessDirectCompanyContext/>

    <cfif isDefined("qPerfil.id_pagina") AND len(trim(ValueList(qPerfil.id_pagina)))>
        <cfset VARIABLES.businessEffectivePaginaIds = ValueList(qPerfil.id_pagina)/>
    </cfif>

    <cftry>
        <cfquery name="qBusinessAccountContextTableCheck">
            SELECT table_name
            FROM information_schema.tables
            WHERE table_schema = 'public'
              AND table_name IN (
                <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_contas"/>,
                <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_usuarios"/>,
                <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_eventos"/>,
                <cfqueryparam cfsqltype="cf_sql_varchar" value="tb_conta_cadastro_solicitacoes"/>
              )
        </cfquery>

        <cfset VARIABLES.businessAccountContextTableNames = ValueList(qBusinessAccountContextTableCheck.table_name)/>
        <cfset VARIABLES.businessAccountContextTablesReady = ListFindNoCase(VARIABLES.businessAccountContextTableNames, "tb_contas")
            AND ListFindNoCase(VARIABLES.businessAccountContextTableNames, "tb_conta_usuarios")
            AND ListFindNoCase(VARIABLES.businessAccountContextTableNames, "tb_conta_eventos")
            AND ListFindNoCase(VARIABLES.businessAccountContextTableNames, "tb_conta_cadastro_solicitacoes")/>

        <cfif VARIABLES.businessAccountContextTablesReady>
            <cfquery name="qBusinessPendingAccount">
                SELECT cont.id_conta,
                       cont.nome_conta,
                       cu.papel::text AS papel,
                       sol.id_solicitacao,
                       sol.origem_gestora_id
                FROM tb_conta_usuarios cu
                INNER JOIN tb_contas cont ON cont.id_conta = cu.id_conta
                LEFT JOIN LATERAL (
                    SELECT cad.id_solicitacao,
                      <cfif structKeyExists(APPLICATION,"businessAccountDelegationEnabled") AND APPLICATION.businessAccountDelegationEnabled>cad.origem_gestora_id<cfelse>NULL::bigint AS origem_gestora_id</cfif>
                    FROM tb_conta_cadastro_solicitacoes cad
                    WHERE cad.id_conta = cont.id_conta
                      AND (cad.id_usuario = cu.id_usuario
                      <cfif structKeyExists(APPLICATION,"businessAccountDelegationEnabled") AND APPLICATION.businessAccountDelegationEnabled>
                      OR (
                        cad.origem_gestora_id IS NOT NULL
                        AND EXISTS (
                          SELECT 1 FROM tb_conta_gestao_convites owner_invite
                          WHERE owner_invite.id_conta = cont.id_conta
                            AND owner_invite.id_vinculo = cad.gestao_vinculo_id
                            AND owner_invite.tipo = 'TITULAR'
                            AND owner_invite.status = 'ACEITO'
                            AND owner_invite.id_usuario_aceite = cu.id_usuario
                        )
                      )
                      </cfif>)
                      AND cad.status = 'PENDENTE'::status_conta_cadastro_solicitacao
                    ORDER BY cad.data_criacao DESC
                    LIMIT 1
                ) sol ON true
                WHERE cu.id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qPerfil.id#"/>
                  AND cu.status = 'ATIVO'::status_usuario_conta
                  AND cu.papel = 'OWNER'::papel_usuario_conta
                  AND cont.status = 'PENDENTE'::status_conta
                  AND NOT EXISTS (
                      SELECT 1
                      FROM tb_conta_usuarios active_cu
                      INNER JOIN tb_contas active_cont ON active_cont.id_conta = active_cu.id_conta
                      WHERE active_cu.id_usuario = cu.id_usuario
                        AND active_cu.status = 'ATIVO'::status_usuario_conta
                        AND active_cont.status = 'ATIVA'::status_conta
                  )
                ORDER BY cont.data_criacao DESC
                LIMIT 1
            </cfquery>

            <cfif qBusinessPendingAccount.recordcount>
                <cfset VARIABLES.businessPendingAccountId = qBusinessPendingAccount.id_conta/>
                <cfset VARIABLES.businessPendingAccountName = qBusinessPendingAccount.nome_conta/>
                <cfset VARIABLES.businessPendingAccountRole = qBusinessPendingAccount.papel/>
                <cfif len(trim(qBusinessPendingAccount.id_solicitacao & ""))>
                    <cfset VARIABLES.businessPendingRegistrationId = qBusinessPendingAccount.id_solicitacao/>
                </cfif>
            </cfif>

            <cfif NOT StructKeyExists(SESSION, "businessAccountContextCsrf")
                OR NOT len(trim(SESSION.businessAccountContextCsrf & ""))>
                <cfset SESSION.businessAccountContextCsrf = lCase(hash(createUUID() & now() & getTickCount(), "SHA-256"))/>
            </cfif>
            <cfset VARIABLES.businessAccountContextCsrf = SESSION.businessAccountContextCsrf/>

            <cfquery name="qBusinessAccountContextMemberships">
                SELECT cu.id_conta,
                       cu.papel::text AS papel,
                       cu.status::text AS status
                FROM tb_conta_usuarios cu
                INNER JOIN tb_contas cont ON cont.id_conta = cu.id_conta
                WHERE cu.id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qPerfil.id#"/>
                  AND cu.status = 'ATIVO'::status_usuario_conta
                  AND cont.status = 'ATIVA'::status_conta
                ORDER BY CASE cu.papel
                    WHEN 'OWNER'::papel_usuario_conta THEN 1
                    WHEN 'ADMIN'::papel_usuario_conta THEN 2
                    WHEN 'OPERADOR'::papel_usuario_conta THEN 3
                    WHEN 'MEDICO'::papel_usuario_conta THEN 4
                    ELSE 5
                END,
                cu.id_conta
            </cfquery>

            <cfquery name="qBusinessAccountContextAccounts">
                SELECT DISTINCT cont.id_conta,
                       cont.nome_conta,
                       cont.status::text AS status,
                       cu.papel::text AS papel
                FROM tb_conta_usuarios cu
                INNER JOIN tb_contas cont ON cont.id_conta = cu.id_conta
                WHERE cu.id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qPerfil.id#"/>
                  AND cu.status = 'ATIVO'::status_usuario_conta
                  AND cont.status = 'ATIVA'::status_conta
                ORDER BY cont.nome_conta
            </cfquery>

            <cfif VARIABLES.businessRealIsAdmin
                AND NOT (structKeyExists(REQUEST,"businessDelegationEnabled") AND REQUEST.businessDelegationEnabled)
                AND qBusinessAccountContextAccounts.recordcount GT 1
                AND NOT StructKeyExists(SESSION, "businessAccountSelectionConfirmed")
                AND NOT StructKeyExists(SESSION, "businessSimulatedAccountId")>
                <cfset VARIABLES.businessAccountSelectionRequired = true/>
            </cfif>

            <cfif NOT (structKeyExists(REQUEST,"businessDelegationEnabled") AND REQUEST.businessDelegationEnabled) AND isDefined("FORM.business_account_context_action")
                AND FORM.business_account_context_action EQ "select"
                AND isDefined("FORM.business_account_context_csrf")
                AND FORM.business_account_context_csrf EQ VARIABLES.businessAccountContextCsrf>
                <cfset VARIABLES.businessAccountContextRequestedId = isDefined("FORM.business_account_context_id") ? trim(FORM.business_account_context_id) : ""/>
                <cfset VARIABLES.businessAccountContextSelectionValid = false/>

                <cfif VARIABLES.businessRealIsAdmin
                    AND VARIABLES.businessAccountContextRequestedId EQ "all">
                    <cfset StructDelete(SESSION, "businessSimulatedAccountId", false)/>
                    <cfset StructDelete(SESSION, "businessActiveAccountId", false)/>
                    <cfset SESSION.businessAccountSelectionConfirmed = true/>
                    <cfset VARIABLES.businessAccountContextSelectionValid = true/>
                <cfelseif isNumeric(VARIABLES.businessAccountContextRequestedId)
                    AND val(VARIABLES.businessAccountContextRequestedId) GT 0>
                    <cfquery name="qBusinessAccountContextSelectionCheck">
                        SELECT cont.id_conta
                        FROM tb_contas cont
                        <cfif NOT VARIABLES.businessRealIsAdmin>
                            INNER JOIN tb_conta_usuarios cu
                                ON cu.id_conta = cont.id_conta
                               AND cu.id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qPerfil.id#"/>
                               AND cu.status = 'ATIVO'::status_usuario_conta
                        </cfif>
                        WHERE cont.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountContextRequestedId#"/>
                          AND cont.status = 'ATIVA'::status_conta
                        LIMIT 1
                    </cfquery>

                    <cfif qBusinessAccountContextSelectionCheck.recordcount>
                        <cfif VARIABLES.businessRealIsAdmin>
                            <cfset SESSION.businessSimulatedAccountId = qBusinessAccountContextSelectionCheck.id_conta/>
                            <cfset StructDelete(SESSION, "businessActiveAccountId", false)/>
                        <cfelse>
                            <cfset SESSION.businessActiveAccountId = qBusinessAccountContextSelectionCheck.id_conta/>
                        </cfif>
                        <cfset SESSION.businessAccountSelectionConfirmed = true/>
                        <cfset VARIABLES.businessAccountContextSelectionValid = true/>
                    </cfif>
                </cfif>

                <cfif VARIABLES.businessAccountContextSelectionValid>
                    <cfset createObject("component","services.accountDelegation.RequestBoundary").init("runnerhub",false).clearLegacySelection(SESSION)/>
                    <cfset structDelete(REQUEST,"businessAccessContext",false)/>
                    <cfset VARIABLES.businessAccountContextRedirect = isDefined("FORM.business_account_context_redirect") ? trim(FORM.business_account_context_redirect) : "/"/>
                    <cfif NOT len(VARIABLES.businessAccountContextRedirect)
                        OR left(VARIABLES.businessAccountContextRedirect, 1) NEQ "/"
                        OR reFindNoCase("^//|^https?://", VARIABLES.businessAccountContextRedirect)
                        OR findNoCase("business_account_context", VARIABLES.businessAccountContextRedirect)
                        OR findNoCase("/selecionar-conta/", VARIABLES.businessAccountContextRedirect)>
                        <cfset VARIABLES.businessAccountContextRedirect = "/"/>
                    </cfif>
                    <cflocation addtoken="false" url="#VARIABLES.businessAccountContextRedirect#"/>
                </cfif>
            </cfif>

            <cfif NOT (structKeyExists(REQUEST,"businessDelegationEnabled") AND REQUEST.businessDelegationEnabled) AND VARIABLES.businessRealIsAdmin AND isDefined("URL.business_account_context_id")>
                <cfset VARIABLES.businessAccountContextRequestedId = trim(URL.business_account_context_id)/>

                <cfif len(VARIABLES.businessAccountContextRequestedId) AND isNumeric(VARIABLES.businessAccountContextRequestedId) AND val(VARIABLES.businessAccountContextRequestedId) GT 0>
                    <cfquery name="qBusinessAccountContextRequested">
                        SELECT id_conta
                        FROM tb_contas
                        WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessAccountContextRequestedId#"/>
                        LIMIT 1
                    </cfquery>

                    <cfif qBusinessAccountContextRequested.recordcount>
                        <cfset SESSION.businessSimulatedAccountId = qBusinessAccountContextRequested.id_conta/>
                    <cfelse>
                        <cfset StructDelete(SESSION, "businessSimulatedAccountId", false)/>
                    </cfif>
                <cfelse>
                    <cfset StructDelete(SESSION, "businessSimulatedAccountId", false)/>
                </cfif>

                <cfset createObject("component","services.accountDelegation.RequestBoundary").init("runnerhub",false).clearLegacySelection(SESSION)/>
                <cfset structDelete(REQUEST,"businessAccessContext",false)/>
                <cfset VARIABLES.businessAccountContextRedirect = isDefined("URL.business_account_context_redirect") ? trim(URL.business_account_context_redirect) : "/"/>
                <cfif NOT len(VARIABLES.businessAccountContextRedirect)
                    OR left(VARIABLES.businessAccountContextRedirect, 1) NEQ "/"
                    OR reFindNoCase("^//|^https?://", VARIABLES.businessAccountContextRedirect)
                    OR findNoCase("business_account_context_id", VARIABLES.businessAccountContextRedirect)>
                    <cfset VARIABLES.businessAccountContextRedirect = "/"/>
                </cfif>

                <cflocation addtoken="false" url="#VARIABLES.businessAccountContextRedirect#"/>
            </cfif>

            <cfif VARIABLES.businessRealIsAdmin>
                <cfquery name="qBusinessAccountContextOptions">
                    SELECT cont.id_conta,
                           cont.nome_conta,
                           cont.status::text AS status,
                           count(cu.id_conta_usuario) AS total_usuarios
                    FROM tb_contas cont
                    LEFT JOIN tb_conta_usuarios cu ON cu.id_conta = cont.id_conta
                    GROUP BY cont.id_conta
                    ORDER BY CASE cont.status
                        WHEN 'ATIVA'::status_conta THEN 1
                        WHEN 'PENDENTE'::status_conta THEN 2
                        WHEN 'SUSPENSA'::status_conta THEN 3
                        ELSE 4
                    END,
                    cont.nome_conta
                </cfquery>
                <cfset VARIABLES.businessAccountSwitchAvailable = qBusinessAccountContextOptions.recordcount GT 0/>
            </cfif>

            <cfif VARIABLES.businessRealIsAdmin AND NOT VARIABLES.businessDirectCompanyContext
                AND StructKeyExists(SESSION, "businessSimulatedAccountId")
                AND len(trim(SESSION.businessSimulatedAccountId))
                AND isNumeric(SESSION.businessSimulatedAccountId)>

                <cfquery name="qBusinessSimulatedAccount">
                    SELECT id_conta,
                           nome_conta,
                           status::text AS status
                    FROM tb_contas
                    WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#SESSION.businessSimulatedAccountId#"/>
                    LIMIT 1
                </cfquery>

                <cfif qBusinessSimulatedAccount.recordcount>
                    <cfset VARIABLES.businessAccountSimulationActive = true/>
                    <cfset VARIABLES.businessEffectiveIsAdmin = false/>
                    <cfset VARIABLES.businessSimulatedAccountId = qBusinessSimulatedAccount.id_conta/>
                    <cfset VARIABLES.businessActiveAccountId = qBusinessSimulatedAccount.id_conta/>
                    <cfset VARIABLES.businessActiveAccountName = qBusinessSimulatedAccount.nome_conta/>
                    <cfset VARIABLES.businessEffectiveAccountIds = qBusinessSimulatedAccount.id_conta/>
                    <cfset VARIABLES.businessEffectiveAccountManagerIds = qBusinessSimulatedAccount.id_conta/>
                    <cfset VARIABLES.businessEffectiveAccountOperatorIds = qBusinessSimulatedAccount.id_conta/>
                    <cfset VARIABLES.businessEffectiveAccountViewerIds = qBusinessSimulatedAccount.id_conta/>
                    <cfset VARIABLES.businessCurrentAccountRole = "OWNER"/>
                <cfelse>
                    <cfset StructDelete(SESSION, "businessSimulatedAccountId", false)/>
                </cfif>
            </cfif>

            <cfif VARIABLES.businessDirectCompanyContext OR NOT VARIABLES.businessRealIsAdmin>
                <cfif VARIABLES.businessDirectCompanyContext>
                    <cfif (REQUEST.businessAccessContext.actorId ?: 0) EQ qPerfil.id
                        AND listFind(ValueList(qBusinessAccountContextMemberships.id_conta), REQUEST.businessAccessContext.accountId)>
                        <cfset VARIABLES.businessActiveAccountId = REQUEST.businessAccessContext.accountId/>
                    <cfelse>
                        <cfset VARIABLES.businessAccountSelectionRequired = true/>
                    </cfif>
                <cfelseif StructKeyExists(SESSION, "businessActiveAccountId")
                    AND isNumeric(SESSION.businessActiveAccountId)
                    AND listFind(ValueList(qBusinessAccountContextMemberships.id_conta), SESSION.businessActiveAccountId)>
                    <cfset VARIABLES.businessActiveAccountId = SESSION.businessActiveAccountId/>
                <cfelseif qBusinessAccountContextMemberships.recordcount EQ 1>
                    <cfset VARIABLES.businessActiveAccountId = qBusinessAccountContextMemberships.id_conta/>
                    <cfset SESSION.businessActiveAccountId = VARIABLES.businessActiveAccountId/>
                    <cfset SESSION.businessAccountSelectionConfirmed = true/>
                <cfelse>
                    <cfset StructDelete(SESSION, "businessActiveAccountId", false)/>
                </cfif>

                <cfset VARIABLES.businessAccountSwitchAvailable = VARIABLES.businessRealIsAdmin OR qBusinessAccountContextAccounts.recordcount GT 1/>
                <cfif qBusinessAccountContextAccounts.recordcount GT 1 AND NOT len(VARIABLES.businessActiveAccountId)>
                    <cfset VARIABLES.businessAccountSelectionRequired = true/>
                </cfif>

                <cfif len(VARIABLES.businessActiveAccountId)>
                    <cfloop query="qBusinessAccountContextAccounts">
                        <cfif qBusinessAccountContextAccounts.id_conta EQ VARIABLES.businessActiveAccountId>
                            <cfset VARIABLES.businessActiveAccountName = qBusinessAccountContextAccounts.nome_conta/>
                            <cfset VARIABLES.businessCurrentAccountRole = qBusinessAccountContextAccounts.papel/>
                            <cfset VARIABLES.businessEffectiveAccountIds = qBusinessAccountContextAccounts.id_conta/>
                            <cfset VARIABLES.businessEffectiveAccountViewerIds = qBusinessAccountContextAccounts.id_conta/>

                            <cfif ListFindNoCase("OWNER,ADMIN", qBusinessAccountContextAccounts.papel)>
                                <cfset VARIABLES.businessEffectiveAccountManagerIds = qBusinessAccountContextAccounts.id_conta/>
                            </cfif>

                            <cfif ListFindNoCase("OWNER,ADMIN,OPERADOR", qBusinessAccountContextAccounts.papel)>
                                <cfset VARIABLES.businessEffectiveAccountOperatorIds = qBusinessAccountContextAccounts.id_conta/>
                            </cfif>
                        </cfif>
                    </cfloop>
                </cfif>
            </cfif>

            <cfif len(trim(VARIABLES.businessEffectiveAccountIds)) AND VARIABLES.businessEffectiveAccountIds NEQ "0">
                <cfquery name="qBusinessAccountContextUsers">
                    SELECT DISTINCT usr.id AS id_usuario,
                           usr.name,
                           usr.email,
                           cu.papel::text AS papel,
                           cu.status::text AS status
                    FROM tb_conta_usuarios cu
                    INNER JOIN tb_usuarios usr ON usr.id = cu.id_usuario
                    WHERE cu.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessEffectiveAccountIds#" list="true"/>)
                      AND cu.status = 'ATIVO'::status_usuario_conta
                    ORDER BY usr.name, usr.email
                </cfquery>

                <cfif qBusinessAccountContextUsers.recordcount>
                    <cfset VARIABLES.businessEffectiveUserIds = ValueList(qBusinessAccountContextUsers.id_usuario)/>

                    <cfquery name="qBusinessAccountContextPages">
                        SELECT DISTINCT pgusr.id_pagina
                        FROM tb_paginas_usuarios pgusr
                        WHERE pgusr.id_usuario IN (
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.businessEffectiveUserIds#" list="true"/>
                        )
                    </cfquery>

                    <cfif qBusinessAccountContextPages.recordcount AND len(trim(ValueList(qBusinessAccountContextPages.id_pagina)))>
                        <cfset VARIABLES.businessEffectivePaginaIds = ValueList(qBusinessAccountContextPages.id_pagina)/>
                    <cfelse>
                        <cfset VARIABLES.businessEffectivePaginaIds = "0"/>
                    </cfif>
                <cfelseif VARIABLES.businessAccountSimulationActive>
                    <cfset VARIABLES.businessEffectiveUserIds = "0"/>
                    <cfset VARIABLES.businessEffectivePaginaIds = "0"/>
                </cfif>
            </cfif>
        </cfif>

        <cfcatch type="any">
            <cfset VARIABLES.businessAccountContextTablesReady = false/>
            <cfset VARIABLES.businessAccountSimulationActive = false/>
            <cfset VARIABLES.businessActiveAccountId = ""/>
            <cfset VARIABLES.businessActiveAccountName = ""/>
            <cfset VARIABLES.businessAccountSelectionRequired = VARIABLES.businessDirectCompanyContext/>
            <cfset VARIABLES.businessAccountSwitchAvailable = VARIABLES.businessDirectCompanyContext/>
            <cfset VARIABLES.businessEffectiveIsAdmin = VARIABLES.businessRealIsAdmin AND NOT VARIABLES.businessDirectCompanyContext/>
            <cfset VARIABLES.businessEffectiveAccountIds = "0"/>
            <cfset VARIABLES.businessEffectiveAccountManagerIds = "0"/>
            <cfset VARIABLES.businessEffectiveAccountOperatorIds = "0"/>
            <cfset VARIABLES.businessEffectiveAccountViewerIds = "0"/>
            <cfset VARIABLES.businessCurrentAccountRole = ""/>
            <cfset VARIABLES.businessPendingAccountId = ""/>
            <cfset VARIABLES.businessPendingAccountName = ""/>
            <cfset VARIABLES.businessPendingAccountRole = ""/>
            <cfset VARIABLES.businessPendingRegistrationId = ""/>
        </cfcatch>
    </cftry>
</cfif>

<cfset VARIABLES.businessCurrentAccountIsMedical = NOT VARIABLES.businessEffectiveIsAdmin
    AND compareNoCase(trim(VARIABLES.businessCurrentAccountRole & ""), "MEDICO") EQ 0/>

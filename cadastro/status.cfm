<cfprocessingdirective pageencoding="utf-8"/>

<!--- Resolve the session and current account through the home on direct visits. --->
<cfif NOT structKeyExists(VARIABLES,"businessPendingWorkspace") AND NOT structKeyExists(VARIABLES,"qBusinessPendingRegistration")>
    <cflocation url="/?login=1" addtoken="false"/>
</cfif>

<cfset VARIABLES.pendingRegistrationName = isDefined("REQUEST.businessIdentity.name") ? REQUEST.businessIdentity.name : "Seu cadastro"/>
<cfset VARIABLES.pendingRegistrationEmail = isDefined("REQUEST.businessIdentity.email") ? REQUEST.businessIdentity.email : ""/>
<cfset VARIABLES.pendingRegistrationStatus = "PENDENTE"/>
<cfset VARIABLES.pendingRegistrationHasDetails = structKeyExists(VARIABLES,"qBusinessPendingRegistration")
    AND isQuery(VARIABLES.qBusinessPendingRegistration) AND VARIABLES.qBusinessPendingRegistration.recordcount GT 0/>
<cfif VARIABLES.pendingRegistrationHasDetails>
    <cfset VARIABLES.pendingRegistrationName = VARIABLES.qBusinessPendingRegistration.nome_responsavel/>
    <cfset VARIABLES.pendingRegistrationEmail = VARIABLES.qBusinessPendingRegistration.email_responsavel/>
    <cfset VARIABLES.pendingRegistrationStatus = uCase(trim(VARIABLES.qBusinessPendingRegistration.status))/>
    <cfset VARIABLES.pendingRegistrationType = VARIABLES.qBusinessPendingRegistration.tipo_prestador & ""/>
    <cfif VARIABLES.pendingRegistrationType EQ "Agencia">
        <cfset VARIABLES.pendingRegistrationType = "Agência"/>
    <cfelseif VARIABLES.pendingRegistrationType EQ "Midia/Criador">
        <cfset VARIABLES.pendingRegistrationType = "Mídia ou criador"/>
    <cfelseif VARIABLES.pendingRegistrationType EQ "Marca/Patrocinador">
        <cfset VARIABLES.pendingRegistrationType = "Marca ou patrocinador"/>
    </cfif>
</cfif>

<cfset VARIABLES.pendingAgencyOwner = VARIABLES.pendingRegistrationHasDetails
    AND listFindNoCase(VARIABLES.qBusinessPendingRegistration.columnList, "origem_gestora_id")
    AND len(trim(VARIABLES.qBusinessPendingRegistration.origem_gestora_id & ""))/>
<cfset VARIABLES.pendingRegistrationTitle = "Conta"/>
<cfset VARIABLES.pendingRegistrationState = "em análise"/>
<cfset VARIABLES.pendingRegistrationMessage = "Sua identidade foi confirmada pelo Google. Para acessar o painel, aguarde a aprovação do pedido e o vínculo do seu perfil à conta."/>
<cfif VARIABLES.pendingAgencyOwner>
    <cfset VARIABLES.pendingRegistrationState = "em revisão"/>
    <cfset VARIABLES.pendingRegistrationMessage = "Sua titularidade foi confirmada. A conta criada pela gestora aguarda aprovação interna. Eventos e campanhas só serão liberados depois da aprovação."/>
</cfif>

<cfif VARIABLES.pendingRegistrationStatus EQ "APROVADA">
    <cfset VARIABLES.pendingRegistrationTitle = "Cadastro"/>
    <cfset VARIABLES.pendingRegistrationState = "aprovado"/>
    <cfset VARIABLES.pendingRegistrationMessage = "Falta vincular seu perfil à conta para liberar o acesso ao painel. Fale com a equipe do RunnerHub para concluir essa etapa."/>
<cfelseif VARIABLES.pendingRegistrationStatus EQ "RECUSADA">
    <cfset VARIABLES.pendingRegistrationTitle = "Cadastro"/>
    <cfset VARIABLES.pendingRegistrationState = "recusado"/>
    <cfset VARIABLES.pendingRegistrationMessage = "O Google confirmou sua identidade. O pedido de acesso a esta conta foi recusado."/>
<cfelseif VARIABLES.pendingRegistrationStatus EQ "CANCELADA">
    <cfset VARIABLES.pendingRegistrationTitle = "Cadastro"/>
    <cfset VARIABLES.pendingRegistrationState = "cancelado"/>
    <cfset VARIABLES.pendingRegistrationMessage = "O Google confirmou sua identidade. Este pedido de acesso foi cancelado."/>
</cfif>
<cfset VARIABLES.pendingRegistrationClosed = listFind("CANCELADA,RECUSADA", VARIABLES.pendingRegistrationStatus) GT 0/>
<cfif VARIABLES.pendingRegistrationClosed>
    <cfif VARIABLES.pendingAgencyOwner>
        <cfset VARIABLES.pendingRegistrationMessage &= " Fale com a equipe do RunnerHub para saber como prosseguir."/>
    <cfelse>
        <cfset VARIABLES.pendingRegistrationMessage &= " Você pode revisar os dados e enviar outra solicitação."/>
    </cfif>
</cfif>

<!--- Only the independent provisional OWNER can see the existing workspace.
      The login boundary resolves membership and registration separately. Match both
      records to the same request before reading progress for the pending account. --->
<cfset VARIABLES.pendingShowWorkspace = VARIABLES.pendingRegistrationHasDetails
    AND VARIABLES.qBusinessPendingRegistration.recordcount EQ 1
    AND VARIABLES.pendingRegistrationStatus EQ "PENDENTE"
    AND listFindNoCase(VARIABLES.qBusinessPendingRegistration.columnList, "origem_gestora_id")
    AND NOT VARIABLES.pendingAgencyOwner
    AND structKeyExists(VARIABLES, "businessPendingWorkspace") AND VARIABLES.businessPendingWorkspace
    AND structKeyExists(VARIABLES, "businessPendingExistingAccountRequest") AND NOT VARIABLES.businessPendingExistingAccountRequest
    AND structKeyExists(VARIABLES, "businessAccountPendingAccess") AND NOT VARIABLES.businessAccountPendingAccess
    AND structKeyExists(VARIABLES, "businessPendingAccountRole") AND VARIABLES.businessPendingAccountRole EQ "OWNER"
    AND structKeyExists(REQUEST, "businessIdentity") AND structKeyExists(REQUEST.businessIdentity, "id")
    AND reFind("^[1-9][0-9]*$", REQUEST.businessIdentity.id & "")
    AND structKeyExists(VARIABLES, "qPerfil") AND isQuery(VARIABLES.qPerfil) AND VARIABLES.qPerfil.recordcount EQ 1
    AND compare(VARIABLES.qPerfil.id & "", REQUEST.businessIdentity.id & "") EQ 0
    AND structKeyExists(VARIABLES, "qBusinessPendingAccount") AND isQuery(VARIABLES.qBusinessPendingAccount)
    AND VARIABLES.qBusinessPendingAccount.recordcount EQ 1
    AND VARIABLES.qBusinessPendingAccount.papel EQ "OWNER"
    AND listFindNoCase(VARIABLES.qBusinessPendingAccount.columnList, "origem_gestora_id")
    AND NOT len(trim(VARIABLES.qBusinessPendingAccount.origem_gestora_id & ""))
    AND VARIABLES.qBusinessPendingRegistration.status_conta EQ "PENDENTE"
    AND structKeyExists(VARIABLES, "businessPendingAccountId") AND reFind("^[1-9][0-9]*$", VARIABLES.businessPendingAccountId & "")
    AND structKeyExists(VARIABLES, "businessPendingRequestAccountId")
    AND compare(VARIABLES.businessPendingAccountId & "", VARIABLES.businessPendingRequestAccountId & "") EQ 0
    AND compare(VARIABLES.businessPendingAccountId & "", VARIABLES.qBusinessPendingAccount.id_conta & "") EQ 0
    AND compare(VARIABLES.businessPendingAccountId & "", VARIABLES.qBusinessPendingRegistration.id_conta & "") EQ 0
    AND structKeyExists(VARIABLES, "businessPendingRegistrationId") AND reFind("^[1-9][0-9]*$", VARIABLES.businessPendingRegistrationId & "")
    AND compare(VARIABLES.businessPendingRegistrationId & "", VARIABLES.qBusinessPendingAccount.id_solicitacao & "") EQ 0
    AND compare(VARIABLES.businessPendingRegistrationId & "", VARIABLES.qBusinessPendingRegistration.id_solicitacao & "") EQ 0/>

<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
    <meta charset="utf-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1"/>
    <title>Solicitação de acesso | Road Runners Business</title>
    <meta name="robots" content="noindex,nofollow"/>
    <link rel="icon" href="/favicon.ico"/>
    <link rel="preload" href="/assets/fonts/runpro-public/display.woff2" as="font" type="font/woff2" crossorigin/>
    <link rel="preload" href="/assets/fonts/runpro-public/body.woff2" as="font" type="font/woff2" crossorigin/>
    <link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1"/>
    <link rel="stylesheet" href="/assets/css/runpro-public.css?v=20270102-1"/>
    <link rel="stylesheet" href="/assets/css/runpro-registration.css?v=20261207-1"/>
    <link rel="stylesheet" href="/assets/css/runpro-status.css?v=20261207-1"/>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body class="runpro-registration-body">
    <a href="#solicitacao" class="skip-link">Ir para a solicitação</a>
    <header class="site-header">
        <div class="container header-inner">
            <a href="/" class="brand" aria-label="Road Runners Business, voltar ao início">
                <img class="business-wordmark" src="/lib/images/business.svg" alt="Road Runners Business" width="244" height="25"/>
            </a>
            <cfinclude template="/includes/estrutura/theme_switch.cfm"/>
            <a href="/logout.cfm" class="login-button">Sair <span aria-hidden="true">↗</span></a>
        </div>
    </header>

    <cfif VARIABLES.pendingShowWorkspace>
        <main id="solicitacao" tabindex="-1" class="container pending-status-workspace">
            <cfinclude template="../includes/estrutura/home_pending_account.cfm"/>
        </main>
    <cfelse>
        <main id="solicitacao" tabindex="-1" class="hero cadastro-main business-pending-page">
            <div class="container cadastro-layout">
                <div class="cadastro-intro">
                    <span class="kicker">Business <b aria-hidden="true">/</b> Solicitação de acesso</span>
                    <cfoutput>
                        <h1>#encodeForHTML(VARIABLES.pendingRegistrationTitle)# <em>#encodeForHTML(VARIABLES.pendingRegistrationState)#.</em></h1>
                        <p>#encodeForHTML(VARIABLES.pendingRegistrationMessage)#</p>
                    </cfoutput>
                    <div class="actions">
                        <cfif VARIABLES.pendingRegistrationStatus EQ "APROVADA" OR (VARIABLES.pendingRegistrationClosed AND VARIABLES.pendingAgencyOwner)>
                            <a class="button button-primary" href="https://wa.me/message/6ZP5S5ZDJNGWE1" target="_blank" rel="noopener noreferrer">Falar com a equipe <span aria-hidden="true">↗</span></a>
                        <cfelseif NOT VARIABLES.pendingRegistrationClosed>
                            <a class="button button-primary" href="/">Atualizar status <span aria-hidden="true">↻</span></a>
                        </cfif>
                        <cfif NOT VARIABLES.pendingAgencyOwner>
                            <a class="<cfif VARIABLES.pendingRegistrationClosed>button button-primary<cfelse>text-link</cfif>" href="/cadastro/">Enviar outra solicitação <span aria-hidden="true">↗</span></a>
                        <cfelse>
                            <a class="text-link" href="/faq/">Ajuda <span aria-hidden="true">↗</span></a>
                        </cfif>
                    </div>
                </div>

                <section class="cadastro-panel business-pending-card" aria-labelledby="pending-title">
                    <h2 id="pending-title"><cfif VARIABLES.pendingRegistrationHasDetails>Dados da solicitação<cfelse>Conta Google</cfif></h2>
                    <dl class="business-pending-detail">
                        <cfoutput>
                            <cfif VARIABLES.pendingRegistrationHasDetails>
                                <div class="pending-wide"><dt>Conta solicitada</dt><dd>#encodeForHTML(VARIABLES.qBusinessPendingRegistration.nome_empresa)#</dd></div>
                                <div><dt>Protocolo</dt><dd>#encodeForHTML(VARIABLES.qBusinessPendingRegistration.id_solicitacao)#</dd></div>
                                <div><dt>Enviado em</dt><dd>#dateTimeFormat(VARIABLES.qBusinessPendingRegistration.data_criacao, "dd/mm/yyyy HH:nn")#</dd></div>
                                <div class="pending-wide"><dt>Tipo de atuação</dt><dd>#encodeForHTML(VARIABLES.pendingRegistrationType)#</dd></div>
                            </cfif>
                            <div class="pending-wide">
                                <dt>Responsável</dt>
                                <dd>#encodeForHTML(VARIABLES.pendingRegistrationName)#</dd>
                                <cfif len(trim(VARIABLES.pendingRegistrationEmail))>
                                    <dd class="pending-email">#encodeForHTML(VARIABLES.pendingRegistrationEmail)#</dd>
                                </cfif>
                            </div>
                        </cfoutput>
                    </dl>
                </section>
            </div>
        </main>
    </cfif>

    <footer class="cadastro-footer">
        <div class="container">
            <span>© <cfoutput>#year(now())#</cfoutput> <a href="https://runnerhub.run/">RunnerHub</a></span>
            <nav aria-label="Contato">
                <a href="https://wa.me/message/6ZP5S5ZDJNGWE1" target="_blank" rel="noopener noreferrer">WhatsApp comercial ↗</a>
            </nav>
        </div>
    </footer>
</body>
</html>

<cfif structKeyExists(REQUEST,"businessAccessContext") AND REQUEST.businessAccessContext.accessMode EQ "DELEGATED">
    <nav aria-label="Serviços do cliente" class="business-delegated-navigation p-3">
        <a href="/">Início</a> <a href="/gestao-clientes/">Gestão de clientes</a> <a href="/teams/">Meus Teams</a>
        <cfif REQUEST.businessDelegationService.has(REQUEST.businessAccessContext,"ads.campaigns.view")> <a href="/ads/">Publicidade</a> <a href="/portal/banners/">Banners CPC</a></cfif>
        <cfif REQUEST.businessDelegationService.has(REQUEST.businessAccessContext,"events.view")> <a href="/eventos/">Eventos</a></cfif>
    </nav>
    <cfexit method="exittemplate"/>
</cfif>
<nav id="main-sidenav" aria-label="Menu principal"
     data-mdb-sidenav-init
     class="sidenav business-sidenav shadow-1"
     data-mdb-hidden="false"
     data-mdb-accordion="true"
     data-mdb-focus-trap="false"
     data-mdb-mode="side"
     data-mdb-width="216">

<cfset VARIABLES.businessCanShowAdminNavigation = false/>
<cfset VARIABLES.businessCanShowAccountNavigation = false/>
<cfset VARIABLES.businessCanShowAgendaNavigation = false/>
<cfset VARIABLES.businessCanShowUserManagementNavigation = false/>
<cfset VARIABLES.businessCanViewResultImports = false/>
<cfset VARIABLES.businessCanProcessResultImports = false/>
<cfset VARIABLES.businessCanManageCatarinenseChallenges = false/>
<cfset VARIABLES.businessCanManageBrasilGiganteChallenge = false/>
<cfset VARIABLES.businessIsMedicalWorkspace = isDefined("VARIABLES.businessCurrentAccountIsMedical")
    AND VARIABLES.businessCurrentAccountIsMedical/>
<cfset VARIABLES.businessIsPendingWorkspace = isDefined("VARIABLES.businessPendingWorkspace")
    AND VARIABLES.businessPendingWorkspace/>
<cfif isDefined("REQUEST.businessIdentity.id") AND isDefined("qPerfil") AND qPerfil.recordcount>
    <cfif isDefined("VARIABLES.businessEffectiveIsAdmin")>
        <cfset VARIABLES.businessCanShowAdminNavigation = VARIABLES.businessEffectiveIsAdmin/>
    <cfelseif isDefined("qPerfil.is_admin") AND qPerfil.is_admin>
        <cfset VARIABLES.businessCanShowAdminNavigation = true/>
    </cfif>

    <cfif NOT VARIABLES.businessCanShowAdminNavigation
        AND isDefined("VARIABLES.businessEffectiveAccountIds")
        AND len(trim(VARIABLES.businessEffectiveAccountIds))
        AND VARIABLES.businessEffectiveAccountIds NEQ "0">
        <cfset VARIABLES.businessCanShowAccountNavigation = true/>
    </cfif>

    <cfinclude template="../backend/business_internal_privileges.cfm"/>
    <cfif VARIABLES.businessInternalPrivilegesAllowed AND (
        (isDefined("qPerfil.is_admin") AND qPerfil.is_admin)
        OR (isDefined("qPerfil.is_dev") AND qPerfil.is_dev)
        OR (isDefined("qPerfil.is_partner") AND qPerfil.is_partner))>
        <cfset VARIABLES.businessCanShowAgendaNavigation = true/>
    </cfif>

    <cfif NOT (VARIABLES.businessDirectCompanyContext ?: false)
        AND ((isDefined("qPerfil.is_admin") AND qPerfil.is_admin)
            OR (isDefined("qPerfil.is_dev") AND qPerfil.is_dev))>
        <cfset VARIABLES.businessCanShowUserManagementNavigation = true/>
    </cfif>

    <cfset VARIABLES.businessCanViewResultImports = businessHasPermission("result_imports.view")/>
    <cfset VARIABLES.businessCanProcessResultImports = businessHasPermission("result_imports.process")/>

    <cfinclude template="../backend/catarinense_challenge_access.cfm"/>
    <cfinclude template="../backend/brasil_gigante_challenge_access.cfm"/>

    <cfif VARIABLES.businessCanShowUserManagementNavigation
        AND isDefined("VARIABLES.businessAccountSimulationActive")
        AND VARIABLES.businessAccountSimulationActive>
        <cfset VARIABLES.businessCanShowUserManagementNavigation = false/>
    </cfif>
</cfif>

    <div class="business-sidenav-brand">
        <a class="business-sidenav-logo" href="/" aria-label="Road Runners Business, início">
            <img class="business-wordmark" src="/lib/images/business.svg" alt="Road Runners Business" width="188" height="19"/>
        </a>
        <button type="button" class="business-sidenav-close" data-runpro-menu-close aria-label="Fechar menu">
            <span aria-hidden="true">×</span>
        </button>
    </div>

    <ul class="sidenav-menu px-2 pb-5">
        <li class="business-theme-drawer"><cfinclude template="theme_switch.cfm"/></li>

        <cfif VARIABLES.businessIsPendingWorkspace>
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Primeiros passos</span>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/">link-warning</cfif>" href="/">
                    <i class="fa-solid fa-list-check fa-fw me-3"></i><span>Primeiros passos</span>
                </a>
            </li>

            <li class="sidenav-item">
                <cfif isDefined("VARIABLES.businessPendingExistingAccountRequest") AND VARIABLES.businessPendingExistingAccountRequest>
                    <span class="sidenav-link text-muted" aria-disabled="true">
                        <i class="fa-solid fa-person-running fa-fw me-3"></i><span>Aguardando acesso</span>
                        <i class="fa-solid fa-lock ms-auto" aria-hidden="true"></i>
                    </span>
                <cfelse>
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/eventos/">link-warning</cfif>" href="/eventos/#primeiro-evento">
                        <i class="fa-solid fa-person-running fa-fw me-3"></i><span>Vincular evento</span>
                    </a>
                </cfif>
            </li>

            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Próximas etapas</span>
            </li>

            <li class="sidenav-item">
                <cfif isDefined("VARIABLES.businessPendingExistingAccountRequest") AND VARIABLES.businessPendingExistingAccountRequest>
                    <span class="sidenav-link text-muted" aria-disabled="true">
                        <i class="fa-solid fa-ticket fa-fw me-3"></i><span>Reservar voucher</span>
                        <i class="fa-solid fa-lock ms-auto" aria-hidden="true"></i>
                    </span>
                <cfelse>
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/ads/">link-warning</cfif>" href="/ads/?view=payments#ads-voucher-form">
                        <i class="fa-solid fa-ticket fa-fw me-3"></i><span>Reservar voucher</span>
                    </a>
                </cfif>
            </li>

            <li class="sidenav-item">
                <cfif isDefined("VARIABLES.businessPendingExistingAccountRequest") AND VARIABLES.businessPendingExistingAccountRequest>
                    <span class="sidenav-link text-muted" aria-disabled="true">
                        <i class="fa-solid fa-rectangle-ad fa-fw me-3"></i><span>Publicidade</span>
                        <i class="fa-solid fa-lock ms-auto" aria-hidden="true"></i>
                    </span>
                <cfelse>
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/ads/">link-warning</cfif>" href="/ads/?view=campaigns">
                        <i class="fa-solid fa-rectangle-ad fa-fw me-3"></i><span>Publicidade</span>
                    </a>
                </cfif>
            </li>

            <cfif NOT (isDefined("VARIABLES.businessPendingExistingAccountRequest") AND VARIABLES.businessPendingExistingAccountRequest)>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/banners/">link-warning</cfif>" href="/portal/banners/">
                        <i class="fa-regular fa-image fa-fw me-3"></i><span>Banners</span>
                    </a>
                </li>
            </cfif>

            <cfif VARIABLES.businessInternalPrivilegesAllowed AND NOT structKeyExists(SESSION,"businessSupportSession")>
                <li class="sidenav-item">
                    <a class="sidenav-link" href="/estudos/?interesse=anual#biblioteca">
                        <i class="fa-solid fa-book-open fa-fw me-3"></i><span>Meus estudos</span>
                    </a>
                </li>
            </cfif>
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Ajuda</span>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link" href="/suporte/">
                    <i class="fa-solid fa-life-ring fa-fw me-3"></i><span>Suporte</span>
                </a>
            </li>
        <cfelse>

        <cfif VARIABLES.businessCanShowAdminNavigation>
            <li class="sidenav-item business-sidenav-search-item">
                <label class="visually-hidden" for="business-sidenav-search-input">Buscar no menu</label>
                <div class="business-sidenav-search">
                    <i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i>
                    <input id="business-sidenav-search-input"
                           type="search"
                           autocomplete="off"
                           placeholder="Buscar no menu"
                           aria-label="Buscar no menu administrativo">
                    <kbd aria-hidden="true">⌘K</kbd>
                </div>
            </li>

            <li id="business-sidenav-search-empty" role="status" class="sidenav-item business-sidenav-search-empty business-sidenav-search-hidden">
                Nenhuma entrada encontrada
            </li>

            <li class="sidenav-item business-sidenav-fixed-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/">link-warning</cfif>" href="/">
                    <i class="fa-solid fa-house fa-fw me-3"></i><span>Início</span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-fixed-item">
                <a class="sidenav-link" href="/#business-admin-pending" data-menu-aliases="fila decisões aprovações revisão tarefas agora">
                    <i class="fa-solid fa-inbox fa-fw me-3"></i><span>Pendências</span>
                    <cfset VARIABLES.businessSidenavPendingFronts = structKeyExists(SESSION, "businessDashboardPendingFronts") ? SESSION.businessDashboardPendingFronts : {}/>
                    <cfset VARIABLES.businessSidenavHasPendingFronts = structKeyExists(VARIABLES.businessSidenavPendingFronts, "userId")
                        AND isDefined("REQUEST.businessIdentity.id")
                        AND VARIABLES.businessSidenavPendingFronts.userId EQ REQUEST.businessIdentity.id/>
                    <span id="business-sidenav-pending-fronts" class="badge rounded-pill bg-warning text-dark ms-1<cfif NOT VARIABLES.businessSidenavHasPendingFronts> d-none</cfif>" title="Frentes com pendências na última consulta ao dashboard"><cfif VARIABLES.businessSidenavHasPendingFronts><cfoutput>#VARIABLES.businessSidenavPendingFronts.count#</cfoutput></cfif></span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-fixed-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/kanban/">link-warning</cfif>" href="/administracao/kanban/" data-menu-aliases="kanban kamban trello tarefas departamentos cartões">
                    <i class="fa-brands fa-trello fa-fw me-3"></i><span>Kanban</span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-fixed-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/ponto/">link-warning</cfif>" href="/administracao/ponto/" data-menu-aliases="ponto horas trabalho jornada viagem">
                    <i class="fa-solid fa-clock fa-fw me-3"></i><span>Meu ponto</span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-fixed-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/agenda/">link-warning</cfif>" href="/administracao/agenda/" data-menu-aliases="agenda google calendário compromissos reuniões">
                    <i class="fa-regular fa-calendar fa-fw me-3"></i><span>Agenda</span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-fixed-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/drive/">link-warning</cfif>" href="/administracao/drive/" data-menu-aliases="documentos arquivos pastas google drive docs sheets planilhas">
                    <i class="fa-brands fa-google-drive fa-fw me-3"></i><span>Documentos</span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-fixed-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/ai-mails/">link-warning</cfif>" href="/administracao/ai-mails/" data-menu-aliases="ai-mails email gmail inteligência resumos mensagens caixa entrada">
                    <i class="fa-solid fa-envelope-open-text fa-fw me-3"></i><span>AI-mails</span>
                </a>
            </li>

            <!--- EVENTOS E RESULTADOS --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Eventos e resultados</span>
            </li>

            <li class="sidenav-item business-sidenav-subgroup-label"><span>Gestão do evento</span></li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ '/administracao/geolocalizacao/'>link-warning</cfif>" href="/administracao/geolocalizacao/" data-menu-aliases="geolocalização geolocalizacao latitude longitude coordenadas locais endereço">
                    <i class="fa-solid fa-location-dot fa-fw me-3"></i><span>Geolocalização</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/eventos/">link-warning</cfif>" href="/eventos/" data-menu-aliases="provas corridas calendário">
                    <i class="fa-solid fa-person-running fa-fw me-3"></i><span>Eventos</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/percursos/">link-warning</cfif>" href="/percursos/" data-menu-aliases="rotas mapas trajetos">
                    <i class="fa-solid fa-route fa-fw me-3"></i><span>Percursos</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif listFindNoCase('/saude-eventos/,/saude-eventos/central/', VARIABLES.template)>link-warning</cfif>" href="/saude-eventos/" data-menu-aliases="saúde saude médico médica atendimento triagem ocorrências">
                    <i class="fa-solid fa-kit-medical fa-fw me-3"></i><span>Operação de saúde</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/inscricoes/">link-warning</cfif>" href="/inscricoes/" data-menu-aliases="inscritos pagamentos participantes">
                    <i class="fa-solid fa-ticket fa-fw me-3"></i><span>Inscrições</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/agendas/">link-warning</cfif>" href="/portal/agendas/" data-menu-aliases="calendário programação">
                    <i class="fa-solid fa-calendar-days fa-fw me-3"></i><span>Agendas</span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-subgroup-label"><span>Resultados e integrações</span></li>

            <cfif VARIABLES.businessCanViewResultImports>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/importacoes-resultados/">link-warning</cfif>" href="/administracao/importacoes-resultados/" data-menu-aliases="importações processamento classificação">
                        <i class="fa-solid fa-list-check fa-fw me-3"></i><span>Fila de resultados</span>
                    </a>
                </li>
            </cfif>

            <cfif VARIABLES.businessCanProcessResultImports>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/racetag/">link-warning</cfif>" href="/racetag/" data-menu-aliases="importação cronometragem">
                        <i class="fa-solid fa-stopwatch fa-fw me-3"></i><span>Importador RaceTag Pro</span>
                    </a>
                </li>
            </cfif>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/foco-revisao/">link-warning</cfif>" href="/administracao/foco-revisao/" data-menu-aliases="fotos fotógrafos vínculo conferência">
                    <i class="fa-solid fa-camera-retro fa-fw me-3"></i><span>Revisão Foco Radical</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/agregadores/">link-warning</cfif>" href="/administracao/agregadores/" data-menu-aliases="integrações fontes parceiros">
                    <i class="fa-solid fa-layer-group fa-fw me-3"></i><span>Agregadores</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/agrega-revisao/">link-warning</cfif>" href="/administracao/agrega-revisao/" data-menu-aliases="agregadores conferência vínculos">
                    <i class="fa-solid fa-code-branch fa-fw me-3"></i><span>Revisão de agregadores</span>
                </a>
            </li>

            <!--- DESAFIOS E TREINOS --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Desafios e treinos</span>
            </li>

            <cfquery name="qDesafiosBusinessAtivos">
                SELECT *
                FROM desafios_eventos
                WHERE (
                    (ativo = true AND (data_fim IS NULL OR data_fim + 30 > current_date))
                    OR tag IN (
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="catarinensecorridaderua"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="catarinensetrailrun"/>,
                        <cfqueryparam cfsqltype="cf_sql_varchar" value="circuitobrasilgigante"/>
                    )
                )
                ORDER BY data_inicio DESC
            </cfquery>

            <cfset VARIABLES.menuHasBrasilGiganteChallenge = false/>
            <cfoutput query="qDesafiosBusinessAtivos">
                <cfif qDesafiosBusinessAtivos.tag EQ "circuitobrasilgigante">
                    <cfset VARIABLES.menuHasBrasilGiganteChallenge = true/>
                </cfif>
                <cfset VARIABLES.challengeMenuTitle = qDesafiosBusinessAtivos.titulo/>
                <cfif qDesafiosBusinessAtivos.tag EQ "catarinensecorridaderua">
                    <cfset VARIABLES.challengeMenuTitle = "Catarinense de Rua"/>
                <cfelseif qDesafiosBusinessAtivos.tag EQ "todosantodia">
                    <cfset VARIABLES.challengeMenuTitle = "Todo Santo Dia 2026"/>
                </cfif>
                <li class="sidenav-item">
                    <a class="sidenav-link" href="/desafios/#qDesafiosBusinessAtivos.tag#/" data-menu-aliases="circuito campeonato ranking">
                        <i class="fa-solid fa-trophy fa-fw me-3"></i><span>#VARIABLES.challengeMenuTitle#</span>
                    </a>
                </li>
            </cfoutput>

            <cfif VARIABLES.businessCanShowAdminNavigation>
                <li class="sidenav-item">
                    <a class="sidenav-link<cfif VARIABLES.isTsd2027Dashboard ?: false> link-warning</cfif>"
                       href="/desafios/todosantodia/2027/?tela=funil" data-menu-aliases="desafio inscrições funil pagamentos"
                       <cfif VARIABLES.isTsd2027Dashboard ?: false>aria-current="page"</cfif>>
                        <i class="fa-solid fa-trophy fa-fw me-3"></i><span>Todo Santo Dia 2027</span>
                    </a>
                </li>
            </cfif>

            <cfif VARIABLES.businessCanManageBrasilGiganteChallenge AND NOT VARIABLES.menuHasBrasilGiganteChallenge>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/desafios/" AND isDefined("URL.desafio") AND URL.desafio EQ "circuitobrasilgigante">link-warning</cfif>" href="/desafios/circuitobrasilgigante/" data-menu-aliases="circuito campeonato ranking">
                        <i class="fa-solid fa-trophy fa-fw me-3"></i><span>Brasil Gigante</span>
                    </a>
                </li>
            </cfif>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/treinos-config/" OR VARIABLES.template EQ "/treinos-config/inscritos/">link-warning</cfif>" href="/treinos-config/" data-menu-aliases="treinamentos configuração inscritos">
                    <i class="fa-solid fa-dumbbell fa-fw me-3"></i><span>Configuração de treinos</span>
                </a>
            </li>

            <!--- CONTEÚDO E PORTAL --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Conteúdo e portal</span>
            </li>

            <li class="sidenav-item business-sidenav-subgroup-label"><span>Vídeos</span></li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/canais/">link-warning</cfif>" href="/portal/canais/" data-menu-aliases="youtube produtores">
                    <i class="fa-brands fa-youtube fa-fw me-3"></i><span>Canais de vídeo</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/videos/">link-warning</cfif>" href="/portal/videos/">
                    <i class="fa-solid fa-photo-film fa-fw me-3"></i><span>Vídeos</span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-subgroup-label"><span>Editorial</span></li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/conteudo-canais/">link-warning</cfif>" href="/portal/conteudo-canais/" data-menu-aliases="editorias fontes">
                    <i class="fa-solid fa-newspaper fa-fw me-3"></i><span>Canais de conteúdo</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/conteudos/">link-warning</cfif>" href="/portal/conteudos/" data-menu-aliases="curadoria matérias notícias artigos">
                    <i class="fa-solid fa-file-lines fa-fw me-3"></i><span>Conteúdos</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/conteudo/">link-warning</cfif>" href="/portal/conteudo/" data-menu-aliases="provas eventos publicação">
                    <i class="fa-solid fa-list-check fa-fw me-3"></i><span>Conteúdo das provas</span>
                </a>
            </li>

            <!--- MARKETING E AUDIÊNCIA --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Marketing e audiência</span>
            </li>

            <li class="sidenav-item business-sidenav-subgroup-label"><span>Campanhas</span></li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/ads/">link-warning</cfif>" href="/ads/" data-menu-aliases="anúncios mídia publicidade">
                    <i class="fa-solid fa-rectangle-ad fa-fw me-3"></i><span>Publicidade</span>
                </a>
            </li>
            <cfinclude template="sidenav_gorunners.cfm"/>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/banners/">link-warning</cfif>" href="/portal/banners/" data-menu-aliases="destaques capas">
                    <i class="fa-solid fa-rectangle-ad fa-fw me-3"></i><span>Banners</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/cupons-rr/">link-warning</cfif>" href="/cupons-rr/" data-menu-aliases="descontos vouchers promoções">
                    <i class="fa-solid fa-ticket fa-fw me-3"></i><span>Cupons de desconto</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/emailmkt/">link-warning</cfif>" href="/emailmkt/" data-menu-aliases="newsletter disparos">
                    <i class="fa-solid fa-envelope fa-fw me-3"></i><span>Email marketing</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/crm/">link-warning</cfif>" href="/crm/" data-menu-aliases="relacionamento contatos clientes">
                    <i class="fa-solid fa-address-book fa-fw me-3"></i><span>CRM</span>
                </a>
            </li>

            <li class="sidenav-item business-sidenav-subgroup-label"><span>Audiência e relacionamento</span></li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/funil/">link-warning</cfif>" href="/portal/funil/" data-menu-aliases="funil conversão clientes pagantes renovação churn produtos">
                    <i class="fa-solid fa-filter fa-fw me-3"></i><span>Funil</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/runtv/">link-warning</cfif>" href="/portal/runtv/" data-menu-aliases="run tv orçamentos pedidos propostas transmissão pacote contatos">
                    <i class="fa-solid fa-tv fa-fw me-3"></i><span>RunTV</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/audiencia/">link-warning</cfif>" href="/portal/audiencia/" data-menu-aliases="audiência inventário posições acessos analytics potencial regional">
                    <i class="fa-solid fa-chart-area fa-fw me-3"></i><span>Audiência e inventário</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/busca/">link-warning</cfif>" href="/portal/busca/" data-menu-aliases="termos pesquisas usuários">
                    <i class="fa-solid fa-magnifying-glass fa-fw me-3"></i><span>Busca do site</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/eventos-analytics/">link-warning</cfif>" href="/portal/eventos-analytics/" data-menu-aliases="analytics acessos audiência visualizações">
                    <i class="fa-solid fa-chart-line fa-fw me-3"></i><span>Eventos visitados</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/chat/">link-warning</cfif>" href="/administracao/chat/" data-menu-aliases="conversas mensagens">
                    <i class="fa-solid fa-comments fa-fw me-3"></i><span>Uso do chat</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/chat/grupos-especiais/">link-warning</cfif>" href="/administracao/chat/grupos-especiais/" data-menu-aliases="chat comunidades">
                    <i class="fa-solid fa-users-gear fa-fw me-3"></i><span>Grupos e canais</span>
                </a>
            </li>

            



            <!--- CONTAS E PARCEIROS --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Contas e parceiros</span>
            </li>

            <cfif VARIABLES.businessCanShowUserManagementNavigation>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/usuarios/">link-warning</cfif>" href="/administracao/usuarios/" data-menu-aliases="equipe acessos pessoas">
                        <i class="fa-solid fa-users-gear fa-fw me-3"></i><span>Usuários</span>
                    </a>
                </li>
            </cfif>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/permissoes/">link-warning</cfif>" href="/administracao/permissoes/" data-menu-aliases="papéis perfis acessos">
                    <i class="fa-solid fa-user-shield fa-fw me-3"></i><span>Permissões</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/contas/">link-warning</cfif>" href="/administracao/contas/" data-menu-aliases="empresas clientes cadastro">
                    <i class="fa-solid fa-building-user fa-fw me-3"></i><span>Empresas</span>
                </a>
            </li>

            <cfif isDefined("qPerfil.is_admin") AND qPerfil.is_admin>
            <li class="sidenav-item"><a class="sidenav-link <cfif VARIABLES.template EQ '/administracao/teams/'>link-warning</cfif>" href="/administracao/teams/" data-menu-aliases="times assessorias clubes corrida aprovações"><i class="fa-solid fa-people-group fa-fw me-3"></i><span>Gestão de Teams</span></a></li>
            </cfif>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ '/administracao/produtos-servicos/'>link-warning</cfif>" href="/administracao/produtos-servicos/" data-menu-aliases="catálogo ofertas cobrança vigência produtos serviços">
                    <i class="fa-solid fa-book-open fa-fw me-3" aria-hidden="true"></i><span>Produtos e serviços RH</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/verificados/">link-warning</cfif>" href="/portal/verificados/" data-menu-aliases="perfis selo">
                    <i class="fa-solid fa-circle-check fa-fw me-3"></i><span>Verificados</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/fornecedores/">link-warning</cfif>" href="/fornecedores/" data-menu-aliases="parceiros prestadores integrações">
                    <i class="fa-solid fa-boxes-packing fa-fw me-3"></i><span>Fornecedores</span>
                </a>
            </li>

            <cfif VARIABLES.businessCanShowAdminNavigation AND VARIABLES.businessInternalPrivilegesAllowed
                AND NOT len(trim(VARIABLES.businessActiveAccountId ?: "")) AND NOT structKeyExists(SESSION,"businessSupportSession")>
                <li class="sidenav-item pt-3">
                    <span class="sidenav-subheading text-muted text-uppercase fw-bold">Estudos</span>
                </li>
                <cfset studyActiveTab=VARIABLES.template EQ "/estudo/central/" ? (VARIABLES.studyActiveTab ?: "inicio") : (VARIABLES.template EQ "/estudo/" ? "dados" : "")/>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "inicio">link-warning</cfif>" href="/estudo/central/" data-menu-aliases="estudos estudos central pesquisa">
                        <i class="fa-solid fa-gauge-high fa-fw me-3" aria-hidden="true"></i><span>Visão geral</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "edicoes">link-warning</cfif>" href="/estudo/central/?aba=edicoes" data-menu-aliases="estudos produtos acervo versões">
                        <i class="fa-solid fa-book-open fa-fw me-3" aria-hidden="true"></i><span>Estudos e edições</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "dados">link-warning</cfif>" href="/estudo/central/?aba=dados" data-menu-aliases="estudos carga fontes congelados sql">
                        <i class="fa-solid fa-database fa-fw me-3" aria-hidden="true"></i><span>Dados e notebook</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "qualidade">link-warning</cfif>" href="/estudo/central/?aba=qualidade" data-menu-aliases="estudos manutenção auditoria Q01 Q10 pendências">
                        <i class="fa-solid fa-list-check fa-fw me-3" aria-hidden="true"></i><span>Controle de qualidade</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "editorial">link-warning</cfif>" href="/estudo/central/?aba=editorial" data-menu-aliases="estudos mapa plano seções parecer">
                        <i class="fa-solid fa-pen-nib fa-fw me-3" aria-hidden="true"></i><span>Produção editorial</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "publicacoes">link-warning</cfif>" href="/estudo/central/?aba=publicacoes" data-menu-aliases="estudos pdf versões resumo anexos">
                        <i class="fa-solid fa-file-lines fa-fw me-3" aria-hidden="true"></i><span>Publicações</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "lancamentos">link-warning</cfif>" href="/estudo/central/?aba=lancamentos" data-menu-aliases="estudos cronograma checklist abraceo">
                        <i class="fa-solid fa-calendar-check fa-fw me-3" aria-hidden="true"></i><span>Lançamentos</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "comercial">link-warning</cfif>" href="/estudo/central/?aba=comercial" data-menu-aliases="estudos pedidos licenças">
                        <i class="fa-solid fa-store fa-fw me-3" aria-hidden="true"></i><span>Comercial e vendas</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "clientes">link-warning</cfif>" href="/estudo/central/?aba=clientes" data-menu-aliases="estudos biblioteca convites">
                        <i class="fa-solid fa-users fa-fw me-3" aria-hidden="true"></i><span>Clientes e acessos</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "imprensa">link-warning</cfif>" href="/estudo/central/?aba=imprensa" data-menu-aliases="estudos release jornalistas">
                        <i class="fa-solid fa-newspaper fa-fw me-3" aria-hidden="true"></i><span>Imprensa e parceiros</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "indicadores">link-warning</cfif>" href="/estudo/central/?aba=indicadores" data-menu-aliases="estudos métricas interesse">
                        <i class="fa-solid fa-chart-column fa-fw me-3" aria-hidden="true"></i><span>Indicadores</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif studyActiveTab EQ "documentacao">link-warning</cfif>" href="/estudo/central/?aba=documentacao" data-menu-aliases="estudos metodologia decisões">
                        <i class="fa-solid fa-folder-open fa-fw me-3" aria-hidden="true"></i><span>Documentação</span>
                    </a>
                </li>
            </cfif>

            <!--- PLATAFORMA --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Plataforma</span>
            </li>
            <cfinclude template="sidenav_gorunners_admin.cfm"/>

            <li class="sidenav-item">
                <details class="business-sidenav-details" data-business-submenu <cfif left(VARIABLES.template,26) EQ "/administracao/comparador/">open</cfif>>
                    <summary class="sidenav-link" data-menu-aliases="comparador catálogo corrida trail triatlon">
                        <i class="fa-solid fa-tags fa-fw me-3" aria-hidden="true"></i><span>Comparador</span>
                    </summary>
                    <ul class="business-sidenav-submenu list-unstyled">
                        <li><a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/comparador/resumo/">link-warning</cfif>" href="/administracao/comparador/resumo/" data-menu-aliases="comparador resumo dados cobertura pendências prioridades">Resumo</a></li>
                        <li><a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/comparador/">link-warning</cfif>" href="/administracao/comparador/" data-menu-aliases="comparador catálogo tênis corrida trail triatlon produtos">Produtos</a></li>
                        <li><a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/comparador/ofertas/">link-warning</cfif>" href="/administracao/comparador/ofertas/" data-menu-aliases="comparador promoções ofertas preços cupons">Promoções e ofertas</a></li>
                        <li><a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/comparador/cadastros/">link-warning</cfif>" href="/administracao/comparador/cadastros/" data-menu-aliases="comparador filtros cadastros marcas categorias tipos características">Filtros e cadastros</a></li>
                        <li><a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/comparador/awin/">link-warning</cfif>" href="/administracao/comparador/awin/" data-menu-aliases="comparador awin afiliados campanhas cupons lojas programas links">Integração Awin</a></li>
                    </ul>
                </details>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ '/administracao/consumo-openai/'>link-warning</cfif>" href="/administracao/consumo-openai/" data-menu-aliases="openai consumo tokens custos créditos ia inteligência artificial">
                    <i class="fa-solid fa-gauge-high fa-fw me-3"></i><span>Consumo OpenAI</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/bi/">link-warning</cfif>" href="/bi/" data-menu-aliases="business intelligence indicadores relatórios dados">
                    <i class="fa-solid fa-chart-column fa-fw me-3"></i><span>Business Intelligence</span>
                </a>
            </li>

            <cfif VARIABLES.businessCanShowUserManagementNavigation>
                    <li class="sidenav-item">
                        <a class="sidenav-link <cfif VARIABLES.template EQ "/crm-interno/">link-warning</cfif>" href="/crm-interno/">
                            <i class="fa-solid fa-bullseye fa-fw me-3"></i><span>CRM interno</span>
                        </a>
                    </li>
            </cfif>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/cron-jobs/">link-warning</cfif>" href="/administracao/cron-jobs/" data-menu-aliases="automações tarefas agendadas rotinas">
                    <i class="fa-solid fa-clock-rotate-left fa-fw me-3"></i><span>Cron Jobs</span>
                </a>
            </li>

            <cfif VARIABLES.businessCanShowAdminNavigation AND VARIABLES.businessInternalPrivilegesAllowed
                AND NOT len(trim(VARIABLES.businessActiveAccountId ?: "")) AND NOT structKeyExists(SESSION,"businessSupportSession")>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/fila-strava/">link-warning</cfif>" href="/administracao/fila-strava/" data-menu-aliases="atividades sincronização integrações fila atletas desafios">
                        <i class="fa-brands fa-strava fa-fw me-3"></i><span>Fila Strava</span>
                    </a>
                </li>
            </cfif>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/erros/">link-warning</cfif>" href="/portal/erros/" data-menu-aliases="falhas logs exceções portal">
                    <i class="fa-solid fa-triangle-exclamation fa-fw me-3"></i><span>Erros do portal</span>
                </a>
            </li>

            <cfif isDefined("VARIABLES.businessEffectiveIsAdmin") AND VARIABLES.businessEffectiveIsAdmin>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/estudo/">link-warning</cfif>" href="/estudo/" data-menu-aliases="notebook queries pesquisa dados congelados">
                        <i class="fa-solid fa-book-open fa-fw me-3"></i><span>Notebook de estudos</span>
                    </a>
                </li>
            </cfif>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/api-monitor/">link-warning</cfif>" href="/administracao/api-monitor/" data-menu-aliases="saúde integrações desempenho requisições">
                    <i class="fa-solid fa-chart-line fa-fw me-3"></i><span>Monitor da API</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/notificacoes/" OR VARIABLES.template EQ "/notificacoes/templates/" OR VARIABLES.template EQ "/notificacoes/envio/">link-warning</cfif>" href="/notificacoes/" data-menu-aliases="push mensagens templates envio">
                    <i class="fa-solid fa-bell fa-fw me-3"></i><span>Notificações</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/pesquisas/">link-warning</cfif>" href="/administracao/pesquisas/" data-menu-aliases="enquetes respostas formulários">
                    <i class="fa-solid fa-square-poll-horizontal fa-fw me-3"></i><span>Pesquisas</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/runner-apps/">link-warning</cfif>" href="/portal/runner-apps/" data-menu-aliases="aplicativos atalhos">
                    <i class="fa-solid fa-grip fa-fw me-3"></i><span>Runner Apps</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/seo/">link-warning</cfif>" href="/portal/seo/" data-menu-aliases="otimização busca orgânica google auditoria canonical indexação correções">
                    <i class="fa-solid fa-magnifying-glass fa-fw me-3"></i><span>SEO</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/status/">link-warning</cfif>" href="/administracao/status/" data-menu-aliases="saúde disponibilidade uptime sites">
                    <i class="fa-solid fa-heart-pulse fa-fw me-3"></i><span>Status dos sites</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/temas/">link-warning</cfif>" href="/temas/" data-menu-aliases="aparência layout cores">
                    <i class="fa-solid fa-palette fa-fw me-3"></i><span>Temas</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/vicky/">link-warning</cfif>" href="/administracao/vicky/" data-menu-aliases="pacer assistente inteligência artificial">
                    <i class="fa-solid fa-person-running fa-fw me-3"></i><span>Vicky Pacer</span>
                </a>
            </li>

            <!--- AJUDA --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Ajuda</span>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link" href="/faq/" data-menu-aliases="dúvidas perguntas">
                    <i class="fa-solid fa-circle-question fa-fw me-3"></i><span>FAQ</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/suporte/">link-warning</cfif>" href="/suporte/" data-menu-aliases="atendimento chamado">
                    <i class="fa-solid fa-life-ring fa-fw me-3"></i><span>Suporte</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/helpdesk/">link-warning</cfif>" href="/helpdesk/" data-menu-aliases="chamados atendimento interno">
                    <i class="fa-solid fa-headset fa-fw me-3"></i><span>Help Desk</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/documentacao/">link-warning</cfif>" href="/documentacao/" data-menu-aliases="guias manuais">
                    <i class="fa-solid fa-book fa-fw me-3"></i><span>Documentação</span>
                </a>
            </li>
        <cfelse>
            <cfif VARIABLES.businessIsMedicalWorkspace>
                <li class="sidenav-item pt-3">
                    <span class="sidenav-subheading text-muted text-uppercase fw-bold">Central médica</span>
                </li>
                <li class="sidenav-item business-sidenav-fixed-item">
                    <a class="sidenav-link <cfif listFindNoCase('/saude-eventos/,/saude-eventos/central/', VARIABLES.template)>link-warning</cfif>" href="/saude-eventos/">
                        <i class="fa-solid fa-kit-medical fa-fw me-3"></i><span>Operação de saúde</span>
                    </a>
                </li>
            <cfelse>
            <li class="sidenav-item business-sidenav-fixed-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/">link-warning</cfif>" href="/">
                    <i class="fa-solid fa-house fa-fw me-3"></i><span>Início</span>
                </a>
            </li>

            <cfif VARIABLES.businessInternalPrivilegesAllowed AND NOT structKeyExists(SESSION,"businessSupportSession")>
                <li class="sidenav-item">
                    <a class="sidenav-link" href="/estudos/?interesse=anual#biblioteca">
                        <i class="fa-solid fa-book-open fa-fw me-3"></i><span>Meus estudos</span>
                    </a>
                </li>
            </cfif>

            <!--- EVENTOS --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Eventos</span>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/eventos/">link-warning</cfif>" href="/eventos/">
                    <i class="fa-solid fa-person-running fa-fw me-3"></i><span>Eventos</span>
                </a>
            </li>

            <cfif VARIABLES.businessCanShowAccountNavigation OR VARIABLES.businessCanShowUserManagementNavigation>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/percursos/">link-warning</cfif>" href="/percursos/">
                        <i class="fa-solid fa-route fa-fw me-3"></i><span>Percursos</span>
                    </a>
                </li>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif listFindNoCase('/saude-eventos/,/saude-eventos/central/', VARIABLES.template)>link-warning</cfif>" href="/saude-eventos/" data-menu-aliases="saúde saude médico médica central atendimento triagem ocorrências">
                        <i class="fa-solid fa-kit-medical fa-fw me-3"></i><span>Operação de saúde</span>
                    </a>
                </li>
            </cfif>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/inscricoes/">link-warning</cfif>" href="/inscricoes/">
                    <i class="fa-solid fa-ticket fa-fw me-3"></i><span>Inscrições</span>
                </a>
            </li>

            <cfif VARIABLES.businessCanShowAgendaNavigation>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/agendas/">link-warning</cfif>" href="/portal/agendas/">
                        <i class="fa-solid fa-calendar-days fa-fw me-3"></i><span>Agendas</span>
                    </a>
                </li>
            </cfif>

            <cfif VARIABLES.businessCanViewResultImports>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/importacoes-resultados/">link-warning</cfif>" href="/administracao/importacoes-resultados/">
                        <i class="fa-solid fa-list-check fa-fw me-3"></i><span>Fila de resultados</span>
                    </a>
                </li>
            </cfif>

            <cfif VARIABLES.businessCanProcessResultImports>
                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/racetag/">link-warning</cfif>" href="/racetag/">
                        <i class="fa-solid fa-stopwatch fa-fw me-3"></i><span>Importador RaceTag Pro</span>
                    </a>
                </li>
            </cfif>

            <cfif VARIABLES.businessCanManageCatarinenseChallenges>
                <li class="sidenav-item pt-3">
                    <span class="sidenav-subheading text-muted text-uppercase fw-bold">Desafios</span>
                </li>

                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/desafios/" AND isDefined("URL.desafio") AND URL.desafio EQ "catarinensecorridaderua">link-warning</cfif>" href="/desafios/catarinensecorridaderua/" data-menu-aliases="catarinense corrida rua campeonato ranking">
                        <i class="fa-solid fa-trophy fa-fw me-3"></i><span>Catarinense de Rua</span>
                    </a>
                </li>

                <li class="sidenav-item">
                    <a class="sidenav-link <cfif VARIABLES.template EQ "/desafios/" AND isDefined("URL.desafio") AND URL.desafio EQ "catarinensetrailrun">link-warning</cfif>" href="/desafios/catarinensetrailrun/" data-menu-aliases="catarinense trail run campeonato ranking">
                        <i class="fa-solid fa-mountain-sun fa-fw me-3"></i><span>Catarinense Trail Run</span>
                    </a>
                </li>
            </cfif>

            <!--- DIVULGAÇÃO --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Divulgação</span>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/ads/">link-warning</cfif>" href="/ads/">
                    <i class="fa-solid fa-rectangle-ad fa-fw me-3"></i><span>Publicidade</span>
                </a>
            </li>
            <cfinclude template="sidenav_gorunners.cfm"/>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/portal/banners/">link-warning</cfif>" href="/portal/banners/">
                    <i class="fa-regular fa-image fa-fw me-3"></i><span>Banners</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/cupons-rr/">link-warning</cfif>" href="/cupons-rr/">
                    <i class="fa-solid fa-ticket fa-fw me-3"></i><span>Cupons de desconto</span>
                </a>
            </li>

            <cfif VARIABLES.businessCanShowAccountNavigation OR VARIABLES.businessCanShowUserManagementNavigation>
                <!--- CONTA --->
                <li class="sidenav-item pt-3">
                    <span class="sidenav-subheading text-muted text-uppercase fw-bold">Conta</span>
                </li>

                <cfif VARIABLES.businessCanShowUserManagementNavigation>
                    <li class="sidenav-item">
                        <a class="sidenav-link <cfif VARIABLES.template EQ "/crm-interno/">link-warning</cfif>" href="/crm-interno/">
                            <i class="fa-solid fa-bullseye fa-fw me-3"></i><span>CRM interno</span>
                        </a>
                    </li>
                    <li class="sidenav-item">
                        <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/usuarios/">link-warning</cfif>" href="/administracao/usuarios/">
                            <i class="fa-solid fa-users-gear fa-fw me-3"></i><span>Usuários</span>
                        </a>
                    </li>
                </cfif>

                <cfif VARIABLES.businessCanShowAccountNavigation>
                    <li class="sidenav-item">
                        <a class="sidenav-link <cfif VARIABLES.template EQ "/administracao/contas/">link-warning</cfif>" href="/administracao/contas/">
                            <i class="fa-solid fa-building-user fa-fw me-3"></i><span>Gestão da conta</span>
                        </a>
                    </li>

                    <li class="sidenav-item">
                        <a class="sidenav-link <cfif VARIABLES.template EQ "/assinaturas/">link-warning</cfif>" href="/assinaturas/">
                            <i class="fas fa-file-contract fa-fw me-3"></i><span>Assinaturas</span>
                        </a>
                    </li>
                </cfif>
            </cfif>

            <li class="sidenav-item"><a class="sidenav-link" href="/teams/" data-menu-aliases="times assessorias clubes corrida"><i class="fa-solid fa-people-group fa-fw me-3"></i><span>Meus Teams</span></a></li>

            <!--- AJUDA --->
            <li class="sidenav-item pt-3">
                <span class="sidenav-subheading text-muted text-uppercase fw-bold">Ajuda</span>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link" href="/faq/">
                    <i class="fa-solid fa-circle-question fa-fw me-3"></i><span>FAQ</span>
                </a>
            </li>

            <li class="sidenav-item">
                <a class="sidenav-link <cfif VARIABLES.template EQ "/suporte/">link-warning</cfif>" href="/suporte/">
                    <i class="fa-solid fa-life-ring fa-fw me-3"></i><span>Suporte</span>
                </a>
            </li>
            </cfif>
        </cfif>

        </cfif>


    </ul>

    <script src="/assets/js/business-sidenav.js?v=20261027-sync1"></script>
    <script>
        window.BusinessSidenav.init({
            isAdmin: <cfif VARIABLES.businessCanShowAdminNavigation>true<cfelse>false</cfif>,
            isPending: <cfif VARIABLES.businessIsPendingWorkspace>true<cfelse>false</cfif>,
            defaultExpandedSections: <cfif VARIABLES.businessIsPendingWorkspace>["primeiros-passos", "proximas-etapas", "ajuda"]<cfelseif VARIABLES.businessCanShowAdminNavigation>["eventos-e-resultados"]<cfelse>["eventos", "divulgacao"]</cfif>,
            storageKey: "business:sidenav:section-state:v4:<cfif VARIABLES.businessIsPendingWorkspace>pending<cfelseif VARIABLES.businessCanShowAdminNavigation>admin<cfelse>account</cfif>"
        });
    </script>

</nav>

<!--- Navbar --->
<!---<nav id="main-navbar" class="navbar navbar-expand-lg fixed-top shadow-1">

<!--- Container wrapper --->
<div class="container-fluid">

<!--- Toggler --->
<button data-mdb-toggle="sidenav" data-mdb-target="#main-sidenav"
  class="btn shadow-0 p-0 me-3 d-block d-xl-none" data-mdb-ripple-init aria-controls="#main-sidenav"
  aria-haspopup="true">
  <i class="fas fa-bars fa-lg"></i>
</button>

<!--- Search form --->
<form class="d-none d-md-flex input-group w-auto my-auto">
  <input id="search-focus" autocomplete="off" type="search" class="form-control rounded"
    placeholder='Search (ctrl + alt to focus)' style="min-width: 225px" />
  <span class="input-group-text border-0"><i class="fas fa-search text-secondary"></i></span>
</form>

<!--- Right links --->
<ul class="navbar-nav ms-auto d-flex flex-row">

  <!--- Notification dropdown --->
  <li class="nav-item dropdown">
    <a class="nav-link me-3 me-lg-0 dropdown-toggle hidden-arrow" href="#" id="navbarDropdownMenuLink"
      role="button" data-mdb-dropdown-init aria-expanded="false">
      <i class="fas fa-bell link-secondary"></i>
      <span class="badge rounded-pill badge-notification bg-danger">1</span>
    </a>
    <ul class="dropdown-menu dropdown-menu-end" aria-labelledby="navbarDropdownMenuLink">
      <li><a class="dropdown-item" href="#">Some news</a></li>
      <li><a class="dropdown-item" href="#">Another news</a></li>
      <li>
        <a class="dropdown-item" href="#">Something else here</a>
      </li>
    </ul>
  </li>

  <!--- Icon dropdown --->
  <li class="nav-item dropdown">
    <a class="nav-link me-3 me-lg-0 dropdown-toggle hidden-arrow" href="#" id="navbarDropdown" role="button"
      data-mdb-dropdown-init aria-expanded="false">
      <i class="flag flag-united-kingdom m-0"></i>
    </a>
    <ul class="dropdown-menu dropdown-menu-end" aria-labelledby="navbarDropdown">
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-kingdom flag"></i>English
          <i class="fa fa-check text-success ms-2"></i></a>
      </li>
      <li>
        <hr class="dropdown-divider" />
      </li>
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-poland"></i>Polski</a>
      </li>
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-china"></i>中文</a>
      </li>
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-japan"></i>日本語</a>
      </li>
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-germany"></i>Deutsch</a>
      </li>
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-france"></i>Français</a>
      </li>
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-spain"></i>Español</a>
      </li>
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-russia"></i>Русский</a>
      </li>
      <li>
        <a class="dropdown-item" href="#"><i class="flag flag-portugal"></i>Português</a>
      </li>
    </ul>
  </li>

  <!--- Avatar --->
  <li class="nav-item dropdown">
    <a class="nav-link dropdown-toggle hidden-arrow d-flex align-items-center" href="#"
      id="navbarDropdownMenuLink" role="button" data-mdb-dropdown-init aria-expanded="false">
      <img src="https://mdbootstrap.com/img/new/avatars/2.jpg" class="rounded-circle" height="22" alt="Avatar"
        loading="lazy" />
    </a>
    <ul class="dropdown-menu dropdown-menu-end" aria-labelledby="navbarDropdownMenuLink">
      <li><a class="dropdown-item " href="#">My profile</a></li>
      <li><a class="dropdown-item" href="#">Settings</a></li>
      <li><a class="dropdown-item" href="#">Logout</a></li>
    </ul>
  </li>
</ul>
</div>

</nav>--->

<!--- Heading --->
<!---<section class="text-center text-md-start">

<!--- Background gradient --->
<div class="p-5" style="height: 200px;">
</div>

</section>--->

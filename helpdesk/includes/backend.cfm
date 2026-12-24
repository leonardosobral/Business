<cfparam name="URL.pagina" default="1"/>
<cfset VARIABLES.helpdeskPage = reFind("^[0-9]{1,6}$",URL.pagina) ? max(1, int(URL.pagina)) : 1/>
<cfset helpdeskAdminHandled=false/>
<cfset VARIABLES.helpdeskBusinessBaseUrl = "https://" & cgi.http_host/>
<cfparam name="VARIABLES.helpdeskMode" default="admin"/>

<cfif NOT isDefined("REQUEST.businessIdentity.id") OR NOT len(trim(REQUEST.businessIdentity.id)) OR NOT isNumeric(REQUEST.businessIdentity.id)>
    <cflocation addtoken="false" url="/"/>
</cfif>

<cfquery name="qPerfil">
    SELECT usr.id,
           usr.name,
           usr.email,
           usr.is_admin,
           usr.is_partner,
           usr.is_dev,
           usr.strava_premium,
           coalesce('/assets/paginas/' || pg.path_imagem, usr.imagem_usuario, '/assets/user.png') as imagem_usuario,
           pg.tag,
           pg.tag_prefix,
           pg.id_pagina,
           coalesce(pg.nome, usr.name) as nome
    FROM tb_usuarios usr
    LEFT JOIN tb_paginas_usuarios pgusr ON usr.id = pgusr.id_usuario
    LEFT JOIN tb_paginas pg ON pg.id_pagina = pgusr.id_pagina
    WHERE usr.id = <cfqueryparam cfsqltype="cf_sql_integer" value="#REQUEST.businessIdentity.id#"/>
    ORDER BY pg.id_pagina NULLS LAST
    LIMIT 1
</cfquery>

<cfif NOT qPerfil.recordcount>
    <cflocation addtoken="false" url="/"/>
</cfif>

<cfset VARIABLES.helpdeskIsAdmin = IsBoolean(qPerfil.is_admin) ? qPerfil.is_admin : ListFindNoCase("true,1,yes,sim", trim(qPerfil.is_admin))/>
<cfset VARIABLES.helpdeskIsPartner = IsBoolean(qPerfil.is_partner) ? qPerfil.is_partner : ListFindNoCase("true,1,yes,sim", trim(qPerfil.is_partner))/>
<cfset VARIABLES.helpdeskIsPremium = IsBoolean(qPerfil.strava_premium) ? qPerfil.strava_premium : ListFindNoCase("true,1,yes,sim", trim(qPerfil.strava_premium))/>
<cfset VARIABLES.helpdeskPublicMode = VARIABLES.helpdeskMode EQ "support"/>
<cfset VARIABLES.helpdeskCanManage = VARIABLES.helpdeskIsAdmin AND NOT VARIABLES.helpdeskPublicMode/>
<cfset VARIABLES.helpdeskCanAccess = VARIABLES.helpdeskCanManage OR VARIABLES.helpdeskPublicMode/>
<cfset helpdeskTriage=new services.HelpdeskTriage()/>
<cfset helpdeskTriageIds=helpdeskTriage.sectorIds()/>
<cfif VARIABLES.helpdeskPublicMode>
    <cfset hdError=""/>
    <cfif NOT structKeyExists(SESSION,"helpdeskCsrf")>
        <cfset SESSION.helpdeskCsrf=lCase(hash(generateSecretKey("AES",256),"SHA-256"))/>
    </cfif>
</cfif>

<cfquery name="qHelpdeskTables">
    SELECT table_name
    FROM information_schema.tables
    WHERE table_schema = 'public'
      AND table_name IN ('tb_helpdesk_setores', 'tb_helpdesk_chamados', 'tb_helpdesk_mensagens')
</cfquery>

<cfset VARIABLES.helpdeskTablesReady = qHelpdeskTables.recordcount EQ 3/>

<cfset qHelpdeskAdmins = QueryNew("id,name")/>
<cfset qHelpdeskSetores = QueryNew("id_setor,nome_setor,descricao_setor,id_usuario_responsavel,nome_responsavel,ativo,created_at,updated_at")/>
<cfset qHelpdeskChamados = QueryNew("id_chamado,protocolo,id_usuario,id_setor,assunto,status,created_at,updated_at,nome_setor,nome_usuario,nome_responsavel")/>
<cfset qHelpdeskTicketEdit = QueryNew("id_chamado,protocolo,id_usuario,id_setor,assunto,status,created_at,updated_at,nome_setor,nome_usuario,email_usuario,nome_responsavel,responsavel_id,perfil_tag,perfil_tag_prefix")/>
<cfset qHelpdeskMensagens = QueryNew("id_mensagem,id_chamado,id_usuario,mensagem,interno,created_at,is_admin,nome_usuario,email_usuario")/>
<cfset qHelpdeskSetorEdit = QueryNew("id_setor,nome_setor,descricao_setor,id_usuario_responsavel,ativo")/>
<cfset qHelpdeskStats = QueryNew("total_chamados,total_abertos,total_setores", "integer,integer,integer")/>
<cfset QueryAddRow(qHelpdeskStats, 1)/>
<cfset QuerySetCell(qHelpdeskStats, "total_chamados", 0, 1)/>
<cfset QuerySetCell(qHelpdeskStats, "total_abertos", 0, 1)/>
<cfset QuerySetCell(qHelpdeskStats, "total_setores", 0, 1)/>
<cfif VARIABLES.helpdeskCanManage><cfinclude template="workspace-init.cfm"/></cfif>

<cfscript>
    function helpdeskResolveNotificationDispatchUrl(required string configuredUrl) {
        var resolvedUrl = trim(arguments.configuredUrl & "");

        if (!len(resolvedUrl)) {
            return "https://roadrunners.run/api/notifications/integrations/dispatch.cfm";
        }

        if (findNoCase("/api/notifications/integrations/dispatch.cfm", resolvedUrl)) {
            return resolvedUrl;
        }

        if (findNoCase("/api/push/send.cfm", resolvedUrl)) {
            return replaceNoCase(resolvedUrl, "/api/push/send.cfm", "/api/notifications/integrations/dispatch.cfm", "one");
        }

        if (findNoCase("/api/push/send-notifications.cfm", resolvedUrl)) {
            return replaceNoCase(resolvedUrl, "/api/push/send-notifications.cfm", "/api/notifications/integrations/dispatch.cfm", "one");
        }

        return resolvedUrl;
    }
</cfscript>

<cffunction name="helpdeskDispatchCentralNotification" access="private" returntype="boolean" output="false">
    <cfargument name="payload" type="struct" required="true"/>

    <cfset var dispatchUrl = "https://roadrunners.run/api/notifications/integrations/dispatch.cfm"/>
    <cfset var dispatchUrlAttempts = []/>
    <cfset var dispatchSecret = hash("RoadRunners::handoff::roadrunners.run::v1", "SHA-256")/>
    <cfset var dispatchTimeoutSeconds = 20/>
    <cfset var rawBody = ""/>
    <cfset var timestampHeader = ""/>
    <cfset var signatureHeader = ""/>
    <cfset var httpResult = ""/>
    <cfset var responsePayload = {} />
    <cfset var httpStatusCode = ""/>
    <cfset var httpStatusPrefix = ""/>

    <cfif structKeyExists(APPLICATION, "notificationDispatch") AND isStruct(APPLICATION.notificationDispatch)>
        <cfif structKeyExists(APPLICATION.notificationDispatch, "url") AND len(trim(APPLICATION.notificationDispatch.url))>
            <cfset dispatchUrl = helpdeskResolveNotificationDispatchUrl(APPLICATION.notificationDispatch.url)/>
        </cfif>
        <cfif structKeyExists(APPLICATION.notificationDispatch, "secret") AND len(trim(APPLICATION.notificationDispatch.secret))>
            <cfset dispatchSecret = trim(APPLICATION.notificationDispatch.secret)/>
        </cfif>
        <cfif structKeyExists(APPLICATION.notificationDispatch, "timeoutSeconds") AND val(APPLICATION.notificationDispatch.timeoutSeconds) GT 0>
            <cfset dispatchTimeoutSeconds = int(APPLICATION.notificationDispatch.timeoutSeconds)/>
        </cfif>
    </cfif>

    <cfset rawBody = serializeJSON(arguments.payload)/>
    <cfset timestampHeader = dateTimeFormat(now(), "yyyy-mm-dd HH:nn:ss")/>
    <cfset signatureHeader = lCase(hmac(
        timestampHeader & "." & rawBody,
        dispatchSecret,
        "HmacSHA256"
    ))/>

    <cfset dispatchUrlAttempts = [ dispatchUrl ]/>

    <cftry>
        <cfloop array="#dispatchUrlAttempts#" item="dispatchUrlAttempt">
            <cfhttp
                url="#dispatchUrlAttempt#"
                method="post"
                result="httpResult"
                timeout="#dispatchTimeoutSeconds#"
                throwOnError="false">
                <cfhttpparam type="header" name="Content-Type" value="application/json; charset=utf-8"/>
                <cfhttpparam type="header" name="X-RR-Handoff-Timestamp" value="#timestampHeader#"/>
                <cfhttpparam type="header" name="X-RR-Handoff-Signature" value="#signatureHeader#"/>
                <cfhttpparam type="body" value="#rawBody#"/>
            </cfhttp>

            <cfset httpStatusCode = structKeyExists(httpResult, "statusCode") ? trim(httpResult.statusCode) : ""/>
            <cfset httpStatusPrefix = len(httpStatusCode) GTE 3 ? left(httpStatusCode, 3) : ""/>

            <cfif httpStatusPrefix NEQ "404">
                <cfbreak/>
            </cfif>
        </cfloop>

        <cfif structKeyExists(httpResult, "fileContent")
            AND len(trim(toString(httpResult.fileContent)))
            AND isJSON(toString(httpResult.fileContent))>
            <cfset responsePayload = deserializeJSON(toString(httpResult.fileContent))/>
        </cfif>

        <cfif structKeyExists(responsePayload, "success")
            AND responsePayload.success
            AND structKeyExists(responsePayload, "status")
            AND trim(responsePayload.status & "") EQ "dispatched">
            <cfreturn true/>
        </cfif>
    <cfcatch type="any">
    </cfcatch>
    </cftry>

    <cfreturn false/>
</cffunction>

<cffunction name="helpdeskNotifyResponsibleAdmin" access="private" returntype="boolean" output="false">
    <cfargument name="ticketId" type="numeric" required="true"/>
    <cfargument name="setorId" type="numeric" required="true"/>
    <cfargument name="requesterUserId" type="numeric" required="true"/>
    <cfargument name="businessBaseUrl" type="string" required="true"/>

    <cfset var qHelpdeskNotificationTarget = ""/>
    <cfset var notificationPayload = {} />
    <cfset var notificationPublishedAt = now()/>
    <cfset var notificationExpiresAt = dateAdd("d", 999, notificationPublishedAt)/>

    <cfset qHelpdeskNotificationTarget = queryExecute(
        "
            SELECT setr.id_usuario_responsavel,
                   setr.nome_setor,
                   cham.assunto
            FROM tb_helpdesk_chamados cham
            INNER JOIN tb_helpdesk_setores setr ON setr.id_setor = cham.id_setor
            INNER JOIN tb_usuarios usr ON usr.id = setr.id_usuario_responsavel
            WHERE cham.id_chamado = :id_chamado
              AND setr.id_setor = :setor_id
              AND setr.id_usuario_responsavel IS NOT NULL
              AND usr.is_admin = true
            LIMIT 1
        ",
        {
            id_chamado = { value = arguments.ticketId, cfsqltype = "cf_sql_integer" },
            setor_id = { value = arguments.setorId, cfsqltype = "cf_sql_integer" }
        },
        { datasource = "runner_dba" }
    )/>

    <cfif NOT qHelpdeskNotificationTarget.recordcount>
        <cfreturn false/>
    </cfif>

    <cfif val(qHelpdeskNotificationTarget.id_usuario_responsavel) EQ arguments.requesterUserId>
        <cfreturn false/>
    </cfif>

    <cfset notificationPayload = {
        origin = "business_helpdesk",
        category = "atendimento_admin",
        conteudo_notifica = left("Novo chamado em " & qHelpdeskNotificationTarget.nome_setor & ": " & qHelpdeskNotificationTarget.assunto, 240),
        icone = "fa-solid fa-headset",
        link = arguments.businessBaseUrl & "/helpdesk/?ticket_id=" & arguments.ticketId,
        data_publicacao = dateTimeFormat(notificationPublishedAt, "yyyy-mm-dd HH:nn:ss"),
        data_expiracao = dateTimeFormat(notificationExpiresAt, "yyyy-mm-dd HH:nn:ss"),
        userIds = [ val(qHelpdeskNotificationTarget.id_usuario_responsavel) ],
        options = {
            sendPush = true,
            pushCategory = "atendimento",
            pushUrgency = "high",
            pushTtlSeconds = 300
        }
    }/>

    <cfreturn helpdeskDispatchCentralNotification(notificationPayload)/>
</cffunction>

<cffunction name="helpdeskNotifyTicketOwner" access="private" returntype="boolean" output="false">
    <cfargument name="ticketId" type="numeric" required="true"/>
    <cfargument name="actorUserId" type="numeric" required="true"/>

    <cfset var qHelpdeskTicketOwner = ""/>
    <cfset var notificationPayload = {} />
    <cfset var notificationPublishedAt = now()/>
    <cfset var notificationExpiresAt = dateAdd("d", 999, notificationPublishedAt)/>

    <cfset qHelpdeskTicketOwner = queryExecute(
        "
            SELECT cham.id_usuario,
                   cham.assunto,
                   setr.nome_setor
            FROM tb_helpdesk_chamados cham
            INNER JOIN tb_helpdesk_setores setr ON setr.id_setor = cham.id_setor
            WHERE cham.id_chamado = :id_chamado
            LIMIT 1
        ",
        {
            id_chamado = { value = arguments.ticketId, cfsqltype = "cf_sql_integer" }
        },
        { datasource = "runner_dba" }
    )/>

    <cfif NOT qHelpdeskTicketOwner.recordcount>
        <cfreturn false/>
    </cfif>

    <cfif val(qHelpdeskTicketOwner.id_usuario) EQ arguments.actorUserId>
        <cfreturn false/>
    </cfif>

    <cfset notificationPayload = {
        origin = "business_helpdesk",
        category = "atendimento_usuario",
        conteudo_notifica = left("Atualização no seu chamado em " & qHelpdeskTicketOwner.nome_setor & ": " & qHelpdeskTicketOwner.assunto, 240),
        icone = "fa-solid fa-headset",
        link = "/atendimento/?id_chamado=" & arguments.ticketId,
        data_publicacao = dateTimeFormat(notificationPublishedAt, "yyyy-mm-dd HH:nn:ss"),
        data_expiracao = dateTimeFormat(notificationExpiresAt, "yyyy-mm-dd HH:nn:ss"),
        userIds = [ val(qHelpdeskTicketOwner.id_usuario) ],
        options = {
            sendPush = true,
            pushCategory = "atendimento",
            pushUrgency = "high",
            pushTtlSeconds = 300
        }
    }/>

    <cfreturn helpdeskDispatchCentralNotification(notificationPayload)/>
</cffunction>

<cfif VARIABLES.helpdeskTablesReady>
    <cfquery name="qHelpdeskAdmins">
        SELECT id, name
        FROM tb_usuarios
        WHERE is_admin = true
        ORDER BY name
    </cfquery>

    <cfquery name="qHelpdeskSetores">
        SELECT setr.id_setor,
               setr.nome_setor,
               coalesce(setr.descricao_setor, '') as descricao_setor,
               setr.id_usuario_responsavel,
               setr.ativo,
               coalesce(resp.is_admin,false) AS responsavel_valido,
               setr.created_at,
               setr.updated_at,
               coalesce(resp.name, '') as nome_responsavel
        FROM tb_helpdesk_setores setr
        LEFT JOIN tb_usuarios resp ON resp.id = setr.id_usuario_responsavel
        <cfif VARIABLES.helpdeskPublicMode>
            WHERE setr.ativo AND resp.is_admin=true
              AND setr.id_setor IN (<cfqueryparam value="#helpdeskTriageIds#" cfsqltype="cf_sql_integer" list="true"/>)
        </cfif>
        ORDER BY setr.ativo DESC, setr.nome_setor
    </cfquery>
</cfif>

<cfif VARIABLES.helpdeskTablesReady AND VARIABLES.helpdeskCanManage><cfinclude template="workspace-actions.cfm"/></cfif>

<cfif isDefined("FORM.helpdesk_action")
    AND VARIABLES.helpdeskTablesReady
    AND VARIABLES.helpdeskCanAccess
    AND (NOT VARIABLES.helpdeskCanManage OR NOT helpdeskAdminHandled)>

    <cfif FORM.helpdesk_action EQ "salvar_setor" AND VARIABLES.helpdeskCanManage>
        <cfset VARIABLES.helpdeskSetorDescricao = isDefined("FORM.setor_descricao") ? trim(FORM.setor_descricao) : ""/>
        <cfset VARIABLES.helpdeskSetorResponsavelId = isDefined("FORM.setor_responsavel_id") ? trim(FORM.setor_responsavel_id) : ""/>
        <cfset VARIABLES.helpdeskSetorAtivo = isDefined("FORM.setor_ativo") AND FORM.setor_ativo EQ "true"/>

        <cfif isDefined("FORM.setor_id") AND len(trim(FORM.setor_id))>
            <cfset hdEditingTriage=listFind(helpdeskTriageIds,val(FORM.setor_id)) GT 0/>
            <cfif hdEditingTriage AND NOT listFind(valueList(qHelpdeskAdmins.id),VARIABLES.helpdeskSetorResponsavelId)>
                <cfset hdError="Defina um administrador responsável pela triagem."/>
            <cfelse>
                <cfquery name="hdUpdatedSector">
                    UPDATE tb_helpdesk_setores
                    SET nome_setor = <cfqueryparam cfsqltype="cf_sql_varchar" value="#trim(FORM.setor_nome)#"/>,
                        descricao_setor = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.helpdeskSetorDescricao#"/>,
                        id_usuario_responsavel = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.helpdeskSetorResponsavelId#" null="#NOT len(trim(VARIABLES.helpdeskSetorResponsavelId))#"/>,
                        ativo = <cfqueryparam cfsqltype="cf_sql_bit" value="#hdEditingTriage OR VARIABLES.helpdeskSetorAtivo#"/>,
                        updated_at = <cfqueryparam cfsqltype="cf_sql_timestamp" value="#now()#"/>
                    WHERE id_setor = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.setor_id#"/>
                    RETURNING id_setor
                </cfquery>
                <cfif NOT hdUpdatedSector.recordcount>
                    <cfset hdError="Setor não encontrado. Volte à lista e selecione um setor cadastrado."/>
                </cfif>
            </cfif>
            <cfset URL.setor_id=val(FORM.setor_id)/>
        <cfelse>
            <cfquery>
                INSERT INTO tb_helpdesk_setores
                (nome_setor, descricao_setor, id_usuario_responsavel, ativo, created_at, updated_at)
                VALUES
                (
                    <cfqueryparam cfsqltype="cf_sql_varchar" value="#trim(FORM.setor_nome)#"/>,
                    <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.helpdeskSetorDescricao#"/>,
                    <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.helpdeskSetorResponsavelId#" null="#NOT len(trim(VARIABLES.helpdeskSetorResponsavelId))#"/>,
                    <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.helpdeskSetorAtivo#"/>,
                    <cfqueryparam cfsqltype="cf_sql_timestamp" value="#now()#"/>,
                    <cfqueryparam cfsqltype="cf_sql_timestamp" value="#now()#"/>
                )
            </cfquery>
        </cfif>

        <cfif NOT len(hdError)><cflocation addtoken="false" url="./?pagina=#VARIABLES.helpdeskPage#"/></cfif>
        <cfset URL.gestao=1/>
    </cfif>

    <cfif FORM.helpdesk_action EQ "novo_ticket">
        <cftry>
            <cfif CGI.request_method NEQ "POST" OR NOT reFind("^[1-9][0-9]{0,8}$", FORM.ticket_setor_id ?: "")>
                <cfthrow type="HelpdeskTriage.SectorUnavailable" message="Selecione um setor disponível."/>
            </cfif>
            <cfif compare(FORM.helpdesk_csrf ?: "",SESSION.helpdeskCsrf) NEQ 0>
                <cfthrow type="HelpdeskTriage.Invalid" message="Recarregue a página antes de abrir o chamado."/>
            </cfif>
            <cfset hdOpened=helpdeskTriage.openTicket(val(qPerfil.id),val(FORM.ticket_setor_id),FORM.ticket_assunto ?: "",FORM.ticket_mensagem ?: "",VARIABLES.helpdeskPublicMode)/>
            <cfset helpdeskTriage.sendPush(hdOpened.notificationId,APPLICATION.notificationDispatch.secret ?: "")/>
            <cflocation addtoken="false" url="./?pagina=#VARIABLES.helpdeskPage#&ticket_id=#hdOpened.ticketId#"/>
            <cfcatch type="HelpdeskTriage.Invalid"><cfset hdError=cfcatch.message/></cfcatch>
            <cfcatch type="HelpdeskTriage.SectorUnavailable"><cfset hdError=cfcatch.message/></cfcatch>
            <cfcatch type="any"><cfset hdError="Não foi possível abrir o chamado. Tente novamente."/></cfcatch>
        </cftry>
        <cfset URL.ticket_novo=1/>
    </cfif>

    <cfif VARIABLES.helpdeskPublicMode AND FORM.helpdesk_action EQ "responder_ticket"
        AND isDefined("FORM.ticket_id")
        AND len(trim(FORM.ticket_id))
        AND isDefined("FORM.ticket_mensagem")
        AND len(trim(FORM.ticket_mensagem))>

        <cfquery name="qHelpdeskTicketPermission">
            SELECT id_chamado, id_usuario, id_setor
            FROM tb_helpdesk_chamados
            WHERE id_chamado = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.ticket_id#"/>
            <cfif NOT VARIABLES.helpdeskCanManage>
                AND id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>
            </cfif>
            LIMIT 1
        </cfquery>

        <cfif qHelpdeskTicketPermission.recordcount>
            <cfset VARIABLES.helpdeskTicketNextStatus = ""/>
            <cfif VARIABLES.helpdeskCanManage AND isDefined("FORM.ticket_status") AND len(trim(FORM.ticket_status))>
                <cfset VARIABLES.helpdeskTicketNextStatus = trim(FORM.ticket_status)/>
            <cfelseif NOT VARIABLES.helpdeskCanManage>
                <cfset VARIABLES.helpdeskTicketNextStatus = "cliente_respondeu"/>
            </cfif>

            <cfquery>
                INSERT INTO tb_helpdesk_mensagens
                (id_chamado, id_usuario, mensagem, interno, created_at)
                VALUES
                (
                    <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.ticket_id#"/>,
                    <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>,
                    <cfqueryparam cfsqltype="cf_sql_varchar" value="#trim(FORM.ticket_mensagem)#"/>,
                    <cfqueryparam cfsqltype="cf_sql_bit" value="false"/>,
                    <cfqueryparam cfsqltype="cf_sql_timestamp" value="#now()#"/>
                )
            </cfquery>

            <cfquery>
                UPDATE tb_helpdesk_chamados
                SET
                    <cfif len(trim(VARIABLES.helpdeskTicketNextStatus))>
                        status = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.helpdeskTicketNextStatus#"/>,
                    </cfif>
                    <cfif VARIABLES.helpdeskCanManage AND isDefined("FORM.ticket_setor_id") AND len(trim(FORM.ticket_setor_id))>
                        id_setor = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.ticket_setor_id#"/>,
                    </cfif>
                    updated_at = <cfqueryparam cfsqltype="cf_sql_timestamp" value="#now()#"/>
                WHERE id_chamado = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.ticket_id#"/>
            </cfquery>

            <cftry>
                <cfif VARIABLES.helpdeskCanManage>
                    <cfset helpdeskNotifyTicketOwner(
                        FORM.ticket_id,
                        qPerfil.id
                    )/>
                <cfelse>
                    <cfset helpdeskNotifyResponsibleAdmin(
                        FORM.ticket_id,
                        qHelpdeskTicketPermission.id_setor,
                        qPerfil.id,
                        VARIABLES.helpdeskBusinessBaseUrl
                    )/>
                </cfif>
            <cfcatch type="any">
            </cfcatch>
            </cftry>
        </cfif>

        <cflocation addtoken="false" url="./?pagina=#VARIABLES.helpdeskPage#&ticket_id=#FORM.ticket_id#"/>
    </cfif>
</cfif>

<cfif VARIABLES.helpdeskTablesReady
    AND VARIABLES.helpdeskCanManage
    AND isDefined("FORM.helpdesk_action") AND FORM.helpdesk_action EQ "status_setor"
    AND isDefined("FORM.setor_id") AND isDefined("FORM.setor_status")>

    <cfquery>
        UPDATE tb_helpdesk_setores
        SET ativo = <cfqueryparam cfsqltype="cf_sql_bit" value="#FORM.setor_status#"/>,
            updated_at = <cfqueryparam cfsqltype="cf_sql_timestamp" value="#now()#"/>
        WHERE id_setor = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.setor_id#"/>
          AND id_setor NOT IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#helpdeskTriageIds#" list="true"/>)
    </cfquery>

    <cflocation addtoken="false" url="./?pagina=#VARIABLES.helpdeskPage#"/>
</cfif>

<cfif VARIABLES.helpdeskTablesReady AND VARIABLES.helpdeskCanAccess>
  <cfif VARIABLES.helpdeskCanManage>
    <cfset hdData=hdService.load(hdFilters,val(qPerfil.id))/>
    <cfset hdFilters.pagina=hdData.page/>
    <cfset VARIABLES.helpdeskPage=hdData.page/>
    <cfset qHelpdeskChamados=hdData.tickets/>
  <cfelse>
    <cfquery name="qHelpdeskChamados">
        SELECT cham.id_chamado,
               cham.protocolo,
               cham.id_usuario,
               cham.id_setor,
               cham.assunto,
               cham.status,
               cham.created_at,
               cham.updated_at,
               usr.name as nome_usuario,
               setr.nome_setor,
               coalesce(resp.name, '') as nome_responsavel
        FROM tb_helpdesk_chamados cham
        INNER JOIN tb_usuarios usr ON usr.id = cham.id_usuario
        INNER JOIN tb_helpdesk_setores setr ON setr.id_setor = cham.id_setor
        LEFT JOIN tb_usuarios resp ON resp.id = setr.id_usuario_responsavel
        <cfif NOT VARIABLES.helpdeskCanManage>
            WHERE cham.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>
        </cfif>
        ORDER BY cham.updated_at DESC, cham.id_chamado DESC
    </cfquery>

    <cfquery name="qHelpdeskStats">
        SELECT
            (SELECT count(*) FROM tb_helpdesk_chamados
              <cfif NOT VARIABLES.helpdeskCanManage>
                WHERE id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>
              </cfif>) as total_chamados,
            (SELECT count(*) FROM tb_helpdesk_chamados
              WHERE status NOT IN ('resolvido', 'fechado')
              <cfif NOT VARIABLES.helpdeskCanManage>
                AND id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>
              </cfif>) as total_abertos,
            (SELECT count(*) FROM tb_helpdesk_setores WHERE ativo = true) as total_setores
    </cfquery>

  </cfif>
    <cfif isDefined("URL.ticket_id") AND len(trim(URL.ticket_id)) AND isNumeric(URL.ticket_id)>
        <cfquery name="qHelpdeskTicketEdit">
            SELECT cham.id_chamado,
                   cham.protocolo,
                   cham.id_usuario,
                   cham.id_setor,
                   cham.assunto,
                   cham.status,
                   cham.created_at,
                   cham.updated_at,
                   usr.name as nome_usuario,
                   usr.email as email_usuario,
                   coalesce(perfil.tag, '') as perfil_tag,
                   coalesce(perfil.tag_prefix, '') as perfil_tag_prefix,
                   to_char(cham.updated_at,'YYYY-MM-DD HH24:MI:SS.US') AS revision,
                   (SELECT coalesce(max(id_mensagem),0) FROM tb_helpdesk_mensagens WHERE id_chamado=cham.id_chamado) AS last_message_id,
                   setr.nome_setor,
                   coalesce(resp.id,0) AS responsavel_id,
                   coalesce(resp.name, '') as nome_responsavel
            FROM tb_helpdesk_chamados cham
            INNER JOIN tb_usuarios usr ON usr.id = cham.id_usuario
            INNER JOIN tb_helpdesk_setores setr ON setr.id_setor = cham.id_setor
            LEFT JOIN tb_usuarios resp ON resp.id = setr.id_usuario_responsavel
            LEFT JOIN LATERAL (
                SELECT pag.tag, pag.tag_prefix
                FROM tb_paginas_usuarios pgusr
                INNER JOIN tb_paginas pag ON pag.id_pagina = pgusr.id_pagina
                WHERE pgusr.id_usuario = usr.id
                  AND coalesce(pag.perfil_publico, true) = true
                  AND nullif(trim(pag.tag), '') IS NOT NULL
                  AND nullif(trim(pag.tag_prefix), '') IS NOT NULL
                ORDER BY (lower(pag.tag_prefix) = 'atleta') DESC, pag.id_pagina ASC
                LIMIT 1
            ) perfil ON true
            WHERE cham.id_chamado = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL.ticket_id#"/>
            <cfif NOT VARIABLES.helpdeskCanManage>
                AND cham.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>
            <cfelse>
                AND (setr.id_setor NOT IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#helpdeskTriageIds#" list="true"/>)
                     OR setr.id_usuario_responsavel = <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>)
            </cfif>
            LIMIT 1
        </cfquery>

        <cfif qHelpdeskTicketEdit.recordcount>
            <cfquery name="qHelpdeskMensagens">
                SELECT msg.id_mensagem,
                       msg.id_chamado,
                       msg.id_usuario,
                       msg.mensagem,
                       msg.interno,
                       msg.created_at,
                       usr.is_admin,
                       usr.name as nome_usuario,
                       usr.email as email_usuario
                FROM tb_helpdesk_mensagens msg
                INNER JOIN tb_usuarios usr ON usr.id = msg.id_usuario
                INNER JOIN tb_helpdesk_chamados cham ON cham.id_chamado = msg.id_chamado
                INNER JOIN tb_helpdesk_setores setr ON setr.id_setor = cham.id_setor
                WHERE msg.id_chamado = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL.ticket_id#"/>
                <cfif VARIABLES.helpdeskCanManage>
                    AND (setr.id_setor NOT IN (<cfqueryparam cfsqltype="cf_sql_integer" value="#helpdeskTriageIds#" list="true"/>)
                         OR setr.id_usuario_responsavel = <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>)
                <cfelse>
                    AND cham.id_usuario = <cfqueryparam cfsqltype="cf_sql_integer" value="#qPerfil.id#"/>
                    AND msg.interno=false
                </cfif>
                ORDER BY msg.created_at ASC, msg.id_mensagem ASC
            </cfquery>
        </cfif>
    </cfif>

    <cfif VARIABLES.helpdeskCanManage>
        <cfset hdBadgeUserIds=listAppend(valueList(qHelpdeskChamados.id_usuario),valueList(qHelpdeskMensagens.id_usuario))/>
        <cfif qHelpdeskTicketEdit.recordcount>
            <cfset hdBadgeUserIds=listAppend(hdBadgeUserIds,qHelpdeskTicketEdit.id_usuario)/>
            <cfif qHelpdeskTicketEdit.responsavel_id GT 0><cfset hdBadgeUserIds=listAppend(hdBadgeUserIds,qHelpdeskTicketEdit.responsavel_id)/></cfif>
        </cfif>
        <cfset hdBadges=hdService.userBadges(hdBadgeUserIds)/>
    </cfif>

    <cfif VARIABLES.helpdeskCanManage
        AND isDefined("URL.setor_id")
        AND len(trim(URL.setor_id))
        AND isNumeric(URL.setor_id)>
        <cfquery name="qHelpdeskSetorEdit">
            SELECT id_setor,
                   nome_setor,
                   coalesce(descricao_setor, '') as descricao_setor,
                   id_usuario_responsavel,
                   ativo
            FROM tb_helpdesk_setores
            WHERE id_setor = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL.setor_id#"/>
            LIMIT 1
        </cfquery>
    </cfif>
</cfif>

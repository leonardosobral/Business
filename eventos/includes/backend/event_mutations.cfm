<cfscript>
function adminEventoResolveUniqueTag(required string requestedTag, numeric eventId=0, string datasource="runner_dba") {
    var baseTag = trim(arguments.requestedTag);
    var candidateTag = baseTag;
    var suffix = "";
    var attempt = 1;
    var qTagConflict = "";

    if (!len(baseTag)) {
        baseTag = arguments.eventId GT 0
            ? "evento-" & int(arguments.eventId)
            : "evento-" & lCase(replace(createUUID(), "-", "", "all"));
        candidateTag = baseTag;
    }

    while (attempt LTE 100) {
        qTagConflict = queryExecute(
            "SELECT id_evento
             FROM tb_evento_corridas
             WHERE tag = :tag
               AND id_evento <> :eventId
             LIMIT 1",
            {
                tag = {value=candidateTag, cfsqltype="cf_sql_varchar"},
                eventId = {value=val(arguments.eventId), cfsqltype="cf_sql_integer"}
            }, {datasource=arguments.datasource}
        );

        if (!qTagConflict.recordcount) {
            return candidateTag;
        }

        suffix = arguments.eventId GT 0
            ? "-" & int(arguments.eventId) & (attempt GT 1 ? "-" & attempt : "")
            : "-" & (attempt + 1);
        candidateTag = left(baseTag, max(1, 512 - len(suffix))) & suffix;
        attempt++;
    }

    throw(
        type="EventoTagConflict",
        message="Não foi possível gerar uma tag única para o evento."
    );
}
</cfscript>
<cffunction name="eventMutationEdit" output="false"><cfargument name="fresh" type="struct" required="true"/><cfargument name="state" type="struct" required="true"/>
<cfset eventMutationScope(arguments.fresh,FORM,arguments.state)/>
<cfif isDefined("FORM.action") AND FORM.action EQ "editar_evento_basico" AND isDefined("FORM.nome_evento") AND Len(trim(FORM.nome_evento))>



    <cfset arguments.state.inscricaoBasicSchemaReady = new services.EventRegistrationAvailabilityService().isSchemaReady()/>

    <cfscript>
        local.saveRegistrationLinks=structKeyExists(FORM,"urls_inscricao_adicionais");
        if (local.saveRegistrationLinks) {
            local.registrationLinks=serializeJSON(new services.EventRegistrationLinks().parseAdditional(FORM.urls_inscricao_adicionais,FORM.url_inscricao));
        }
        local.locationCurrent={};
        if(val(FORM.id_evento) GT 0){
            local.locationRows=queryExecute("SELECT pais,localizacoes,endereco,coordenadas FROM tb_evento_corridas WHERE id_evento=:id FOR UPDATE",{id={value=FORM.id_evento,cfsqltype="cf_sql_integer"}},{datasource=arguments.fresh.datasource});
            for(local.locationRow in local.locationRows)local.locationCurrent=local.locationRow;
        }
        arguments.state.eventBasicLocation=new services.EventLocationPolicy().resolve(FORM,local.locationCurrent,arguments.fresh.datasource);
    </cfscript>

    <cfset arguments.state.adminEventoRequestedTag = trim(FORM.tag & "")/>
    <cfset arguments.state.adminEventoResolvedTag = adminEventoResolveUniqueTag(
        arguments.state.adminEventoRequestedTag,
        isNumeric(FORM.id_evento) ? val(FORM.id_evento) : 0, arguments.fresh.datasource
    )/>
    <cfset arguments.state.adminEventoTagAdjusted = compare(
        arguments.state.adminEventoRequestedTag,
        arguments.state.adminEventoResolvedTag
    ) NEQ 0/>

    <cfif FORM.id_evento EQ 0>

        <cfquery name="arguments.state.qInsert" datasource="#arguments.fresh.datasource#">
            INSERT INTO tb_evento_corridas
            (nome_evento, cidade, cod_cidade, estado, pais, localizacoes, data_inicial, data_final, tag,
                tipo_corrida, endereco, coordenadas, url_inscricao, url_hotsite
                <cfif local.saveRegistrationLinks>, urls_inscricao_adicionais</cfif>)
            VALUES
            (
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.nome_evento#"/>,
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.cidade#"/>,
             <cfqueryparam cfsqltype="cf_sql_integer" value="#arguments.state.eventBasicLocation.cod_cidade#" null="#arguments.state.eventBasicLocation.cod_cidade_null#"/>,
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.estado#" null="#NOT len(arguments.state.eventBasicLocation.estado)#"/>,
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.pais#"/>,
             <cfif len(arguments.state.eventBasicLocation.regionName)>jsonb_build_object('administrativo',jsonb_build_object('pais',<cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.pais#"/>,'estado_nome',<cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.regionName#"/>))<cfelse>'{}'::jsonb</cfif>,
             <cfqueryparam cfsqltype="cf_sql_date" value="#FORM.data_inicial#"/>,
             <cfqueryparam cfsqltype="cf_sql_date" value="#FORM.data_final#"/>,
	             <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.adminEventoResolvedTag#"/>,
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.tipo_corrida#"/>,
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.endereco#"/>,
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.coordenadas#"/>,
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.url_inscricao#"/>,
             <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.url_hotsite#"/>
             <cfif local.saveRegistrationLinks>
                , CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#local.registrationLinks#"/> AS jsonb)
             </cfif>
            ) RETURNING id_evento
        </cfquery>

        <cfquery datasource="#arguments.fresh.datasource#">
            INSERT INTO tb_log
            (log_item, log_item_id, log_user, site)
            VALUES
            (<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.action#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#REQUEST.businessIdentity.id#,#new services.LogItemValue().limit(FORM.nome_evento, 512)#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#cgi.remote_addr#"/>, 'RH')
        </cfquery>

    <cfelse>

        <cfquery datasource="#arguments.fresh.datasource#">
            UPDATE tb_evento_corridas
            SET
            nome_evento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.nome_evento#"/>,
            cidade = <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.cidade#"/>,
            cod_cidade = <cfqueryparam cfsqltype="cf_sql_integer" value="#arguments.state.eventBasicLocation.cod_cidade#" null="#arguments.state.eventBasicLocation.cod_cidade_null#"/>,
            estado = <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.estado#" null="#NOT len(arguments.state.eventBasicLocation.estado)#"/>,
            pais = <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.pais#"/>,
            localizacoes = <cfif len(arguments.state.eventBasicLocation.regionName)>jsonb_set(COALESCE(localizacoes,'{}'::jsonb),'{administrativo}',jsonb_build_object('pais',<cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.pais#"/>,'estado_nome',<cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.regionName#"/>),true)<cfelse>COALESCE(localizacoes,'{}'::jsonb)-'administrativo'</cfif>,
            data_inicial = <cfqueryparam cfsqltype="cf_sql_date" value="#FORM.data_inicial#"/>,
            data_final = <cfqueryparam cfsqltype="cf_sql_date" value="#FORM.data_final#"/>,
            tag = <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.adminEventoResolvedTag#"/>,
            tipo_corrida = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.tipo_corrida#"/>,
            endereco = <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.endereco#"/>,
            coordenadas = <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventBasicLocation.coordenadas#"/>,
            <cfif arguments.state.inscricaoBasicSchemaReady>
                inscricao_disponibilidade = CASE WHEN trim(coalesce(url_inscricao, '')) IS DISTINCT FROM <cfqueryparam cfsqltype="cf_sql_varchar" value="#trim(FORM.url_inscricao)#"/>
                    THEN NULL ELSE inscricao_disponibilidade END,
            </cfif>
            url_inscricao = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.url_inscricao#"/>,
            <cfif local.saveRegistrationLinks>
                urls_inscricao_adicionais = CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#local.registrationLinks#"/> AS jsonb),
            </cfif>
            url_hotsite = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.url_hotsite#"/>
            WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
        </cfquery>

        <cfquery datasource="#arguments.fresh.datasource#">
            INSERT INTO tb_log
            (log_item, log_item_id, log_user, site)
            VALUES
            (<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.action#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#REQUEST.businessIdentity.id#,#new services.LogItemValue().limit(FORM.nome_evento, 512)#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#cgi.remote_addr#"/>, 'RH')
        </cfquery>

    </cfif>

</cfif>

<cfif isDefined("FORM.action") AND FORM.action EQ "editar_evento_fornecedores" >

    <cfquery datasource="#arguments.fresh.datasource#">
        DELETE FROM tb_evento_corridas_fornecedores
        WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
    </cfquery>

    <cfloop array="#arguments.state.eventSupplierRows#" index="local.supplier">
        <cfquery datasource="#arguments.fresh.datasource#">
            INSERT INTO tb_evento_corridas_fornecedores(id_fornecedor,id_fornecedor_tipo,id_evento)
            VALUES (<cfqueryparam cfsqltype="cf_sql_integer" value="#local.supplier.id#"/>,
              <cfqueryparam cfsqltype="cf_sql_integer" value="#local.supplier.type#"/>,
              <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>)
        </cfquery>
    </cfloop>

    <cfquery datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_log
        (log_item, log_item_id, log_user, site)
        VALUES
        (<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.action#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#REQUEST.businessIdentity.id#,#FORM.id_evento#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#cgi.remote_addr#"/>, 'RH')
    </cfquery>

</cfif>

<cfif isDefined("FORM.action") AND FORM.action EQ "editar_evento_competition_id" AND isDefined("FORM.id_evento") AND Len(trim(FORM.id_evento))>

    <cfquery datasource="#arguments.fresh.datasource#">
        DELETE FROM tb_evento_corridas_relaciona
        WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
        AND id_parceiro = 1
        AND nome_variavel = 'competition_id'
    </cfquery>

    <cfquery datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_evento_corridas_relaciona
        (id_evento_parceiro, id_parceiro, nome_variavel, id_evento)
        VALUES
        (
            <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento_parceiro#"/>,
            <cfqueryparam cfsqltype="cf_sql_integer" value="1"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="competition_id"/>,
            <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
        )
    </cfquery>

    <cfquery datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_log
        (log_item, log_item_id, log_user, site)
        VALUES
        (<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.action#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#REQUEST.businessIdentity.id#,#FORM.id_evento_parceiro#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#cgi.remote_addr#"/>, 'RH')
    </cfquery>

</cfif>

<cfif isDefined("FORM.action") AND FORM.action EQ "editar_evento_descricao" AND isDefined("FORM.descricao")>

    <!--- Formulários antigos podem omitir a imagem. Só o envio explícito em branco a remove. --->
    <cfset local.saveListImage = structKeyExists(FORM, "url_imagem_listagem")/>
    <cfif local.saveListImage>
        <cfif NOT isSimpleValue(FORM.url_imagem_listagem) OR len(trim(FORM.url_imagem_listagem)) GT 512>
            <cfthrow type="BusinessDelegation.Validation" message="Imagem de listagem inválida."/>
        </cfif>
        <cfset local.listImage = trim(FORM.url_imagem_listagem)/>
    </cfif>
    <cfquery datasource="#arguments.fresh.datasource#">
        UPDATE tb_evento_corridas
        SET descricao = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.descricao#"/>,
        url_imagem = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.url_imagem#"/>,
        <cfif local.saveListImage>
            url_imagem_listagem = <cfqueryparam cfsqltype="cf_sql_varchar" value="#local.listImage#" null="#NOT len(local.listImage)#"/>,
        </cfif>
        resumo = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.resumo#"/>
        WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
    </cfquery>

    <cfquery datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_log
        (log_item, log_item_id, log_user, site)
        VALUES
        (<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.action#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#REQUEST.businessIdentity.id#,#new services.LogItemValue().limit(FORM.resumo, 1000)#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#cgi.remote_addr#"/>, 'RH')
    </cfquery>

</cfif>

<cfif isDefined("FORM.action") AND FORM.action EQ "editar_evento_percursos" AND isDefined("FORM.categorias")>

    <cfquery datasource="#arguments.fresh.datasource#">
        UPDATE tb_evento_corridas
        SET categorias = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.categorias#"/>
        WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
    </cfquery>

    <cfquery datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_log
        (log_item, log_item_id, log_user, site)
        VALUES
        (<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.action#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#REQUEST.businessIdentity.id#,#new services.LogItemValue().limit(FORM.categorias, 512)#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#cgi.remote_addr#"/>, 'RH')
    </cfquery>

</cfif>

<cfif isDefined("FORM.action") AND FORM.action EQ "salvar_evento_percurso" AND isDefined("FORM.id_evento_percurso") AND Len(trim(FORM.id_evento_percurso))>

    <cfquery datasource="#arguments.fresh.datasource#">
        UPDATE tb_evento_corridas_percursos
        SET percurso_evento = <cfqueryparam cfsqltype="cf_sql_numeric" value="#FORM.percurso_evento#"/>,
        unidade_de_medida = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.unidade_de_medida#"/>,
        data_percurso = <cfqueryparam cfsqltype="cf_sql_date" value="#FORM.data_percurso#"/>,
        hora_largada = <cfqueryparam cfsqltype="cf_sql_time" value="#FORM.hora_largada#" null="#NOT len(trim(FORM.hora_largada))#"/>,
        tipo_corrida = <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.tipo_corrida#"/>,
        percurso_bloqueado = <cfqueryparam cfsqltype="cf_sql_bit" value="true"/>
        WHERE id_evento_percurso = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento_percurso#"/>
        AND id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
    </cfquery>

    <cfquery name="qBadges" datasource="#arguments.fresh.datasource#">
        SELECT tip.image_path, tip.badge, bg.valor_badge, bg.percurso, bg.complemento_badge from tb_badges_tipos tip
        left join tb_badges bg on bg.badge = tip.badge
            and bg.id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
            and bg.percurso = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.percurso_evento#"/>
        where tip.tipo_badge = 'percurso'
        and tip.min_km <= <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.percurso_evento#"/>
        order by ordem
    </cfquery>

    <cfloop query="qBadges">

        <cfif isDefined("FORM.#qBadges.badge#")>
            <cfquery datasource="#arguments.fresh.datasource#">
                INSERT INTO tb_badges
                (id_evento, percurso, badge, valor_badge, complemento_badge, flag_badge)
                values
                (
                <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>,
                <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.percurso_evento#"/>,
                <cfqueryparam cfsqltype="cf_sql_varchar" value="#qBadges.badge#"/>,
                <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM[qBadges.badge&'_valor_badge']#"/>,
                <cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM[qBadges.badge&'_complemento_badge']#"/>,
                true
                )
                ON CONFLICT (id_evento, percurso, badge)
                    DO UPDATE SET
                    valor_badge  = excluded.valor_badge,
                    complemento_badge  = excluded.complemento_badge
                    RETURNING *;
            </cfquery>
        </cfif>

    </cfloop>

    <cfquery datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_log
        (log_item, log_item_id, log_user, site)
        VALUES
        (<cfqueryparam cfsqltype="cf_sql_varchar" value="#FORM.action#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#REQUEST.businessIdentity.id#,#FORM.id_evento_percurso#"/>,<cfqueryparam cfsqltype="cf_sql_varchar" value="#cgi.remote_addr#"/>, 'RH')
    </cfquery>

</cfif>
<cfreturn true/></cffunction>
<cffunction name="eventMutationRequest" output="false"><cfargument name="fresh" type="struct" required="true"/><cfargument name="state" type="struct" required="true"/>
<cfif structKeyExists(arguments.fresh,"accessMode") AND arguments.fresh.accessMode EQ "DELEGATED">
    <cfif NOT structKeyExists(FORM,"id_conta_solicitacao") OR compare(FORM.id_conta_solicitacao & "",arguments.fresh.accountId & "") NEQ 0 OR compare(arguments.state.eventoSolicitacaoSelectedAccountId & "",arguments.fresh.accountId & "") NEQ 0>
        <cfthrow type="BusinessDelegation.Forbidden" message="Request account unavailable"/>
    </cfif>
    <cfset arguments.state.eventoSolicitacaoUsingPendingAccount=false/>
</cfif>
    <!--- The delegation service locks and validates delegated authority. For direct
          requests, recheck membership under the same account lock as admin edits. --->
    <cfquery name="local.requestAccount" datasource="#arguments.fresh.datasource#">
        SELECT status FROM tb_contas
        WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#arguments.state.eventoSolicitacaoSelectedAccountId#"/>
        FOR NO KEY UPDATE
    </cfquery>
    <cfif NOT local.requestAccount.recordcount>
        <cfthrow type="BusinessDelegation.Forbidden" message="Conta indisponível."/>
    </cfif>
    <cfif NOT structKeyExists(arguments.fresh,"accessMode") OR arguments.fresh.accessMode NEQ "DELEGATED">
        <cfquery name="local.requestAuthority" datasource="#arguments.fresh.datasource#">
            <cfif arguments.state.businessAccountSimulationActive ?: false>
                SELECT id FROM tb_usuarios
                WHERE id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#REQUEST.businessIdentity.id#"/> AND is_admin = true
            <cfelse>
                SELECT id_usuario FROM tb_conta_usuarios
                WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#arguments.state.eventoSolicitacaoSelectedAccountId#"/>
                  AND id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#REQUEST.businessIdentity.id#"/>
                  AND status = 'ATIVO'
                <cfif arguments.state.eventoSolicitacaoUsingPendingAccount>
                  AND papel = 'OWNER'
                <cfelseif len(arguments.state.businessCurrentAccountRole ?: "")>
                  AND papel::text = <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.businessCurrentAccountRole#"/>
                </cfif>
            </cfif>
            FOR SHARE
        </cfquery>
        <cfif NOT local.requestAuthority.recordcount OR (NOT (arguments.state.businessAccountSimulationActive ?: false)
            AND local.requestAccount.status NEQ (arguments.state.eventoSolicitacaoUsingPendingAccount ? "PENDENTE" : "ATIVA"))>
            <cfthrow type="BusinessDelegation.Forbidden" message="Seu acesso a esta conta mudou."/>
        </cfif>
    </cfif>
    <cfquery name="local.requestEvent" datasource="#arguments.fresh.datasource#">
        SELECT id_evento FROM tb_evento_corridas
        WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/> AND ativo = true
        FOR SHARE
    </cfquery>
    <cfif NOT local.requestEvent.recordcount>
        <cfthrow type="BusinessDelegation.NotFound" message="Evento não encontrado ou inativo."/>
    </cfif>
    <cfquery name="local.requestHistory" datasource="#arguments.fresh.datasource#">
        SELECT id_solicitacao::text AS previous_id, status
        FROM tb_conta_evento_solicitacoes
        WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#arguments.state.eventoSolicitacaoSelectedAccountId#"/>
          AND id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>
        ORDER BY (status = 'PENDENTE') DESC, id_solicitacao DESC LIMIT 1
    </cfquery>
    <cfset local.previousId = local.requestHistory.recordcount ? local.requestHistory.previous_id[1] : "0"/>
    <cfif (local.requestHistory.recordcount AND local.requestHistory.status EQ "PENDENTE")
        OR compare(local.previousId,FORM.event_previous_request ?: "0") NEQ 0>
        <cfthrow type="BusinessDelegation.Conflict" message="A solicitação mudou ou já está em análise. Atualize a página."/>
    </cfif>
    <cfquery name="local.pendingLink" datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_conta_eventos (id_conta,id_evento,status,usuario_cadastro)
        VALUES (
            <cfqueryparam cfsqltype="cf_sql_bigint" value="#arguments.state.eventoSolicitacaoSelectedAccountId#"/>,
            <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>,
            'PENDENTE'::status_conta_evento,
            <cfqueryparam cfsqltype="cf_sql_bigint" value="#REQUEST.businessIdentity.id#"/>
        )
        ON CONFLICT (id_conta,id_evento) DO UPDATE
            SET status = 'PENDENTE'::status_conta_evento, data_atualizacao = now()
            WHERE tb_conta_eventos.status <> 'ATIVO'::status_conta_evento
            <cfif arguments.state.eventoSolicitacaoUsingPendingAccount>
              AND tb_conta_eventos.usuario_cadastro = excluded.usuario_cadastro
            </cfif>
        RETURNING id_evento
    </cfquery>
    <cfif local.pendingLink.recordcount NEQ 1>
        <cfthrow type="BusinessDelegation.Conflict" message="O vínculo já existe. Atualize a página."/>
    </cfif>
    <cfquery datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_conta_evento_solicitacoes
        (
            id_conta,
            id_evento,
            id_usuario_solicitante,
            url_informada,
            tag_informada,
            mensagem,
            status
        )
        VALUES
        (
            <cfqueryparam cfsqltype="cf_sql_bigint" value="#arguments.state.eventoSolicitacaoSelectedAccountId#"/>,
            <cfqueryparam cfsqltype="cf_sql_integer" value="#FORM.id_evento#"/>,
            <cfqueryparam cfsqltype="cf_sql_bigint" value="#REQUEST.businessIdentity.id#"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventoSolicitacaoReferencia#" null="#NOT len(trim(arguments.state.eventoSolicitacaoReferencia))#"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventoSolicitacaoTag#" null="#NOT len(trim(arguments.state.eventoSolicitacaoTag))#"/>,
            <cfqueryparam cfsqltype="cf_sql_longvarchar" value="#FORM.mensagem#" null="#NOT len(trim(FORM.mensagem))#"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="PENDENTE"/>
        )
    </cfquery>
    <cfquery datasource="#arguments.fresh.datasource#">
        INSERT INTO tb_log
        (log_item, log_item_id, log_user, site)
        VALUES
        (
            <cfqueryparam cfsqltype="cf_sql_varchar" value="solicitar_evento_conta"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="#arguments.state.eventoSolicitacaoSelectedAccountId#,#FORM.id_evento#"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="#cgi.remote_addr#"/>,
            <cfqueryparam cfsqltype="cf_sql_varchar" value="RH"/>
        )
    </cfquery>
<cfreturn true/></cffunction>

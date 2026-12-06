<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"reviewActorId")>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>
<cfset VARIABLES.medicalApproved = FORM.medical_access_action EQ "aprovar"/>
<cfset VARIABLES.medicalNote = left(trim(FORM.observacao_revisor_medica ?: ""),2000)/>
<cftry>
    <cftransaction>
        <cfquery name="qMedicalRequest" datasource="runnerhub">
            SELECT id_conta, id_evento, id_usuario_solicitante, status
            FROM tb_evento_saude_acesso_solicitacoes
            WHERE id_solicitacao = <cfqueryparam cfsqltype="cf_sql_bigint" value="#FORM.id_solicitacao_medica#"/>
            FOR UPDATE
        </cfquery>
        <cfif NOT qMedicalRequest.recordcount OR (NOT VARIABLES.businessAccountsCanAdminAll
            AND NOT listFind(VARIABLES.businessAccountsScopedAccountIds,qMedicalRequest.id_conta[1]))>
            <cfthrow type="RunPro.MedicalReview" message="Solicitação indisponível nesta conta."/>
        </cfif>
        <cfquery name="qMedicalAccount" datasource="runnerhub">
            SELECT status FROM tb_contas
            WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qMedicalRequest.id_conta#"/>
            FOR NO KEY UPDATE
        </cfquery>
        <cfif NOT qMedicalAccount.recordcount OR (qMedicalAccount.status NEQ "ATIVA"
            AND (VARIABLES.medicalApproved OR NOT VARIABLES.businessAccountsCanAdminAll))>
            <cfthrow type="RunPro.MedicalReview" message="A conta não está ativa."/>
        </cfif>
        <cfquery name="qBusinessMedicalAccessOwnerAuthorization" datasource="runnerhub">
            <cfif VARIABLES.businessAccountsCanAdminAll>
                SELECT id FROM tb_usuarios
                WHERE id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.reviewActorId#"/>
                  AND is_admin = true
            <cfelse>
                SELECT id_usuario FROM tb_conta_usuarios
                WHERE id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.reviewActorId#"/>
                  AND id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qMedicalRequest.id_conta#"/>
                  AND status = 'ATIVO' AND papel = 'OWNER'
            </cfif>
            FOR SHARE
        </cfquery>
        <cfif NOT qBusinessMedicalAccessOwnerAuthorization.recordcount>
            <cfthrow type="RunPro.MedicalReview" message="Apenas o Dono desta conta ou um Admin Global pode revisar a solicitação."/>
        </cfif>
        <cfif qMedicalRequest.status NEQ "PENDENTE">
            <cfthrow type="RunPro.MedicalReview" message="Esta solicitação já foi revisada."/>
        </cfif>

        <cfif VARIABLES.medicalApproved>
            <cfquery name="qMedicalEvent" datasource="runnerhub">
                SELECT id_evento FROM tb_conta_eventos
                WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qMedicalRequest.id_conta#"/>
                  AND id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#qMedicalRequest.id_evento#"/>
                  AND status = 'ATIVO'
                FOR SHARE
            </cfquery>
            <cfif NOT qMedicalEvent.recordcount>
                <cfthrow type="RunPro.MedicalReview" message="O vínculo com o evento não está mais ativo."/>
            </cfif>
            <!--- A stale request must never replace a different profile or restore a blocked membership. --->
            <cfquery datasource="runnerhub">
                INSERT INTO tb_conta_usuarios
                    (id_conta, id_usuario, papel, status, usuario_convite, data_convite, data_aceite)
                VALUES (
                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#qMedicalRequest.id_conta#"/>,
                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#qMedicalRequest.id_usuario_solicitante#"/>,
                    'MEDICO'::papel_usuario_conta, 'ATIVO'::status_usuario_conta,
                    <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.reviewActorId#"/>, now(), now()
                )
                ON CONFLICT (id_conta, id_usuario) DO NOTHING
            </cfquery>
            <cfquery name="qMedicalMembership" datasource="runnerhub">
                SELECT id_usuario FROM tb_conta_usuarios
                WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qMedicalRequest.id_conta#"/>
                  AND id_usuario = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qMedicalRequest.id_usuario_solicitante#"/>
                  AND papel = 'MEDICO'::papel_usuario_conta AND status = 'ATIVO'
                FOR SHARE
            </cfquery>
            <cfif NOT qMedicalMembership.recordcount>
                <cfthrow type="RunPro.MedicalReview" message="Esta pessoa já tem outro perfil ou um acesso inativo. Confira o vínculo em Usuários da conta antes de aprovar."/>
            </cfif>
        </cfif>
        <cfquery name="qMedicalDecision" datasource="runnerhub">
            UPDATE tb_evento_saude_acesso_solicitacoes
            SET status = <cfif VARIABLES.medicalApproved>'APROVADA'<cfelse>'RECUSADA'</cfif>,
                id_usuario_revisor = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.reviewActorId#"/>,
                observacao_revisor = <cfqueryparam cfsqltype="cf_sql_longvarchar" value="#VARIABLES.medicalNote#" null="#NOT len(VARIABLES.medicalNote)#"/>,
                data_revisao = now(), data_atualizacao = now()
            WHERE id_solicitacao = <cfqueryparam cfsqltype="cf_sql_bigint" value="#FORM.id_solicitacao_medica#"/>
              AND status = 'PENDENTE'
            RETURNING id_solicitacao
        </cfquery>
        <cfif qMedicalDecision.recordcount NEQ 1>
            <cfthrow type="RunPro.MedicalReview" message="A solicitação mudou. Atualize a página."/>
        </cfif>
        <cfquery datasource="runnerhub">
            INSERT INTO tb_notifica (id_usuario, data_publicacao, data_expiracao, conteudo_notifica, link, icone)
            VALUES (
                <cfqueryparam cfsqltype="cf_sql_integer" value="#qMedicalRequest.id_usuario_solicitante#"/>,
                now(), now() + interval '30 days',
                <cfif VARIABLES.medicalApproved>
                    <cfqueryparam cfsqltype="cf_sql_varchar" value="Seu acesso médico à Central de Saúde foi aprovado."/>,
                <cfelse>
                    <cfqueryparam cfsqltype="cf_sql_varchar" value="Sua solicitação de acesso médico à Central de Saúde foi revisada."/>,
                </cfif>
                <cfqueryparam cfsqltype="cf_sql_varchar" value="/saude-eventos/central/?id_evento=#qMedicalRequest.id_evento#"/>,
                'fa-kit-medical'
            )
        </cfquery>
    </cftransaction>
    <cfif VARIABLES.medicalApproved>
        <cflocation addtoken="false" url="./?sucesso=acesso_medico_aprovado##solicitacoes-saude"/>
    <cfelse>
        <cflocation addtoken="false" url="./?sucesso=acesso_medico_recusado##solicitacoes-saude"/>
    </cfif>
    <cfcatch type="RunPro.MedicalReview">
        <cfset VARIABLES.accountsMedicalAccessErrorMessage = cfcatch.message/>
    </cfcatch>
    <cfcatch type="any">
        <cfset VARIABLES.accountsMedicalAccessErrorMessage = "Não foi possível revisar a solicitação médica. Atualize a página e tente novamente."/>
        <cflog file="business_accounts" type="error" text="medical_access_review actor=#VARIABLES.reviewActorId# request=#FORM.id_solicitacao_medica# type=#cfcatch.type#"/>
    </cfcatch>
</cftry>

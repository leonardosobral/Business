component output=false {
    variables.db = {datasource="runner_dba",returntype="array"};
    // The permanent status masks concurrent annual rights. Check each source independently.
    variables.stateSql = "SELECT p.id_pagina AS profile_id, p.id_usuario_cadastro AS user_id,
        coalesce(p.verificado,false) AS manual, coalesce(g.id,0) AS legacy_id, st.active, st.permanent,
        coalesce(pg.ativo,true) AND NOT coalesce(pg.excluido,false)
            AND coalesce(ug.ativo,true) AND NOT coalesce(ug.excluido,false)
            AND EXISTS (SELECT 1 FROM public.tb_usuarios owner_user WHERE owner_user.id=p.id_usuario_cadastro)
            AS enabled,
        cl.revision,
        concat_ws('/',p.id_pagina,p.id_usuario_cadastro,p.xmin::text,coalesce(g.id,0),
            cl.revision,
            coalesce((SELECT max(id_auditoria) FROM public.tb_usuarios_gestao_auditoria
                      WHERE id_pagina_alvo=p.id_pagina AND acao IN ('atleta_verificado_revogar','atleta_verificado_conceder')),0)) AS version_key,
        CASE
          WHEN p.tag_prefix IS DISTINCT FROM 'atleta' THEN 'profile'
          WHEN EXISTS (SELECT 1 FROM rr_verified.grants paid WHERE paid.profile_id=p.id_pagina
                       AND paid.origin='paid' AND paid.revoked_at IS NULL AND paid.ends_at>now()) THEN 'annual'
          WHEN EXISTS (SELECT 1 FROM rr_verified.challenge_orders vip WHERE vip.profile_id=p.id_pagina
                       AND vip.state='paid' AND vip.ends_at>now()) THEN 'vip'
          WHEN EXISTS (SELECT 1 FROM rr_verified.orders o WHERE o.profile_id=p.id_pagina AND
                       (o.state IN ('creating','pending','review') OR (o.state='paid' AND NOT EXISTS (
                           SELECT 1 FROM rr_verified.grants prev WHERE prev.order_id=o.id
                           AND prev.profile_id=p.id_pagina AND prev.origin='paid' AND prev.ends_at<=now()))))
            OR EXISTS (SELECT 1 FROM rr_verified.challenge_orders co WHERE co.profile_id=p.id_pagina AND co.state='review')
            OR EXISTS (SELECT 1 FROM rr_verified.challenge_pending cp WHERE cp.profile_id=p.id_pagina AND cp.state IN ('pending','review'))
            OR EXISTS (SELECT 1 FROM public.desafios d
                       WHERE d.desafio='todosantodia' AND d.status='C' AND d.produto IN ('todosantodiavip','todosantodiaupg')
                       AND (d.id_usuario=p.id_usuario_cadastro OR EXISTS (SELECT 1 FROM public.tb_paginas_usuarios pu
                            WHERE pu.id_pagina=p.id_pagina AND pu.id_usuario=d.id_usuario))
                       AND NOT EXISTS (SELECT 1 FROM rr_verified.challenge_orders co WHERE co.profile_id=p.id_pagina
                            AND (co.product_code=d.produto OR (d.produto='todosantodiavip' AND co.product_code='todosantodiaupg'))))
              THEN 'review'
          WHEN NOT st.permanent OR NOT st.active OR (p.verificado IS NOT TRUE AND g.id IS NULL) THEN 'inactive'
          ELSE 'eligible' END AS decision
        FROM public.tb_paginas p CROSS JOIN LATERAL rr_verified.profile_status(p.id_pagina) st
        LEFT JOIN public.tb_paginas_gestao pg ON pg.id_pagina=p.id_pagina
        LEFT JOIN public.tb_usuarios_gestao ug ON ug.id_usuario=p.id_usuario_cadastro
        CROSS JOIN LATERAL (SELECT coalesce(max(revision),0) AS revision
            FROM rr_verified.admin_classifications WHERE profile_id=p.id_pagina) cl
        LEFT JOIN rr_verified.grants g ON g.profile_id=p.id_pagina AND g.origin='legacy'
             AND g.order_id IS NULL AND g.starts_at<=now() AND g.revoked_at IS NULL
             AND NOT EXISTS (SELECT 1 FROM rr_verified.legacy_reclassifications r WHERE r.profile_id=p.id_pagina)
        WHERE p.id_pagina=:id";

    variables.blocks = {
        annual="O perfil tem um período pago em vigor ou uma renovação agendada.",
        vip="O perfil tem VIP ou upgrade do Todo Santo Dia com validade vigente ou futura.",
        review="Há um pagamento ou vínculo VIP pendente de conferência.",
        profile="A revogação está disponível apenas para perfis de atleta.",
        inactive="Não há concessão permanente ativa para revogar."
    };

    private struct function state(required numeric profileId) {
        var rows=queryExecute(variables.stateSql,{id={value=arguments.profileId,cfsqltype="cf_sql_integer"}},variables.db);
        if (arrayLen(rows)!=1) throw(type="VerifiedRevocation.Conflict",message="Perfil indisponível. Reabra a lista.");
        return rows[1];
    }

    private string function grantBlock(required struct row) {
        if (row.decision=="profile") return "A cortesia está disponível apenas para perfis de atleta.";
        if (!row.enabled) return "A página e a conta titular precisam estar ativas.";
        if (row.permanent OR row.manual OR row.legacy_id>0) return "O perfil já tem verificação permanente.";
        if (row.decision!="inactive") return variables.blocks[row.decision];
        if (row.active) return "O perfil já tem uma verificação vigente.";
        return "";
    }

    private string function grantSignature(required struct row,required string signingKey,required numeric managedUser) {
        return hmac("grant/" & arguments.managedUser & "/" & arguments.row.version_key,arguments.signingKey,"HmacSHA256");
    }

    private string function revokeSignature(required struct row,required string signingKey,required numeric managedUser) {
        // Keep existing Portal confirmations valid. In Users, also bind the action to the linked account.
        var payload=arguments.row.version_key;
        if (arguments.managedUser>0) payload="revoke/" & arguments.managedUser & "/" & payload;
        return hmac(payload,arguments.signingKey,"HmacSHA256");
    }

    public struct function detail(required numeric profileId,required string signingKey,numeric managedUser=0) {
        var row=state(arguments.profileId);
        var result={eligible=row.decision=="eligible",blocked="",signature="",active=row.active,permanent=row.permanent,
            user_id=row.user_id,grantBlocked=grantBlock(row),grantToken=""};
        result.canGrant=!len(result.grantBlocked);
        if (result.canGrant) result.grantToken=grantSignature(row,arguments.signingKey,arguments.managedUser);
        if (result.eligible) result.signature=revokeSignature(row,arguments.signingKey,arguments.managedUser);
        else result.blocked=variables.blocks[row.decision];
        result.history=queryExecute("SELECT coalesce(nullif(u.name,''),'Administrador') AS actor,a.acao AS action_code,
                coalesce(a.dados_novos->>'motivo',a.dados_novos->>'MOTIVO','') AS reason,
                coalesce(a.dados_novos->>'origem','verificados') AS source,
                to_char(a.data_criacao,'DD/MM/YYYY HH24:MI') AS recorded_at
            FROM public.tb_usuarios_gestao_auditoria a
            LEFT JOIN public.tb_usuarios u ON u.id=a.id_usuario_autor
            WHERE a.id_pagina_alvo=:id AND a.acao IN ('atleta_verificado_revogar','atleta_verificado_conceder')
            ORDER BY a.id_auditoria DESC",
            {id={value=arguments.profileId,cfsqltype="cf_sql_integer"}},variables.db);
        return result;
    }

    // Both writers take these locks in the payment, VIP and classification services' order.
    private struct function lockedState(required numeric profileId,required struct id,required struct actor) {
        queryExecute("SELECT 1 AS locked FROM pg_advisory_xact_lock(742912,:id)",{id=id},variables.db);
        queryExecute("SELECT 1 AS locked FROM pg_advisory_xact_lock(72623,:id)",{id=id},variables.db);
        var admin=queryExecute("SELECT id FROM public.tb_usuarios WHERE id=:actor AND is_admin IS TRUE FOR SHARE",
            {actor=actor},variables.db);
        if (arrayLen(admin)!=1) throw(type="VerifiedRevocation.Forbidden",message="Acesso restrito a administradores.");
        queryExecute("SELECT id_pagina FROM public.tb_paginas WHERE id_pagina=:id FOR UPDATE",{id=id},variables.db);
        return state(arguments.profileId);
    }

    private void function requireManagedLink(required struct id,required numeric managedUser) {
        if (arguments.managedUser==0) return;
        var link=queryExecute("SELECT pu.id_pagina FROM public.tb_paginas_usuarios pu
            LEFT JOIN public.tb_usuarios_gestao ug ON ug.id_usuario=pu.id_usuario
            WHERE pu.id_pagina=:id AND pu.id_usuario=:linkedUser
              AND coalesce(ug.ativo,true) AND NOT coalesce(ug.excluido,false)
            FOR SHARE OF pu",{id=arguments.id,linkedUser={value=arguments.managedUser,cfsqltype="cf_sql_integer"}},variables.db);
        if (!arrayLen(link)) throw(type="VerifiedRevocation.Conflict",message="Confira o vínculo da página com a conta ativa.");
    }

    public void function revoke(required numeric profileId,required numeric actorId,required string reason,
            required string signature,required string signingKey,numeric managedUser=0) {
        var note=trim(arguments.reason);
        if (arguments.managedUser<0 OR !len(arguments.signingKey))
            throw(type="VerifiedRevocation.Invalid",message="Reabra o perfil para confirmar a revogação.");
        if (arguments.profileId<=0 OR arguments.actorId<=0 OR len(note)<5 OR len(note)>1000)
            throw(type="VerifiedRevocation.Invalid",message="Informe um motivo de 5 a 1.000 caracteres.");
        var id={value=arguments.profileId,cfsqltype="cf_sql_integer"};
        var actor={value=arguments.actorId,cfsqltype="cf_sql_integer"};
        transaction isolation="read_committed" {
            var row=lockedState(arguments.profileId,id,actor);
            if (row.decision!="eligible") throw(type="VerifiedRevocation.Conflict",message=variables.blocks[row.decision]);
            if (compare(revokeSignature(row,arguments.signingKey,arguments.managedUser),arguments.signature)!=0)
                throw(type="VerifiedRevocation.Conflict",message="O perfil ou a concessão mudou. Confira os dados antes de confirmar novamente.");
            requireManagedLink(id,arguments.managedUser);

            // Preserve the original grant. Only the explicit administrative reason applies to this reclassification.
            var legacy={value=row.legacy_id,cfsqltype="cf_sql_bigint"};
            if (row.legacy_id>0) {
                queryExecute("INSERT INTO rr_verified.legacy_reclassifications(profile_id,legacy_grant_id,reason)
                    SELECT profile_id,id,'Revogação administrativa do selo permanente pelo Business'
                    FROM rr_verified.grants WHERE id=:legacy AND profile_id=:id AND origin='legacy'
                    AND order_id IS NULL AND revoked_at IS NULL",
                    {id=id,legacy=legacy},{datasource=variables.db.datasource});
            }
            if (row.manual) {
                queryExecute("UPDATE public.tb_paginas SET verificado=false
                    WHERE id_pagina=:id AND tag_prefix='atleta' AND verificado IS TRUE",
                    {id=id},{datasource=variables.db.datasource});
            }
            var after=queryExecute("SELECT active,permanent FROM rr_verified.profile_status(:id)",{id=id},variables.db);
            if (arrayLen(after)!=1 OR after[1].active OR after[1].permanent)
                throw(type="VerifiedRevocation.Conflict",message="Outra origem mantém o selo ativo. Confira os vínculos do perfil.");

            queryExecute("INSERT INTO public.tb_usuarios_gestao_auditoria
                (id_usuario_alvo,id_pagina_alvo,id_usuario_autor,acao,dados_anteriores,dados_novos,endereco_ip,user_agent)
                VALUES (:target,:id,:actor,'atleta_verificado_revogar',
                    jsonb_build_object('verificado',CAST(:manual AS boolean),'legacy_grant_id',nullif(CAST(:legacy AS bigint),0),'permanente',true),
                    jsonb_build_object('permanente',false,'motivo',CAST(:reason AS text),'origem',CAST(:source AS text)),:ip,:agent)",{
                target={value=row.user_id,cfsqltype="cf_sql_integer"},id=id,actor=actor,legacy=legacy,
                source={value=arguments.managedUser>0 ? "usuarios" : "verificados",cfsqltype="cf_sql_varchar"},
                manual={value=row.manual,cfsqltype="cf_sql_bit"},reason={value=note,cfsqltype="cf_sql_varchar"},
                ip={value=left(CGI.remote_addr ?: "",64),cfsqltype="cf_sql_varchar"},
                agent={value=left(CGI.http_user_agent ?: "",512),cfsqltype="cf_sql_varchar"}
            },{datasource=variables.db.datasource});
        }
    }

    public void function grant(required struct fields,required numeric profileId,required numeric actorId,
            required string signingKey,numeric managedUser=0) {
        var data=arguments.fields;
        for (var key in ["profile_id","grant_token","confirm_grant","reason"]) {
            if (!structKeyExists(data,key) OR !isSimpleValue(data[key]))
                throw(type="VerifiedRevocation.Invalid",message="Confira o perfil, informe o motivo e confirme a concessão.");
        }
        if (arguments.actorId<=0 OR !len(arguments.signingKey) OR arguments.managedUser<0
            OR !reFind("^[1-9][0-9]{0,9}$",data.profile_id) OR arguments.profileId>2147483647
            OR compare(data.profile_id,arguments.profileId & "")!=0 OR compare(data.confirm_grant,"1")!=0
            OR !reFind("^[A-F0-9]{64}$",data.grant_token)
            OR (arguments.managedUser>0 AND (!structKeyExists(data,"user_id") OR !isSimpleValue(data.user_id)
                OR compare(data.user_id,arguments.managedUser & "")!=0)))
            throw(type="VerifiedRevocation.Invalid",message="Confira o perfil e confirme a concessão gratuita.");
        var note=trim(data.reason);
        if (len(note)<5 OR len(note)>1000)
            throw(type="VerifiedRevocation.Invalid",message="Informe um motivo de 5 a 1.000 caracteres.");
        var id={value=arguments.profileId,cfsqltype="cf_sql_integer"};
        var actor={value=arguments.actorId,cfsqltype="cf_sql_integer"};
        var reason={value=note,cfsqltype="cf_sql_varchar"};
        transaction isolation="read_committed" {
            var row=lockedState(arguments.profileId,id,actor);
            var block=grantBlock(row);
            if (len(block)) throw(type="VerifiedRevocation.Conflict",message=block);
            if (compare(grantSignature(row,arguments.signingKey,arguments.managedUser),data.grant_token)!=0)
                throw(type="VerifiedRevocation.Conflict",message="O perfil ou a concessão mudou. Confira os dados e tente novamente.");
            requireManagedLink(id,arguments.managedUser);
            // A courtesy uses the existing manual flag, never a paid order or a new legacy grant.
            var changed=queryExecute("WITH granted AS (
                    UPDATE public.tb_paginas SET verificado=true
                    WHERE id_pagina=:id AND tag_prefix='atleta' AND verificado IS NOT TRUE
                    RETURNING id_pagina
                ) SELECT id_pagina FROM granted",{id=id},variables.db);
            if (arrayLen(changed)!=1)
                throw(type="VerifiedRevocation.Conflict",message="Confira a situação atual do perfil antes de conceder o selo.");
            var classification=queryExecute("SELECT rr_verified.classify_permanent_badge(:id,'cortesia',:reason,:actor,:revision) AS revision",
                {id=id,reason=reason,actor=actor,revision={value=row.revision,cfsqltype="cf_sql_bigint"}},variables.db);
            var after=queryExecute("SELECT active,permanent FROM rr_verified.profile_status(:id)",{id=id},variables.db);
            if (arrayLen(classification)!=1 OR classification[1].revision<=0 OR arrayLen(after)!=1 OR !after[1].active OR !after[1].permanent)
                throw(type="VerifiedRevocation.Conflict",message="Não foi possível confirmar a verificação permanente do perfil.");
            queryExecute("INSERT INTO public.tb_usuarios_gestao_auditoria
                (id_usuario_alvo,id_pagina_alvo,id_usuario_autor,acao,dados_anteriores,dados_novos,endereco_ip,user_agent)
                VALUES (:target,:id,:actor,'atleta_verificado_conceder',
                    jsonb_build_object('verificado',false,'permanente',false),
                    jsonb_build_object('verificado',true,'permanente',true,'categoria','cortesia',
                        'motivo',CAST(:reason AS text),'origem',CAST(:source AS text),'revisao',CAST(:revision AS bigint)),:ip,:agent)",{
                target={value=row.user_id,cfsqltype="cf_sql_integer"},id=id,actor=actor,reason=reason,
                source={value=arguments.managedUser>0 ? "usuarios" : "verificados",cfsqltype="cf_sql_varchar"},
                revision={value=classification[1].revision,cfsqltype="cf_sql_bigint"},
                ip={value=left(CGI.remote_addr ?: "",64),cfsqltype="cf_sql_varchar"},
                agent={value=left(CGI.http_user_agent ?: "",512),cfsqltype="cf_sql_varchar"}
            },{datasource=variables.db.datasource});
        }
    }
}

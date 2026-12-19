component output=false {
    variables.db = {datasource="runner_dba",returntype="array"};
    // The permanent status masks concurrent annual rights. Check each source independently.
    variables.stateSql = "SELECT p.id_pagina AS profile_id, p.id_usuario_cadastro AS user_id,
        p.verificado AS manual, coalesce(g.id,0) AS legacy_id, st.active, st.permanent,
        concat_ws('/',p.id_pagina,p.id_usuario_cadastro,p.xmin::text,coalesce(g.id,0),
            coalesce((SELECT max(revision) FROM rr_verified.admin_classifications WHERE profile_id=p.id_pagina),0),
            coalesce((SELECT max(id_auditoria) FROM public.tb_usuarios_gestao_auditoria
                      WHERE id_pagina_alvo=p.id_pagina AND acao='atleta_verificado_revogar'),0)) AS version_key,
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
          WHEN NOT st.permanent OR NOT st.active OR (NOT p.verificado AND g.id IS NULL) THEN 'inactive'
          ELSE 'eligible' END AS decision
        FROM public.tb_paginas p CROSS JOIN LATERAL rr_verified.profile_status(p.id_pagina) st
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

    public struct function detail(required numeric profileId,required string signingKey) {
        var row=state(arguments.profileId);
        var result={eligible=row.decision=="eligible",blocked="",signature=""};
        if (result.eligible) result.signature=hmac(row.version_key,arguments.signingKey,"HmacSHA256");
        else result.blocked=variables.blocks[row.decision];
        result.history=queryExecute("SELECT coalesce(nullif(u.name,''),'Administrador') AS actor,
                a.dados_novos->>'motivo' AS reason, to_char(a.data_criacao,'DD/MM/YYYY HH24:MI') AS recorded_at
            FROM public.tb_usuarios_gestao_auditoria a
            LEFT JOIN public.tb_usuarios u ON u.id=a.id_usuario_autor
            WHERE a.id_pagina_alvo=:id AND a.acao='atleta_verificado_revogar' ORDER BY a.id_auditoria DESC",
            {id={value=arguments.profileId,cfsqltype="cf_sql_integer"}},variables.db);
        return result;
    }

    public void function revoke(required numeric profileId,required numeric actorId,required string reason,
            required string signature,required string signingKey) {
        var note=trim(arguments.reason);
        if (arguments.profileId<=0 OR arguments.actorId<=0 OR len(note)<5 OR len(note)>1000)
            throw(type="VerifiedRevocation.Invalid",message="Informe um motivo de 5 a 1.000 caracteres.");
        var id={value=arguments.profileId,cfsqltype="cf_sql_integer"};
        var actor={value=arguments.actorId,cfsqltype="cf_sql_integer"};
        transaction isolation="read_committed" {
            // Use the same locks as the payment, VIP and classification writers, then take a fresh snapshot.
            queryExecute("SELECT 1 AS locked FROM pg_advisory_xact_lock(742912,:id)",{id=id},variables.db);
            queryExecute("SELECT 1 AS locked FROM pg_advisory_xact_lock(72623,:id)",{id=id},variables.db);
            var admin=queryExecute("SELECT id FROM public.tb_usuarios WHERE id=:actor AND is_admin IS TRUE FOR SHARE",
                {actor=actor},variables.db);
            if (arrayLen(admin)!=1) throw(type="VerifiedRevocation.Forbidden",message="Acesso restrito a administradores.");
            queryExecute("SELECT id_pagina FROM public.tb_paginas WHERE id_pagina=:id FOR UPDATE",{id=id},variables.db);
            var row=state(arguments.profileId);
            if (row.decision!="eligible") throw(type="VerifiedRevocation.Conflict",message=variables.blocks[row.decision]);
            if (compare(hmac(row.version_key,arguments.signingKey,"HmacSHA256"),arguments.signature)!=0)
                throw(type="VerifiedRevocation.Conflict",message="O perfil ou a concessão mudou. Confira os dados antes de confirmar novamente.");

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
                    jsonb_build_object('permanente',false,'motivo',CAST(:reason AS text)),:ip,:agent)",{
                target={value=row.user_id,cfsqltype="cf_sql_integer"},id=id,actor=actor,legacy=legacy,
                manual={value=row.manual,cfsqltype="cf_sql_bit"},reason={value=note,cfsqltype="cf_sql_varchar"},
                ip={value=left(CGI.remote_addr ?: "",64),cfsqltype="cf_sql_varchar"},
                agent={value=left(CGI.http_user_agent ?: "",512),cfsqltype="cf_sql_varchar"}
            },{datasource=variables.db.datasource});
        }
    }
}

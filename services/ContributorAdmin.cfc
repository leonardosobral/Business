component output=false {
    variables.options = {datasource="runner_dba",returntype="array"};
    variables.pageSize = 20;

    // A disabled profile can still have a previous grant removed.
    variables.profiles = "SELECT p.id_pagina AS profile_id, p.id_usuario_cadastro AS user_id,
        coalesce(nullif(trim(p.nome),''),'Perfil sem nome') AS name, coalesce(p.tag,'') AS tag,
        coalesce(b.id_pagina_badge,0) AS badge_id, to_char(b.data_atualizacao,'DD/MM/YYYY') AS granted_on,
        coalesce(audit.last_id,0) AS revision, eligibility.can_grant
        FROM public.tb_paginas p
        LEFT JOIN public.tb_paginas_badges b ON b.id_pagina=p.id_pagina AND b.badge='atleta_colaborador'
        LEFT JOIN public.tb_paginas_gestao pg ON pg.id_pagina=p.id_pagina
        LEFT JOIN public.tb_usuarios_gestao ug ON ug.id_usuario=p.id_usuario_cadastro
        LEFT JOIN (
            SELECT a.id_pagina_alvo, max(a.id_auditoria) AS last_id
            FROM public.tb_usuarios_gestao_auditoria a
            WHERE a.acao IN ('atleta_colaborador_conceder','atleta_colaborador_revogar')
            GROUP BY a.id_pagina_alvo
        ) audit ON audit.id_pagina_alvo=p.id_pagina
        CROSS JOIN LATERAL (SELECT coalesce(pg.ativo,true) AND NOT coalesce(pg.excluido,false)
            AND coalesce(ug.ativo,true) AND NOT coalesce(ug.excluido,false) AS can_grant) eligibility
        WHERE p.tag_prefix='atleta' AND (b.id_pagina_badge IS NOT NULL OR eligibility.can_grant OR audit.last_id IS NOT NULL)";

    private array function loadHistory(required array rows) {
        if (!arrayLen(arguments.rows)) return arguments.rows;
        var byProfile = {};
        // Adobe CF copies arrays on assignment. Append directly to the returned row.
        for (var i=1; i<=arrayLen(arguments.rows); i++) {
            arguments.rows[i].history = [];
            byProfile[arguments.rows[i].profile_id & ""] = i;
        }
        var events = queryExecute("SELECT a.id_pagina_alvo AS profile_id, a.acao AS action_code,
                coalesce(nullif(trim(u.name),''),'Administrador') AS actor,
                to_char(a.data_criacao,'DD/MM/YYYY HH24:MI') AS recorded_at,
                coalesce(a.dados_novos->>'motivo',a.dados_novos->>'MOTIVO','') AS reason,
                coalesce(a.dados_novos->>'origem',a.dados_novos->>'ORIGEM','') AS source
            FROM public.tb_usuarios_gestao_auditoria a
            LEFT JOIN public.tb_usuarios u ON u.id=a.id_usuario_autor
            WHERE a.id_pagina_alvo IN (:ids)
              AND a.acao IN ('atleta_colaborador_conceder','atleta_colaborador_revogar')
            ORDER BY a.id_auditoria DESC",
            {ids={value=structKeyList(byProfile),list=true,cfsqltype="cf_sql_integer"}},variables.options);
        for (var item in events) arrayAppend(arguments.rows[byProfile[item.profile_id & ""]].history,item);
        return arguments.rows;
    }

    public struct function forUser(required numeric userId) {
        var rows=queryExecute(variables.profiles & " AND EXISTS (SELECT 1 FROM public.tb_paginas_usuarios pu
                WHERE pu.id_pagina=p.id_pagina AND pu.id_usuario=:linkedUser)",
            {linkedUser={value=arguments.userId,cfsqltype="cf_sql_integer"}},variables.options);
        rows=loadHistory(rows);
        var result={};
        for (var item in rows) result[item.profile_id & ""]=item;
        return result;
    }

    public struct function overview(required string search,required numeric page,boolean historyOnly=false) {
        var term = trim(arguments.search);
        var sql = variables.profiles;
        var params = {startRow={value=(arguments.page-1)*variables.pageSize,cfsqltype="cf_sql_integer"}};
        if (arguments.historyOnly) sql &= " AND audit.last_id IS NOT NULL";
        if (!len(term) AND arguments.historyOnly) {
            sql &= " ORDER BY audit.last_id DESC,p.id_pagina";
        } else if (!len(term)) {
            sql &= " AND b.id_pagina_badge IS NOT NULL ORDER BY b.data_atualizacao DESC,b.id_pagina_badge DESC";
        } else if (reFind("^[0-9]+$",term)) {
            sql &= " AND p.id_pagina=cast(:profile AS bigint)";
            params.profile = {value=len(term)<=10 ? term : 0,cfsqltype="cf_sql_bigint"};
        } else {
            sql &= " AND (strpos(lower(p.nome),lower(:name))>0 OR strpos(lower(p.tag),lower(:tag))>0)
                ORDER BY lower(p.tag)=lower(:exact) DESC NULLS LAST,lower(p.nome),p.id_pagina";
            params.name = {value=term,cfsqltype="cf_sql_varchar"};
            params.tag = {value=reReplace(term,'^@(?=.)',''),cfsqltype="cf_sql_varchar"};
            params.exact = params.tag;
        }
        var rows = queryExecute(sql & " LIMIT #variables.pageSize + 1# OFFSET :startRow",params,variables.options);
        var hasNext = arrayLen(rows)>variables.pageSize;
        if (hasNext) arrayDeleteAt(rows,variables.pageSize+1);
        return {rows=loadHistory(rows),hasNext=hasNext};
    }

    // The owner of the profile can differ from the user whose linked pages are being viewed.
    public string function submit(required struct fields,required numeric actorId,numeric managedUser=0) {
        var data=arguments.fields;
        var ownerField=arguments.managedUser>0 ? "profile_owner_id" : "user_id";
        // Zero is valid for the first grant. Never infer it from an absent field.
        for (var key in ["contributor_action","profile_id","user_id",ownerField,"badge_id","revision","note","confirm_contributor"]) {
            if (!structKeyExists(data,key) OR !isSimpleValue(data[key]))
                throw(type="ContributorAdmin.Invalid",message="Confira o perfil, informe o motivo e confirme a ação.");
        }
        if (!listFind("conceder,revogar",data.contributor_action) OR compare(data.confirm_contributor,"1")!=0
            OR !reFind("^[1-9][0-9]{0,9}$",data.profile_id) OR val(data.profile_id)>2147483647
            OR !reFind("^[1-9][0-9]{0,9}$",data[ownerField]) OR val(data[ownerField])>2147483647
            OR (arguments.managedUser>0 AND compare(data.user_id,arguments.managedUser & "")!=0)
            OR !reFind("^[0-9]{1,10}$",data.badge_id & "") OR val(data.badge_id)>2147483647
            OR !reFind("^[0-9]{1,18}$",data.revision & ""))
            throw(type="ContributorAdmin.Invalid",message="Confira os dados do perfil e confirme a ação.");
        return change(data.contributor_action,data.profile_id,data[ownerField],data.badge_id,data.revision,
            arguments.actorId,trim(data.note),arguments.managedUser);
    }

    private string function change(required string action,required numeric profileId,required numeric userId,
            required numeric badgeId,required numeric revision,required numeric actorId,required string note,required numeric managedUser) {
        var grant = arguments.action=="conceder";
        if (!listFind("conceder,revogar",arguments.action) OR arguments.actorId<=0 OR arguments.profileId<=0
            OR arguments.userId<=0 OR arguments.badgeId<0 OR grant!=(arguments.badgeId==0))
            throw(type="ContributorAdmin.Invalid",message="Dados inválidos. Confira o perfil e o motivo.");
        if (len(arguments.note)<5 OR len(arguments.note)>500)
            throw(type="ContributorAdmin.Invalid",message="Informe um motivo de 5 a 500 caracteres.");
        var params = {profile={value=arguments.profileId,cfsqltype="cf_sql_integer"}};
        transaction {
            var admins=queryExecute("SELECT id FROM public.tb_usuarios WHERE id=:actor AND is_admin IS TRUE FOR SHARE",
                {actor={value=arguments.actorId,cfsqltype="cf_sql_integer"}},variables.options);
            if (arrayLen(admins)!=1)
                throw(type="ContributorAdmin.Forbidden",message="Apenas administradores podem gerenciar o selo.");
            // Read the badge and audit revision in a fresh statement after acquiring the profile lock.
            queryExecute("SELECT id_pagina FROM public.tb_paginas
                WHERE id_pagina=:profile AND tag_prefix='atleta' FOR UPDATE",params,variables.options);
            if (arguments.managedUser>0) {
                var links=queryExecute("SELECT pu.id_pagina FROM public.tb_paginas_usuarios pu
                    LEFT JOIN public.tb_usuarios_gestao ug ON ug.id_usuario=pu.id_usuario
                    WHERE pu.id_pagina=:profile AND pu.id_usuario=:linkedUser
                      AND coalesce(ug.ativo,true) AND NOT coalesce(ug.excluido,false)
                    FOR SHARE OF pu",{profile=params.profile,linkedUser={value=arguments.managedUser,cfsqltype="cf_sql_integer"}},variables.options);
                if (!arrayLen(links))
                    throw(type="ContributorAdmin.Conflict",message="O vínculo com a conta mudou. Atualize a lista de páginas.");
            }
            var profilesNow = queryExecute(variables.profiles & " AND p.id_pagina=:profile
                AND (b.id_pagina_badge IS NOT NULL OR eligibility.can_grant)",params,variables.options);
            if (!arrayLen(profilesNow) OR profilesNow[1].user_id!=arguments.userId
                OR profilesNow[1].badge_id!=arguments.badgeId OR profilesNow[1].revision!=arguments.revision)
                throw(type="ContributorAdmin.Conflict",message="O perfil ou o selo mudou. Confira o estado atual antes de tentar novamente.");
            var target = profilesNow[1];
            var changed = [];
            if (grant) {
                changed = queryExecute("WITH added AS (
                    INSERT INTO public.tb_paginas_badges (id_pagina,badge) VALUES (:profile,'atleta_colaborador')
                    ON CONFLICT (badge,id_pagina) DO NOTHING RETURNING id_pagina_badge
                ) SELECT id_pagina_badge FROM added",params,variables.options);
            } else {
                params.badgeId = {value=target.badge_id,cfsqltype="cf_sql_integer"};
                changed = queryExecute("WITH removed AS (
                    DELETE FROM public.tb_paginas_badges
                    WHERE id_pagina=:profile AND badge='atleta_colaborador' AND id_pagina_badge=:badgeId
                    RETURNING id_pagina_badge
                ) SELECT id_pagina_badge FROM removed",params,variables.options);
            }
            if (arrayLen(changed)!=1)
                throw(type="ContributorAdmin.Conflict",message="O selo já foi alterado. Confira a lista atualizada.");
            var previous = {"id_pagina_badge"=target.badge_id};
            var current = {"id_pagina_badge"=grant ? changed[1].id_pagina_badge : 0,"motivo"=arguments.note,
                "origem"=arguments.managedUser>0 ? "usuarios" : "verificados"};
            queryExecute("INSERT INTO public.tb_usuarios_gestao_auditoria
                (id_usuario_alvo,id_pagina_alvo,id_usuario_autor,acao,dados_anteriores,dados_novos,endereco_ip,user_agent)
                VALUES (:target,:profile,:actor,:action,cast(:beforeJson AS jsonb),cast(:afterJson AS jsonb),:ip,:agent)",{
                target={value=target.user_id,cfsqltype="cf_sql_integer"},profile=params.profile,
                actor={value=arguments.actorId,cfsqltype="cf_sql_integer"},
                action={value="atleta_colaborador_" & arguments.action,cfsqltype="cf_sql_varchar"},
                beforeJson={value=serializeJSON(previous),cfsqltype="cf_sql_varchar"},
                afterJson={value=serializeJSON(current),cfsqltype="cf_sql_varchar"},
                ip={value=left(CGI.remote_addr ?: "",64),cfsqltype="cf_sql_varchar"},
                agent={value=left(CGI.http_user_agent ?: "",512),cfsqltype="cf_sql_varchar"}
            },{datasource=variables.options.datasource});
        }
        return target.name;
    }
}

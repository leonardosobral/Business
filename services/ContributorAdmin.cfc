component output=false {
    variables.options = {datasource="runner_dba",returntype="array"};
    variables.pageSize = 20;

    // A disabled profile can still have a previous grant removed.
    variables.profiles = "SELECT p.id_pagina AS profile_id, p.id_usuario_cadastro AS user_id,
        coalesce(nullif(trim(p.nome),''),'Perfil sem nome') AS name, coalesce(p.tag,'') AS tag,
        coalesce(b.id_pagina_badge,0) AS badge_id, to_char(b.data_atualizacao,'DD/MM/YYYY') AS granted_on,
        coalesce((SELECT max(a.id_auditoria) FROM public.tb_usuarios_gestao_auditoria a
            WHERE a.id_pagina_alvo=p.id_pagina
              AND a.acao IN ('atleta_colaborador_conceder','atleta_colaborador_revogar')),0) AS revision
        FROM public.tb_paginas p
        LEFT JOIN public.tb_paginas_badges b ON b.id_pagina=p.id_pagina AND b.badge='atleta_colaborador'
        LEFT JOIN public.tb_paginas_gestao pg ON pg.id_pagina=p.id_pagina
        LEFT JOIN public.tb_usuarios_gestao ug ON ug.id_usuario=p.id_usuario_cadastro
        WHERE p.tag_prefix='atleta' AND (b.id_pagina_badge IS NOT NULL OR (
            coalesce(pg.ativo,true) AND NOT coalesce(pg.excluido,false)
            AND coalesce(ug.ativo,true) AND NOT coalesce(ug.excluido,false)))";

    public struct function overview(required string search,required numeric page) {
        var term = trim(arguments.search);
        var sql = variables.profiles;
        var params = {startRow={value=(arguments.page-1)*variables.pageSize,cfsqltype="cf_sql_integer"}};
        if (!len(term)) {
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
        return {rows=rows,hasNext=hasNext};
    }

    public string function change(required string action,required numeric profileId,required numeric userId,
            required numeric badgeId,required numeric revision,required numeric actorId,required string note) {
        var grant = arguments.action=="conceder";
        if (!listFind("conceder,revogar",arguments.action) OR arguments.actorId<=0 OR arguments.profileId<=0
            OR arguments.userId<=0 OR arguments.badgeId<0 OR grant!=(arguments.badgeId==0) OR len(arguments.note)>500)
            throw(type="ContributorAdmin.Invalid",message="Dados inválidos. Confira o perfil e o motivo.");
        var params = {profile={value=arguments.profileId,cfsqltype="cf_sql_integer"}};
        transaction {
            // Read the badge and audit revision in a fresh statement after acquiring the profile lock.
            queryExecute("SELECT id_pagina FROM public.tb_paginas
                WHERE id_pagina=:profile AND tag_prefix='atleta' FOR UPDATE",params,variables.options);
            var profilesNow = queryExecute(variables.profiles & " AND p.id_pagina=:profile",params,variables.options);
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
            var current = {"id_pagina_badge"=grant ? changed[1].id_pagina_badge : 0,"motivo"=trim(arguments.note)};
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

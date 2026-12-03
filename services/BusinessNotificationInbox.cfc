component output="false" {
    public string function chatDestinationPattern() {
        return "^(https?://(www[.])?roadrunners[.]run)?/?((mensagens|en/messages|es/mensajes)(/|[?]|$)|api/chat/open[.]cfm([?]|$))";
    }

    public void function markSystemRead(required numeric userId) {
        queryExecute("
            UPDATE tb_notifica ntf
            SET data_leitura = :read_at
            WHERE ntf.id_usuario = :user_id AND ntf.data_leitura IS NULL
              AND ntf.data_publicacao <= :read_at
              AND (ntf.data_expiracao IS NULL OR ntf.data_expiracao >= :read_at)
              AND trim(coalesce(ntf.link, (
                    SELECT tpl.link FROM tb_notifica_template tpl
                    WHERE tpl.id_notifica_template = ntf.id_notifica_template
                  ), '')) !~* :chat_path
        ", {
            user_id={value=arguments.userId,cfsqltype="cf_sql_integer"},
            read_at={value=now(),cfsqltype="cf_sql_timestamp"},
            chat_path={value=chatDestinationPattern(),cfsqltype="cf_sql_varchar"}
        }, {datasource="runnerhub",timeout=10});
    }

    public query function chatInbox(required numeric userId, required boolean globalAdmin) {
        return queryExecute("
            WITH direct AS (
                SELECT 'direct' AS kind, c.id_chat_conversa AS item_id,
                       coalesce(nullif(trim(other_user.name), ''), 'Atleta') AS title,
                       CASE WHEN c.status='pending' THEN 'Solicitação de conversa' ELSE 'Conversa direta' END AS description,
                       c.ultima_interacao_em AS last_at, unread.total AS unread, '' AS event_link
                FROM tb_chat_participante p
                JOIN tb_chat_conversa c ON c.id_chat_conversa=p.id_chat_conversa
                JOIN tb_usuarios other_user ON other_user.id=CASE
                    WHEN c.id_usuario_menor=:user_id THEN c.id_usuario_maior ELSE c.id_usuario_menor END
                CROSS JOIN LATERAL (
                    SELECT count(*) AS total FROM tb_chat_mensagem m
                    WHERE m.id_chat_conversa=c.id_chat_conversa AND m.id_remetente<>:user_id
                      AND m.removida_em IS NULL AND m.id_chat_mensagem>coalesce(p.ultima_mensagem_lida_id,0)
                ) unread
                WHERE p.id_usuario=:user_id AND NOT p.arquivado
                  AND (c.status='active' OR (c.status='pending' AND EXISTS (
                    SELECT 1 FROM tb_chat_mensagem request_message
                    WHERE request_message.id_chat_conversa=c.id_chat_conversa
                      AND request_message.id_remetente=c.solicitada_por
                      AND request_message.tipo='text' AND request_message.removida_em IS NULL
                      AND request_message.created_at>=coalesce(c.solicitada_em,c.created_at)
                  )))
            ), group_memberships AS (
                SELECT g.id_chat_grupo,g.nome,g.modo,g.ultima_interacao_em,
                       gm.arquivado,gm.ultima_mensagem_lida_id
                FROM tb_chat_grupo_membro gm
                JOIN tb_chat_grupo g ON g.id_chat_grupo=gm.id_chat_grupo AND g.status='active'
                LEFT JOIN tb_chat_grupo_especial special ON special.id_chat_grupo=g.id_chat_grupo
                WHERE gm.id_usuario=:user_id AND gm.status='active'
                  AND (:global_admin OR (NOT coalesce(gm.bloqueado_moderacao,false) AND (
                    (special.id_chat_grupo IS NULL AND g.modo='channel') OR
                    (special.status='active' AND coalesce(gm.elegibilidade_status,'eligible')='eligible')
                  )))
            ), items AS (
                SELECT * FROM direct
                UNION ALL
                SELECT CASE WHEN g.modo='channel' THEN 'channel' ELSE 'group' END,
                       g.id_chat_grupo,g.nome,CASE WHEN g.modo='channel' THEN 'Canal' ELSE 'Grupo' END,
                       coalesce(latest.created_at,g.ultima_interacao_em),unread.total,''
                FROM group_memberships g
                CROSS JOIN LATERAL (
                    SELECT count(*) AS total FROM tb_chat_grupo_mensagem m
                    WHERE m.id_chat_grupo=g.id_chat_grupo AND m.id_remetente<>:user_id
                      AND (g.modo='channel' OR m.tipo='text')
                      AND m.removida_em IS NULL AND m.moderada_por IS NULL
                      AND m.id_chat_grupo_mensagem>coalesce(g.ultima_mensagem_lida_id,0)
                ) unread
                LEFT JOIN LATERAL (
                    SELECT m.created_at FROM tb_chat_grupo_mensagem m
                    WHERE g.modo='channel' AND m.id_chat_grupo=g.id_chat_grupo AND m.removida_em IS NULL
                    ORDER BY m.id_chat_grupo_mensagem DESC LIMIT 1
                ) latest ON true
                WHERE NOT g.arquivado
                UNION ALL
                SELECT 'event',g.id_chat_grupo,g.nome,
                       CASE WHEN link.path LIKE '%chat_event=group_admin%' THEN 'Promovido a administrador'
                            ELSE 'Adicionado à conversa' END,
                       ntf.data_publicacao,CASE WHEN ntf.data_leitura IS NULL THEN 1 ELSE 0 END,link.path
                FROM tb_notifica ntf
                LEFT JOIN tb_notifica_template tpl ON tpl.id_notifica_template=ntf.id_notifica_template
                CROSS JOIN LATERAL (SELECT trim(coalesce(ntf.link,tpl.link,'')) AS path) link
                JOIN group_memberships g ON g.id_chat_grupo::text=substring(link.path from '[?&]chat_group=([0-9]+)')
                WHERE ntf.id_usuario=:user_id AND ntf.data_publicacao<=now()
                  AND (ntf.data_expiracao IS NULL OR ntf.data_expiracao>=now())
                  AND link.path LIKE '/api/chat/open.cfm?%'
                  AND link.path ~ '[?&]chat_event=(group_member|group_admin)(&|$)'
            ), totals AS (
                SELECT coalesce(sum(unread),0) AS total_unread FROM items
            )
            SELECT totals.total_unread, recent.* FROM totals
            LEFT JOIN LATERAL (
                SELECT * FROM items ORDER BY last_at DESC NULLS LAST,kind,item_id DESC LIMIT 8
            ) recent ON true
            ORDER BY recent.last_at DESC NULLS LAST,recent.kind,recent.item_id DESC
        ", {
            user_id={value=arguments.userId,cfsqltype="cf_sql_integer"},
            global_admin={value=arguments.globalAdmin,cfsqltype="cf_sql_bit"}
        }, {datasource="runnerhub",timeout=4});
    }
}

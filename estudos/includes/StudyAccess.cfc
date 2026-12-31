component output=false {
    public any function init(string datasource="runner_dba") {
        variables.ds=arguments.datasource;
        return this;
    }
    private query function db(required string sql,struct params={}) {
        var result=queryExecute(arguments.sql,arguments.params,{datasource=variables.ds,timeout=15});
        return isNull(local.result)?queryNew(""):local.result;
    }
    private struct function p(required any value,string type="cf_sql_varchar") {return {value=arguments.value,cfsqltype=arguments.type};}
    private struct function idp(required any value) {
        if(!isSimpleValue(value) || !reFind("^[1-9][0-9]{0,17}$",toString(value)))
            throw(type="StudyAccess.Validation",message="Identificador inválido.");
        return p(toString(value),"cf_sql_bigint");
    }
    private void function limitText(required string value,required numeric maximum,boolean nonempty=false) {
        if(len(value)>maximum || (nonempty && !len(trim(value))))
            throw(type="StudyAccess.Validation",message="Informe um texto de até " & maximum & " caracteres.");
    }
    private array function rows(required query data) {
        var out=[];
        for(var i=1;i<=data.recordCount;i++) {
            var item={};
            for(var key in listToArray(data.columnList)) {
                var lower=lCase(key);
                item[lower]=isNull(data[key][i])?"":data[key][i];
                if(lower=="id" || right(lower,3)=="_id" || listFind("usuario_id,criado_por,resgatado_por,revogado_por,decidido_por,atualizado_por",lower)) item[lower]=toString(item[lower]);
            }
            arrayAppend(out,item);
        }
        return out;
    }
    private struct function one(required query data) {
        var items=rows(data);
        if(!arrayLen(items)) throw(type="StudyAccess.Missing",message="Registro não encontrado.");
        return items[1];
    }
    private struct function actor(required any actorId,boolean admin=false) {
        idp(actorId);
        // A selected company, delegated operator or posted user id never establishes this identity.
        if(!structKeyExists(REQUEST,"businessIdentity") || !isStruct(REQUEST.businessIdentity)
            || !structKeyExists(REQUEST.businessIdentity,"id") || compare(toString(REQUEST.businessIdentity.id),toString(actorId))!=0
            || !structKeyExists(REQUEST.businessIdentity,"version") || REQUEST.businessIdentity.version!=1
            || !structKeyExists(REQUEST.businessIdentity,"sub") || !len(REQUEST.businessIdentity.sub)
            || !structKeyExists(REQUEST.businessIdentity,"email"))
            throw(type="StudyAccess.Access",message="Entre novamente com sua conta para continuar.");
        var statusReady=db("SELECT to_regclass('public.tb_usuarios_gestao') IS NOT NULL AS present").present[1];
        var sql="SELECT u.id,coalesce(u.name,'') AS name,lower(btrim(u.email)) AS email,coalesce(u.is_admin,false) AS is_admin FROM public.tb_usuarios u ";
        if(statusReady) sql &= "LEFT JOIN public.tb_usuarios_gestao g ON g.id_usuario=u.id ";
        sql &= "WHERE u.id=:id ";
        if(statusReady) sql &= "AND coalesce(g.ativo,true)=true AND coalesce(g.excluido,false)=false ";
        var q=db(sql,{id=idp(actorId)});
        if(!q.recordCount || compareNoCase(trim(q.email[1]),trim(REQUEST.businessIdentity.email))!=0)
            throw(type="StudyAccess.Access",message="Esta conta não está disponível para acessar o estudo. Entre novamente ou procure o suporte.");
        var result=one(q);
        result["is_admin"]=result.is_admin ? true : false;
        if(admin && !result.is_admin) throw(type="StudyAccess.Access",message="Acesso exclusivo para administradores.");
        return result;
    }
    private void function audit(required any actorId,required string action,required string entity,required any entityId,struct details={}) {
        db("INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes) VALUES(:a,:action,:entity,:id,CAST(:details AS jsonb))",
            {a=idp(actorId),action=p(action),entity=p(entity),id=idp(entityId),details=p(serializeJSON(details),"cf_sql_longvarchar")});
    }
    private struct function accessResult(required any voucherId) {
        var grant=one(db("SELECT a.id,a.produto_id,p.codigo AS produto_codigo,p.titulo,a.status,CAST(a.concedido_em AS text) AS concedido_em FROM estudo.acessos a JOIN estudo.produtos p ON p.id=a.produto_id WHERE a.voucher_id=:v",{v=idp(voucherId)}));
        var benefits=rows(db("SELECT b.id,b.produto_id,p.codigo AS produto_codigo,b.percentual,b.status FROM estudo.beneficios b JOIN estudo.produtos p ON p.id=b.produto_id WHERE b.acesso_id=:a",{a=idp(grant.id)}));
        return {"access":grant,"benefit":arrayLen(benefits)?benefits[1]:{}};
    }
    // One inquiry per person and product. Only an explicit review response is
    // visible to the requester. Administrative notes and other audit actions stay private.
    private string function inquiryJoin() {
        return " LEFT JOIN LATERAL (
            SELECT h.id,h.ator_id,h.criado_em,h.detalhes
              FROM estudo.auditoria_comercial h
             WHERE p.codigo='anual-2026' AND h.entidade='request' AND h.entidade_id=s.id
               AND h.acao IN ('ANNUAL_INQUIRY','ANNUAL_INQUIRY_REVIEW')
             ORDER BY h.id DESC LIMIT 1
        ) last_event ON true
        LEFT JOIN LATERAL (
            SELECT h.detalhes FROM estudo.auditoria_comercial h
             WHERE p.codigo='anual-2026' AND h.entidade='request' AND h.entidade_id=s.id
               AND h.acao='ANNUAL_INQUIRY' ORDER BY h.id DESC LIMIT 1
        ) submitted ON true ";
    }
    private string function inquiryFields() {
        return "s.id,s.kind,s.empresa,s.perfil,s.mensagem,s.status,p.codigo AS produto_codigo,
            CAST(s.criado_em AS text) AS criado_em,coalesce(last_event.id,0) AS revision_id,
            coalesce(last_event.detalhes->>'stage',s.status) AS stage,
            coalesce(last_event.detalhes->>'reply','') AS reply,
            submitted.detalhes->>'profile' AS profile,submitted.detalhes->>'readers' AS readers,
            to_char(coalesce(last_event.criado_em,s.criado_em) AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS updated";
    }
    // Read revision after taking the request lock, so two reviewers cannot silently overwrite each other.
    private void function checkInquiryVersion(required any requestId,required any expectedVersion) {
        var version=one(db("SELECT coalesce(max(id),0) AS revision_id FROM estudo.auditoria_comercial
            WHERE entidade='request' AND entidade_id=:id AND acao IN ('ANNUAL_INQUIRY','ANNUAL_INQUIRY_REVIEW')",
            {id=idp(requestId)}));
        if(compare(toString(expectedVersion),version.revision_id)!=0)
            throw(type="StudyAccess.Conflict",message="A solicitação mudou. Atualize a página para conferir a última resposta.");
    }
    public struct function annualInquiry(required any actorId,required string message,required any requestId,required any expectedVersion) {
        actor(actorId);
        limitText(message,15000,true);
        var data={};
        try {data=deserializeJSON(message);} catch(any invalid) {
            throw(type="StudyAccess.Validation",message="Confira os dados da solicitação.");
        }
        if(!isStruct(data) || structCount(data)!=4)
            throw(type="StudyAccess.Validation",message="Confira os dados da solicitação.");
        for(var field in ['profile','readers','company','purpose']) {
            if(!structKeyExists(data,field) || !isSimpleValue(data[field]))
                throw(type="StudyAccess.Validation",message="Preencha os campos da solicitação.");
        }
        var profiles={EMPRESA:'Empresa',INSTITUICAO:'Instituição',INDIVIDUAL:'Individual',IMPRENSA:'Imprensa'};
        if(!listFind("EMPRESA,INSTITUICAO,INDIVIDUAL,IMPRENSA",data.profile))
            throw(type="StudyAccess.Validation",message="Selecione a finalidade.");
        if(!reFind("^[1-9][0-9]{0,5}$",data.readers) || (data.profile=="INDIVIDUAL" && data.readers!=1))
            throw(type="StudyAccess.Validation",message="Informe uma quantidade inteira de pessoas.");
        var company=data.profile=="INDIVIDUAL"?"":trim(data.company);
        var purpose=trim(data.purpose);
        limitText(company,160,data.profile!="INDIVIDUAL");
        limitText(purpose,1200,true);
        var kind=data.profile=="IMPRENSA"?"EDITORIAL":"PROFISSIONAL";
        var description=profiles[data.profile] & " · " & data.readers & (data.readers==1?" pessoa":" pessoas");
        var args={u=idp(actorId),kind=p(kind),company=p(company),profile=p(description),purpose=p(purpose)};
        var inquiryId="";
        transaction {
            actor(actorId);
            var product=one(db("SELECT id FROM estudo.produtos WHERE codigo='anual-2026' AND tipo='ANUAL'
                AND status IN ('ACTIVE','DRAFT') FOR SHARE"));
            args.product=idp(product.id);
            if(compare(toString(requestId),"0")==0) {
                var created=db("INSERT INTO estudo.solicitacoes(usuario_id,produto_id,kind,empresa,perfil,mensagem)
                    VALUES(:u,:product,:kind,:company,:profile,:purpose)
                    ON CONFLICT(usuario_id,produto_id) DO NOTHING RETURNING id",args);
                if(!created.recordCount)
                    throw(type="StudyAccess.Conflict",message="Já existe uma solicitação para esta conta. Atualize a página para acompanhá-la.");
                inquiryId=toString(created.id[1]);
            } else {
                args.id=idp(requestId);
                var current=one(db("SELECT id,status FROM estudo.solicitacoes
                    WHERE id=:id AND usuario_id=:u AND produto_id=:product FOR UPDATE",
                    {id=args.id,u=args.u,product=args.product}));
                if(current.status=="INVITED")
                    throw(type="StudyAccess.Conflict",message="Esta solicitação já recebeu um convite.");
                checkInquiryVersion(current.id,expectedVersion);
                db("UPDATE estudo.solicitacoes SET kind=:kind,empresa=:company,perfil=:profile,mensagem=:purpose,
                    status='PENDING',decidido_por=NULL,decidido_em=NULL
                    WHERE id=:id AND usuario_id=:u AND produto_id=:product",args);
                inquiryId=current.id;
            }
            audit(actorId,"ANNUAL_INQUIRY","request",inquiryId,{"profile":data.profile,"readers":toString(data.readers),"stage":"PENDING"});
        }
        return {"id":inquiryId};
    }
    public struct function reviewAnnualInquiry(required any actorId,required any requestId,required any expectedVersion,required string stage,required string reply) {
        actor(actorId,true);
        if(!listFind("IN_REVIEW,ANSWERED,DECLINED",stage))
            throw(type="StudyAccess.Validation",message="Selecione o andamento da solicitação.");
        var response=trim(reply);
        limitText(response,1000,stage!="IN_REVIEW");
        transaction {
            actor(actorId,true);
            var current=one(db("SELECT s.id,s.status FROM estudo.solicitacoes s JOIN estudo.produtos p ON p.id=s.produto_id
                WHERE s.id=:id AND p.codigo='anual-2026' FOR UPDATE OF s",{id=idp(requestId)}));
            if(current.status!="PENDING")
                throw(type="StudyAccess.Conflict",message="Esta solicitação já foi encerrada.");
            checkInquiryVersion(current.id,expectedVersion);
            if(stage=="DECLINED") {
                db("UPDATE estudo.solicitacoes SET status='DECLINED',decidido_por=:u,decidido_em=clock_timestamp() WHERE id=:id",
                    {u=idp(actorId),id=idp(requestId)});
            }
            audit(actorId,"ANNUAL_INQUIRY_REVIEW","request",requestId,{"stage":stage,"reply":response});
        }
        return {"id":toString(requestId)};
    }


    public struct function dashboard(required any actorId) {
        var user=actor(actorId);
        var params={u=idp(actorId),admin=p(user.is_admin,"cf_sql_bit")};
        var products=rows(db("SELECT p.id,p.codigo,p.titulo,p.tipo,p.ano,p.status,CAST(p.periodo_inicio AS text) AS periodo_inicio,CAST(p.periodo_fim AS text) AS periodo_fim,
            (p.status='ACTIVE' AND p.publicacao_id IS NOT NULL AND (:admin OR EXISTS(SELECT 1 FROM estudo.acessos a WHERE a.usuario_id=:u AND a.produto_id=p.id AND a.status='ACTIVE'))) AS can_read
            FROM estudo.produtos p ORDER BY p.id",params));
        for(var product in products) {
            if(product.codigo=="previa-anual-2026" && product.can_read && !partnerReady()) product["can_read"]=false;
            product["allowed"]=product.can_read;
        }
        return {"user":user,"products":products,
            "accesses":rows(db("SELECT a.id,a.produto_id,p.codigo AS produto_codigo,p.titulo,a.status,CAST(a.concedido_em AS text) AS concedido_em FROM estudo.acessos a JOIN estudo.produtos p ON p.id=a.produto_id WHERE a.usuario_id=:u ORDER BY a.id DESC",{u=idp(actorId)})),
            "requests":rows(db("SELECT " & inquiryFields() & " FROM estudo.solicitacoes s JOIN estudo.produtos p ON p.id=s.produto_id "
                & inquiryJoin() & " WHERE s.usuario_id=:u ORDER BY s.id DESC",{u=idp(actorId)})),
            "interests":rows(db("SELECT id,kind,status,CAST(atualizado_em AS text) AS atualizado_em FROM estudo.interesses WHERE usuario_id=:u ORDER BY id",{u=idp(actorId)})),
            "benefits":rows(db("SELECT b.id,b.produto_id,p.codigo AS produto_codigo,b.percentual,b.status FROM estudo.beneficios b JOIN estudo.produtos p ON p.id=b.produto_id WHERE b.usuario_id=:u ORDER BY b.id DESC",{u=idp(actorId)}))};
    }
    public struct function read(required any actorId,string productCode="previa-2026-q3") {
        var user=actor(actorId);
        if(!reFind("^[a-z0-9-]{3,60}$",productCode)) throw(type="StudyAccess.Validation",message="Estudo inválido.");
        // Apply the editorial scope after the access check, without changing the frozen
        // publication or the DBA's notebook. JSONB preserves numeric precision and nulls.
        var sourceSQL="SELECT p.id,p.codigo,p.titulo,p.tipo,p.ano,p.publicacao_id,w.payload
            FROM estudo.produtos p JOIN estudo.web_publicacoes w ON w.id=p.publicacao_id AND w.ano=p.ano
            WHERE p.codigo=:code AND p.status='ACTIVE'
            AND (:admin OR EXISTS(SELECT 1 FROM estudo.acessos a WHERE a.usuario_id=:u AND a.produto_id=p.id AND a.status='ACTIVE'))";
        var readSQL="SELECT id,codigo,titulo,tipo,ano,publicacao_id,CAST(payload AS text) AS payload_json FROM (" & sourceSQL & ") authorized";
        if(productCode=="previa-2026-q3") readSQL="WITH authorized AS (" & sourceSQL & "), selected AS (
            SELECT a.*,
                (SELECT coalesce(jsonb_agg(
                    CASE WHEN s->>'id'='maratonas_destaques' THEN s || jsonb_build_object('valores',
                        (SELECT jsonb_agg(v ORDER BY vo) FROM jsonb_array_elements(s->'valores') WITH ORDINALITY AS vals(v,vo)
                         WHERE v->>'rotulo' IN ('Top 10 soma','Mulheres')))
                    ELSE s END ORDER BY so),'[]'::jsonb)
                 FROM jsonb_array_elements(a.payload->'series') WITH ORDINALITY AS all_series(s,so)
                 WHERE s->>'id' !~ '^(inscricoes_|cna_|maratonas_revisao_|performance_42k_)'
                   AND s->>'id' NOT IN ('maratonas_cadastro','variacoes_a_z')) AS selected_series
            FROM authorized a
        ), delivery AS (
            SELECT s.*,
                (SELECT coalesce(jsonb_agg(c ORDER BY co),'[]'::jsonb)
                 FROM jsonb_array_elements(s.payload->'comparacoes') WITH ORDINALITY AS comparisons(c,co)
                 WHERE s.selected_series @> jsonb_build_array(jsonb_build_object('id',c->>'serie'))
                   AND (c->>'serie'<>'maratonas_destaques' OR c->>'categoria' IN ('Top 10 soma','Mulheres'))) AS selected_comparisons
            FROM selected s
        ), paired_source AS (
            SELECT r.id,r.cell_id,r.cell_version,jsonb_extract_path(r.result,'rows','0','payload') AS summary,
                a.payload AS publication
            FROM authorized a
            CROSS JOIN LATERAL jsonb_array_elements(CASE
                WHEN jsonb_typeof(jsonb_extract_path(a.payload,'meta','notebook_fontes'))='array'
                THEN jsonb_extract_path(a.payload,'meta','notebook_fontes') ELSE '[]'::jsonb END) f
            JOIN estudo.notebook_runs r ON r.id=CASE WHEN f->>'execucao' ~ '^[1-9][0-9]{0,17}$'
                    THEN (f->>'execucao')::bigint ELSE NULL END
                AND r.cell_id=387 AND r.cell_version=CASE WHEN f->>'revisao' ~ '^[1-9][0-9]{0,8}$'
                    THEN (f->>'revisao')::integer ELSE NULL END
            WHERE f->>'celula'='387' AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=1
                AND a.publicacao_id=42 AND jsonb_extract_path_text(a.payload,'meta','corte')='2026-09-30'
                AND jsonb_extract_path_text(a.payload,'meta','periodo_inicio')='2026-01-01'
            LIMIT 1
        ), paired_public AS (
            SELECT jsonb_extract_path(result,'rows','0','payload','release') AS narrative
            FROM estudo.notebook_runs
            WHERE id=352 AND cell_id=420 AND cell_version=7 AND frozen AND status='ok' AND NOT truncated AND row_count=1
        ), paired_checked AS (
            SELECT p.*
            FROM paired_source p CROSS JOIN paired_public n
            WHERE p.summary->>'periodo'='Jan–Set de2025 e2026'
              AND (jsonb_extract_path_text(p.summary,'coorte_pareada','pares')) ~ '^[1-9][0-9]*$'
              AND (jsonb_extract_path_text(p.summary,'coorte_pareada','concluintes_2025')) ~ '^[1-9][0-9]*$'
              AND (jsonb_extract_path_text(p.summary,'coorte_pareada','concluintes_2026')) ~ '^[0-9]+$'
              AND n.narrative->>'periodo_inicio'='2026-01-01' AND n.narrative->>'periodo_fim'='2026-09-30'
              AND CASE WHEN jsonb_extract_path_text(p.summary,'coorte_pareada','variacao_pct') ~ '^-?[0-9]+([.][0-9]+)?$'
                    THEN round((jsonb_extract_path_text(p.summary,'coorte_pareada','variacao_pct'))::numeric,1)::text
                    ELSE NULL END = jsonb_extract_path_text(n.narrative,'historias','pareadas','variacao_percentual')
              AND CASE WHEN jsonb_extract_path_text(p.publication,'comparativo','provas','meses_completos','variacao_cadastradas') ~ '^-?[0-9]+([.][0-9]+)?$'
                    THEN round((jsonb_extract_path_text(p.publication,'comparativo','provas','meses_completos','variacao_cadastradas'))::numeric,1)::text
                    ELSE NULL END = jsonb_extract_path_text(n.narrative,'historias','provas','variacao_percentual')
        ), paired_context AS (
            SELECT (SELECT jsonb_build_object('status','disponivel','celula',cell_id,'execucao',id,'revisao',cell_version,
                'coletado_em',summary->'coletado_em','periodo',summary->'periodo','metodologia',summary->'metodologia',
                'fontes',summary->'fontes','coorte',summary->'coorte_pareada',
                'narrativa',jsonb_build_object('celula',420,'execucao',352,'revisao',7),
                'ressalva','Variação da soma de participações nas edições pareadas; não é a média das variações por prova. O pareamento não certifica captura completa nem isola crescimento real. Não conta pessoas únicas.')
                FROM paired_checked) AS metadata,
                (SELECT 'Notebook · célula ' || cell_id || ', revisão ' || cell_version || ', execução congelada ' || id
                    || '; coleta ' || left(summary->>'coletado_em',10) || '; fontes ' || (summary->'fontes')::text
                    FROM paired_checked) AS provenance,
                (SELECT summary FROM paired_checked) AS summary
        ), paired_metrics AS (
            SELECT v.*,c.provenance,c.metadata,
                'Participações das mesmas edições em 01/01–30/09 de 2025 e 2026; não são pessoas únicas. ' || coalesce(c.metadata->>'ressalva','Fonte congelada em revisão; ausência preservada, sem zero.') AS population
            FROM paired_context c CROSS JOIN LATERAL (VALUES
                ('comparativo_pareadas_concluintes','participacoes',0,'2025',jsonb_extract_path(c.summary,'coorte_pareada','concluintes_2025'),jsonb_extract_path(c.summary,'coorte_pareada','concluintes_2025'),jsonb_extract_path(c.summary,'totais','2025'),'Participações elegíveis no ano · Jan–Set'),
                ('comparativo_pareadas_concluintes','participacoes',0,'2026',jsonb_extract_path(c.summary,'coorte_pareada','concluintes_2026'),jsonb_extract_path(c.summary,'coorte_pareada','concluintes_2026'),jsonb_extract_path(c.summary,'totais','2026'),'Participações elegíveis no ano · Jan–Set'),
                ('comparativo_pareadas_variacao','percentual',1,'2026 / 2025',jsonb_extract_path(c.summary,'coorte_pareada','variacao_pct'),jsonb_extract_path(c.summary,'coorte_pareada','delta'),jsonb_extract_path(c.summary,'coorte_pareada','concluintes_2025'),'Concluintes de 2025 nas edições pareadas'),
                ('comparativo_pareadas_amostra','provas',0,'Pares de edições',jsonb_extract_path(c.summary,'coorte_pareada','pares'),jsonb_extract_path(c.summary,'coorte_pareada','pares'),NULL::jsonb,'Um par liga uma edição de cada ano')
            ) v(id,unit,decimals,label,value,count,denominator,base_label)
        ), paired_additions AS (
            SELECT coalesce((SELECT metadata FROM paired_context),jsonb_build_object('status','em_revisao',
                'ressalva','Comparativo das mesmas provas indisponível: confira a fonte congelada e sua conciliação com a narrativa pública. Ausência não significa zero.')) AS metadata,
                (SELECT jsonb_agg(s ORDER BY s->>'id') FROM (
                    SELECT jsonb_build_object('id',id,'unidade',unit,'casas_decimais',decimals,'pagina_pdf',NULL,
                        'ressalva','Edições pareadas por vínculo ou nome normalizado, cidade, UF, tipo, sazonalidade e unicidade. Mesma janela Jan–Set; a captura dos resultados pode variar. Soma de participações, não pessoas únicas.',
                        'valores',jsonb_agg(jsonb_build_object('rotulo',label,'valor',NULL) ORDER BY label)) s
                    FROM paired_metrics GROUP BY id,unit,decimals) defs) AS series,
                (SELECT jsonb_agg(jsonb_build_object('serie',id,'categoria',label,
                    'status',CASE WHEN metadata IS NULL THEN 'fonte_em_revisao' ELSE 'notebook_em_conciliacao' END,
                    'atual',jsonb_build_object('valor',value,'contagem',count,'denominador',denominator,
                        'fonte',provenance,'base_rotulo',base_label,'populacao',population,
                        'nota',coalesce(metadata->>'ressalva','Fonte congelada em revisão; ausência preservada, sem zero.')))
                    ORDER BY id,label) FROM paired_metrics) AS comparisons

        ) SELECT id,codigo,titulo,tipo,ano,publicacao_id,CAST(payload || jsonb_build_object(
            'series',selected_series || (SELECT series FROM paired_additions),
            'comparacoes',selected_comparisons || (SELECT comparisons FROM paired_additions),
            'conciliacao',(SELECT coalesce(jsonb_object_agg(status,n),'{}'::jsonb) FROM (
                SELECT c->>'status' AS status,count(*) AS n FROM jsonb_array_elements(selected_comparisons) c
                WHERE c->>'status' IS NOT NULL GROUP BY c->>'status') counts),
            'meta',(payload->'meta') - ARRAY['inscricoes','inscricoes_geral','maratonas_revisao','maratonas_cadastro','maratonas_referencia_externa','notebook_fontes']
                || jsonb_build_object('comparativo_pareado',(SELECT metadata FROM paired_additions),'escopo_editorial',jsonb_build_object(
                    'versao','q3-20261010-v1','produto',codigo,'publicacao_fonte',publicacao_id,
                    'criterio','Prévia profissional Jan–Set com recortes revisados. Consultas e congelamentos originais preservados no notebook.',
                    'temas_anuais_previstos',jsonb_build_array('Preços de inscrição, categorias, kits e lotes','Ritmo nacional dos 42 km e faixas de desempenho','Calendário completo de janeiro a dezembro'),
                    'ressalva','Temas previstos para a edição anual, sujeitos à revisão das fontes. Não integram os números nem as exportações desta prévia.'))
            ) AS text) AS payload_json FROM delivery";
        // Read bounded pieces: the datasource may cap a text column at 64,000
        // characters. Keep authorization and all pieces in the same DB snapshot.
        readSQL="WITH document AS MATERIALIZED (" & readSQL & ")
            SELECT d.id,d.codigo,d.titulo,d.tipo,d.ano,d.publicacao_id,
                char_length(d.payload_json) AS payload_length,
                substring(d.payload_json FROM piece.offset_char FOR 16000) AS payload_json
            FROM document d CROSS JOIN LATERAL
                generate_series(1,char_length(d.payload_json),16000) AS piece(offset_char)
            ORDER BY piece.offset_char";
        var q=db(readSQL,{code=p(productCode),u=idp(actorId),admin=p(user.is_admin,"cf_sql_bit")});
        if(!q.recordCount) throw(type="StudyAccess.Access",message="Você ainda não tem acesso a este estudo.");
        var pieces=[];
        for(var row=1;row<=q.recordCount;row++) arrayAppend(pieces,q.payload_json[row]);
        var payload=arrayToList(pieces,"");
        if(len(payload)!=q.payload_length[1] || !isJSON(payload))
            throw(type="StudyAccess.Payload",message="Não foi possível carregar o estudo completo. Tente novamente.");
        var product=one(q);structDelete(product,"payload_json");structDelete(product,"payload_length");
        return {"product":product,"publication_id":product.publicacao_id,"payload_json":payload};
    }
    public struct function ensureAnnualBenefit(required any actorId,required any accessId) {
        actor(actorId);idp(accessId);
        var result={"benefit":{}};
        transaction {
            // Match redemption/revocation lock order: voucher, then access/campaign.
            var voucher=db("SELECT v.id FROM estudo.vouchers v JOIN estudo.acessos a ON a.voucher_id=v.id
                WHERE a.id=:a AND a.usuario_id=:u FOR UPDATE OF v",{a=idp(accessId),u=idp(actorId)});
            if(!voucher.recordCount) throw(type="StudyAccess.Access",message="Este acesso não está disponível para esta conta.");
            var source=db("SELECT a.id,a.voucher_id,c.id AS campaign_id,c.codigo AS campaign_code,c.beneficio_percentual,c.beneficio_produto_id,
                preview.ano AS preview_year,annual.tipo AS annual_type,annual.ano AS annual_year
                FROM estudo.acessos a JOIN estudo.vouchers v ON v.id=a.voucher_id
                JOIN estudo.campanhas c ON c.id=v.campanha_id AND c.produto_id=a.produto_id
                JOIN estudo.produtos preview ON preview.id=a.produto_id
                LEFT JOIN estudo.produtos annual ON annual.id=c.beneficio_produto_id
                WHERE a.id=:a AND a.usuario_id=:u AND a.status='ACTIVE' AND v.status='REDEEMED' AND v.resgatado_por=:u
                  AND preview.tipo='PREVIA' FOR SHARE OF a,c",{a=idp(accessId),u=idp(actorId)});
            if(!source.recordCount) throw(type="StudyAccess.Access",message="O resgate deste convite não está ativo para esta conta.");
            var origin=one(source);
            if(origin.beneficio_percentual==50 && (origin.annual_type!='ANUAL' || origin.annual_year!=origin.preview_year))
                throw(type="StudyAccess.Conflict",message="O benefício anual precisa ser conferido pela equipe do Business.");
            var current=db("SELECT b.id,b.usuario_id,b.produto_id,p.codigo AS produto_codigo,b.percentual,b.status
                FROM estudo.beneficios b JOIN estudo.produtos p ON p.id=b.produto_id WHERE b.acesso_id=:a",{a=idp(accessId)});
            if(current.recordCount) {
                var existing=one(current);
                if(existing.usuario_id!=toString(actorId) || (origin.beneficio_percentual==50 && existing.produto_id!=origin.beneficio_produto_id))
                    throw(type="StudyAccess.Conflict",message="O benefício deste convite precisa ser conferido pela equipe do Business.");
                // A repeated redemption must never reactivate a revoked benefit.
                result["benefit"]=existing;
            } else if(origin.beneficio_percentual==50) {
                var inserted=db("INSERT INTO estudo.beneficios(usuario_id,produto_id,acesso_id,percentual)
                    VALUES(:u,:p,:a,50) ON CONFLICT(acesso_id) DO NOTHING RETURNING id",
                    {u=idp(actorId),p=idp(origin.beneficio_produto_id),a=idp(accessId)});
                if(inserted.recordCount) audit(actorId,"ANNUAL_EARLY_PURCHASE_BENEFIT","benefit",inserted.id[1],
                    {"access_id":toString(accessId),"voucher_id":origin.voucher_id,"campaign":origin.campaign_code,"percent":50,"kind":"EARLY_PURCHASE"});
                result["benefit"]=one(db("SELECT b.id,b.usuario_id,b.produto_id,p.codigo AS produto_codigo,b.percentual,b.status
                    FROM estudo.beneficios b JOIN estudo.produtos p ON p.id=b.produto_id WHERE b.acesso_id=:a",{a=idp(accessId)}));
            }
        }
        return result;
    }
    public struct function redeem(required any actorId,required string code) {
        actor(actorId);
        var normalized=uCase(trim(code));
        if(!reFind("^BQ26-[A-F0-9]{32}$",normalized)) throw(type="StudyAccess.Validation",message="Confira o código completo do convite.");
        var result={};
        transaction {
            var user=actor(actorId);
            // Voucher first, then campaign: the same order is used by revocation.
            var vouchers=db("SELECT id,campanha_id,email_destinatario,status,resgatado_por,(expira_em>clock_timestamp()) AS valid FROM estudo.vouchers WHERE codigo_hash=:h FOR UPDATE",
                {h=p(lCase(hash(normalized,"SHA-256","UTF-8")))});
            if(!vouchers.recordCount || compareNoCase(vouchers.email_destinatario[1],user.email)!=0)
                throw(type="StudyAccess.Access",message="Voucher indisponível para esta conta. Use o e-mail informado no convite.");
            var voucher=one(vouchers);
            if(voucher.status=="REDEEMED" && toString(voucher.resgatado_por)==toString(actorId)) {
                result=accessResult(voucher.id);
                if(result.access.status!="ACTIVE") throw(type="StudyAccess.Access",message="O acesso deste convite foi revogado.");
                ensureAnnualBenefit(actorId,result.access.id);
                result=accessResult(voucher.id);
            } else {
                if(voucher.status!="READY" || !voucher.valid) throw(type="StudyAccess.Access",message="Este convite não está disponível ou já expirou.");
                var campaign=one(db("SELECT c.id,c.produto_id,c.beneficio_percentual,c.beneficio_produto_id,
                    (p.codigo<>'previa-2026-q3' AND c.status='ACTIVE' AND (c.inicio_em IS NULL OR c.inicio_em<=clock_timestamp()) AND (c.fim_em IS NULL OR c.fim_em>clock_timestamp()) AND p.status='ACTIVE' AND p.publicacao_id IS NOT NULL) AS available
                    FROM estudo.campanhas c JOIN estudo.produtos p ON p.id=c.produto_id WHERE c.id=:id FOR SHARE OF c,p",{id=idp(voucher.campanha_id)}));
                if(!campaign.available) throw(type="StudyAccess.Access",message="A campanha deste convite ainda não está disponível para resgate.");
                db("UPDATE estudo.vouchers SET status='REDEEMED',resgatado_por=:u,resgatado_em=clock_timestamp() WHERE id=:v",{u=idp(actorId),v=idp(voucher.id)});
                var grant=one(db("INSERT INTO estudo.acessos(usuario_id,produto_id,voucher_id) VALUES(:u,:p,:v) RETURNING id",
                    {u=idp(actorId),p=idp(campaign.produto_id),v=idp(voucher.id)}));
                ensureAnnualBenefit(actorId,grant.id);
                audit(actorId,"REDEEM","voucher",voucher.id,{"access_id":grant.id,"benefit_percent":campaign.beneficio_percentual});
                result=accessResult(voucher.id);
            }
        }
        return result;
    }
    public struct function requestAccess(required any actorId,string company="",string role="",string message="",string kind="PROFISSIONAL") {
        actor(actorId);limitText(company,160,true);limitText(role,80,true);limitText(message,2000,true);
        if(!listFind("PROFISSIONAL,EDITORIAL",kind)) throw(type="StudyAccess.Validation",message="Tipo de solicitação inválido.");
        var result={};
        transaction {
            actor(actorId);
            var inserted=db("INSERT INTO estudo.solicitacoes(usuario_id,produto_id,kind,empresa,perfil,mensagem)
                SELECT :u,id,:k,:company,:role,:message FROM estudo.produtos WHERE codigo='previa-2026-q3'
                ON CONFLICT(usuario_id,produto_id) DO NOTHING RETURNING id",
                {u=idp(actorId),k=p(kind),company=p(trim(company)),role=p(trim(role)),message=p(trim(message))});
            result=one(db("SELECT s.id,s.kind,s.empresa,s.perfil,s.mensagem,s.status,CAST(s.criado_em AS text) AS criado_em FROM estudo.solicitacoes s JOIN estudo.produtos p ON p.id=s.produto_id WHERE s.usuario_id=:u AND p.codigo='previa-2026-q3'",{u=idp(actorId)}));
            if(inserted.recordCount) audit(actorId,"REQUEST_ACCESS","request",result.id,{"kind":kind});
        }
        return {"request":result};
    }
    public struct function interest(required any actorId,string kind="ANUAL",boolean enabled=true) {
        actor(actorId);
        if(!listFind("ANUAL,EDITORIAL",kind)) throw(type="StudyAccess.Validation",message="Preferência inválida.");
        var result={};
        transaction {
            actor(actorId);
            result=one(db("INSERT INTO estudo.interesses(usuario_id,kind,status) VALUES(:u,:k,:s)
                ON CONFLICT(usuario_id,kind) DO UPDATE SET status=excluded.status,atualizado_em=clock_timestamp()
                RETURNING id,kind,status,CAST(atualizado_em AS text) AS atualizado_em",
                {u=idp(actorId),k=p(kind),s=p(enabled?"ACTIVE":"WITHDRAWN")}));
            audit(actorId,"INTEREST","interest",result.id,{"kind":kind,"enabled":enabled});
        }
        return {"interest":result};
    }

    // Keep the earlier checklist immutable. Moving an entry into the partnership
    // track changes the progress calculation only, never access or commercial terms.
    private string function launchReleaseKey() {
        return "anual-2026-20261216";
    }
    private array function launchStepDefinitions() {
        return [
            {
                "key":"base-anual","track":"anual","day":"16–18","period":"DEZ 2026","title":"Conferir a carga provisória",
                "description":"Para validar, confira a data de corte, a cobertura mensal e os totais por prova no notebook.",
                "actions":[
                    "• Controle mensal congelado no notebook (execução 360). Em 16/12, 6.876.963 participações de 2026, com resultados até 13/12. Conferir a carga física e o recibo antes de validar.",
                    "• Reprocessar desde janeiro. Na consulta de 16/12, o mesmo período da prévia antiga ganhou 451.641 participações. Não somar apenas o último trimestre.",
                    "• Conferir resultados repetidos e provas que entraram ou saíram da base. Registrar o último dia com resultados e as lacunas de dezembro."
                ]
            },
            {
                "key":"leitura-anual","track":"anual","day":"19–23","period":"DEZ 2026","title":"Revisar o estudo e a prévia pública",
                "description":"Usar a mesma fonte do notebook para o estudo completo e os destaques gratuitos do ano.",
                "actions":[
                    "• Revisar recortes de idade em 31/12, gerações, distâncias, calendário, geografia, porte e perfil.",
                    "• Conferir os 20 eventos com resultados de 42 km sem percurso correspondente na consulta de 16/12, a importação de Floripa e as faixas Corrida no Ar.",
                    "• Conferir a mediana do menor preço da categoria geral por prova, a cobertura da amostra, os kits e os lotes.",
                    "• Adaptar títulos, gráficos e filtros ao ano inteiro. Selecionar chamadas percentuais para a prévia pública sem expor as tabelas completas."
                ]
            },
            {
                "key":"oferta-anual","track":"anual","day":"21–23","period":"DEZ 2026","title":"Testar compra e acessos de imprensa",
                "description":"Registrar os testes com contas comuns e os critérios para liberar a leitura.",
                "actions":[
                    "• Definir preço, licença, condições de compra antecipada e suporte. Conferir o desconto de 50% para as contas elegíveis.",
                    "• Testar pagamento aprovado ou recusado, repetição da confirmação e liberação da leitura após novo login.",
                    "• Revisar o acesso temporariamente aberto da imprensa. Testar convites nominais, contas sem permissão e revogação para a edição anual.",
                    "• Conferir no celular e no computador o que cada perfil pode ler ou exportar."
                ]
            },
            {
                "key":"ensaio-anual","track":"anual","day":"26–30","period":"DEZ 2026","title":"Ensaiar a divulgação e revisar as peças",
                "description":"Deixar textos, imagens e destinatários prontos para receber os dados finais.",
                "actions":[
                    "• Revisar o hotsite, a biblioteca, os gráficos e as tabelas em telas grandes e pequenas.",
                    "• Preparar release, convite, legendas, artes para Instagram e YouTube e guia de citação. Reservar os números até a aprovação editorial.",
                    "• Selecionar jornalistas e criadores. Definir regras de embargo, horário de publicação, canais, responsáveis pelo envio e suporte."
                ]
            },
            {
                "key":"fechamento-anual","track":"anual","day":"01–03","period":"JAN 2027","title":"Fechar os dados até 31/12",
                "description":"Conferir a cobertura de dezembro antes de congelar as consultas do ano inteiro.",
                "actions":[
                    "• Buscar as últimas provas de dezembro, inclusive as do dia 31. Registrar ausências e a data de coleta de cada bloco.",
                    "• Recalcular os 12 meses de 2025 e de 2026 com critérios equivalentes. Separar calendário cadastrado, resultados coletados e pares da mesma prova.",
                    "• Conferir totais, faixas e exclusões. Registrar no notebook as versões usadas no estudo, na prévia pública e nas peças."
                ]
            },
            {
                "key":"aprovacao-anual","track":"anual","day":"04–05","period":"JAN 2027","title":"Aprovar números, textos e condições",
                "description":"Registrar a decisão editorial e comercial, inclusive eventuais mudanças de data.",
                "actions":[
                    "• Conferir os destaques com as fontes congeladas. Validar períodos, denominadores, arredondamentos e limites das comparações.",
                    "• Conferir leitura, exportações e links. Gerar PDF somente após aprovar a versão web e confirmar a entrega.",
                    "• Confirmar preço, licença, datas, horário e destinatários. Se a cobertura exigir nova coleta, revisar o cronograma antes dos envios."
                ]
            },
            {
                "key":"antecipacao-anual","track":"anual","day":"06","period":"JAN 2027","title":"Abrir compra antecipada e acesso editorial",
                "description":"Data proposta, sujeita ao fechamento do ano, à aprovação das peças e ao teste de pagamento.",
                "actions":[
                    "• Conferir a lista de contas elegíveis e testar o preço com desconto antes de abrir a compra antecipada.",
                    "• Liberar a leitura editorial aos convidados autorizados e informar a data e a hora de fim do embargo.",
                    "• Testar os acessos após novo login e acompanhar falhas de compra ou de leitura."
                ]
            },
            {
                "key":"divulgacao-anual","track":"anual","day":"07–10","period":"JAN 2027","title":"Apoiar jornalistas e criadores",
                "description":"Preparar a cobertura e conferir os últimos ajustes antes da abertura geral.",
                "actions":[
                    "• Atender dúvidas sobre população, cobertura, distâncias e comparação entre edições. Oferecer entrevistas e fontes para citação.",
                    "• Revisar a versão final das artes e testar os downloads do kit. Conferir os horários combinados antes de programar as publicações.",
                    "• Testar a jornada da prévia pública à compra e combinar a escala de suporte."
                ]
            },
            {
                "key":"abertura-anual","track":"anual","day":"11","period":"JAN 2027","title":"Publicar a prévia e abrir a venda geral",
                "description":"Data proposta. Validar a etapa depois de conferir os destinos publicados e a compra completa.",
                "actions":[
                    "• Após aprovação, publicar a prévia pública do ano e o kit, conferir a indexação do hotsite e encerrar o embargo.",
                    "• Abrir a venda geral no Business. Testar preço, pagamento e leitura com uma conta sem privilégios.",
                    "• Acompanhar vendas, acessos, dúvidas e matérias publicadas. Registrar incidentes e correções aqui."
                ]
            },
            {
                "key":"acordo-abraceo","track":"abraceo","day":"01","period":"CONTRATO","title":"Aprovar contrato e comunicação",
                "description":"Validar quando as duas partes confirmarem os termos e a comunicação da parceria.",
                "actions":[
                    "• Registrar a aprovação, os contatos das duas equipes e os materiais autorizados.",
                    "• Combinar uma janela exclusiva para a ABRACEO conhecer a prévia pública da edição anual antes de qualquer outro público.",
                    "• Alinhar os critérios do desconto de 50% na compra do estudo anual completo. Definir condições e prazo com a associação."
                ]
            },
            {
                "key":"acesso-abraceo","track":"abraceo","day":"02","period":"ACESSO","title":"Preparar o primeiro acesso dos associados",
                "description":"Manter os recursos de primeiro acesso prontos. Emitir novos convites somente após aprovação do contrato.",
                "actions":[
                    "• Landing mantida. Nova campanha em rascunho. Conferir pré-cadastros e representantes. Os 95 vouchers do lote anterior venceram sem resgate.",
                    "• Testar o acesso antecipado à prévia pública antes dos demais públicos. Conferir o desconto de 50% na compra do anual completo e a liberação após pagamento.",
                    "• Após o acordo, confirmar a janela e os destinatários, emitir novos convites nominais e acompanhar os resgates."
                ]
            }
        ];
    }
    private struct function launchChecklistState() {
        var steps=launchStepDefinitions();
        var releaseKey=launchReleaseKey();
        var latest=db("SELECT DISTINCT ON (a.detalhes->>'step') a.id,a.detalhes->>'step' AS step,
            coalesce(a.detalhes->>'reviewed_scope','') AS reviewed_scope,
            coalesce(a.detalhes->>'signature','') AS reviewed_signature,
            coalesce((a.detalhes->>'completed')::boolean,false) AS completed,coalesce(u.name,'Administrador') AS author,
            to_char(a.criado_em AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS changed_at
            FROM estudo.auditoria_comercial a JOIN public.tb_usuarios u ON u.id=a.ator_id
            WHERE a.entidade='launch_checklist' AND a.acao='LAUNCH_STEP_VALIDATION'
              AND a.entidade_id=(SELECT id FROM estudo.produtos WHERE codigo='anual-2026')
              AND a.detalhes->>'release'=:releaseKey
            ORDER BY a.detalhes->>'step',a.id DESC",{releaseKey=p(releaseKey)});
        var known={};
        var scoped=false;
        var approval={};
        for(var i=1;i<=latest.recordCount;i++) {
            var valid=latest.completed[i]?true:false;
            if(valid && listFind("aprovacao-anual,antecipacao-anual,abertura-anual",latest.step[i])) {
                // A validação permanece no histórico. Um pacote diferente
                // precisa ser validado de novo e conserva o responsável.
                if(!scoped) {
                    approval=new estudo.includes.StudyControl().currentApproval();
                    scoped=true;
                }
                valid=len(approval.scope)>0 && compare(latest.reviewed_scope[i],approval.scope)==0 && compare(latest.reviewed_signature[i],approval.signature)==0;
            }
            known[latest.step[i]]={"version":toString(latest.id[i]),"completed":valid,"outdated":(latest.completed[i] && !valid),"author":latest.author[i],"changed_at":latest.changed_at[i]};
        }
        var details=db("SELECT DISTINCT ON (a.detalhes->>'step') a.id,a.detalhes->>'step' AS step,
            coalesce(a.detalhes->>'responsible','') AS responsible,coalesce(a.detalhes->>'due','') AS due,coalesce(a.detalhes->>'notes','') AS notes,
            coalesce(u.name,'Administrador') AS author,
            to_char(a.criado_em AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS changed_at
            FROM estudo.auditoria_comercial a JOIN public.tb_usuarios u ON u.id=a.ator_id
            WHERE a.entidade='launch_checklist' AND a.acao='LAUNCH_STEP_DETAILS'
              AND a.entidade_id=(SELECT id FROM estudo.produtos WHERE codigo='anual-2026')
              AND a.detalhes->>'release'=:releaseKey
            ORDER BY a.detalhes->>'step',a.id DESC",{releaseKey=p(releaseKey)});
        var knownDetails={};
        for(var j=1;j<=details.recordCount;j++) knownDetails[details.step[j]]={"details_version":toString(details.id[j]),"responsible":details.responsible[j],"due":details.due[j],"notes":details.notes[j],"details_author":details.author[j],"details_changed_at":details.changed_at[j]};
        var completed=0;var total=0;var partnerCompleted=0;var partnerTotal=0;
        for(var step in steps) {
            var state=structKeyExists(known,step.key)?known[step.key]:{"version":"0","completed":false,"author":"","changed_at":""};
            structAppend(step,state,true);
            var detailsState=structKeyExists(knownDetails,step.key)?knownDetails[step.key]:{"details_version":"0","responsible":"Leo e Carlos","due":"","notes":arrayToList(step.actions,chr(10)),"details_author":"","details_changed_at":""};
            structAppend(step,detailsState,true);
            structDelete(step,"actions");
            if(step.track=="anual") {
                total++;
                if(step.completed) completed++;
            } else {
                partnerTotal++;
                if(step.completed) partnerCompleted++;
            }
        }
        return {"release":releaseKey,"steps":steps,"completed":completed,"total":total,
            "partner_completed":partnerCompleted,"partner_total":partnerTotal};
    }
    public struct function adminLaunchChecklist(required any actorId) {
        actor(actorId,true);
        return launchChecklistState();
    }
    public struct function adminValidateLaunchStep(required any actorId,required string stepKey,required boolean completed,required string expectedVersion,required string releaseKey) {
        actor(actorId,true);
        if(compare(releaseKey,launchReleaseKey())!=0) throw(type="StudyAccess.Validation",message="O cronograma mudou. Recarregue a página.");
        var allowed=false;
        for(var definition in launchStepDefinitions()) if(compare(definition.key,stepKey)==0) allowed=true;
        if(!allowed || !reFind("^(0|[1-9][0-9]{0,17})$",expectedVersion)) throw(type="StudyAccess.Validation",message="Etapa ou versão inválida.");
        transaction {
            actor(actorId,true);
            db("SELECT pg_advisory_xact_lock(20261216,hashtext(:step))",{step=p(stepKey)});
            var current=launchChecklistState();var prior={};
            for(var step in current.steps) if(compare(step.key,stepKey)==0) prior=step;
            if(compare(prior.version,expectedVersion)!=0) throw(type="StudyAccess.Conflict",message="Outro administrador atualizou esta etapa. Confira o estado atual antes de validar novamente.");
            if(prior.completed!=completed) {
                // The draft, earlier checks, partner track and reopening a step stay independent.
                var reviewedScope="";var decision={signature="",manifest={}};
                if(completed && listFind("aprovacao-anual,antecipacao-anual,abertura-anual",stepKey)) {
                    new estudo.includes.StudyMaintenance().requireClear();
                    decision=new estudo.includes.StudyControl().requireApproval();
                    reviewedScope=decision.scope;
                }
                var product=one(db("SELECT id FROM estudo.produtos WHERE codigo='anual-2026'"));
                audit(actorId,"LAUNCH_STEP_VALIDATION","launch_checklist",product.id,
                    {"release":current.release,"step":stepKey,"completed":completed,"previous_version":prior.version,"reviewed_scope":reviewedScope,"signature":decision.signature,"manifest":decision.manifest});
            }
            var result=launchChecklistState();
        }
        return result;
    }

    public struct function adminUpdateLaunchStepDetails(required any actorId,required string stepKey,required string responsible,required string notes,required string expectedVersion,required string releaseKey,string due) {
        actor(actorId,true);
        if(compare(releaseKey,launchReleaseKey())!=0) throw(type="StudyAccess.Validation",message="O cronograma mudou. Recarregue a página.");
        limitText(responsible,120);limitText(notes,2000);
        var allowed=false;
        for(var definition in launchStepDefinitions()) if(compare(definition.key,stepKey)==0) allowed=true;
        if(!allowed || !reFind("^(0|[1-9][0-9]{0,17})$",expectedVersion)) throw(type="StudyAccess.Validation",message="Etapa ou versão inválida.");
        var owner=trim(responsible);var observations=trim(notes);
        transaction {
            actor(actorId,true);
            db("SELECT pg_advisory_xact_lock(20261216,hashtext(:step))",{step=p(stepKey)});
            var current=launchChecklistState();var prior={};
            for(var step in current.steps) if(compare(step.key,stepKey)==0) prior=step;
            if(compare(prior.details_version,expectedVersion)!=0) throw(type="StudyAccess.Conflict",message="Outro administrador alterou as informações desta etapa. Seu rascunho foi preservado; confira a versão salva abaixo.");
            // O formulário antigo não enviava prazo. Uma edição nele preserva o prazo já salvo.
            var deadline=structKeyExists(arguments,"due") ? trim(arguments.due) : prior.due;
            if(len(deadline) && (!reFind("^20[0-9]{2}-[0-9]{2}-[0-9]{2}$",deadline) || !isDate(deadline) || dateFormat(deadline,"yyyy-mm-dd")!=deadline))
                throw(type="StudyAccess.Validation",message="Confira o prazo da etapa.");
            if(compare(prior.responsible,owner)!=0 || compare(prior.notes,observations)!=0 || compare(prior.due,deadline)!=0) {
                var product=one(db("SELECT id FROM estudo.produtos WHERE codigo='anual-2026'"));
                audit(actorId,"LAUNCH_STEP_DETAILS","launch_checklist",product.id,
                    {"release":current.release,"step":stepKey,"responsible":owner,"notes":observations,"due":deadline,"previous_version":prior.details_version});
            }
            var result=launchChecklistState();
        }
        return result;
    }

    public struct function centralInquiries(required any actorId,required string kind,required string term,required string page,required string bucket) {
        actor(actorId,true);
        if(!listFind("all,EDITORIAL,PROFISSIONAL",kind) || !listFind("all,open,closed",bucket) || !reFind("^[1-9][0-9]{0,5}$",page) || len(term)>100)
            throw(type="StudyAccess.Validation",message="Confira os filtros do atendimento.");
        var filters=" WHERE p.codigo='anual-2026'";
        var params={pageOffset:{value=(val(page)-1)*25,cfsqltype="cf_sql_integer"}};
        if(kind!="all"){filters &= " AND s.kind=:reqKind";params.reqKind=p(kind);}
        if(bucket!="all") filters &= (bucket=="open" ? " AND s.status='PENDING'" : " AND s.status<>'PENDING'");
        if(len(trim(term))) {
            filters &= " AND strpos(lower(concat_ws(' ',s.id,u.name,u.email,s.empresa)),lower(:searchText))>0";
            params.searchText=p(trim(term));
        }
        var found=rows(db("SELECT " & inquiryFields() & ",u.name,u.email,reviewer.name AS reviewer, count(*) over() AS matches
            FROM estudo.solicitacoes s JOIN public.tb_usuarios u ON u.id=s.usuario_id JOIN estudo.produtos p ON p.id=s.produto_id "
            & inquiryJoin() & " LEFT JOIN public.tb_usuarios reviewer ON reviewer.id=last_event.ator_id " & filters &
            " ORDER BY CASE WHEN s.status='PENDING' THEN 0 ELSE 1 END,s.id DESC LIMIT 25 OFFSET :pageOffset",params));
        return {"requests":found,"page":val(page),"matches":arrayLen(found)?found[1].matches:0};
    }
    public struct function adminOverview(required any actorId) {
        actor(actorId,true);
        return {"campaigns":rows(db("SELECT c.id,c.codigo,c.titulo,c.status,c.version,c.beneficio_percentual,p.codigo AS produto_codigo FROM estudo.campanhas c JOIN estudo.produtos p ON p.id=c.produto_id ORDER BY c.id")),
            "vouchers":rows(db("SELECT v.id,v.campanha_id,c.titulo AS campanha,v.email_destinatario,v.status,v.solicitacao_id,v.resgatado_por,CAST(v.expira_em AS text) AS expira_em,(v.expira_em<=clock_timestamp()) AS expired,CAST(v.criado_em AS text) AS criado_em FROM estudo.vouchers v JOIN estudo.campanhas c ON c.id=v.campanha_id ORDER BY v.id DESC LIMIT 200")),
            "requests":rows(db("SELECT " & inquiryFields() & ",s.usuario_id,u.name AS name,u.email,
                CASE WHEN last_event.detalhes->>'stage'<>'PENDING' THEN reviewer.name ELSE '' END AS reviewer
                FROM estudo.solicitacoes s JOIN public.tb_usuarios u ON u.id=s.usuario_id JOIN estudo.produtos p ON p.id=s.produto_id "
                & inquiryJoin() & " LEFT JOIN public.tb_usuarios reviewer ON reviewer.id=last_event.ator_id
                ORDER BY CASE WHEN s.status='PENDING' THEN 0 ELSE 1 END,s.id DESC LIMIT 200")),
            "accesses":rows(db("SELECT a.id,a.usuario_id,u.name AS name,u.email,a.produto_id,p.titulo,a.status,a.voucher_id,CAST(a.concedido_em AS text) AS concedido_em FROM estudo.acessos a JOIN public.tb_usuarios u ON u.id=a.usuario_id JOIN estudo.produtos p ON p.id=a.produto_id ORDER BY a.id DESC LIMIT 200")),
            "metrics":one(db("SELECT (SELECT count(*) FROM estudo.solicitacoes WHERE status='PENDING') AS pending_requests,(SELECT count(*) FROM estudo.vouchers WHERE status='READY' AND expira_em>clock_timestamp()) AS ready_vouchers,(SELECT count(DISTINCT usuario_id) FROM estudo.acessos WHERE status='ACTIVE') AS active_readers,(SELECT count(DISTINCT usuario_id) FROM estudo.interesses WHERE kind='ANUAL' AND status='ACTIVE') AS annual_interests"))};
    }
    // The partner sees only the approved public extract. The paid reader has its own product.
    public boolean function partnerReady() {
        var q=db("SELECT c.id FROM estudo.campanhas c
            JOIN estudo.produtos p ON p.id=c.produto_id
            JOIN estudo.produtos annual ON annual.id=c.beneficio_produto_id AND annual.codigo='anual-2026'
            JOIN estudo.web_publicacoes w ON w.id=p.publicacao_id AND w.ano=p.ano
            JOIN estudo.notebook_runs r ON r.id=w.run_id AND r.frozen AND r.status='ok' AND NOT r.truncated
            WHERE c.codigo='abraceo-anual-2026' AND c.beneficio_percentual=50
              AND p.codigo='previa-anual-2026' AND p.status='ACTIVE' AND p.tipo='PREVIA'
              AND w.payload->>'edicao'='previa-anual-2026' AND w.payload->>'periodo_inicio'='2026-01-01'
              AND w.payload->>'periodo_fim'='2026-12-31' AND jsonb_typeof(w.payload->'indicadores')='array'
              AND r.row_count=1 AND w.payload=r.result->'rows'->0->'payload'
              AND CASE WHEN jsonb_typeof(w.payload->'indicadores')='array' THEN
                jsonb_array_length(w.payload->'indicadores')>0
                AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(w.payload->'indicadores') AS items(item)
                  WHERE nullif(btrim(item->>'rotulo'),'') IS NULL OR nullif(btrim(item->>'descricao'),'') IS NULL
                    OR jsonb_typeof(item->'rotulo')<>'string' OR jsonb_typeof(item->'descricao')<>'string'
                    OR coalesce(item->>'percentual','') !~ '^[+-]?[0-9]{1,4}([,.][0-9]{1,2})?%$')
              ELSE false END
              AND (SELECT a.detalhes->>'completed' FROM estudo.auditoria_comercial a
                WHERE a.entidade='launch_checklist' AND a.entidade_id=annual.id AND a.acao='LAUNCH_STEP_VALIDATION'
                AND a.detalhes->>'release'=:release AND a.detalhes->>'step'='acordo-abraceo' ORDER BY a.id DESC LIMIT 1)='true'",
            {release=p(launchReleaseKey())});
        return q.recordCount==1;
    }
    public struct function adminCampaign(required any actorId,required any campaignId,required string status,required numeric expectedVersion,required string note) {
        actor(actorId,true);idp(campaignId);limitText(note,1000,true);
        if(!listFind("ACTIVE,PAUSED",status) || expectedVersion<1 || expectedVersion!=int(expectedVersion)) throw(type="StudyAccess.Validation",message="Estado ou versão da campanha inválidos.");
        var result={};
        transaction {
            actor(actorId,true);
            if(status=="ACTIVE"){
                var setup=one(db("SELECT c.codigo,p.codigo AS produto,p.status,p.publicacao_id FROM estudo.campanhas c
                    JOIN estudo.produtos p ON p.id=c.produto_id WHERE c.id=:id FOR SHARE OF p",{id=idp(campaignId)}));
                if(setup.produto=="previa-2026-q3") throw(type="StudyAccess.Conflict",message="A distribuição desta edição foi encerrada.");
                if(setup.status!="ACTIVE" || !len(setup.publicacao_id)) throw(type="StudyAccess.Conflict",message="Publique primeiro o conteúdo autorizado para esta campanha.");
                if(setup.codigo=="abraceo-anual-2026" && !partnerReady())
                    throw(type="StudyAccess.Conflict",message="Confira a aprovação do contrato e a versão dos destaques públicos antes de ativar a campanha.");
            }
            var changed=db("UPDATE estudo.campanhas SET status=:s,version=version+1,atualizado_por=:a,atualizado_em=clock_timestamp() WHERE id=:id AND version=:v AND status<>'CLOSED' RETURNING id,codigo,status,version",
                {s=p(status),a=idp(actorId),id=idp(campaignId),v=p(expectedVersion,"cf_sql_integer")});
            if(!changed.recordCount) throw(type="StudyAccess.Conflict",message="A campanha mudou. Atualize a tela antes de continuar.");
            result=one(changed);audit(actorId,"CAMPAIGN_STATUS","campaign",campaignId,{"status":status,"note":trim(note),"version":result.version});
        }
        return {"campaign":result};
    }
    public struct function adminCreateVoucher(required any actorId,required any campaignId,required string email,required string expiresOn,string note="",any requestId=0) {
        actor(actorId,true);idp(campaignId);limitText(note,1000);
        var recipient=lCase(trim(email));
        if(len(recipient)>254 || !new services.EmailAddress().isValidAddress(recipient)) throw(type="StudyAccess.Validation",message="Informe um e-mail válido para o convite.");
        if(!reFind("^20[0-9]{2}-[0-9]{2}-[0-9]{2}$",expiresOn) || !isDate(expiresOn)) throw(type="StudyAccess.Validation",message="Informe uma data de expiração válida.");
        if(toString(requestId)!="0") idp(requestId);
        var code="BQ26-" & uCase(left(binaryEncode(binaryDecode(generateSecretKey("AES",256),"base64"),"hex"),32));
        var voucher={};
        transaction {
            actor(actorId,true);
            var campaign=one(db("SELECT c.id,c.produto_id,c.status,p.codigo AS produto FROM estudo.campanhas c JOIN estudo.produtos p ON p.id=c.produto_id WHERE c.id=:id FOR SHARE OF c,p",{id=idp(campaignId)}));
            if(campaign.produto=="previa-2026-q3" || campaign.status!="ACTIVE") throw(type="StudyAccess.Conflict",message="Ative a campanha antes de emitir um convite.");
            var expiration=one(db("SELECT (CAST((CAST(:d AS date)+1) AS timestamp) AT TIME ZONE 'America/Sao_Paulo')>clock_timestamp() AS valid",{d=p(expiresOn)}));
            if(!expiration.valid) throw(type="StudyAccess.Validation",message="O prazo de resgate já terminou.");
            if(toString(requestId)!="0") {
                var requested=one(db("SELECT s.id,s.produto_id,s.usuario_id,s.status,lower(btrim(u.email)) AS email FROM estudo.solicitacoes s JOIN public.tb_usuarios u ON u.id=s.usuario_id WHERE s.id=:id FOR UPDATE OF s",{id=idp(requestId)}));
                if(requested.status!="PENDING" || requested.produto_id!=campaign.produto_id || compareNoCase(requested.email,recipient)!=0)
                    throw(type="StudyAccess.Conflict",message="O pedido não está pendente ou o e-mail não corresponde ao solicitante.");
            }
            var created=db("INSERT INTO estudo.vouchers(campanha_id,solicitacao_id,codigo_hash,email_destinatario,expira_em,criado_por,nota)
                VALUES(:c,NULLIF(CAST(:r AS bigint),0),:hash,:email,CAST((CAST(:expires AS date)+1) AS timestamp) AT TIME ZONE 'America/Sao_Paulo',:a,:note)
                ON CONFLICT DO NOTHING RETURNING id,campanha_id,email_destinatario,status,CAST(expira_em AS text) AS expira_em",
                {c=idp(campaignId),r=p(requestId,"cf_sql_bigint"),hash=p(lCase(hash(code,"SHA-256","UTF-8"))),email=p(recipient),expires=p(expiresOn),a=idp(actorId),note=p(trim(note))});
            if(!created.recordCount) throw(type="StudyAccess.Conflict",message="Já existe um convite para este e-mail e campanha ou para este pedido. Para reemitir, revogue o convite anterior e emita sem vincular o mesmo pedido.");
            voucher=one(created);
            if(toString(requestId)!="0") db("UPDATE estudo.solicitacoes SET status='INVITED',decidido_por=:a,decidido_em=clock_timestamp(),nota=:n WHERE id=:id",{a=idp(actorId),n=p(trim(note)),id=idp(requestId)});
            audit(actorId,"CREATE_VOUCHER","voucher",voucher.id,{"campaign_id":toString(campaignId),"request_id":toString(requestId),"expires_on":expiresOn});
        }
        return {"voucher":voucher,"code_once":code};
    }
    public struct function adminDeclineRequest(required any actorId,required any requestId,required string note) {
        actor(actorId,true);idp(requestId);limitText(note,1000,true);var result={};
        transaction {
            actor(actorId,true);
            result=one(db("SELECT s.id,s.status FROM estudo.solicitacoes s JOIN estudo.produtos p ON p.id=s.produto_id
                WHERE s.id=:id AND p.codigo<>'anual-2026' FOR UPDATE OF s",{id=idp(requestId)}));
            if(result.status=="INVITED") throw(type="StudyAccess.Conflict",message="O pedido já recebeu um convite. Revogue o voucher para cancelar esse acesso.");
            if(result.status=="PENDING") {
                result=one(db("UPDATE estudo.solicitacoes SET status='DECLINED',decidido_por=:a,decidido_em=clock_timestamp(),nota=:n WHERE id=:id RETURNING id,status",{a=idp(actorId),n=p(trim(note)),id=idp(requestId)}));
                audit(actorId,"DECLINE_REQUEST","request",requestId,{"note":trim(note)});
            }
        }
        return {"request":result};
    }
    private void function revokeGrant(required any actorId,required any accessId,required string note) {
        var changed=db("UPDATE estudo.acessos SET status='REVOKED',revogado_em=clock_timestamp(),revogado_por=:u,motivo=:n WHERE id=:a AND status='ACTIVE' RETURNING id",
            {u=idp(actorId),n=p(trim(note)),a=idp(accessId)});
        if(changed.recordCount) {
            db("UPDATE estudo.beneficios SET status='REVOKED',revogado_em=clock_timestamp(),revogado_por=:u WHERE acesso_id=:a AND status='ELIGIBLE'",{u=idp(actorId),a=idp(accessId)});
            audit(actorId,"REVOKE_ACCESS","access",accessId,{"note":trim(note)});
        }
    }
    public struct function adminRevokeVoucher(required any actorId,required any voucherId,required string note) {
        actor(actorId,true);idp(voucherId);limitText(note,1000,true);var result={};
        transaction {
            actor(actorId,true);
            result=one(db("SELECT id,status FROM estudo.vouchers WHERE id=:id FOR UPDATE",{id=idp(voucherId)}));
            if(result.status!="REVOKED") {
                result=one(db("UPDATE estudo.vouchers SET status='REVOKED',revogado_em=clock_timestamp(),revogado_por=:u WHERE id=:id RETURNING id,status",{u=idp(actorId),id=idp(voucherId)}));
                var grants=rows(db("SELECT id FROM estudo.acessos WHERE voucher_id=:v FOR UPDATE",{v=idp(voucherId)}));
                for(var grant in grants) revokeGrant(actorId,grant.id,note);
                audit(actorId,"REVOKE_VOUCHER","voucher",voucherId,{"note":trim(note)});
            }
        }
        return {"voucher":result};
    }
    public struct function adminRevokeAccess(required any actorId,required any accessId,required string note) {
        actor(actorId,true);idp(accessId);limitText(note,1000,true);var result={};
        transaction {
            actor(actorId,true);
            // Keep the voucher -> access lock order used by redeem and voucher revocation.
            var target=one(db("SELECT voucher_id FROM estudo.acessos WHERE id=:id",{id=idp(accessId)}));
            db("SELECT id FROM estudo.vouchers WHERE id=:id FOR UPDATE",{id=idp(target.voucher_id)});
            one(db("SELECT id FROM estudo.acessos WHERE id=:id FOR UPDATE",{id=idp(accessId)}));
            revokeGrant(actorId,accessId,note);
            result=one(db("SELECT id,status FROM estudo.acessos WHERE id=:id",{id=idp(accessId)}));
        }
        return {"access":result};
    }
}

component output=false {
    // Anotações operacionais são separadas dos resultados congelados e da validação comercial.
    variables.db={datasource="runner_dba",timeout=14};
    variables.products="anual-2026,brasil-2025,elas,meias,interior,maratonas,longevidade,calendario,organizadores,precos,tendencias";
    private struct function paramText(required string value) {
        return {value=arguments.value,cfsqltype="cf_sql_varchar"};
    }
    private struct function revision(required string product,required string edition,required string packageId) {
        if (!listFind(variables.products,product)) throw(type="Study.Validation",message="Estudo inválido.");
        var catalog=new estudo.includes.AnnualWeb().controlIndex();
        var selected={};
        if (product=="anual-2026") {
            for(var item in catalog.edicoes) {
                if (compare(toString(item.edicao),len(edition)?edition:toString(catalog.edicao))!=0) continue;
                if (!len(packageId)) selected=item;
                else if (len(edition) && reFind("^[1-9][0-9]?$",packageId) && arrayFind(item.pacotes,val(packageId))) {
                    selected=duplicate(item);
                    selected["pacote"]=val(packageId);
                }
            }
            if (structIsEmpty(selected)) throw(type="Study.Validation",message="Edição indisponível. Abra a versão automática ou escolha outra referência.");
        } else if (len(edition)||len(packageId)) {
            throw(type="Study.Validation",message="Este produto possui histórico próprio.");
        }
        var scope=product;
        if (product=="anual-2026") scope &= "/" & selected.edicao & "/" & selected.pacote;
        return {"scope":scope,"index":catalog,"selected":selected};
    }
    private array function records(required string scope) {
        var result=queryExecute("SELECT CAST(a.id AS text) AS vid,
             to_char(a.criado_em AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS changed,
             coalesce(u.name,'Administrador') AS author, CAST(a.detalhes AS text) AS note
           FROM estudo.auditoria_comercial a LEFT JOIN public.tb_usuarios u ON u.id=a.ator_id
           WHERE a.acao='STUDY_REVIEW' AND a.entidade='study_control'
             AND a.entidade_id=(SELECT id FROM estudo.produtos WHERE codigo='anual-2026')
             AND a.detalhes->>'scope'=:scope ORDER BY a.id DESC",{scope:paramText(scope)},variables.db);
        var out=[];
        for (var r in result) {
            var note=deserializeJSON(r.note);
            note["version"]="v"&r.vid;
            note["author"]=r.author;
            note["changed"]=r.changed;
            arrayAppend(out,note);
        }
        return out;
    }
    private struct function market() {
        var data=queryExecute("SELECT jsonb_build_object(
         'anual',(SELECT count(*) FROM estudo.interesses WHERE status='ACTIVE' AND kind='ANUAL'),
         'editorial',(SELECT count(*) FROM estudo.interesses WHERE status='ACTIVE' AND kind='EDITORIAL'),
         'produtos',(SELECT jsonb_agg(jsonb_build_object(
              'codigo',p.codigo,'titulo',p.titulo,'status',p.status,'publicacao',p.publicacao_id,
              'leitores',(SELECT count(DISTINCT a.usuario_id) FROM estudo.acessos a WHERE a.produto_id=p.id AND a.status='ACTIVE'),
              'licencas',(SELECT count(*) FROM estudo.solicitacoes s WHERE s.produto_id=p.id AND s.status='PENDING' AND s.kind='PROFISSIONAL'),
              'imprensa',(SELECT count(*) FROM estudo.solicitacoes s WHERE s.produto_id=p.id AND s.status='PENDING' AND s.kind='EDITORIAL')
          ) ORDER BY p.id) FROM estudo.produtos p WHERE p.codigo IN ('anual-2026','previa-2026-q3','previa-anual-2026'))
         )::text AS doc",{},variables.db);
        return deserializeJSON(data.doc[1]);
    }
    // As rotas de entrega são a referência de versão. O caminho vem apenas dos
    // três templates locais conhecidos. Não carregar nem executar arquivos indicados pelo cliente.
    private array function assets() {
        var results=[];
        for(var slug in ["editorial","resumo","tendencias-2027"]) {
            var item={"slug":slug,"web":false,"pdf":false,"edicao":0,"pacote":0};
            for(var file in ["index.cfm","pdf.cfm"]) {
                var template=expandPath("/estudo/anual/" & slug & "/" & file);
                if(!fileExists(template)) continue;
                var source=fileRead(template,"utf-8");
                var matches=reMatch('/(var/lib/runnerhub/business-anual|mnt/linode-dados/runnerhub-business-anual)/' & slug & '/[0-9]+-[0-9]+/[a-z0-9-]+\.(pdf|html)',source);
                if(arrayLen(matches)!=1 || !fileExists(matches[1])) continue;
                var ident=listLast(getDirectoryFromPath(matches[1]),"/");
                if (item.edicao && (item.edicao!=val(listFirst(ident,"-")) || item.pacote!=val(listLast(ident,"-")))) continue;
                item.edicao=val(listFirst(ident,"-"));
                item.pacote=val(listLast(ident,"-"));
                item[file=="index.cfm"?"web":"pdf"]=true;
            }
            arrayAppend(results,item);
        }
        return results;
    }
    public string function currentScope() {
        var view=revision("anual-2026","","");
        if (view.selected.edicao!=view.index.recente) return "";
        return view.scope;
    }
    public struct function panel(required numeric actor,required string product,string edition="",string packageId="") {
        var access=new estudos.includes.StudyAccess().init();
        var launch=access.adminLaunchChecklist(actor);
        var view=revision(product,edition,packageId);
        view["launch"]=launch;
        view["history"]=records(view.scope);
        view["market"]=market();
        var notebooks=queryExecute("SELECT notebook_id,notebook_title FROM estudo.notebooks
            WHERE caderno_id=6 AND NOT archived ORDER BY notebook_id DESC",{},variables.db);
        view["sections"]=[];
        for(var notebook in notebooks) arrayAppend(view.sections,{"id":notebook.notebook_id,"title":notebook.notebook_title});
        view["assets"]=assets();
        view["today"]=dateFormat(now(),"yyyy-mm-dd");
        view["partnerReady"]=access.partnerReady();
        try {
            var audit=new estudo.includes.StudyMaintenance().summary();
            // Somente agregados de cada regra. As linhas de origem permanecem no notebook.
            var rules=[];
            for(var check in audit.checks) {
                if (isNull(check.rows)) continue;
                for(var row in check.rows) {
                    row["required"]=check.obrigatoria;
                    row["current"]=check.valid && check.frozen;
                    row["cell"]=check.cell_id;
                    row["run"]=check.id;
                    arrayAppend(rules,row);
                }
            }
            view["audit"]={"rules":rules,"complete":audit.complete,"ready":audit.ready,"blocked":audit.blocked,"final":audit.final_cut};
        } catch(any unavailable) {
            writeLog(file="estudo",type="error",text="Central. Conferir manutenção da base. " & left(unavailable.message,160));
            view["audit"]={"missing":true,"rules":[]};
        }
        return view;
    }
    public array function save(required numeric actor,required struct formData) {
        var f=arguments.formData;
        var access=new estudos.includes.StudyAccess().init();
        access.adminLaunchChecklist(actor);
        for(var field in ["product","edition","packageId","scope","item","state","owner","due","evidence","expected"]) {
            if (!structKeyExists(f,field)||!isSimpleValue(f[field])) throw(type="Study.Validation",message="Preencha os campos da revisão.");
        }
        if (!reFind("^(q0[1-9]|q10|tema-[a-z0-9_]{1,40}|base-[a-z0-9_-]{1,24}|quadro-([1-9]|[1-9][0-9]|1[01][0-9])|editorial|resumo|tendencias-2027|projeto|web|etapa-(0[1-9]|1[0-7])|v(0[1-9]|1[0-7]))$",f.item)
            || !listFind("planejado,revisao,aguardando,ressalva,conferido",f.state)
            || !reFind("^v(0|[1-9][0-9]{0,17})$",f.expected) || len(f.owner)>100 || len(f.evidence)>2000
            || (len(f.due) && (!reFind("^20[0-9]{2}-[0-9]{2}-[0-9]{2}$",f.due)||!isDate(f.due)||dateFormat(f.due,"yyyy-mm-dd")!=f.due)))
            throw(type="Study.Validation",message="Confira os campos, o prazo e a versão da revisão.");
        if (!len(trim(f.evidence)) || (listFind("conferido,ressalva",f.state) && !len(trim(f.owner))))
            throw(type="Study.Validation",message="Registre a evidência e indique o responsável ao concluir.");
        if (f.product!="anual-2026" && f.item!="projeto")
            throw(type="Study.Validation",message="Use a ficha deste estudo para registrar a revisão.");
        var view=revision(f.product,f.edition,f.packageId);
        if (compare(view.scope,f.scope)!=0) throw(type="Study.Conflict",message="A edição mudou. Confira os dados antes de registrar.");
        var note={"scope":view.scope,"item":f.item,"state":f.state,"owner":trim(f.owner),
            "due":f.due,"evidence":trim(f.evidence),"previous":f.expected};
        var params={scope:paramText(view.scope),item:paramText(f.item)};
        transaction {
            queryExecute("SELECT pg_advisory_xact_lock(20261227,hashtext(:scope))",{scope:params.scope},variables.db);
            var previous=queryExecute("SELECT 'v'||id AS vid FROM estudo.auditoria_comercial
                WHERE acao='STUDY_REVIEW' AND entidade='study_control'
                 AND entidade_id=(SELECT id FROM estudo.produtos WHERE codigo='anual-2026')
                 AND detalhes->>'scope'=:scope AND detalhes->>'item'=:item ORDER BY id DESC LIMIT 1",params,variables.db);
            if (compare(f.expected,previous.recordCount?previous.vid[1]:"v0")!=0)
                throw(type="Study.Conflict",message="Outro administrador alterou este registro. Recarregue a central para conferir a versão mais recente.");
            queryExecute("INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
                SELECT :actor,'STUDY_REVIEW','study_control',id,CAST(:note AS jsonb)
                FROM estudo.produtos WHERE codigo='anual-2026' RETURNING id",
                {actor:{value:actor,cfsqltype="cf_sql_bigint"},note:{value:serializeJSON(note),cfsqltype="cf_sql_longvarchar"}},variables.db);
            var result=records(view.scope);
            if (!arrayLen(result)) throw(type="Study.Conflict",message="Produto anual indisponível.");
        }
        return result;
    }
    // A verificação humana de uma edição não se transfere à próxima.
    public string function requireReviewed() {
        var view=revision("anual-2026","","");
        if(view.selected.edicao!=view.index.recente || view.selected.corte!="2026-12-31")
            throw(type="StudyAccess.Validation",message="Aguarde a edição consolidada até 31/12.");
        queryExecute("SELECT pg_advisory_xact_lock(20261227,hashtext(:scope))",{scope:paramText(view.scope)},variables.db);
        var latest={};
        for (var note in records(view.scope)) if (!structKeyExists(latest,note.item)) latest[note.item]=note.state;
        for (var key in ["q01","q02","q03","q04","q05","q06","q07","q08","q09","q10","web","editorial","resumo"]) {
            if (!structKeyExists(latest,key) || !listFind("conferido,ressalva",latest[key]) ||
                (listFind("web,editorial,resumo,q09",key) && latest[key]!="conferido"))
                throw(type="StudyAccess.Validation",message="Conclua a conferência de " & key & " na Central de estudos para a edição " & view.selected.edicao & ".");
        }
        for(var item in assets()) if(item.slug!="tendencias-2027" && (!item.web||!item.pdf ||
            item.edicao!=view.selected.edicao || item.pacote!=view.selected.pacote))
            throw(type="StudyAccess.Validation",message="Atualize a íntegra e o resumo para a edição em aprovação.");
        return view.scope;
    }
}

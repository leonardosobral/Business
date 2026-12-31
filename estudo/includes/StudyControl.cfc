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
    private struct function materialState(required struct view) {
        var releases=new estudo.includes.StudyRelease();
        var assets=releases.assets();
        var signatures={"web":"","editorial":"","resumo":"","tendencias-2027":""};
        var manifest={"reviews":""};
        if (structKeyExists(view.selected,"edicao")) {
            for (var piece in assets) {
                if (view.selected.edicao!=piece.edicao || view.selected.pacote!=piece.pacote) continue;
                signatures[piece.slug]=piece.signature;
                if (piece.slug!="tendencias-2027") manifest[piece.slug]=piece;
            }
            try {
                var web=releases.web(view.scope);
                if (!structIsEmpty(web) && compare(web.cutoff,view.selected.corte)==0) {
                    signatures.web=web.signature;
                    manifest["web"]=web;
                }
            } catch (any unavailable) {
                writeLog(file="estudo",type="error",text="Conferir assinatura da edição web na Central de estudos.");
            }
        }
        return {"assets":assets,"signatures":signatures,"manifest":manifest};
    }
    private void function addBlocker(required struct result,required string id,required string label,required string detail) {
        arrayAppend(result.blockers,{"id":id,"label":label,"detail":detail});
    }
    // A situação operacional não altera nem substitui o histórico. Uma revisão
    // só vale para os bytes e a referência que a equipe viu ao conferir.
    private struct function assessRelease(required struct view,required struct materials,required struct audit) {
        var r={"scope":view.scope,"ready":false,"signature":"","signatures":materials.signatures,
               "approvals":[],"blockers":[],"stale":[]};
        if (!structKeyExists(view.selected,"edicao")) return r;
        var labels={"web":"Leitura interativa","editorial":"Edição ilustrada","resumo":"Resumo gratuito"};
        var latest={};
        for (var note in view.history) {
            if (structKeyExists(latest,note.item)) continue;
            latest[note.item]=note;
            if (structKeyExists(r.signatures,note.item) && listFind("conferido,ressalva",note.state) &&
                (!len(r.signatures[note.item]) || !structKeyExists(note,"signature") || compare(note.signature,r.signatures[note.item]))) {
                note["recordedState"]=note.state;
                note["stale"]=true;
                note.state="revisao";
                arrayAppend(r.stale,note.item);
            }
        }
        var isCurrent=false;
        for (var candidate in view.index.edicoes)
            if (candidate.edicao==view.selected.edicao && candidate.pacote==view.selected.pacote && candidate.edicao==view.index.recente) isCurrent=true;
        if (!isCurrent) addBlocker(r,"edicao","Edição atual","Confira a consolidação mais recente e o último pacote disponível.");
        if (view.selected.corte!="2026-12-31") addBlocker(r,"corte","Fechamento","Aguarde a consolidação de janeiro a 31/12/2026.");
        if (structKeyExists(audit,"missing")) addBlocker(r,"manutencao","Manutenção da base","Consulta indisponível. Confira o notebook.");
        else {
            if (!audit.complete) addBlocker(r,"manutencao","Manutenção da base","Atualize e congele as consultas obrigatórias do corte.");
            if (audit.blocked>0) addBlocker(r,"bloqueios","Regras obrigatórias",audit.blocked & " com bloqueios. Corrija os dados na origem e execute a manutenção.");
            if (!audit.final_cut) addBlocker(r,"periodo","Período em andamento","Repita a manutenção após 31/12.");
            if (!audit.ready && audit.complete && !audit.blocked) addBlocker(r,"manutencao","Manutenção da base","Conclua a verificação técnica.");
        }
        var versions=[];
        for (var key in ["q01","q02","q03","q04","q05","q06","q07","q08","q09","q10","web","editorial","resumo"]) {
            var label=structKeyExists(labels,key)?labels[key]:uCase(key);
            var strict=listFind("web,editorial,resumo,q09",key)>0;
            if (structKeyExists(labels,key) && !len(r.signatures[key])) {
                addBlocker(r,key,label,"A versão está ausente, incompleta ou pertence a outra referência.");
            } else if (arrayFind(r.stale,key)) {
                addBlocker(r,key,label,"A assinatura mudou ou a decisão é anterior ao controle de versões. Confira a peça novamente.");
            } else if (!structKeyExists(latest,key) || !listFind("conferido,ressalva",latest[key].state) ||
                (strict && latest[key].state!="conferido")) {
                addBlocker(r,key,label,strict?"Registre a conferência sem ressalvas.":"Confira a evidência ou registre uma ressalva fundamentada.");
            } else arrayAppend(versions,key & "=" & latest[key].version);
        }
        if (!arrayLen(r.blockers)) {
            materials.manifest.reviews=arrayToList(versions,";");
            r.signature=new estudo.includes.StudyRelease().signature(view.scope,materials.manifest);
            r.ready=true;
        }
        return r;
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
        var materials=materialState(view);
        view["assets"]=materials.assets;
        var audit={"missing":true};
        view["today"]=dateFormat(now(),"yyyy-mm-dd");
        view["partnerReady"]=access.partnerReady();
        try {
            audit=new estudo.includes.StudyMaintenance().summary();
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
            audit={"missing":true};
            view["audit"]={"missing":true,"rules":[]};
        }
        view["readiness"]=assessRelease(view,materials,audit);
        view.readiness.approvals=new estudo.includes.StudyRelease().history();
        return view;
    }
    public array function save(required numeric actor,required struct formData) {
        var f=arguments.formData;
        var access=new estudos.includes.StudyAccess().init();
        access.adminLaunchChecklist(actor);
        for(var field in ["product","edition","packageId","scope","item","state","owner","due","evidence","expected"]) {
            if (!structKeyExists(f,field)||!isSimpleValue(f[field])) throw(type="Study.Validation",message="Preencha os campos da revisão.");
        }
        if (!reFind("^(sub-[0-9]{2}-[0-9]{2}|operacao-(1[89]|2[0-7])|pedido-[1-9][0-9]{0,17}|q0[1-9]|q10|tema-[a-z0-9_]{1,40}|base-[a-z0-9_-]{1,24}|quadro-([1-9]|[1-9][0-9]|1[01][0-9])|editorial|resumo|tendencias-2027|projeto|web|etapa-(0[1-9]|1[0-7])|v(0[1-9]|1[0-7]))$",f.item)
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
            if (listFind("web,editorial,resumo,tendencias-2027",f.item) && listFind("conferido,ressalva",f.state)) {
                var versions=materialState(view).signatures;
                if (!structKeyExists(f,"signature") || !isSimpleValue(f.signature) || !len(versions[f.item]) || compare(f.signature,versions[f.item]))
                    throw(type="Study.Conflict",message="Material ausente, alterado ou de outra edição. Atualize a tela antes de conferir.");
                note["signature"]=versions[f.item];
            }
            queryExecute("INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
                SELECT :actor,'STUDY_REVIEW','study_control',id,CAST(:note AS jsonb)
                FROM estudo.produtos WHERE codigo='anual-2026' RETURNING id",
                {actor:{value:actor,cfsqltype="cf_sql_bigint"},note:{value:serializeJSON(note),cfsqltype="cf_sql_longvarchar"}},variables.db);
            var result=records(view.scope);
            if (!arrayLen(result)) throw(type="Study.Conflict",message="Produto anual indisponível.");
        }
        return result;
    }
    // A prévia de prontidão não aprova a publicação nem altera o cronograma.
    private struct function approval(required boolean saving) {
        var view=revision("anual-2026","","");
        if (saving) queryExecute("SELECT pg_advisory_xact_lock(20261227,hashtext(:scope))",{scope:paramText(view.scope)},variables.db);
        view["history"]=records(view.scope);
        var materials=materialState(view);
        var result=assessRelease(view,materials,new estudo.includes.StudyMaintenance().summary());
        if (!result.ready) {
            if (saving) throw(type="StudyAccess.Validation",message="Há " & arrayLen(result.blockers) &
                " pendências. Confira a lista em Publicações antes de aprovar.");
            return {"scope":"","signature":""};
        }
        return {"scope":view.scope,"signature":result.signature,"manifest":materials.manifest};
    }
    public struct function currentApproval() {
        try {return approval(false);}
        catch (any unavailable) {return {"scope":"","signature":""};}
    }
    public struct function requireApproval() {
        return approval(true);
    }
    public string function requireReviewed() {
        return requireApproval().scope;
    }
}

component output=false {
    // Manifesto das peças fechadas. Os diretórios nunca vêm da URL nem da licença.
    variables.ds={datasource="runner_dba",timeout=15};
    variables.locations={"principal":"/var/lib/runnerhub/business-anual/","dados":"/mnt/linode-dados/runnerhub-business-anual/"};
    variables.names={"editorial":"livro.pdf","resumo":"resumo.pdf","tendencias-2027":"relatorio.pdf"};

    private void function reject() {
        throw(type="Study.Release",message="Esta publicação não está disponível para a sua conta.");
    }
    private string function sha(required binary content) {
        return lCase(binaryEncode(createObject("java","java.security.MessageDigest").getInstance("SHA-256").digest(arguments.content),"hex"));
    }
    private string function stamp(required string value) {
        return lCase(hash(arguments.value,"SHA-256","utf-8"));
    }
    private string function checksum(required string path) {
        if (!fileExists(path) || getFileInfo(path).size==0) return "";
        return sha(fileReadBinary(path));
    }
    private boolean function validScope(required string scope) {
        return reFind("^anual-2026/[1-9][0-9]{0,14}/[1-9][0-9]?$",arguments.scope)>0;
    }
    private string function resource(required string scope,required string slug,required string location,required string format) {
        if (!validScope(scope) || !structKeyExists(variables.locations,location) ||
            !structKeyExists(variables.names,slug) || !listFind("web,pdf",format)) reject();
        return variables.locations[location] & slug & "/" & listGetAt(scope,2,"/") & "-" & listLast(scope,"/") & "/" &
            (format=="pdf"?variables.names[slug]:"index.html");
    }
    private string function pieceSignature(required string scope,required struct item) {
        return stamp("piece-v1|" & scope & "|" & item.slug & "|" & item.location & "|" & item.webHash & "|" & item.pdfHash);
    }
    public array function assets() {
        var results=[];
        for (var slug in ["editorial","resumo","tendencias-2027"]) {
            var item={"slug":slug,"web":false,"pdf":false,"edicao":0,"pacote":0,"location":"","webHash":"","pdfHash":"","signature":""};
            for (var format in ["web","pdf"]) {
                var template=expandPath("/estudo/anual/" & slug & "/" & (format=="web"?"index.cfm":"pdf.cfm"));
                if (!fileExists(template)) continue;
                var matches=reMatch('/(var/lib/runnerhub/business-anual|mnt/linode-dados/runnerhub-business-anual)/' & slug & '/[0-9]+-[0-9]+/[a-z0-9-]+\.(pdf|html)',fileRead(template,"utf-8"));
                if (arrayLen(matches)!=1) continue;
                var path=matches[1];
                var ident=listLast(getDirectoryFromPath(path),"/");
                var scope="anual-2026/" & replace(ident,"-","/");
                var storage=left(path,5)=="/var/"?"principal":"dados";
                if (!validScope(scope) || compare(path,resource(scope,slug,storage,format))) continue;
                if (item.edicao && (item.edicao!=val(listFirst(ident,"-")) || item.pacote!=val(listLast(ident,"-")) || item.location!=storage)) continue;
                var digest=checksum(path);
                if (!len(digest)) continue;
                item.edicao=val(listFirst(ident,"-"));
                item.pacote=val(listLast(ident,"-"));
                item.location=storage;
                item[format]=true;
                item[format & "Hash"]=digest;
                if (item.web && item.pdf) item.signature=pieceSignature(scope,item);
            }
            arrayAppend(results,item);
        }
        return results;
    }

    // Apenas indicadores nacionais numéricos. Nunca transferir o JSON completo
    // do notebook, registros de revisão, dados individuais ou códigos internos.
    private struct function snapshot(required string scope) {
        if (!validScope(scope)) reject();
        var q=queryExecute("WITH fixed AS MATERIALIZED (
                SELECT r.result->'rows'->0->'payload' AS doc
                FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
                WHERE r.id=:edition AND c.source_key='bqc-2026-anual-output'
                  AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=1
            )
            SELECT encode(sha256(convert_to(doc::text,'UTF8')),'hex') AS checksum,
                   doc->'meta'->>'corte' AS cutoff,
                   (doc->'meta'->'anual_r2'->'pares'->'calendario')::text AS calendar,
                   (doc->'meta'->'anual_r2'->'pares'->'coorte_pareada')::text AS matched
            FROM fixed WHERE doc->'meta'->>'ano'='2026'
              AND doc->'meta'->'edicao_trabalho'->>'edicao'='anual-2026'",
            {edition:{value:listGetAt(scope,2,"/"),cfsqltype:"cf_sql_bigint"}},variables.ds);
        if (q.recordCount!=1) reject();
        var cal=deserializeJSON(q.calendar[1]);
        var matched=deserializeJSON(q.matched[1]);
        var values=[];
        for (var year in ["2025","2026"]) {
            var row={"ano":val(year)};
            for (var key in ["cadastradas","com_coleta","com_concluintes","participacoes"]) row[key]=cal[year][key];
            row["pares"]=matched.pares;
            row["chegadas_nos_pares"]=matched["concluintes_" & year];
            for (var field in row) if (!reFind("^[0-9]{1,14}$",toString(row[field]))) reject();
            if (structCount(row)!=7) reject();
            arrayAppend(values,row);
        }
        return {"checksum":q.checksum[1],"cutoff":q.cutoff[1],"values":values};
    }
    public struct function web(required string scope) {
        if (!validScope(scope)) return {};
        var path=variables.locations.principal & listGetAt(scope,2,"/") & "-v" & listLast(scope,"/") & ".json";
        var digest=checksum(path);
        if (!len(digest)) return {};
        var source=snapshot(scope);
        return {"signature":stamp("web-v1|" & scope & "|" & source.checksum & "|" & digest),
            "frozen":source.checksum,"packageHash":digest,"cutoff":source.cutoff};
    }
    public string function signature(required string scope,required struct manifest) {
        return stamp("annual-v1|" & scope & "|" & manifest.web.signature & "|" &
            manifest.editorial.signature & "|" & manifest.resumo.signature & "|" & manifest.reviews);
    }
    public array function history() {
        var q=queryExecute("SELECT a.id::text AS id,
                coalesce(nullif(a.detalhes->>'reviewed_scope',''),prev.detalhes->>'reviewed_scope','') AS scope,
                coalesce(nullif(a.detalhes->>'signature',''),prev.detalhes->>'signature','') AS signature,a.detalhes->>'step' AS step,
                (a.detalhes->>'completed')::boolean AS completed,coalesce(u.name,'Administrador') AS author,
                to_char(a.criado_em AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS changed
            FROM estudo.auditoria_comercial a JOIN estudo.produtos p ON p.id=a.entidade_id
            LEFT JOIN public.tb_usuarios u ON u.id=a.ator_id
            LEFT JOIN estudo.auditoria_comercial prev ON a.detalhes->>'completed'='false'
              AND a.detalhes->>'previous_version'=prev.id::text AND prev.acao=a.acao
              AND prev.entidade=a.entidade AND prev.entidade_id=a.entidade_id
              AND prev.detalhes->>'step'=a.detalhes->>'step'
            WHERE a.entidade='launch_checklist' AND a.acao='LAUNCH_STEP_VALIDATION'
              AND p.codigo='anual-2026' AND a.detalhes->>'step' IN ('aprovacao-anual','antecipacao-anual','abertura-anual')
            ORDER BY a.id DESC",{},variables.ds);
        var results=[];
        for (var row in q) arrayAppend(results,{"id":row.id,"scope":row.scope,"signature":row.signature,
            "step":row.step,"completed":row.completed?true:false,"author":row.author,"changed":row.changed});
        return results;
    }

    // A aprovação é imutável e não substitui a autorização nominal. Leituras
    // históricas conservam o diretório aprovado, nunca a edição automática.
    private struct function approved(required string id,required struct grant) {
        if (!validScope(grant.scope) || !reFind("^[0-9a-f]{64}$",grant.signature)) reject();
        var q=queryExecute("SELECT (a.detalhes->'manifest')::text AS snapshot
            FROM estudo.publicacoes_licenciaveis p
            JOIN estudo.auditoria_comercial a ON a.id=p.id
            WHERE p.id=:id AND p.escopo=:scope AND p.assinatura=:signature
              AND jsonb_typeof(a.detalhes->'manifest')='object'",
            {id:{value:id,cfsqltype:"cf_sql_bigint"},scope:{value:grant.scope,cfsqltype:"cf_sql_varchar"},
                signature:{value:grant.signature,cfsqltype:"cf_sql_varchar"}}, variables.ds);
        if (q.recordCount!=1) reject();
        var m=deserializeJSON(q.snapshot[1]);
        if (compare(signature(grant.scope,m),grant.signature) || m.web.cutoff!="2026-12-31" ||
            compare(m.web.signature,stamp("web-v1|" & grant.scope & "|" & m.web.frozen & "|" & m.web.packageHash))) reject();
        return m;
    }

    private struct function exportData(required string scope,required struct web,required string format) {
        var data=snapshot(scope);
        if (compare(data.checksum,web.frozen) || data.cutoff!="2026-12-31") reject();
        var doc={"edicao":listGetAt(scope,2,"/"),"pacote":listLast(scope,"/"),"corte":data.cutoff,"indicadores":data.values};
        if (format=="dados") return {"type":"application/json; charset=utf-8","content":charsetDecode(serializeJSON(doc),"UTF-8")};
        var sep=chr(13)&chr(10);
        var csv=chr(65279) & "Edição;Pacote;Corte;Ano;Provas cadastradas;Provas com coleta;Provas com concluintes;Chegadas;Pares;Chegadas nas provas comparáveis" & sep;
        for (var row in data.values)
            csv &= arrayToList([doc.edicao,doc.pacote,doc.corte,row.ano,row.cadastradas,row.com_coleta,row.com_concluintes,
                row.participacoes,row.pares,row.chegadas_nos_pares],";") & sep;
        return {"type":"text/csv; charset=utf-8","content":charsetDecode(csv,"UTF-8"),"name":"Indicadores-" & doc.edicao & "-" & doc.pacote & ".csv"};
    }
    private binary function authorizedHtml(required binary bytes, required struct grant, required string id) {
        var html=charsetEncode(bytes,"UTF-8");
        // O gerador para impressão permite links ao rascunho do administrador.
        // O leitor comercial usa o HTML hospedado, nunca o arquivo offline com PDF incorporado.
        if (findNoCase("data:application/pdf",html) || !find('id="rr-index"',html) || !find('id="leitura"',html)) reject();
        var urlBase="/estudos/entrega/?id=" & id & "&amp;formato=";
        var menu='<p><a href="/estudos/?interesse=anual##biblioteca">← Meus estudos</a></p>';
        if (grant.kind=="FULL" && grant.canExport)
            menu &= '<p><a href="' & urlBase & 'export">Indicadores nacionais · CSV ↓</a> <a href="' & urlBase & 'dados" download="indicadores.json">JSON ↓</a></p>';
        html=replace(html,'<nav aria-label="Sumário do estudo">',menu & '<nav aria-label="Sumário do estudo">',"one");
        if (grant.canPdf) html=replace(html,'href="pdf.cfm?ano=2026"','href="' & urlBase & 'pdf"',"all");
        else html=reReplaceNoCase(html,'<a href="pdf\.cfm\?ano=2026"[^>]*>[\s\S]*?</a>',"","all");
        html=reReplaceNoCase(html,'href="(?:https://business\.roadrunners\.run)?/estudo/anual/[^"]*"','aria-disabled="true" title="Referência da edição impressa" style="cursor:text"',"all");
        if (findNoCase("pdf.cfm",html) || findNoCase("/estudo/anual/",html)) reject();
        return charsetDecode(html,"UTF-8");
    }
    // A coleta de uso mede pedidos atendidos, sem inferir leitura ou download
    // concluído. Uma falha de registro não impede uma entrega autorizada.
    private void function trackDelivery(required numeric actor,required string id,required struct grant,required string format) {
        try {
            queryExecute("INSERT INTO estudo.auditoria_comercial (ator_id,acao,entidade,entidade_id,detalhes)
                VALUES (:actor,'STUDY_DELIVERY','study_delivery',:id,CAST(:note AS jsonb))",
                {actor:{value:actor,cfsqltype:"cf_sql_bigint"},id:{value:id,cfsqltype:"cf_sql_bigint"},
                 note:{value:serializeJSON({"formato":format,"tipo":grant.kind,"scope":grant.scope}),cfsqltype:"cf_sql_varchar"}},
                {datasource:"runner_dba",timeout:3});
        } catch (any auditFailure) {
            writeLog(file="estudo",type="warning",text="Entrega autorizada sem registro de uso.");
        }
    }
    private struct function filePacket(required struct grant,required struct manifest,required string id,required string format) {
        var slug=grant.kind=="PRESS"?"resumo":"editorial";
        var item=manifest[slug];
        if (compare(item.slug,slug) || compare(pieceSignature(grant.scope,item),item.signature)) reject();
        var path=resource(grant.scope,slug,item.location,format);
        if (!fileExists(path)) reject();
        var bytes=fileReadBinary(path);
        // Não reabrir o caminho para enviar o arquivo. Conferir os próprios bytes entregues.
        if (compare(sha(bytes),item[format & "Hash"])) reject();
        if (format=="pdf") return {"type":"application/pdf","name":"Brasil-2026-" & slug & "-" & id & ".pdf","content":bytes};
        return {"type":"text/html; charset=utf-8","content":authorizedHtml(bytes,grant,id)};
    }
    public struct function delivery(required numeric actor,required string id,required string format) {
        if (actor<=0 || !reFind("^[1-9][0-9]{0,17}$",id) || !listFind("web,pdf,export,dados",format)) reject();
        var permission=format=="dados"?"export":format;
        var grant=new estudos.includes.StudyLicensing().authorize(actor,id,permission);
        if (!listFind("FULL,PRESS",grant.kind) || (permission=="pdf" && !grant.canPdf) ||
            (permission=="export" && (grant.kind!="FULL" || !grant.canExport))) reject();
        var manifest=approved(id,grant);
        var packet=permission=="export"?exportData(grant.scope,manifest.web,format):filePacket(grant,manifest,id,format);
        trackDelivery(actor,id,grant,format);
        return packet;
    }
}

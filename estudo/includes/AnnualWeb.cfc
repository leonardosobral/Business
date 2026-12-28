component output=false {
    // Mesmo diretório privado em todos os processos do leitor. Não expor arquivos por HTTP.
    variables.root="/var/lib/runnerhub/business-anual/";
    variables.ds={datasource="runner_dba",timeout=12};
    variables.annualSQL="
        SELECT r.id,r.frozen_at FROM estudo.notebook_cells c JOIN estudo.notebook_runs r ON r.cell_id=c.id
        WHERE c.source_key='bqc-2026-anual-output' AND NOT c.archived AND r.frozen
          AND r.status='ok' AND NOT r.truncated AND r.row_count=1
          AND r.result->'columns'='[""payload""]'::jsonb AND jsonb_array_length(r.result->'rows')=1";

    private string function pathFor(required numeric id) {
        var key=toString(arguments.id);
        check(reFind("^[1-9][0-9]{0,17}$",key)==1,"Identificador de edição inválido.");
        return variables.root & key & "-v11";
    }

    // Conservar as edições completas das etapas anteriores enquanto a nova está em preparação.
    private string function readyFile(required numeric id) {
        var path=pathFor(id);
        if (fileExists(path & ".json")) return path & ".json";
        var previous=variables.root & toString(id) & "-v10.json";
        if (fileExists(previous)) return previous;
        previous=variables.root & toString(id) & "-v9.json";
        if (fileExists(previous)) return previous;
        previous=variables.root & toString(id) & "-v8.json";
        if (fileExists(previous)) return previous;
        previous=variables.root & toString(id) & "-v7.json";
        if (fileExists(previous)) return previous;
        previous=variables.root & toString(id) & "-v6.json";
        if (fileExists(previous)) return previous;
        return variables.root & toString(id) & "-v5.json";
    }

    private query function editions() {
        return queryExecute(variables.annualSQL & " ORDER BY r.frozen_at DESC,r.id DESC",{},variables.ds);
    }

    private string function content(required numeric id) {
        var q=queryExecute("SELECT (r.result->'rows'->0->'payload')::text AS document
            FROM estudo.notebook_runs r JOIN (" & variables.annualSQL & ") a ON a.id=r.id
            WHERE r.id=CAST(:id AS bigint)",{id=arguments.id},variables.ds);
        check(q.recordCount==1,"Edição congelada indisponível.");
        return q.document[1];
    }

    private void function writeAtomically(required string path,required string text) {
        var temp=path & "." & createUUID();
        try {
            fileWrite(temp,arguments.text,"utf-8");
            fileSetAccessMode(temp,"600");
            check(createObject("java","java.io.File").init(temp).renameTo(createObject("java","java.io.File").init(path)),
                "Não foi possível concluir a preparação do anual.");
        } finally {
            if (fileExists(temp)) fileDelete(temp);
        }
    }

    // As execuções congeladas são imutáveis. O arquivo e o resultado do notebook
    // são selecionados pelo mesmo identificador, inclusive durante trocas simultâneas.
    // O catálogo considera apenas execuções congeladas do anual com complemento
    // privado. A versão 3 é de consulta histórica e não vira fallback da fila.
    private string function archivePath(required numeric id) {
        var path=readyFile(id);
        if (fileExists(path)) return path;
        path=variables.root & toString(id) & "-v4.json";
        if (fileExists(path)) return path;
        return variables.root & toString(id) & "-v3.json";
    }

    private numeric function fileVersion(required string path) {
        return val(listLast(listFirst(listLast(path,"/"),"."),"v"));
    }

    // Conferência Q01/Q08. A saída consolidada traz a série de mapeamento
    // de 2026. Recuperar as duas janelas da mesma execução congelada, sem
    // reclassificar links e situações a partir de cadastros editados depois.
    private struct function coverage(required numeric id) {
        var q=queryExecute("WITH ref AS MATERIALIZED (
            SELECT r.result->'rows'->0->'payload'->'meta'->'mapeamento' AS m
            FROM estudo.notebook_runs r WHERE r.id=CAST(:id AS bigint)
        ), source AS (
            SELECT r.id,r.result->'rows'->0->'payload' AS doc
            FROM ref JOIN estudo.notebook_runs r ON r.id=CASE WHEN ref.m->>'execucao' ~ '^[1-9][0-9]{0,17}$' THEN CAST(ref.m->>'execucao' AS bigint) END
                AND r.cell_id::text=ref.m->>'celula' AND r.cell_version::text=ref.m->>'revisao'
            WHERE r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=1
              AND r.result->'rows'->0->'payload'->>'corte_2026'=ref.m->>'corte'
        )
        SELECT jsonb_build_object('execucao',id,'corte',doc->'corte_2026',
            'linhas',(SELECT jsonb_agg(jsonb_build_object('ano',v->'ano','categoria',v->'categoria',
                'contagem',v->'contagem','denominador',v->'denominador'))
              FROM jsonb_array_elements(doc->'linhas') v))::text AS dados
        FROM source WHERE jsonb_typeof(doc->'linhas')='array'",
            {id=arguments.id},variables.ds);
        return q.recordCount ? deserializeJSON(q.dados[1]) : {};
    }

    private array function catalog() {
        var items=[];
        var q=queryExecute("WITH annual AS MATERIALIZED (
            SELECT a.id,a.frozen_at,r.result->'rows'->0->'payload'->'meta' m
            FROM (" & variables.annualSQL & ") a JOIN estudo.notebook_runs r ON r.id=a.id
        )
        SELECT id,jsonb_build_object(
           'edicao',id,'data',to_char(frozen_at AT TIME ZONE 'America/Sao_Paulo','YYYY-MM-DD'),
           'corte',m->'corte','mapa',m->'anual_r2'->'pares_execucao',
           'pares',m->'anual_r2'->'pares'->'coorte_pareada'->'pares',
           'base',m->'anual_r2'->'pares'->'calendario'->'2026',
           'idade',m->'idades_anual'->'execucao','maratonas',m->'maratonas'->'execucao',
           'entrada',m->'inscricoes'->'execucao','geral',m->'inscricoes_geral'->'execucao',
           'correcao',m->'r09'->'excluidos','provas',m->'r09'->'provas',
           'nota',m->'edicao_trabalho'->'aviso')::text resumo
        FROM annual WHERE m->>'ano'='2026' AND m->'edicao_trabalho'->>'edicao'='anual-2026'
          AND m->'anual_r2'->'pares'->'calendario'->'2026' IS NOT NULL
        ORDER BY frozen_at DESC,id DESC",{},variables.ds);
        for (var row in q) {
            var path=archivePath(row.id);
            if (!fileExists(path)) continue;
            var item=deserializeJSON(row.resumo);
            item["pacote"]=fileVersion(path);
            arrayAppend(items,item);
        }
        return items;
    }

    // O índice da central reutiliza o catálogo do leitor, sem montar o JSON completo.
    public struct function controlIndex() {
        var list = catalog();
        var runs = editions();
        var pending = runs.recordCount ? runs.id[1] : 0;
        var current = 0;
        for (var item in list) {
            if (!current && fileExists(readyFile(item.edicao))) current=item.edicao;
            // O pacote de cada anotação deve continuar acessível após um
            // novo empacotamento da mesma execução congelada.
            item["pacotes"]=[];
            for (var v=item.pacote; v>=3; v--) {
                if (fileExists(variables.root & item.edicao & "-v" & v & ".json")) arrayAppend(item.pacotes,v);
            }
        }
        return {"edicoes":list,"recente":pending,"edicao":current};
    }

    public string function read(string edition="",boolean includeCatalog=false,string packageVersion="") {
        var fixed=len(edition)>0;
        check(!fixed || reFind("^[1-9][0-9]{0,14}$",edition),"Edição inválida.");
        check(!len(packageVersion) || (fixed && reFind("^[1-9][0-9]?$",packageVersion)),"Versão inválida.");
        var listed=editions();
        if (!listed.recordCount) throw(type="Study.Missing",message="Congele uma edição anual.");
        var latest=listed.id[1];
        var state="pronta";
        if (!fixed && !fileExists(readyFile(latest))) {
            // Também cobre consolidações feitas por scripts e tarefas interrompidas.
            schedule(latest);
            state=fileExists(pathFor(latest)&".revisar") ? "revisar" : "preparando";
        }
        for (var i=1;i<=listed.recordCount;i++) {
            var id=listed.id[i];
            // Nunca substituir silenciosamente uma referência fixada pela edição atual.
            if (fixed && compare(toString(id),edition)) continue;
            var path=fixed ? archivePath(id) : readyFile(id);
            if (len(packageVersion)) {
                if (val(packageVersion)>fileVersion(path) || val(packageVersion)<3) continue;
                path=variables.root & toString(id) & "-v" & packageVersion & ".json";
            }
            if (!fileExists(path)) continue;
            try {
                var raw=trim(fileRead(path,"utf-8"));
                var extra=deserializeJSON(raw);
                var version=fileVersion(path);
                check((version<11 || (extra.territorio.historico.edicao==id &&
                    extra.territorio.historico.corte==extra.territorio.corte &&
                    extra.territorio.historico.pareamento==extra.panorama_crescimento.pareamento &&
                    arrayLen(extra.territorio.historico.anteriores)>0 &&
                    arrayLen(extra.territorio.historico.recentes)==arrayLen(extra.territorio.eventos) &&
                    arrayLen(extra.territorio.historico.revisao)==2 && isDate(extra.territorio.historico.apurado) &&
                    isArray(extra.territorio.historico.painel) && isArray(extra.territorio.historico.vinculados))) &&
                    (version<10 || (extra.territorio.mercado.edicao==id &&
                    extra.territorio.mercado.corte==extra.territorio.corte &&
                    extra.territorio.mercado.pareamento==extra.panorama_crescimento.pareamento &&
                    isArray(extra.territorio.mercado.circuitos) &&
                    arrayLen(extra.territorio.mercado.linhas)==arrayLen(extra.territorio.eventos))) &&
                    (version<9 || (isArray(extra.panorama_perfil.publicos) &&
                    arrayLen(extra.panorama_perfil.publicos)>0)) &&
                    (version<8 || (isArray(extra.territorio.comparador) &&
                    arrayLen(extra.territorio.comparador)>0)) &&
                    (version<7 || (isArray(extra.panorama_crescimento.escopo) &&
                    arrayLen(extra.panorama_crescimento.escopo)>0)) &&
                    (version<6 || (isArray(extra.panorama_perfil.mulheres.linhas) &&
                    isArray(extra.panorama_perfil.mulheres.regras))) && extra.panorama_crescimento.edicao==id && extra.maratonas_panorama.edicao==id &&
                    extra.panorama_perfil.edicao==id && extra.territorio.edicao==id &&
                    (version<4 || isArray(extra.panorama_perfil.dupla.linhas)) &&
                    (version<5 || (isArray(extra.panorama_perfil.meias.perfis) && isArray(extra.panorama_perfil.meias.provas))) &&
                    extra.precos_anual.disponivel && extra.precos_anual.edicao==id && extra.comportamento_anual.edicao==id &&
                    extra.precos_anual.corte==extra.territorio.corte && extra.comportamento_anual.corte==extra.territorio.corte &&
                    extra.territorio.corte==extra.panorama_perfil.corte && arrayLen(extra.territorio.eventos)>0,"Identificação de edição incompatível.");
            } catch (any invalid) {
                state="revisar";
                writeLog(file="estudo",type="error",text="Anual " & id & ". Conferir o arquivo de complementos.");
                continue;
            }
            var info={"edicao":id,"recente":latest,"estado":fixed ? "fixada" : (id==latest ? "pronta" : state)};
            if (includeCatalog) {
                info["pacote"]=version;
                info["edicoes"]=catalog();
                info["cobertura"]=coverage(id);
                var valid=false;
                for (var entry in info.edicoes) {
                    if (entry.edicao!=id) continue;
                    valid=entry.corte==extra.territorio.corte && entry.mapa==extra.panorama_crescimento.pareamento;
                    break;
                }
                check(valid,"Referência do catálogo incompatível com a edição.");
            }
            return '{"anual_publicacao":' & serializeJSON(info) & ',' & mid(raw,2,len(raw)-2) & ',' & removeChars(trim(content(id)),1,1);
        }
        throw(type="Study.Missing",message="Aguardando uma edição anual completa.");
    }

    private boolean function recent(required string path,required numeric seconds) {
        return fileExists(path) && dateDiff("s",getFileInfo(path).lastModified,now())<seconds;
    }

    public void function schedule(required numeric runId) {
        try {
            var path=pathFor(arguments.runId);
            if (fileExists(path&".json") || recent(path&".preparando",1200) || recent(path&".revisar",21600)) return;
            var job=createUUID();
            lock name="bqc-anual-#arguments.runId#" type="exclusive" timeout=4 {
                if (fileExists(path&".json") || recent(path&".preparando",1200) || recent(path&".revisar",21600)) return;
                var listed=editions();
                if (!listed.recordCount || listed.id[1]!=arguments.runId) return;
                writeAtomically(path&".preparando",job);
                if (fileExists(path&".revisar")) fileDelete(path&".revisar");
            }
            thread action="run" name="anual_#replace(job,'-','','all')#" runId=arguments.runId ticket=job {
                setting requesttimeout=900;
                new estudo.includes.AnnualWeb().process(attributes.runId,attributes.ticket);
            }
        } catch (any e) {
            writeLog(file="estudo",type="error",text="Anual " & arguments.runId & ". Falha ao agendar. " & left(e.message,200));
        }
    }

    private void function check(required boolean ok,required string message) {
        if (!arguments.ok) throw(type="Study.Validation",message=arguments.message);
    }

    private string function source(required numeric id,required numeric cellId) {
        var q=queryExecute("
            SELECT r.sql_text FROM estudo.notebook_runs r
            JOIN estudo.notebook_cells c ON c.id=r.cell_id JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id
            WHERE r.id=CAST(:id AS bigint) AND (CAST(:cell AS bigint)=0 OR r.cell_id=CAST(:expected AS bigint))
              AND n.caderno_id=6 AND r.status='ok' AND r.frozen AND NOT r.truncated AND r.row_count>0",
            {id=arguments.id,cell=arguments.cellId,expected=arguments.cellId},variables.ds);
        check(q.recordCount==1,"Fonte anual indisponível ou sem congelamento.");
        return new estudo.includes.SqlReadGuard().validate(q.sql_text[1]);
    }

    private void function validateAnnual(required struct annual) {
        var m=annual.meta;
        var pair=m.anual_r2.pares;
        var periods=annual.comparativo;
        check(m.ano==2026 && m.edicao_trabalho.edicao=="anual-2026" && m.anual_r2.corte==m.corte &&
              reFind("^2026-12-(0[1-9]|[12][0-9]|3[01])$",m.corte) && pair.corte==m.corte &&
              pair.referencia==("2025" & right(m.corte,6)) && m.idades_anual.corte==m.corte &&
              m.maratonas.corte==m.corte && m.maratonas_cadastro.corte==m.corte &&
              m.inscricoes.fim==m.corte && m.inscricoes_geral.fim==m.corte &&
              m.inscricoes.inicio==m.periodo_inicio && m.inscricoes_geral.inicio==m.periodo_inicio &&
              arrayLen(periods.mensais)==12 && arrayLen(periods.provas.mensais)==12 &&
              isArray(annual.series) && arrayLen(annual.series)>0 && arrayLen(annual.comparacoes)>0 &&
              structKeyExists(annual,"totais_atuais"),"Cortes ou séries anuais incompatíveis.");
        // Evita que um congelamento parcial suprima quadros de outros capítulos
        // ou sobreponha os complementos preparados para esta edição.
        for (var key in ["anual_publicacao","panorama_crescimento","panorama_perfil","maratonas_panorama","territorio","precos_anual","comportamento_anual"])
            check(!structKeyExists(annual,key),"A saída anual contém uma chave reservada pelo leitor.");
        var series={};
        for (var item in annual.series) {
            check(!structKeyExists(series,item.id),"Série duplicada na edição anual.");
            series[item.id]=true;
        }
        var listed=editions();
        for (var k=1;k<=listed.recordCount;k++) {
            if (!fileExists(readyFile(listed.id[k]))) continue;
            var previous=deserializeJSON(content(listed.id[k]));
            for (item in previous.series)
                check(structKeyExists(series,item.id),"A edição anual perdeu uma série da versão anterior.");
            break;
        }
        for (var y in [2025,2026]) {
            var v=0;
            var n=0;
            for (var i=1;i<=12;i++) {
                var month=periods.mensais[i];
                var races=periods.provas.mensais[i];
                check(month.mes==i && races.mes==i && month.parcial==(i==12 && m.corte!="2026-12-31") &&
                  races.parcial==month.parcial,"Conferir o corte mensal do calendário.");
                v+=month["resultados_" & y];
                n+=races["elegiveis_" & y];
            }
            check(v==pair.totais[y] && v==periods.meses_completos["resultados_"&y] &&
                  n==pair.calendario[y].com_concluintes && n==periods.provas.meses_completos["elegiveis_"&y],
                  "A soma dos meses diverge do calendário.");
        }
    }

    // Executar dentro de uma única transação de leitura. Os dados de 2025 e 2026
    // compartilham o mesmo retrato. Os resultados originais não são regravados.
    public string function build(required numeric runId,required struct annual,struct previousProfile={}) {
        validateAnnual(annual);
        var meta=annual.meta;
        var pairSql=source(meta.anual_r2.pares_execucao,0);
        var ageSql=source(meta.idades_anual.execucao,meta.idades_anual.celula);
        var raceSql=source(meta.maratonas.execucao,meta.maratonas.celula);
        var priceSql=source(meta.inscricoes.execucao,meta.inscricoes.celula);
        var generalSql=source(meta.inscricoes_geral.execucao,meta.inscricoes_geral.celula);
        var snapshot=new estudo.includes.AnnualGrowth().build(runId,meta,pairSql);
        var growth=snapshot.data;
        var mar=new estudo.includes.AnnualMarathon().build(meta,growth,snapshot.events,raceSql,ageSql);
        var profile=new estudo.includes.AnnualProfile();
        var details={};
        var territory=new estudo.includes.AnnualTerritory();
        var geo={};
        if (structKeyExists(previousProfile,"territorio") && structKeyExists(previousProfile.territorio,"comparador")
            && structKeyExists(previousProfile.panorama_perfil,"publicos")
            && structKeyExists(previousProfile.panorama_perfil,"dupla")
            && structKeyExists(previousProfile.panorama_perfil,"meias")
            && structKeyExists(previousProfile.panorama_perfil,"mulheres")) {
            details=previousProfile.panorama_perfil;
            geo=previousProfile.territorio;
            geo["edicao"]=growth.edicao;
            details["edicao"]=growth.edicao;
            profile.refreshWomen(details,growth);
            profile.validate(annual,growth,details);
        } else {
            details=profile.build(annual,growth,snapshot.events,pairSql,ageSql);
            geo=territory.build(growth.edicao,annual.meta.corte,snapshot.events);
        }
        profile.validateAudiences(details,growth,snapshot.events);
        profile.refreshHalves(details,snapshot.events,pairSql);
        territory.validate(geo,annual,growth,details);
        // Os vínculos cadastrais podem mudar sem nova execução do mapa.
        geo["mercado"]=new estudo.includes.AnnualMarket().build(geo,growth.pareamento,pairSql);
        // O acervo de 2023/24 pode receber correções mesmo sem mudança de mapa.
        geo["historico"]=new estudo.includes.AnnualHistory().build(geo,growth,snapshot.events,pairSql);
        // As associações de resultados e as ofertas podem mudar mesmo com o
        // mesmo mapa de provas. Recalcular ambas em toda nova consolidação.
        var prices=new estudo.includes.AnnualPrices().build(annual,growth,snapshot.events,priceSql,generalSql);
        check(prices.disponivel,"Os preços e as ofertas não conferem com as referências congeladas da edição.");
        var behavior=new estudo.includes.AnnualBehavior().build(annual,growth,snapshot.events,pairSql,ageSql,details);
        check(prices.edicao==runId && behavior.edicao==runId && prices.corte==meta.corte && behavior.corte==meta.corte,
            "Identificador ou corte divergente nos dados de inscrições e frequência.");
        return '{"panorama_crescimento":' & serializeJSON(growth) & ',"panorama_perfil":' & serializeJSON(details) &
            ',"precos_anual":' & serializeJSON(prices) & ',"comportamento_anual":' & serializeJSON(behavior) &
            ',"territorio":' & serializeJSON(geo) & ',"maratonas_panorama":' & mar & '}';
    }

    // Só reaproveitar um perfil quando corte, execução de idades e mapa congelado
    // coincidirem. Revisões em qualquer fonte obrigam uma nova apuração.
    private struct function previousProfile(required struct meta) {
        var q=queryExecute("SELECT a.id FROM (" & variables.annualSQL & ") a
            JOIN estudo.notebook_runs r ON r.id=a.id
            WHERE r.result->'rows'->0->'payload'->'meta'->'anual_r2'->>'pares_execucao'=CAST(:pairs AS text)
            AND r.result->'rows'->0->'payload'->'meta'->'idades_anual'->>'execucao'=CAST(:ages AS text)
            AND r.result->'rows'->0->'payload'->'meta'->>'corte'=CAST(:cut AS text)
            ORDER BY a.frozen_at DESC,a.id DESC",
            {pairs=toString(meta.anual_r2.pares_execucao),ages=toString(meta.idades_anual.execucao),cut=meta.corte},variables.ds);
        for (var i=1;i<=q.recordCount;i++) {
            var file=pathFor(q.id[i])&".json";
            if (fileExists(file)) {
                var previous=deserializeJSON(fileRead(file,"utf-8"));
                if (previous.panorama_perfil.edicao==q.id[i] && previous.territorio.edicao==q.id[i])
                    return previous;
            }
        }
        return {};
    }

    public void function process(required numeric runId,required string ticket) {
        var path=pathFor(arguments.runId);
        var job=path&".preparando";
        if (!fileExists(job) || compare(trim(fileRead(job,"utf-8")),ticket)) return;
        var result="";
        try {
            var annual=deserializeJSON(content(runId));
            var previous=previousProfile(annual.meta);
            transaction isolation="repeatable_read" {
                queryExecute("SET TRANSACTION READ ONLY",{},variables.ds);
                queryExecute("SET LOCAL ROLE estudo_reader",{},variables.ds);
                queryExecute("SET LOCAL search_path=pg_catalog,public",{},variables.ds);
                queryExecute("SET LOCAL standard_conforming_strings=on",{},variables.ds);
                queryExecute("SET LOCAL lock_timeout='2s'",{},variables.ds);
                queryExecute("SET LOCAL statement_timeout='265s'",{},variables.ds);
                result=build(runId,annual,previous);
            }
            check(isJSON(result),"Arquivo de publicação inválido.");
            lock name="bqc-anual-#arguments.runId#" type="exclusive" timeout=4 {
                if (fileExists(job) && !compare(trim(fileRead(job,"utf-8")),ticket) && !fileExists(path&".json")) {
                    writeAtomically(path&".json",result);
                    fileDelete(job);
                }
            }
        } catch (any e) {
            writeLog(file="estudo",type="error",text="Anual " & runId & ". Edição preservada. " & left(e.message,250));
            lock name="bqc-anual-#arguments.runId#" type="exclusive" timeout=4 {
                if (fileExists(job) && !compare(trim(fileRead(job,"utf-8")),ticket)) {
                    writeAtomically(path&".revisar",ticket);
                    fileDelete(job);
                }
            }
        }
    }
}

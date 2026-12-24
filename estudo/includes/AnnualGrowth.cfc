component output=false {
    // A consulta de pares já contém as correções do calendário e o mapa da edição.
    // Só usar numa transação de leitura com o papel estudo_reader.
    // Mapas com milhares de pares podem levar o início das CTEs além de
    // 64 KiB. Usar o mesmo leitor de posições em todos os cálculos anuais.
    public numeric function sqlPosition(required string sql,required string expression,numeric start=1) {
        var matcher=createObject("java","java.util.regex.Pattern").compile("(?i)" & expression).matcher(sql);
        return matcher.find(javaCast("int",max(0,start-1))) ? matcher.start()+1 : 0;
    }

    public string function mapSource(required string sql) {
        var posMap=sqlPosition(sql,"\bmapa\s+AS\s*\(");
        var start=sqlPosition(sql,"\bjanela\s+AS\s+",posMap);
        check(posMap>0 && start>posMap,"Faltou o mapa ou a janela de comparação.");
        return mid(sql,posMap,start-posMap);
    }

    public string function calendarSource(required string sql) {
        var whereMap=sqlPosition(sql,"\bmapa\s+AS\s*\(");
        var prefix=whereMap ? left(arguments.sql,whereMap-1) : "";
        // Também aceitar o mapa sem revisões intermediárias do calendário.
        if (whereMap && sqlPosition(prefix,"\bWITH\s*$")) {
            var source=reFindNoCase("\bFROM\s+(estudo\.edicoes_2025_2026_[0-9]{8}(_r[0-9]+)?)\s+WHERE\s+na_janela\b",sql,whereMap,true);
            if (source.pos[1]>0)
                return "WITH calendario_pr AS (SELECT * FROM " & mid(sql,source.pos[2],source.len[2]) & "), ";
        }
        if (!len(prefix) || !sqlPosition(prefix,"\bcalendario_pr\s+AS\b"))
            throw(type="Study.Validation",message="A fonte do pareamento precisa expor calendario_pr e mapa.");
        return prefix;
    }

    private void function check(required boolean ok,required string message) {
        if (!arguments.ok) throw(type="Study.Validation",message=arguments.message);
    }

    public struct function build(required numeric runId,required struct meta,required string sql) {
        var ref=meta.anual_r2.pares;
        var prefix=calendarSource(sql);
        // Normalização e ordem iguais ao pareador do calendário. A unicidade é
        // avaliada antes do corte, inclusive para os eventos sem chegadas.
        var statement=prefix & mapSource(sql) & "
        nomes_web AS MATERIALIZED (
          SELECT e.*,
            coalesce((regexp_match(nome_evento,'\m(\d+)\s*[ªº°]\s*edi[çc][ãa]o\M','i'))[1],
              (regexp_match(nome_evento,'^\s*(\d+)\s*[ªº°](?!\s*etapa\M)','i'))[1])::int AS ordinal_web,
            regexp_replace(regexp_replace(regexp_replace(nome_evento,'\m(2025|2026)\M',' ','g'),
              '\m\d+\s*[ªº°]\s*edi[çc][ãa]o\M',' ','gi'),'^\s*\d+\s*[ªº°](?!\s*etapa\M)\s*','','i') AS simplificado
          FROM calendario_pr e
        ), chaves_web AS MATERIALIZED (
          SELECT id_evento,ano,tipo_corrida,data_final,ordinal_web,id_agrega_evento,tipo_agregacao,
            " & normal("cidade") & " AS localidade," & normal("estado") & " AS uf,
            " & normal("simplificado") & " AS nome
          FROM nomes_web
        ), unicos_web AS (
          SELECT min(id_evento) FILTER(WHERE ano=2025) a, min(id_evento) FILTER(WHERE ano=2026) b, metodo
          FROM (
            SELECT *,1 AS metodo,id_agrega_evento::text AS chave FROM chaves_web
            WHERE id_agrega_evento>0 AND tipo_agregacao IS DISTINCT FROM 'circuito'
            UNION ALL
            SELECT *,0,nome FROM chaves_web WHERE length(nome)>=15 AND nome LIKE '% % %'
          ) fontes
          WHERE localidade<>'' AND uf<>'' AND tipo_corrida<>''
          GROUP BY metodo,chave,localidade,uf,tipo_corrida
          HAVING count(*) FILTER(WHERE ano=2025)=1 AND count(*) FILTER(WHERE ano=2026)=1
        ), elegiveis_web AS MATERIALIZED (
          SELECT a,b,metodo FROM unicos_web u JOIN chaves_web x ON x.id_evento=u.a JOIN chaves_web y ON y.id_evento=u.b
          WHERE abs((y.data_final::date-365)-x.data_final::date)<=90
            AND (x.ordinal_web IS NULL OR y.ordinal_web IS NULL OR y.ordinal_web=x.ordinal_web+1)
        ), links_web AS MATERIALIZED (
          SELECT * FROM elegiveis_web a WHERE metodo=1 OR NOT EXISTS(
            SELECT 1 FROM elegiveis_web b WHERE b.metodo=1 AND (b.a=a.a OR b.b=a.b))
        ), pares_web AS MATERIALIZED (
          SELECT l.* FROM links_web l JOIN nomes_web x ON x.id_evento=l.a JOIN nomes_web y ON y.id_evento=l.b
          WHERE x.na_janela AND y.na_janela AND x.concluintes>0 AND y.concluintes>0
        ), distancias_web AS (
          SELECT p.a,p.b,p.metodo,(d->>'percurso')::numeric km,sum((d->>'concluintes')::int) FILTER(WHERE e.ano=2025) AS n25,sum((d->>'concluintes')::int) FILTER(WHERE e.ano=2026) AS n26
          FROM (SELECT *,a AS id_evento FROM pares_web UNION ALL SELECT *,b FROM pares_web) p JOIN nomes_web e USING(id_evento)
          CROSS JOIN jsonb_array_elements(e.percursos) d
          GROUP BY 1,2,3,4
        ), volumes_web AS (
          SELECT a,b,metodo,bool_and(n25 IS NOT NULL AND n26 IS NOT NULL)::int AS mesmos,
             jsonb_agg(jsonb_build_array(km::text,coalesce(n25,0),coalesce(n26,0)) ORDER BY km) AS km
          FROM distancias_web GROUP BY a,b,metodo
        ), lados_web AS (
          SELECT a id_evento,b outro FROM links_web UNION ALL SELECT b,a FROM links_web
        ), prova_web AS MATERIALIZED (
          SELECT x.ano,x.id_evento,x.concluintes AS n,y.registros_coletados AS coleta,
            CASE WHEN y.id_evento IS NULL THEN 'sem' WHEN NOT y.na_janela THEN 'fora'
              WHEN y.concluintes>0 THEN 'ambos' ELSE 'unico' END AS grupo,
            CASE WHEN x.concluintes>=5000 THEN 5000 WHEN x.concluintes>=1000 THEN 1000
              WHEN x.concluintes>=500 THEN 500 WHEN x.concluintes>=100 THEN 100 ELSE 1 END AS minimo
          FROM nomes_web x LEFT JOIN lados_web l USING(id_evento) LEFT JOIN nomes_web y ON y.id_evento=l.outro
          WHERE x.na_janela AND x.concluintes>0
        ), eixos_web(grupo) AS (VALUES('ambos'),('unico'),('fora'),('sem')),
        anos_web AS (SELECT generate_series(2025,2026) ano),
        limites_web(minimo) AS (VALUES(1),(100),(500),(1000),(5000)),
        grupos_web AS (
          SELECT g.grupo,ano,jsonb_build_object('provas',count(id_evento),'chegadas',coalesce(sum(n),0)) ||
            CASE WHEN g.grupo='unico' AND count(*) FILTER(WHERE coleta>0)>0
              THEN jsonb_build_object('outra_com_coleta',count(*) FILTER(WHERE coleta>0),
                'chegadas_outra_com_coleta',sum(n) FILTER(WHERE coleta>0)) ELSE '{}'::jsonb END AS v
          FROM eixos_web g CROSS JOIN anos_web y
          LEFT JOIN prova_web USING(grupo,ano) GROUP BY g.grupo,ano
        ), escopo_web AS (
          SELECT coalesce(tipo_corrida,'') AS modalidade,
              ativo IS TRUE AND (ranking IS NULL OR ranking<>'false') AS apta,
              resultado_completo IS TRUE AS completa, jsonb_agg(id_evento ORDER BY id_evento) AS ids
          FROM nomes_web WHERE na_janela GROUP BY 1,2,3
        ), portes_web AS (
          SELECT t.minimo,ano,jsonb_build_object('provas',count(id_evento),'chegadas',coalesce(sum(n),0)) AS v
          FROM limites_web t CROSS JOIN anos_web y
          LEFT JOIN prova_web USING(minimo,ano) GROUP BY t.minimo,ano
        )
        SELECT (SELECT count(*) FROM volumes_web v FULL JOIN mapa m
           ON v.a=m.a AND v.b=m.b AND v.metodo=m.vinculo AND v.mesmos=m.mesmos
           WHERE m.a IS NULL OR v.a IS NULL) divergencias,
          (SELECT jsonb_object_agg(id_evento::text,jsonb_build_object('id_evento',id_evento,'ano',ano,
              'data_final',data_final,'cidade',cidade,'estado',estado,'tipo_corrida',tipo_corrida,'na_janela',na_janela,
              'registros_coletados',registros_coletados,'concluintes',concluintes,'feminino',feminino,'percursos',percursos,'nome_evento',nome_evento)) FROM nomes_web)::text eventos,
          jsonb_build_object('grupos',(SELECT jsonb_object_agg(grupo,anos) FROM
             (SELECT grupo,jsonb_agg(v ORDER BY ano) anos FROM grupos_web GROUP BY grupo) g),
            'escopo',(SELECT jsonb_agg(jsonb_build_array(modalidade,apta,completa,ids)
              ORDER BY modalidade,apta,completa) FROM escopo_web),
            'portes',(SELECT jsonb_agg(jsonb_build_object('minimo',minimo,'anos',anos) ORDER BY minimo) FROM
             (SELECT minimo,jsonb_agg(v ORDER BY ano) anos FROM portes_web GROUP BY minimo) t),
            'pares',(SELECT coalesce(jsonb_agg(jsonb_build_object('ids',jsonb_build_array(a,b),
              'nomes',jsonb_build_array(x.nome_evento,y.nome_evento),'cidade',x.cidade,'uf',x.estado,
              'tipo',x.tipo_corrida,'vinculo',p.metodo=1,'completas',coalesce(x.resultado_completo AND y.resultado_completo,false),
              'km',p.km) ORDER BY p.metodo DESC,a),'[]'::jsonb)
              FROM volumes_web p JOIN nomes_web x ON x.id_evento=p.a JOIN nomes_web y ON y.id_evento=p.b))::text dados";
        var safe=new estudo.includes.SqlReadGuard().validate(statement);
        cfquery(name="local.q",datasource="runner_dba",timeout=120){writeOutput(preserveSingleQuotes(safe));}
        check(q.divergencias[1]==0,"O mapa de pares da edição diverge do calendário completo.");
        var data=deserializeJSON(q.dados[1]);
        data["edicao"]=javaCast("long",runId);
        data["pareamento"]=meta.anual_r2.pares_execucao;
        var events=deserializeJSON(q.eventos[1]);
        validateScope(data,events,meta);
        check(arrayLen(data.pares)==ref.coorte_pareada.pares,"Quantidade divergente de pares.");
        var groups={};
        for (var label in ["coorte_pareada","somente_nome_normalizado","somente_vinculo_cadastrado","coorte_mesmos_percursos"])
            groups[label]={pares:0,concluintes_2025:0,concluintes_2026:0,cresceram:0,cairam:0,iguais:0};
        for (var pair in data.pares) {
            var x=0;
            var y=0;
            var same=true;
            for (var leg in pair.km) {
                check(isNumeric(leg[1]) && leg[1]>0 && leg[2]>=0 && leg[3]>=0 && leg[2]+leg[3]>0,"Percurso inválido no mapa de pares.");
                x+=leg[2];
                y+=leg[3];
                if (!leg[2] || !leg[3]) same=false;
            }
            check(x==events[pair.ids[1]].concluintes && y==events[pair.ids[2]].concluintes,"Soma dos percursos divergente.");
            var keys=["coorte_pareada",pair.vinculo ? "somente_vinculo_cadastrado" : "somente_nome_normalizado"];
            if (same) arrayAppend(keys,"coorte_mesmos_percursos");
            var direction=x==y ? "iguais" : (y>x ? "cresceram" : "cairam");
            for (label in keys) {
                groups[label].pares++;
                groups[label].concluintes_2025+=x;
                groups[label].concluintes_2026+=y;
                groups[label][direction]++;
            }
        }
        for (label in groups) for (var field in groups[label])
            check(groups[label][field]==ref[label][field],"Comparação divergente na amostra " & label & ".");
        for(var year=2025;year<=2026;year++){
            var n=0;
            var volume=0;
            for(var faixa in data.portes){
                n+=faixa.anos[year-2024].provas;
                volume+=faixa.anos[year-2024].chegadas;
            }
            check(n==ref.calendario[year].com_concluintes && volume==ref.totais[year] &&
              data.grupos.ambos[year-2024].chegadas==ref.coorte_pareada["concluintes_"&year],"Volume divergente no Panorama.");
        }
        return {data=data,events=events};
    }

    // A mesma edição do calendário alimenta o Brasil, as modalidades e o recorte de Porte.
    // Cada ID pertence a um único grupo [modalidade, ativa e apta ao ranking, lista completa, IDs].
    private void function validateScope(required struct data,required struct events,required struct meta) {
        var reference=meta.anual_r2.pares.calendario;
        var flags={};
        var counts={};
        var size={calendario=0,provas=0,participacoes=0};
        for (var year in [2025,2026]) counts[year]={cadastradas=0,com_coleta=0,com_concluintes=0,participacoes=0};
        for (var group in data.escopo) {
            for (var id in group[4]) {
                var e=events[id];
                check(!structKeyExists(flags,id) && e.na_janela && !compare(group[1],e.tipo_corrida ?: ""),
                    "Modalidade ou identificação de prova inconsistente no calendário.");
                flags[id]=group[3];
                var n=e.concluintes ?: 0;
                var c=counts[e.ano];
                c.cadastradas++;
                if ((e.registros_coletados ?: 0)>0) c.com_coleta++;
                if (n>0) c.com_concluintes++;
                c.participacoes+=n;
                if (e.ano==meta.porte.ano && !compare(group[1],"rua") && group[2]) {
                    size.calendario++;
                    if (n>0) size.provas++;
                    size.participacoes+=n;
                }
            }
        }
        for (var item in data.pares)
            check(item.completas==(flags[item.ids[1]] && flags[item.ids[2]]),"Completude do par divergente.");
        for (year in counts) for (var field in counts[year])
            check(counts[year][field]==reference[year][field],"Cobertura incompatível com o calendário.");
        check(meta.porte.ano==2026 && meta.porte.fim==meta.corte,"Corte incompatível com Porte.");
        for (field in size)
            check(size[field]==meta.porte[field],"O filtro de ranking do calendário diverge de Porte.");
    }

    private string function normal(required string field) {
        return "trim(regexp_replace(translate(lower(" & field & "),'áàãâäåéèêëíìîïóòôõöúùûüçñýÿ','aaaaaaeeeeiiiiooooouuuucnyy'),'[^a-z0-9]+',' ','g'))";
    }
}

component output=false {
    private void function check(required boolean ok,required string message) {
        if (!ok) throw(type="Study.Validation",message=message);
    }

    // A mesma UF e sede podem vir grafadas com acentos e pontuação diferentes.
    private string function normal(required string field) {
        return "trim(regexp_replace(translate(lower(" & field & "),'áàãâäåéèêëíìîïóòôõöúùûüçñýÿ','aaaaaaeeeeiiiiooooouuuucnyy'),'[^a-z0-9]+',' ','g'))";
    }

    // Janela e critérios de 2026-12-17_preparar_estudo_anual.sql. Só agregados
    // por prova deixam o banco. A triagem sozinha nunca exclui uma chegada.
    private string function archive(required numeric day) {
        return "
        h_cal AS MATERIALIZED (
          SELECT e.id_evento,e.nome_evento,e.data_final::date dia,extract(year FROM e.data_final)::int ano,
              e.cidade,e.estado,e.tipo_corrida,e.id_agrega_evento,a.tipo_agregacao,
              (e.data_final::date<=make_date(extract(year FROM e.data_final)::int,12," & day & ")) na_janela
          FROM public.tb_evento_corridas e LEFT JOIN public.tb_agrega_eventos a USING(id_agrega_evento)
          WHERE e.pais='BR' AND e.ativo IS TRUE AND e.data_final>=DATE '2023-01-01' AND e.data_final<DATE '2025-01-01'
        ), h_amostra AS MATERIALIZED (
          SELECT e.id_evento,e.estado,e.dia,r.num_peito,r.percurso,r.tempo_total,r.sexo
          FROM h_cal e JOIN public.tb_resultados r USING(id_evento)
          WHERE e.na_janela AND nullif(trim(e.estado),'') IS NOT NULL
            AND r.status_final=0 AND r.homologado AND r.concluinte
            AND r.num_peito>0 AND mod(r.num_peito,19)=0 AND r.percurso>0
            AND r.tempo_total>TIME '00:00:00' AND r.sexo IN ('F','M')
        ), h_sinais AS (
          SELECT x.id_evento a,y.id_evento b FROM h_amostra x JOIN h_amostra y
            USING(estado,dia,num_peito,percurso,tempo_total,sexo)
          WHERE x.id_evento<y.id_evento GROUP BY 1,2 HAVING count(DISTINCT x.num_peito)>=3
        ), h_chaves AS (
          SELECT a,b,r.num_peito,r.percurso,r.tempo_total,r.sexo,upper(trim(r.nome)) nome,
            count(*) FILTER(WHERE r.id_evento=a) na,count(*) FILTER(WHERE r.id_evento=b) nb
          FROM (SELECT a,b,a id_evento FROM h_sinais UNION ALL SELECT a,b,b FROM h_sinais) s
          JOIN public.tb_resultados r USING(id_evento)
          WHERE r.homologado AND r.concluinte AND r.status_final=0 GROUP BY 1,2,3,4,5,6,7
        ), h_controle AS (
          SELECT a,b,sum(na) na,sum(nb) nb,
              count(*) FILTER(WHERE na=1 AND nb=1 AND num_peito>0 AND percurso>0 AND tempo_total>TIME '00:00:00'
                  AND sexo IN ('F','M') AND nome<>'') iguais
          FROM h_chaves GROUP BY 1,2
        ), h_pares AS MATERIALIZED (
          SELECT * FROM h_controle WHERE iguais>=10 AND 2*iguais>=least(na,nb)
        ), h_grau AS (
          SELECT id_evento,count(*) n FROM (SELECT a id_evento FROM h_pares UNION ALL SELECT b FROM h_pares) u GROUP BY 1
        ), h_revisao AS MATERIALIZED (
          SELECT x.ano,p.*,CASE WHEN p.iguais=p.na AND p.iguais=p.nb AND ga.n=1 AND gb.n=1 THEN
            CASE WHEN coalesce(y.id_agrega_evento,0)>0 AND coalesce(x.id_agrega_evento,0)<=0 THEN a ELSE b END
            END AS copia
          FROM h_pares p JOIN h_cal x ON x.id_evento=a JOIN h_cal y ON y.id_evento=b
          JOIN h_grau ga ON ga.id_evento=a JOIN h_grau gb ON gb.id_evento=b
        ), h_base AS MATERIALIZED (
          SELECT c.* FROM h_cal c WHERE NOT EXISTS(SELECT 1 FROM h_revisao r WHERE r.copia=c.id_evento)
        ), h_percursos AS (
          SELECT r.id_evento,r.percurso,
            count(*) FILTER(WHERE r.status_final=0 AND r.homologado AND r.concluinte) n,
            count(*) FILTER(WHERE r.status_final=0 AND r.homologado AND r.concluinte AND r.sexo='F') f
          FROM h_base e JOIN public.tb_resultados r USING(id_evento) WHERE e.na_janela GROUP BY 1,2
        ), h_totais AS MATERIALIZED (
          SELECT e.id_evento,(count(t.id_evento)>0)::int coleta,coalesce(sum(t.n),0) n,coalesce(sum(t.f),0) f,
            coalesce(sum(t.n) FILTER(WHERE e.tipo_corrida='rua' AND floor(t.percurso)=5),0) d5,
            coalesce(sum(t.n) FILTER(WHERE e.tipo_corrida='rua' AND floor(t.percurso)=10),0) d10,
            coalesce(sum(t.n) FILTER(WHERE e.tipo_corrida='rua' AND floor(t.percurso)=21),0) d21,
            coalesce(sum(t.n) FILTER(WHERE e.tipo_corrida='rua' AND floor(t.percurso)=42),0) d42,
            coalesce(sum(t.n) FILTER(WHERE e.tipo_corrida='rua' AND t.percurso>0),0) rua
          FROM h_base e LEFT JOIN h_percursos t USING(id_evento) WHERE e.na_janela GROUP BY 1
        ), ";
    }

    // Testar unicidade antes do corte. Exigir o par do mapa real nos anos
    // recentes e impedir que um título substitua chaves de edição conflitantes.
    private string function panel() {
        return "
        h_serie AS (
          SELECT c.*,t.n FROM h_base c LEFT JOIN h_totais t USING(id_evento)
          UNION ALL
          SELECT id_evento,nome_evento,data_final::date,ano,cidade,estado,tipo_corrida,id_agrega_evento,
            tipo_agregacao,na_janela,concluintes FROM calendario_pr
        ), h_nomes AS (
          SELECT e.*,
            coalesce((regexp_match(nome_evento,'\m(\d+)\s*[ªº°]\s*edi[çc][ãa]o\M','i'))[1],
              (regexp_match(nome_evento,'^\s*(\d+)\s*[ªº°](?!\s*etapa\M)','i'))[1])::numeric AS ordinal,
            regexp_replace(regexp_replace(regexp_replace(nome_evento,'\m202[3-6]\M',' ','g'),
              '\m\d+\s*[ªº°]\s*edi[çc][ãa]o\M',' ','gi'),'^\s*\d+\s*[ªº°](?!\s*etapa\M)\s*','','i') titulo
          FROM h_serie e
        ), h_fichas AS MATERIALIZED (
          SELECT id_evento,ano,dia,tipo_corrida,ordinal,CASE WHEN id_agrega_evento>0 THEN id_agrega_evento END chave,
            " & normal("cidade") & " cidade," & normal("estado") & " uf," & normal("titulo") & " titulo,
            na_janela AND coalesce(n,0)>0 AND tipo_agregacao IS DISTINCT FROM 'circuito'
            AND NOT EXISTS(SELECT 1 FROM h_revisao r WHERE r.copia IS NULL AND e.id_evento IN (r.a,r.b)) apta
          FROM h_nomes e
        ), h_series AS (
          SELECT min(id_evento) FILTER(WHERE ano=2023) i23,min(id_evento) FILTER(WHERE ano=2024) i24,
            min(id_evento) FILTER(WHERE ano=2025) i25,min(id_evento) FILTER(WHERE ano=2026) i26,
            min(dia) FILTER(WHERE ano=2023) d23,min(dia) FILTER(WHERE ano=2024) d24,
            min(dia) FILTER(WHERE ano=2025) d25,min(dia) FILTER(WHERE ano=2026) d26,metodo
          FROM (SELECT *,1 metodo,chave::text grupo FROM h_fichas WHERE chave IS NOT NULL
                UNION ALL SELECT *,0,titulo FROM h_fichas WHERE length(titulo)>=15 AND titulo LIKE '% % %') u
          WHERE cidade<>'' AND uf<>'' AND tipo_corrida<>''
          GROUP BY metodo,grupo,cidade,uf,tipo_corrida
          HAVING count(*)=4 AND count(DISTINCT ano)=4 AND bool_and(apta)
            AND count(DISTINCT chave)<=1 AND count(DISTINCT (ordinal-ano))<=1
        ), h_painel AS MATERIALIZED (
          SELECT i23,i24,i25,i26,max(metodo) metodo
          FROM h_series s JOIN mapa m ON i25=m.a AND i26=m.b
          WHERE abs(d24-(d23+interval '1 year')::date)<=90 AND abs(d25-(d24+interval '1 year')::date)<=90
            AND abs(d26-(d25+interval '1 year')::date)<=90
          GROUP BY 1,2,3,4
        ), h_final AS (
          SELECT * FROM h_painel p WHERE metodo=1 OR NOT EXISTS(
            SELECT 1 FROM h_painel x WHERE x.metodo=1 AND
            (x.i23=p.i23 OR x.i24=p.i24 OR x.i25=p.i25 OR x.i26=p.i26))
        )
        SELECT jsonb_build_object('apurado',to_char(current_date,'YYYY-MM-DD'),
           'anteriores',(SELECT jsonb_agg(jsonb_build_array(id_evento,to_char(dia,'YYYY-MM-DD'),coalesce(nome_evento,''),
              upper(trim(coalesce(estado,''))),trim(coalesce(cidade,'')),coleta,n,f,(tipo_corrida IS NOT DISTINCT FROM 'rua')::int,
              d5,d10,d21,d42,rua) ORDER BY id_evento) FROM h_base JOIN h_totais USING(id_evento)),
           'painel',coalesce((SELECT jsonb_agg(jsonb_build_array(i23,i24,i25,i26) ORDER BY i26) FROM h_final),'[]'),
           'vinculados',coalesce((SELECT jsonb_agg(i26 ORDER BY i26) FROM h_final WHERE metodo=1),'[]'),
           'revisao',(SELECT jsonb_agg(linha ORDER BY ano) FROM (
             SELECT ano,jsonb_build_array(ano,count(copia),coalesce(sum(iguais) FILTER(WHERE copia IS NOT NULL),0),
                count(a) FILTER(WHERE copia IS NULL),coalesce(sum(iguais) FILTER(WHERE copia IS NULL),0)) linha
             FROM (SELECT generate_series(2023,2024) ano) y LEFT JOIN h_revisao USING(ano) GROUP BY ano) x)
        )::text dados";
    }

    public struct function build(required struct geo,required struct growth,required struct events,required string pairSql) {
        var source=new estudo.includes.AnnualGrowth();
        check(reFind("^2026-12-(0[1-9]|[12][0-9]|3[01])$",geo.corte)==1,"Corte inválido para a série histórica.");
        var statement=source.calendarSource(pairSql) & source.mapSource(pairSql) & archive(val(right(geo.corte,2))) & panel();
        var safe=new estudo.includes.SqlReadGuard().validate(statement);
        cfquery(name="local.q",datasource="runner_dba",timeout=260){writeOutput(preserveSingleQuotes(safe));}
        var result=deserializeJSON(q.dados[1]);
        result["edicao"]=geo.edicao;
        result["corte"]=geo.corte;
        result["pareamento"]=growth.pareamento;
        result["recentes"]=[];
        // Reaproveitar as contagens por percurso já corrigidas no mapa de 2025/26.
        var cols={"5":2,"10":3,"21":4,"42":5};
        for (var e in geo.eventos) {
            var row=[e[1],0,0,0,0,0];
            if (e[8] && e[6]>0) {
                for (var d in events[e[1]].percursos) {
                    var km=d.percurso ?: 0;
                    if (km<=0) continue;
                    row[6]+=d.concluintes;
                    var band=int(km);
                    if (structKeyExists(cols,band)) row[cols[band]]+=d.concluintes;
                }
            }
            arrayAppend(result.recentes,row);
        }
        validate(result,geo,growth);
        return result;
    }

    private void function validateKm(required array row,required numeric offset,required numeric limit) {
        var volume=0;
        for (var i=offset;i<=offset+3;i++) {
            check(row[i]>=0 && fix(row[i])==row[i],"Distância inválida na série histórica.");
            volume+=row[i];
        }
        check(volume<=row[offset+4] && row[offset+4]<=limit,"Chegadas de rua divergentes na série histórica.");
    }

    public void function validate(required struct result,required struct geo,required struct growth) {
        check(result.edicao==geo.edicao && result.edicao==growth.edicao && result.corte==geo.corte &&
            result.pareamento==growth.pareamento && arrayLen(result.recentes)==arrayLen(geo.eventos)
            && arrayLen(result.revisao)==2 && isDate(result.apurado),"Referências divergentes na série histórica.");
        var ids={};
        var years={};
        var links={};
        for (var pair in growth.pares) links[pair.ids[1]]=pair.ids[2];
        var i=0;
        for (var e in geo.eventos) {
            i++;
            var row=result.recentes[i];
            check(arrayLen(row)==6 && e[1]==row[1] && !structKeyExists(ids,e[1]),"Prova recente inválida na série histórica.");
            validateKm(row,2,e[8] ? e[6] : 0);
            ids[e[1]]=e[6]>0 ? val(left(e[2],4)) : 0;
        }
        for (row in result.anteriores) {
            var day=row[2];
            var year=val(left(day,4));
            check(arrayLen(row)==14 && row[1]>0 && !structKeyExists(ids,row[1]) && reFind("^202[34]-[0-9]{2}-[0-9]{2}$",day)
                && isDate(day) && compare(right(day,5),right(geo.corte,5))<=0 &&
                listFind("0,1",row[6]) && listFind("0,1",row[9]) && row[7]>=row[8] && row[8]>=0 &&
                (row[7]==0 || row[6]==1),"Calendário inválido na série histórica.");
            validateKm(row,10,row[9] ? row[7] : 0);
            ids[row[1]]=row[7]>0 ? year : 0;
            if (row[7]>0) years[year]=true;
        }
        for (i=1;i<=2;i++) {
            row=result.revisao[i];
            check(arrayLen(row)==5 && row[1]==2022+i && arrayMin(row)>=0 && structKeyExists(years,row[1]),
                "Ano ausente ou revisão inválida na série histórica.");
        }
        var used={};
        for (row in result.painel) {
            check(arrayLen(row)==4 && structKeyExists(links,row[3]) && links[row[3]]==row[4],
                "Par divergente na série histórica.");
            for (i=1;i<=4;i++) {
                check(structKeyExists(ids,row[i]) && ids[row[i]]==2022+i && !structKeyExists(used,row[i]),
                    "Prova ausente ou repetida no painel histórico.");
                used[row[i]]=true;
            }
        }
        for (var id in result.vinculados) {
            check(structKeyExists(used,id) && ids[id]==2026,"Vínculo inválido na série histórica.");
            structDelete(used,id);
        }
    }
}

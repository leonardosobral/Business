component output=false {
    // Cada extração sai do banco somada por evento, percurso, gênero e faixa.
    private void function check(required boolean ok,required string message) {
        if (!arguments.ok) throw(type="Study.Validation",message=arguments.message);
    }

    private string function currentSource(required struct meta, required string sql) {
        // Conservar a origem, os filtros e a expressão de idade da própria execução.
        var first=reFindNoCase("\bbruto\s+AS\s*\(\s*SELECT\s+f\.sexo\s*,",sql);
        var last=reFindNoCase("\bGROUP\s+BY\s+1\s*,\s*2\s*,\s*3\s*\)\s*,\s*normal\s+AS",sql,max(1,first));
        check(first>0 && last>first,"Conferir o contrato da fonte anual de idade.");
        var stmt=left(sql,last-1);
        stmt=reReplaceNoCase(stmt,"\bbruto\s+AS\s*\(\s*SELECT\s+f\.sexo\s*,","base_perfil AS (SELECT f.id_evento,f.percurso,f.sexo,", "one");
        stmt=reReplaceNoCase(stmt,"\bcount\(\*\)\s+AS\s+n\s+FROM\s+fato_pr\s+f\b","1 AS peso FROM fato_pr f","one");
        check(findNoCase("1 AS peso FROM fato_pr f",stmt)>0,"Faltou o vínculo por prova na consulta de idade.");
        // Exceção da coleta de 17/12. As categorias históricas da 670 antecedem
        // a atualização cadastral de 26 lotes. Outras execuções usam o próprio SQL.
        if (meta.idades_anual.execucao==670) {
            stmt=replace(stmt,"coalesce(r.data_nascimento,aux15.data_nascimento)",
                "coalesce(CASE WHEN f.id_evento NOT IN (37781,39363,40896,40923,40925,42026,42190,42340,42374,43167,43743,44545,44546,45146,46282,46324,46490,46668,47247,47266,47581,48646,48934,48936,49097,49371) THEN r.data_nascimento END,aux15.data_nascimento)","all");
        }
        return stmt;
    }

    private string function previousSource(required string sql) {
        var loader=new estudo.includes.AnnualGrowth();
        var ctes=loader.calendarSource(sql);
        // A revisão de 2025 usa apenas os ajustes efetivamente presentes no calendário.
        var corrected=loader.sqlPosition(ctes,"\bconferencia15\s+AS\s+")>0;

        var previous="SELECT e.id_evento,r.percurso,r.sexo,r.idade_range AS faixa,
            CASE WHEN r.data_nascimento<=e.data_final AND 2025-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
                 THEN 2025-extract(year FROM r.data_nascimento)::integer END AS idade,1 AS peso
            FROM calendario_pr e JOIN public.tb_resultados r ON r.id_evento=e.id_evento
            WHERE e.ano=2025 AND e.na_janela AND e.concluintes>0 AND r.status_final=0 AND r.concluinte AND r.homologado";
        if (corrected) {
            // Só a carga de 17/12 precisa recuperar as 485 chegadas históricas da 31229.
            var historical31229=loader.sqlPosition(ctes,"\bFROM\s+estudo\.edicoes_2025_2026_20261217\b")>0;
            previous="
 SELECT e.id_evento,coalesce(c.percurso,r.percurso) AS percurso,r.sexo,r.idade_range AS faixa,
   CASE WHEN r.data_nascimento<=e.data_final AND 2025-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2025-extract(year FROM r.data_nascimento)::integer END AS idade,1 AS peso
 FROM calendario_pr e JOIN public.tb_resultados r ON r.id_evento=e.id_evento
 -- Controle 715, posição 58. Preservar o perfil da ficha principal e corrigir apenas o percurso.
 LEFT JOIN public.tb_resultados c ON e.id_evento=33797 AND c.id_evento=36039
 AND c.num_peito=r.num_peito AND c.sexo=r.sexo AND c.tempo_total=r.tempo_total AND upper(trim(c.nome))=upper(trim(r.nome))
 AND c.homologado AND c.concluinte AND c.status_final=0 AND c.percurso<>r.percurso
 WHERE e.ano=2025 AND e.na_janela AND e.concluintes>0 AND r.status_final=0 AND r.concluinte AND r.homologado
 AND (e.id_evento<>36141 OR r.percurso=21) AND (e.id_evento<>36569 OR r.percurso=5)";
            if (historical31229) previous &= "
 AND e.id_evento<>31229
 UNION ALL
 -- O agregado de 31229 na 729 inclui 485 chegadas. Usar as mesmas 485 linhas da fato histórica.
 SELECT h.id_evento,h.percurso,h.sexo,h.idade_range,
   CASE WHEN r.data_nascimento<=h.data_evento AND 2025-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2025-extract(year FROM r.data_nascimento)::integer END,1
 FROM public.tbbi_fat_perfil_br_2025 h LEFT JOIN public.tb_resultados r USING(id_resultado)
 WHERE h.id_evento=31229 AND EXISTS(SELECT 1 FROM calendario_pr e WHERE e.id_evento=h.id_evento AND e.na_janela)";
            previous &= "
 UNION ALL
 -- Controle 703 conforme a execução 712. Apenas as duas chegadas que faltavam em Tubarão.
 SELECT 32478,r.percurso,r.sexo,r.idade_range,
   CASE WHEN r.data_nascimento<=e.data_final AND 2025-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2025-extract(year FROM r.data_nascimento)::integer END,1
 FROM public.tb_resultados r JOIN calendario_pr e ON e.id_evento=32478
 WHERE e.ano=2025 AND e.na_janela AND r.id_evento=32727 AND r.status_final=0 AND r.homologado AND r.concluinte
 AND NOT EXISTS(SELECT 1 FROM public.tb_resultados x WHERE x.id_evento=32478 AND x.homologado AND x.concluinte AND x.status_final=0 AND x.percurso=r.percurso AND x.sexo=r.sexo AND x.nome=r.nome AND x.tempo_total=r.tempo_total)
 UNION ALL
 -- A 715 inclui deltas assinados restritos aos percursos de 5 e 10 km.
 SELECT t.id_evento, CASE y->>4 WHEN 'Até 5 km' THEN 5 WHEN '6 a 10 km' THEN 10 END,
        y->>1,(y->>2)::int4range,(y->>3)::int,(y->>0)::int
 FROM conferencia15 t JOIN calendario_pr e USING(id_evento) CROSS JOIN jsonb_array_elements(t.perfil) y WHERE e.na_janela

";
        }
        return ctes & "base_perfil AS (" & previous;
    }

    private array function extract(required string prefix) {
        // Separar as projeções. Se o otimizador expandir as expressões de nascimento
        // em cada limite de idade, o custo cresce até para a mesma quantidade de registros.
        var statement=prefix & " OFFSET 0), intervalos AS (
 SELECT id_evento,percurso,CASE WHEN sexo IN ('F','M') THEN sexo ELSE 'X' END AS sexo,peso,
    CASE WHEN idade IS NOT NULL THEN int4range(idade,idade+1,'[)')
         WHEN NOT isempty(faixa) AND lower(faixa) BETWEEN 0 AND 120 AND (upper(faixa) IS NULL OR upper(faixa)<=121) THEN faixa END AS ir
 FROM base_perfil OFFSET 0
), decadas AS (
 SELECT id_evento,percurso,sexo,
     CASE WHEN ir <@ '[0,20)'::int4range THEN 0 WHEN ir <@ '[20,30)'::int4range THEN 1
          WHEN ir <@ '[30,40)'::int4range THEN 2 WHEN ir <@ '[40,50)'::int4range THEN 3
          WHEN ir <@ '[50,60)'::int4range THEN 4 WHEN ir <@ '[60,70)'::int4range THEN 5
          WHEN ir <@ '[70,)'::int4range THEN 6 ELSE 7 END AS faixa,sum(peso) AS n
 FROM intervalos GROUP BY 1,2,3,4
), linhas AS (
 SELECT id_evento,percurso,sexo, jsonb_build_array(id_evento,percurso,sexo,coalesce(sum(n) FILTER(WHERE faixa=0),0)::int, coalesce(sum(n) FILTER(WHERE faixa=1),0)::int, coalesce(sum(n) FILTER(WHERE faixa=2),0)::int, coalesce(sum(n) FILTER(WHERE faixa=3),0)::int, coalesce(sum(n) FILTER(WHERE faixa=4),0)::int, coalesce(sum(n) FILTER(WHERE faixa=5),0)::int, coalesce(sum(n) FILTER(WHERE faixa=6),0)::int, coalesce(sum(n) FILTER(WHERE faixa=7),0)::int) AS recorte
 FROM decadas GROUP BY id_evento,percurso,sexo HAVING sum(n)<>0 OR min(n)<0
)
 SELECT jsonb_agg(recorte ORDER BY id_evento,percurso,sexo)::text AS payload FROM linhas";
        var safe=new estudo.includes.SqlReadGuard().validate(statement);
        cfquery(name="local.q",datasource="runner_dba",timeout=270){writeOutput(preserveSingleQuotes(safe));}
        check(q.recordCount==1 && len(q.payload[1])>2,"Extrato de perfil vazio.");
        return deserializeJSON(q.payload[1]);
    }

    private numeric function band(required struct e,required numeric km) {
        if (e.tipo_corrida!="rua" || km<=0) return 10;
        var i=0;
        for (var limit in [5,6,10,11,21,22,30,42,43]){
            if (km<limit) break;
            i++;
        }
        return i;
    }

    // Uma prova pode ter várias distâncias decimais na mesma faixa. Somar
    // as chegadas de cada ano antes de decidir se ela entra na comparação.
    private struct function sharedDistances(required struct growth) {
        var selected={};
        for (var pair in growth.pares) {
            if (pair.tipo!="rua") continue;
            var counts={"5":[0,0],"10":[0,0]};
            for (var leg in pair.km) {
                var km=int(leg[1]);
                if (km!=5 && km!=10) continue;
                counts[km][1]+=leg[2];
                counts[km][2]+=leg[3];
            }
            if (arrayMin(counts[5])>0 && arrayMin(counts[10])>0) selected[pair.ids[1]]=counts;
        }
        return selected;
    }

    // Aproveitar o perfil já conferido por prova. Só saem agregados nacionais
    // da dupla, sem criar cruzamentos individuais de prova, gênero e idade.
    private struct function dualProfile(required struct growth,required struct series,required struct gaps) {
        var selected=sharedDistances(growth);
        var result={"pares":structCount(selected),"controle":0,"linhas":[]};
        var eligible={};
        for (var pair in growth.pares) {
            if (!structKeyExists(selected,pair.ids[1])) continue;
            var complete=!gaps[pair.ids[1]] && !gaps[pair.ids[2]];
            if (complete) result.controle++;
            for (var id in pair.ids) eligible[id]=complete;
        }
        var cells={};
        for (var year in [2025,2026]) for (var cell in series[year]) {
            if (!structKeyExists(eligible,cell[1]) || isNull(cell[2])) continue;
            var km=int(cell[2]);
            if (km!=5 && km!=10) continue;
            for (var group in ["pares","controle"]) {
                if (group=="controle" && !eligible[cell[1]]) continue;
                var key=group & "/" & year & "/" & km & "/" & cell[3];
                if (!structKeyExists(cells,key)) cells[key]=[group,year,km,cell[3],0,0,0,0,0,0,0,0];
                for (var col=4;col<=11;col++) cells[key][col+1]+=cell[col];
            }
        }
        var keys=structKeyArray(cells);
        arraySort(keys,"text");
        for (var k in keys) arrayAppend(result.linhas,cells[k]);
        return result;
    }

    private void function validateDual(required struct growth,required struct dual) {
        var selected=sharedDistances(growth);
        check(dual.pares==structCount(selected) && dual.controle>=0 && dual.controle<=dual.pares && isArray(dual.linhas),
            "A quantidade de provas com 5 e 10 km diverge do mapa.");
        var remaining={"5":[0,0],"10":[0,0]};
        for (var id in selected) for (var km in [5,10]) for (var i=1;i<=2;i++)
            remaining[km][i]+=selected[id][km][i];
        var control={"5":[0,0],"10":[0,0]};
        var seen={};
        for (var row in dual.linhas) {
            check(arrayLen(row)==12 && listFind("pares,controle",row[1]) && listFind("2025,2026",row[2])
                && (row[3]==5 || row[3]==10) && listFind("F,M,X",row[4]),"Linha inválida no perfil de 5 e 10 km.");
            var key=row[1] & "/" & row[2] & "/" & row[3] & "/" & row[4];
            check(!structKeyExists(seen,key),"Registro duplicado no perfil de 5 e 10 km.");
            seen[key]=true;
            for (var col=5;col<=12;col++) {
                check(row[col]>=0 && (row[1]=="pares" || col!=12 || !row[col]),"Faixa inválida no perfil da dupla.");
                if (row[1]=="pares") remaining[row[3]][row[2]-2024]-=row[col];
                else control[row[3]][row[2]-2024]+=row[col];
            }
        }
        for (km in [5,10]) for (i=1;i<=2;i++)
            check(remaining[km][i]==0 && control[km][i]>=dual.controle && (dual.controle || control[km][i]==0),
                "O perfil de 5 e 10 km diverge das chegadas por distância.");
    }

    // Os pares abrangem todas as modalidades. Preservar a distância decimal
    // para permitir recortes distintos sem divulgar as idades por prova.
    private array function womenRows(required struct samples,required struct series) {
        var cells={};
        var keys=[];
        for (var year in [2025,2026]) for (var item in series[year]) {
            var id=item[1];
            if (!structKeyExists(samples[id],"pares")) continue;
            check(!isNull(item[2]) && isNumeric(item[2]) && item[2]>0,"Percurso inválido no perfil feminino.");
            var km=item[2]+0;
            var key=id & "/" & km;
            if (!structKeyExists(cells,key)) {
                cells[key]=[id,km,0,0,0];
                arrayAppend(keys,key);
            }
            var n=0;
            for (var i=4;i<=11;i++) n+=item[i];
            cells[key][3]+=n;
            if (item[3]=="F") cells[key][4]+=n;
            if (item[3]=="X") cells[key][5]+=n;
        }
        var rows=[];
        for (var k in keys) arrayAppend(rows,cells[k]);
        return rows;
    }

    private array function womenRules(required struct ids) {
        if (structIsEmpty(arguments.ids)) return [];
        var eventKeys=structKeyArray(arguments.ids);
        for (var eventKey in eventKeys)
            check(reFind("^[1-9][0-9]{0,17}$",eventKey)==1,"Código inválido ao consultar as regras de participação.");
        // Somente declarações da edição, sem nomes de provas, resumos gerados ou resultados.
        // Os trechos usam vocabulário fechado. Conflitos e ausência de prova ficam sem classificação.
        var statement="WITH cadastro AS (
            SELECT id_evento AS id, data_inicial, descricao_original,
                localizacoes->'enriquecimento'->'fields'->'regras_participacao' AS regra
            FROM public.tb_evento_corridas WHERE id_evento IN (" & arrayToList(eventKeys) & ")
        ), fontes AS (
            SELECT id, 1 AS prioridade, 'Regra revisada' AS origem, regra->>'value' AS corpo
            FROM cadastro WHERE regra->>'origin'='human_corrected'
            UNION ALL
            SELECT id, 2, 'Regra documentada', regra->'evidence'->>'excerpt'
            FROM cadastro WHERE regra->'evidence'->>'event_date'=data_inicial::text
            UNION ALL
            SELECT id, 3, 'Cadastro original', descricao_original FROM cadastro
        ), textos AS MATERIALIZED (
            SELECT id, prioridade, origem,
                regexp_replace(regexp_replace(regexp_replace(corpo,'<[^>]*>',' ','g'),'&nbsp;',' ','g'),'\s+',' ','g') AS txt
            FROM fontes WHERE corpo IS NOT NULL AND corpo ~* '(mulheres|feminin|sexos|g[eê]neros)'
        ), trechos AS MATERIALIZED (
            SELECT id, prioridade, origem,
                (regexp_match(txt, '(?<!não )\m(?:' ||
                    '(?:corridas?(?: de rua)?|prova|evento|participação) (?:é |será |aberta |destinada )?' ||
                    '(?:exclusiv[oa](?:mente)? (?:feminina|(?:para |ao |do |às? )(?:as |o )?(?:mulheres|público feminino|atletas do sexo feminino))|100% feminin[oa])' ||
                    '|exclusiva para mulheres, a corrida' ||
                    '|somente (?:mulheres|atletas do sexo feminino) (?:podem|poderão) participar' ||
                ')\M(?! (?:nas?|nos?|em|das?|dos?(?! (?:Centro-Oeste|Nordeste|Norte|Sul|Sudeste)\M)|de|até|acima|entre|com mais|com menos|e homens)\M)', 'i'))[1] AS exclusiva,
                (regexp_match(txt, '(?<!não )\m(?:' ||
                    '(?:(?:podem|poderão|aptos a) (?:participar|se inscrever|inscrever-se)(?:,? (?:da|das|do|no|nesta|nas) (?:corrida|provas?|evento)(?: e caminhada)?)?,? (?:os )?' ||
                    '|participação(?::? (?:está )?aberta a| de) |por (?=(?:participantes|pessoas) de ambos os sexos,? devidamente inscrit)' ||
                    '|(?:corrida|prova|evento) (?:é )?(?:abert[ao]|voltad[ao]) para )' ||
                    '(?:(?:atletas|pessoas|participantes)(?: amadores| regularmente inscritos)? de (?:ambos os sexos|todos os gêneros|ambos os gêneros)' ||
                    '|(?:pessoas, )?homens (?:e|ou) mulheres)(?:,? (?:devidamente|regularmente) inscrit[oa]s)?' ||
                    '|público: aberto para ambos os sexos' ||
                ')\M', 'i'))[1] AS aberta,
                txt ~* '\m(?:homens (?:também )?(?:podem|poderão)|(?:ambos os sexos|todos os gêneros)|masculino e feminino|feminino e masculino|homens e mulheres|mulheres e homens)\M' AS ressalva
            FROM textos
            WHERE txt !~* '\mnão (?:é |será |se trata de )?(?:(?:uma?|a|o) )?(?:(?:corrida|prova|evento|participação) )?(?:exclusiv|100% feminin)'
        ), provas AS (
            SELECT id, prioridade, origem, exclusiva, aberta,
                bool_or(exclusiva IS NOT NULL) OVER (PARTITION BY id) AS restrita,
                bool_or(ressalva OR aberta IS NOT NULL) OVER (PARTITION BY id) AS mista
            FROM trechos
        ), unicas AS (
            SELECT DISTINCT ON (id) id, CASE WHEN restrita THEN 'exclusiva' ELSE 'aberta' END AS tipo,
                origem, coalesce(exclusiva,aberta) AS trecho
            FROM provas WHERE restrita<>mista AND coalesce(exclusiva,aberta) IS NOT NULL
            ORDER BY id, prioridade
        )
        SELECT coalesce(jsonb_agg(jsonb_build_array(id,tipo,origem,trecho) ORDER BY id),'[]'::jsonb)::text AS payload
        FROM unicas";
        var safe=new estudo.includes.SqlReadGuard().validate(statement);
        cfquery(name="local.q",datasource="runner_dba",timeout=120){writeOutput(preserveSingleQuotes(safe));}
        return deserializeJSON(q.payload[1]);
    }

    // Revalidar o perfil reaproveitado contra o mapa e o Panorama antes
    // de consultar as regras atuais das duas edições de cada prova.
    public void function refreshWomen(required struct data,required struct growth) {
        var ids={};
        var expected={};
        var totals={};
        for (var year in [2025,2026]) totals[year]={F:0,M:0,X:0};
        for (var pair in growth.pares) for (var side=1;side<=2;side++) {
            var id=pair.ids[side];
            check(!structKeyExists(ids,id),"Prova duplicada no perfil feminino.");
            ids[id]=true;
            for (var leg in pair.km) {
                if (!leg[side+1]) continue;
                var key=id & "/" & (leg[1]+0);
                check(!structKeyExists(expected,key),"Percurso duplicado no mapa de pares.");
                expected[key]=[2024+side,leg[side+1]];
            }
        }
        for (var row in data.mulheres.linhas) {
            check(arrayLen(row)==5 && isNumeric(row[2]) && row[2]>0,"Linha inválida no perfil feminino.");
            key=row[1] & "/" & (row[2]+0);
            check(structKeyExists(expected,key) && expected[key][2]==row[3] && row[4]>=0 && row[5]>=0 &&
                row[4]==int(row[4]) && row[5]==int(row[5]) && row[4]+row[5]<=row[3],
                "O perfil feminino diverge do mapa na prova " & row[1] & ".");
            year=expected[key][1];
            totals[year].F+=row[4];
            totals[year].M+=row[3]-row[4]-row[5];
            totals[year].X+=row[5];
            structDelete(expected,key);
        }
        check(structIsEmpty(expected),"Faltam percursos no perfil feminino das provas comparáveis.");
        for (var cell in data.linhas) {
            if (cell[1]!="pares") continue;
            for (var i=6;i<=13;i++) totals[cell[2]][cell[5]]-=cell[i];
        }
        for (year in totals) for (var sex in totals[year])
            check(!totals[year][sex],"O perfil feminino das provas diverge do Panorama.");
        data.mulheres["regras"]=womenRules(ids);
    }

    // Marginais da distância por edição. Não exportar indivíduos nem cruzar idade com gênero.
    private array function halfProfiles(required struct events,required struct series) {
        var cells={};
        for (var year in [2025,2026]) for (var item in series[year]) {
            var id=item[1];
            if (isNull(item[2]) || band(events[id],item[2])!=5) continue;
            if (!structKeyExists(cells,id)) cells[id]=[id,0,0,0,[0,0,0,0,0,0,0,0]];
            for (var i=1;i<=8;i++) {
                var n=item[i+3];
                cells[id][2]+=n;
                if (item[3]=="F") cells[id][3]+=n;
                if (item[3]=="M") cells[id][4]+=n;
                cells[id][5][i]+=n;
            }
        }
        var ordered=structKeyArray(cells);
        arraySort(ordered,"numeric");
        var output=[];
        for (var key in ordered) if (cells[key][2]>0) arrayAppend(output,cells[key]);
        return output;
    }

    // O cadastro de percursos pode mudar mesmo quando a execução das idades é a mesma.
    // Reconsultar a cada consolidação sob a mesma transação do calendário.
    public void function refreshHalves(required struct data,required struct events,required string pairSql) {
        var sql=new estudo.includes.AnnualGrowth().calendarSource(pairSql) & "
        percursos_web AS (
          SELECT id_evento, bool_or(percurso_evento BETWEEN 21 AND 21.1) AS meia,
            bool_or(percurso_evento>=42 AND percurso_evento<43) AS mar
          FROM public.tb_evento_corridas_percursos
          WHERE tipo_corrida='rua' AND lower(trim(unidade_de_medida))='km'
            AND (percurso_evento BETWEEN 21 AND 21.1 OR (percurso_evento>=42 AND percurso_evento<43))
          GROUP BY id_evento
        )
        SELECT e.id_evento,coalesce(d.meia,false)::int AS meia,coalesce(d.mar,false)::int AS mar,
          (e.ativo IS TRUE AND (e.ranking IS NULL OR e.ranking<>'false'))::int AS escopo,
          (e.resultado_completo IS TRUE)::int AS completa
        FROM calendario_pr e LEFT JOIN percursos_web d USING(id_evento)
        WHERE e.na_janela AND e.tipo_corrida='rua' AND e.concluintes>0";
        var safe=new estudo.includes.SqlReadGuard().validate(sql);
        cfquery(name="local.q",datasource="runner_dba",timeout=120){writeOutput(preserveSingleQuotes(safe));}
        var totals={};
        var proofs=[];
        var indexed={};
        for (var item in q) indexed[item.id_evento]=item;
        var ids=structKeyArray(events);
        arraySort(ids,"numeric");
        for (var id in ids) {
            var event=events[id];
            if (!event.na_janela || event.tipo_corrida!="rua" || !(event.concluintes ?: 0)) continue;
            var counts=[event.id_evento,0,0,0,0,0];
            for (var leg in event.percursos) {
                var km=leg.percurso ?: 0;
                var index=listFind("5,10,21,42",int(km));
                if (index) counts[index+1]+=leg.concluintes;
                if (km>=21 && km<=21.1) counts[6]+=leg.concluintes;
            }
            if (!counts[4]) continue;
            check(structKeyExists(indexed,id),"Prova com 21 km fora do calendário.");
            var flags=indexed[id];
            // ID, 5, 10, 21, 42, 21 a 21,1, cadastro de 21 e 42, escopo do ranking, lista completa.
            arrayAppend(counts,[flags.meia,flags.mar,flags.escopo,flags.completa],true);
            totals[id]=counts[4];
            arrayAppend(proofs,counts);
        }
        var partial={};
        for (var year in [2025,2026]) partial[year]=[0,0,0,0,0,0,0,0,0,0];
        for (var row in data.meias.perfis) {
            check(arrayLen(row)==5 && structKeyExists(totals,row[1]) && totals[row[1]]==row[2] &&
                row[3]>=0 && row[4]>=0 && row[3]+row[4]<=row[2] && arrayLen(row[5])==8 &&
                arrayMin(row[5])>=0 && arraySum(row[5])==row[2],"Perfil de 21 km divergente da prova.");
            structDelete(totals,row[1]);
            var yearKey=events[row[1]].ano;
            partial[yearKey][1]+=row[3];
            partial[yearKey][2]+=row[4];
            for (var i=1;i<=8;i++) partial[yearKey][i+2]+=row[5][i];
        }
        check(structIsEmpty(totals),"Faltam provas no perfil dos 21 km.");
        for (var cell in data.linhas) {
            if (cell[1]!="brasil" || cell[4]!=5) continue;
            yearKey=cell[2];
            for (i=1;i<=8;i++) {
                if (cell[5]=="F") partial[yearKey][1]-=cell[i+5];
                if (cell[5]=="M") partial[yearKey][2]-=cell[i+5];
                partial[yearKey][i+2]-=cell[i+5];
            }
        }
        for (year in partial) check(!arrayMax(partial[year]) && !arrayMin(partial[year]),
            "O perfil de 21 km diverge do Panorama.");
        data.meias["provas"]=proofs;
        data.meias["consulta"]=dateFormat(now(),"yyyy-mm-dd");
    }

    public struct function build(required struct annual,required struct growth,required struct events,required string pairSql,required string ageSql) {
        var meta=annual.meta;
        var data={"edicao":growth.edicao,"corte":meta.anual_r2.corte,"idades":meta.idades_anual.execucao,
            "consulta":dateFormat(now(),"yyyy-mm-dd"),"linhas":[],"provas":{}};
        var series={};
        var counts={};
        var gaps={};
        var samples={};

        var cell=[];
        var id="";
        var e={};
        var year=0;
        var group="";
        var i=0;
        for (group in ["brasil","pares","controle"]) data.provas[group]=[[0,0,0,0,0],[0,0,0,0,0]];
        for (id in events) {
            e=events[id];
            if (!e.na_janela || isNull(e.concluintes) || e.concluintes<=0) continue;
            var byKm={};
            for (var item in e.percursos) {
                var distance=isNull(item.percurso) ? "?" : toString(item.percurso+0);
                byKm[distance]=(byKm[distance] ?: 0)+item.concluintes;
            }
            var size=0;
            for (var bracket in growth.portes) if (e.concluintes>=bracket.minimo) size++;
            counts[id]={remaining=e.concluintes,women=e.feminino ?: 0,km=byKm,size=size};
            // A ficha territorial soma as mesmas faixas por local, sem outra leitura de resultados.
            e.webAges=[0,0,0,0,0,0,0,0];
            gaps[id]=0;
            samples[id]={"brasil":size};
        }
        for (year in [2025,2026]) {
            var rows=extract(year==2025 ? previousSource(pairSql) : currentSource(meta,ageSql));
            series[year]=rows;
            for (cell in rows) {
                id=cell[1];
                check(structKeyExists(counts,id) && events[id].ano==year && arrayLen(cell)==11 && listFind("F,M,X",cell[3])>0,"Prova ou grupo de perfil inválido.");
                var amount=0;
                for (i=4;i<=11;i++){
                    check(cell[i]>=0,"Contagem etária negativa.");
                    amount+=cell[i];
                    events[id].webAges[i-3]+=cell[i];
                }
                distance=isNull(cell[2]) ? "?" : toString(cell[2]+0);
                check(structKeyExists(counts[id].km,distance),"Percurso fora do calendário da edição.");
                counts[id].km[distance]-=amount;
                counts[id].remaining-=amount;
                if (cell[3]=="F") counts[id].women-=amount;
                gaps[id]+=cell[11];
            }
        }
        for (id in counts) {
            check(!counts[id].remaining && !counts[id].women,"O perfil por prova diverge da fonte do calendário. Conferir a prova " & id & ".");
            for (distance in counts[id].km) check(!counts[id].km[distance],"O perfil por percurso diverge do calendário. Conferir a prova " & id & ".");
        }
        for (var pair in growth.pares) {
            var a=pair.ids[1];
            var b=pair.ids[2];
            for (id in [a,b]) {
                samples[id]["pares"]=counts[a].size;
                if (!gaps[a] && !gaps[b]) samples[id]["controle"]=counts[a].size;
            }
        }
        for (id in samples) for (group in samples[id]) data.provas[group][events[id].ano-2024][samples[id][group]]++;
        var cells={};
        // Mesmas contagens do Panorama, conservando a unidade de prova para
        // medir a composição. Reunir os percursos decimais de uma mesma classe.
        var audiences={};
        for (year in [2025,2026]) for (cell in series[year]) {
            id=cell[1];
            var bin=band(events[id],isNull(cell[2]) ? 0 : cell[2]);
            var audKey=id & "/" & bin & "/" & cell[3];
            if (!structKeyExists(audiences,audKey)) audiences[audKey]=[cell[1],bin,cell[3],0,0,0,0,0,0,0,0];
            for (i=4;i<=11;i++) audiences[audKey][i]+=cell[i];
            for (group in samples[id]) {
                size=samples[id][group]-1;
                var key=group & "/" & year & "/" & size & "/" & bin & "/" & cell[3];
                if (!structKeyExists(cells,key)) cells[key]=[group,year,size,bin,cell[3],0,0,0,0,0,0,0,0];
                for (i=4;i<=11;i++) cells[key][i+2]+=cell[i];
            }
        }
        var keys=structKeyArray(cells);
        arraySort(keys,"text");
        for (var keyName in keys) arrayAppend(data.linhas,cells[keyName]);
        data["publicos"]=[];
        var audKeys=structKeyArray(audiences);
        arraySort(audKeys,"text");
        for (audKey in audKeys) arrayAppend(data.publicos,audiences[audKey]);
        data["dupla"]=dualProfile(growth,series,gaps);
        data["meias"]={"perfis":halfProfiles(events,series)};
        data["mulheres"]={"linhas":womenRows(samples,series)};
        refreshWomen(data,growth);
        validate(annual,growth,data);
        return data;
    }

    // Conferir inclusive quando a fila reaproveita o perfil de outra edição.
    // Os três universos do Panorama se sobrepõem. Reconstituir cada um separadamente.
    public void function validateAudiences(required struct data,required struct growth,required struct events) {
        var ids={};
        var seen={};
        var balances={};
        var id="";
        var i=0;
        var row=[];
        for (id in events) {
            var race=events[id];
            if (!race.na_janela || isNull(race.concluintes) || race.concluintes<=0) continue;
            var size=-1;
            for (var bracket in growth.portes) if (race.concluintes>=bracket.minimo) size++;
            ids[id]={n=race.concluintes,f=race.feminino ?: 0,missing=0,groups={"brasil":size}};
        }
        for (row in data.publicos) {
            check(arrayLen(row)==11 && structKeyExists(ids,row[1]) && row[2]>=0 && row[2]<=10 &&
                listFind("F,M,X",row[3]),"Identificação inválida em públicos por idade.");
            var entry=ids[row[1]];
            var token=row[1] & "/" & row[2] & "/" & row[3];
            check(!structKeyExists(seen,token),"Célula duplicada em públicos por idade.");
            seen[token]=true;
            var amount=0;
            for (i=4;i<=11;i++) {
                check(row[i]>=0 && row[i]==fix(row[i]),"Contagem inválida em públicos por idade.");
                amount+=row[i];
            }
            entry.n-=amount;
            if (row[3]=="F") entry.f-=amount;
            entry.missing+=row[11];
        }
        for (id in ids) check(!ids[id].n && !ids[id].f,"Chegadas divergentes em públicos por idade na prova " & id & ".");
        for (var pair in growth.pares) {
            var initial=ids[pair.ids[1]].groups.brasil;
            var complete=!ids[pair.ids[1]].missing && !ids[pair.ids[2]].missing;
            for (id in pair.ids) {
                ids[id].groups["pares"]=initial;
                if (complete) ids[id].groups["controle"]=initial;
            }
        }
        for (row in data.linhas) {
            var key=row[1] & "/" & row[2] & "/" & row[3] & "/" & row[4] & "/" & row[5];
            balances[key]=arraySlice(row,6,8);
        }
        for (row in data.publicos) {
            id=row[1];
            for (var group in ids[id].groups) {
                key=group & "/" & events[id].ano & "/" & ids[id].groups[group] & "/" & row[2] & "/" & row[3];
                check(structKeyExists(balances,key),"Recorte de públicos fora do Panorama.");
                for (i=1;i<=8;i++) balances[key][i]-=row[i+3];
            }
        }
        for (key in balances) check(!arrayMin(balances[key]) && !arrayMax(balances[key]),
            "As faixas dos públicos por prova divergem do Panorama.");
    }

    public boolean function validate(required struct annual,required struct growth,required struct data) {
        validateDual(growth,data.dupla);
        var labels=["Até 19","20–29","30–39","40–49","50–59","60–69","70+"];
        var totals={"geral":[0,0,0,0,0,0,0,0],"F":[0,0,0,0,0,0,0,0],"M":[0,0,0,0,0,0,0,0]};
        var actual=0;
        var col=0;
        check(data.edicao==growth.edicao && data.corte==annual.meta.anual_r2.corte && data.corte==annual.meta.idades_anual.corte,"Edição ou corte de perfil divergente.");
        for (var row in data.linhas) {
            if (row[1]!="brasil" || row[2]!=2026) continue;
            for (col=1;col<=8;col++){
                totals.geral[col]+=row[col+5];
                if (row[5]!="X") totals[row[5]][col]+=row[col+5];
            }
        }
        for (var part in annual.comparacoes) {
            if (!listFind("idades_geral,idades_F,idades_M",part.serie)) continue;
            var sex=listLast(part.serie,"_");
            col=arrayFind(labels,part.categoria);
            if (!col) continue;
            check(part.atual.contagem==totals[sex][col] && (isNull(part.atual.denominador) || part.atual.denominador==arraySum(totals[sex])),
                "A cobertura por idade e gênero mudou desde a coleta. Atualize a fonte antes de consolidar.");
            actual++;
        }
        check(actual==21,"Séries de idade incompletas.");
        return true;
    }
}

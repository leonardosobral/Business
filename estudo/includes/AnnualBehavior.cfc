component output=false {
    // Executar na mesma transação READ ONLY (estudo_reader) que gerou o Panorama.
    // Só saem do PostgreSQL somas, contagens e medianas de grupos. Uma associação
    // a uma conta com e-mail confirmado não certifica a identidade de uma pessoa.
    private void function check(required boolean ok,required string message) {
        if (!arguments.ok) throw(type="Study.Validation",message=arguments.message);
    }

    private string function source(required struct ref,required string pairSql,required string ageSql) {
        var loader=new estudo.includes.AnnualGrowth();
        var calendar=loader.calendarSource(pairSql);
        var first=reFindNoCase("\bbruto\s+AS\s*\(\s*SELECT\s+f\.sexo\s*,",ageSql);
        check(first>0,"Conferir as origens de pares e de resultados da edição.");
        check(reFind("^2025-[0-9]{2}-[0-9]{2}$",ref.referencia) && reFind("^2026-[0-9]{2}-[0-9]{2}$",ref.corte),
            "Cortes de frequência inválidos.");
        // Mesmo recorte de 2026 da consulta de idades. O vínculo é o atual,
        // consultado pelo ID do resultado, da mesma forma para os dois anos.
        var current=left(ageSql,first-1);
        // Na revisão de 2025 há ajustes só agregados ou com reconciliação de
        // fichas. Não atribuir esses eventos a contas, nem procurar por nome.
        // As chegadas dessas provas permanecem no denominador nacional.
        var corrected=loader.sqlPosition(calendar,"\bconferencia15\s+AS\s+")>0;
        // Só a carga de 17/12 substitui os resultados operacionais da 31229 pela fato histórica.
        var historical31229=loader.sqlPosition(calendar,"\bFROM\s+estudo\.edicoes_2025_2026_20261217\b")>0;
        var exceptions=corrected ? "ano=2025 AND (id_evento IN (" & (historical31229 ? "31229,33797" : "33797") & ")
          OR EXISTS(SELECT 1 FROM conferencia15 x WHERE x.id_evento=c.id_evento))" : "false";
        var races=corrected ? "AND (e.id_evento<>36141 OR r.percurso=21)
          AND (e.id_evento<>36569 OR r.percurso=5)" : "";
        return calendar & loader.mapSource(pairSql) & "
  janelas AS (
    SELECT 2025 AS ano,DATE '" & ref.referencia & "' AS corte UNION ALL SELECT 2026,DATE '" & ref.corte & "'
  ),
  corridas AS MATERIALIZED (
    SELECT id_evento,ano,upper(trim(estado)) uf,data_final::date dia,tipo_corrida,concluintes,(" & exceptions & ") AS excluir
    FROM calendario_pr c WHERE na_janela AND concluintes>0 AND ano IN (2025,2026)
  ), associados AS MATERIALIZED (
    SELECT r.id_resultado,r.id_usuario,r.id_evento,r.percurso,r.sexo,
      CASE WHEN upper(trim(u.estado)) IN ('AC','AL','AM','AP','BA','CE','DF','ES','GO','MA','MG','MS','MT','PA','PB',
      'PE','PI','PR','RJ','RN','RO','RR','RS','SC','SE','SP','TO')
      AND upper(trim(u.pais)) IN ('BR','BRASIL','BRAZIL','BRA') THEN upper(trim(u.estado)) END AS uf_perfil
    FROM public.tb_resultados r JOIN public.tb_usuarios u ON u.id=r.id_usuario
    WHERE r.id_usuario>0 AND u.is_email_verified AND r.origem_resultado='oficial'
      AND r.homologado AND r.concluinte AND r.status_final=0
      AND NOT EXISTS(SELECT 1 FROM public.tb_resultados_desvincular d
         WHERE d.id_resultado=r.id_resultado AND d.id_usuario=r.id_usuario)
      AND NOT EXISTS(SELECT 1 FROM public.tb_resultados_vinculo v
         WHERE v.id_resultado=r.id_resultado AND v.id_usuario=r.id_usuario
           AND (v.vinculo_resultado IS NOT TRUE OR v.vinculo_aprovado IS NOT TRUE))
  ), atuais AS (
    " & current & "
    presentes AS (
      SELECT f.id_evento,f.percurso,f.sexo,r.id_usuario,r.uf_perfil
      FROM fato_pr f JOIN associados r ON r.id_resultado=f.id_resultado
      WHERE f.data_evento BETWEEN DATE '2026-01-01' AND DATE '" & ref.corte & "'
    ) SELECT * FROM presentes
  ), brutos AS (
    SELECT e.*,r.percurso,r.sexo,r.id_usuario,r.uf_perfil
    FROM corridas e JOIN associados r ON r.id_evento=e.id_evento
    WHERE e.ano=2025 AND NOT e.excluir " & races & "
    UNION ALL
    SELECT e.*,r.percurso,r.sexo,r.id_usuario,r.uf_perfil
    FROM corridas e JOIN atuais r ON r.id_evento=e.id_evento WHERE e.ano=2026
  ), chegadas AS MATERIALIZED (
    SELECT id_evento,ano,uf,dia,id_usuario,percurso,sexo,uf_perfil,
      CASE WHEN tipo_corrida='rua' AND percurso>0 THEN floor(percurso) END AS km
    FROM brutos
  ), presencas AS MATERIALIZED (
    SELECT ano,id_evento,dia,id_usuario,count(*) AS n,min(uf) AS uf,min(uf_perfil) AS uf_perfil,
      array_agg(DISTINCT percurso) FILTER(WHERE percurso>0) AS distancias,
      bool_or(km=5) cinco,bool_or(km=10) dez,bool_or(km=21) meia,bool_or(km=42) maratona
    FROM chegadas GROUP BY 1,2,3,4
  ), contas AS MATERIALIZED (
    SELECT ano,id_usuario,count(*) n,sum(n) vinculadas,min(dia) inicio,
      min(ano) OVER (PARTITION BY id_usuario) primeiro_ano,
      (array_agg(DISTINCT dia ORDER BY dia))[2]-min(dia) intervalo
    FROM presencas GROUP BY 1,2
  ), elegiveis AS (
    SELECT c.ano,c.id_usuario,c.inicio FROM contas c JOIN janelas j USING(ano)
    WHERE c.inicio<=j.corte-180
      AND EXISTS(SELECT 1 FROM presencas t WHERE t.id_usuario=c.id_usuario AND t.ano=c.ano AND t.dia=c.inicio AND t.cinco)
  ), movimentos AS (
    SELECT c.ano,c.id_usuario,min(p.dia-c.inicio) intervalo,
       bool_or(p.dez) dez,bool_or(p.meia) meia,bool_or(p.maratona) maratona
    FROM elegiveis c LEFT JOIN presencas p ON p.id_usuario=c.id_usuario AND p.ano=c.ano AND p.dia>c.inicio AND p.dia<=c.inicio+180
    GROUP BY 1,2
  ), coortes AS (
    SELECT ano,to_char(make_date(ano,1,1),'YYYY-MM-DD') inicio,
      to_char(corte-180,'YYYY-MM-DD') fim,180 AS dias,count(*) AS base,count(intervalo) outra,count(*) FILTER(WHERE dez) dez,
      count(*) FILTER(WHERE meia) meia,count(*) FILTER(WHERE maratona) maratona,
      percentile_cont(0.5) WITHIN GROUP (ORDER BY intervalo) intervalo
    FROM movimentos JOIN janelas USING(ano) GROUP BY ano,corte
    HAVING least(count(intervalo),count(*)-count(intervalo),count(*) FILTER(WHERE dez),count(*) FILTER(WHERE meia),
      count(*) FILTER(WHERE maratona))>=10
  ), presentes_por_prova AS (
    SELECT DISTINCT id_evento FROM presencas
  ), pares AS (
    SELECT m.*,x.id_evento IS NOT NULL AS primeiro,y.id_evento IS NOT NULL AS segundo
    FROM mapa m
    LEFT JOIN presentes_por_prova x ON x.id_evento=m.a
    LEFT JOIN presentes_por_prova y ON y.id_evento=m.b
  ), controles AS (
    SELECT unnest(ARRAY['todos','duas_bases','mesmos_percursos','ambos_anos']) AS grupo
  ), grupos AS (
    SELECT p.*,g.grupo
    FROM pares p CROSS JOIN controles g
    WHERE g.grupo IN ('todos','ambos_anos') OR (g.grupo='mesmos_percursos' AND p.mesmos=1)
      OR (g.grupo='duas_bases' AND p.primeiro AND p.segundo)
  ), usuarios AS (
    SELECT x.*,bool_or(x.ano=2026) OVER (PARTITION BY x.id_usuario) AS ativo FROM presencas x
  ), retorno AS (
    SELECT g.grupo,count(DISTINCT g.a) AS pares,count(DISTINCT g.a) FILTER(WHERE x.id_usuario IS NOT NULL) AS pares_base,
      count(DISTINCT g.a) FILTER(WHERE x.id_usuario IS NOT NULL AND g.segundo) AS pares_ambos,
      count(x.id_usuario) AS base,count(y.id_usuario) AS voltaram,
      count(y.id_usuario) FILTER(WHERE x.distancias && y.distancias) AS mesma,
      count(DISTINCT x.id_usuario) AS contas,count(DISTINCT y.id_usuario) AS recorrentes
    FROM grupos g LEFT JOIN usuarios x ON x.id_evento=g.a AND (g.grupo<>'ambos_anos' OR x.ativo)
    LEFT JOIN presencas y ON y.id_evento=g.b AND y.id_usuario=x.id_usuario
    GROUP BY 1
    HAVING count(DISTINCT y.id_usuario)>=10
      AND count(DISTINCT y.id_usuario) FILTER(WHERE x.distancias && y.distancias)>=10
      AND count(DISTINCT y.id_usuario) FILTER(WHERE NOT (x.distancias && y.distancias))>=10
  ), indicadores AS (
    SELECT ano,count(*) contas,sum(n) participacoes,sum(vinculadas) vinculadas,count(intervalo) com_intervalo,
      percentile_cont(0.5) WITHIN GROUP (ORDER BY intervalo) intervalo,
      CASE WHEN ano=2026 THEN count(*) FILTER(WHERE primeiro_ano=2026) END AS sem_anterior,
      jsonb_build_array(count(*) FILTER(WHERE n=1),count(*) FILTER(WHERE n=2),count(*) FILTER(WHERE n BETWEEN 3 AND 5),
        count(*) FILTER(WHERE n BETWEEN 6 AND 9),count(*) FILTER(WHERE n>=10)) frequencia
    FROM contas GROUP BY ano
    HAVING least(count(intervalo),count(*) FILTER(WHERE n=1),count(*) FILTER(WHERE n=2),count(*) FILTER(WHERE n BETWEEN 3 AND 5),
        count(*) FILTER(WHERE n BETWEEN 6 AND 9),count(*) FILTER(WHERE n>=10))>=10
      AND (ano=2025 OR least(count(*) FILTER(WHERE primeiro_ano=2026),count(*) FILTER(WHERE primeiro_ano=2025))>=10)
  ), deslocamentos AS (
    SELECT ano,count(DISTINCT id_evento) AS provas,
      count(uf_perfil) AS uf_informada,count(*) FILTER(WHERE uf<>uf_perfil) AS outra_uf
    FROM presencas GROUP BY ano
    HAVING least(count(DISTINCT id_usuario) FILTER(WHERE uf<>uf_perfil),
        count(DISTINCT id_usuario) FILTER(WHERE uf=uf_perfil))>=10
  ), calendario_anual AS (
    SELECT ano,sum(concluintes) chegadas,count(*) FILTER(WHERE excluir) excluidas,
      coalesce(sum(concluintes) FILTER(WHERE excluir),0) chegadas_excluidas FROM corridas GROUP BY ano
  ), anos AS (
    SELECT i.*,d.provas,d.uf_informada,d.outra_uf,t.chegadas,t.excluidas,t.chegadas_excluidas
    FROM indicadores i JOIN deslocamentos d USING(ano)
    JOIN calendario_anual t USING(ano)
  ), ufs AS (
    SELECT uf,least(count(DISTINCT id_usuario) FILTER(WHERE ano=2025),count(DISTINCT id_usuario) FILTER(WHERE ano=2026)) AS minimo
    FROM chegadas GROUP BY uf
  ), abertas AS (
    SELECT uf FROM ufs WHERE minimo>=10
    -- Garantir que o agregado residual, se necessário, contenha no mínimo 10 contas por ano.
    AND (NOT EXISTS(SELECT 1 FROM ufs WHERE minimo<10)
       OR uf<>(SELECT uf FROM ufs WHERE minimo>=10 ORDER BY minimo,uf LIMIT 1))
  ), eixos AS (
    SELECT ano,id_usuario,'uf' AS eixo,CASE WHEN uf IN (SELECT uf FROM abertas) THEN uf ELSE 'Demais UFs' END AS grupo
    FROM chegadas
    UNION ALL
    SELECT ano,id_usuario,'genero',CASE WHEN sexo='F' THEN 'Feminino' ELSE 'Masculino e não informado' END
    FROM chegadas
    UNION ALL
    SELECT ano,id_usuario,'distancia',CASE WHEN km IN (5,10,21,42) THEN concat(km::int,' km')
      WHEN km IS NULL THEN 'Fora do recorte de rua' ELSE 'Outras distâncias de rua' END
    FROM chegadas
  ), cobertura AS (
    SELECT ano,eixo,grupo,count(*) AS vinculadas FROM eixos GROUP BY 1,2,3
    HAVING count(DISTINCT id_usuario)>=10
  )
  SELECT jsonb_build_object(
    'consulta',to_char(current_date,'YYYY-MM-DD'),
    'anos',(SELECT jsonb_agg(to_jsonb(a) ORDER BY ano) FROM anos a),
    'retorno',(SELECT jsonb_agg(to_jsonb(r) ORDER BY CASE grupo WHEN 'todos' THEN 1 WHEN 'duas_bases' THEN 2
        WHEN 'mesmos_percursos' THEN 3 ELSE 4 END) FROM retorno r),
    'progressao',(SELECT to_jsonb(c) FROM coortes c WHERE ano=2025),
    'progressao_atual',(SELECT to_jsonb(c) FROM coortes c WHERE ano=2026),
    'cobertura',(SELECT jsonb_agg(to_jsonb(t) ORDER BY eixo,grupo,ano) FROM cobertura t)
  )::text AS payload";
    }

    // Os denominadores preservam todas as chegadas, inclusive as sem vínculo.
    private void function denominators(required struct data,required struct details,required struct events) {
        var totals={};
        var distances=["Outras distâncias de rua","5 km","Outras distâncias de rua","10 km",
            "Outras distâncias de rua","21 km","Outras distâncias de rua","Outras distâncias de rua",
            "42 km","Outras distâncias de rua","Fora do recorte de rua"];
        var row={};
        for (row in data.cobertura) {
            if (!structKeyExists(totals,row.ano)) totals[row.ano]={genero:{},distancia:{},uf:{}};
            totals[row.ano][row.eixo][row.grupo]=0;
        }
        for (var cell in details.linhas) {
            if (cell[1]!="brasil") continue;
            var sums=totals[cell[2]];
            var label=cell[5]=="F" ? "Feminino" : "Masculino e não informado";
            var band=distances[cell[4]+1];
            for (var j=6;j<=13;j++) {
                sums.genero[label]+=cell[j];
                sums.distancia[band]+=cell[j];
            }
        }
        for (var id in events) {
            var e=events[id];
            if (!e.na_janela || isNull(e.concluintes) || e.concluintes<=0) continue;
            var states=totals[e.ano].uf;
            var state=uCase(trim(e.estado));
            if (!structKeyExists(states,state)) state="Demais UFs";
            states[state]=(states[state] ?: 0)+e.concluintes;
        }
        for (row in data.cobertura) {
            row["chegadas"]=totals[row.ano][row.eixo][row.grupo];
            check(row.vinculadas>=10 && row.vinculadas<=row.chegadas,"Cobertura inconsistente na amostra vinculada.");
        }
    }

    public struct function build(required struct annual,required struct growth,required struct events,required string pairSql,
                                 required string ageSql,required struct details) {
        var ref=annual.meta.anual_r2.pares;
        check(ref.corte==annual.meta.corte && ref.corte==details.corte && details.edicao==growth.edicao,
            "Edição divergente na amostra vinculada.");
        var statement=source(ref,pairSql,ageSql);
        var safe=new estudo.includes.SqlReadGuard().validate(statement);
        cfquery(name="local.q",datasource="runner_dba",timeout=150){writeOutput(preserveSingleQuotes(safe));}
        var data=deserializeJSON(q.payload[1]);
        data["edicao"]=growth.edicao;
        data["corte"]=ref.corte;
        check(isArray(data.anos) && arrayLen(data.anos)==2 && isArray(data.cobertura) && isArray(data.retorno)
            && arrayLen(data.retorno)==4 && data.retorno[1].pares==arrayLen(growth.pares)
            && data.retorno[2].pares==data.retorno[1].pares_ambos && data.retorno[3].pares==ref.coorte_mesmos_percursos.pares,
            "Amostra de frequência ou de retorno insuficiente ou divergente.");
        denominators(data,details,events);
        for (var a in data.anos) {
            check(a.chegadas==ref.totais[a.ano] && a.contas==arraySum(a.frequencia)
                && a.com_intervalo<=a.contas-a.frequencia[1] && a.contas<=a.participacoes
                && a.participacoes<=a.vinculadas && a.vinculadas<=a.chegadas && a.provas<=ref.calendario[a.ano].com_concluintes
                && a.outra_uf<=a.uf_informada && a.uf_informada<=a.participacoes,"Frequência divergente do calendário.");
            for (var axis in ["genero","distancia","uf"]) {
                var total=0;
                var linked=0;
                for (var row in data.cobertura) {
                    if (row.ano!=a.ano || row.eixo!=axis) continue;
                    total+=row.chegadas;
                    linked+=row.vinculadas;
                }
                check(total==a.chegadas && linked==a.vinculadas,"O recorte de vínculos não fecha por " & axis & ".");
            }
            var progress=a.ano==2025 ? data.progressao : data.progressao_atual;
            check(progress.ano==a.ano && progress.base<=a.contas && progress.outra<=progress.base
                && progress.dez<=progress.outra && progress.meia<=progress.outra && progress.maratona<=progress.outra
                && progress.intervalo>=1 && progress.intervalo<=progress.dias,"Coorte de distância inválida.");
        }
        for (var r in data.retorno) {
            check(r.pares_ambos<=r.pares_base && r.pares_base<=r.pares && r.mesma<=r.voltaram
                && r.voltaram<=r.base && r.contas<=r.base && r.recorrentes<=r.contas && r.recorrentes<=r.voltaram
                && r.base<=data.anos[1].participacoes && r.voltaram<=data.anos[2].participacoes,"Retorno inconsistente nos pares.");
        }
        return data;
    }
}

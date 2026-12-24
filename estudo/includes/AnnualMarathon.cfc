component output=false {
    // A consolidação executa a consulta sob a mesma transação de leitura do notebook.
    private void function check(required boolean ok, required string context) {
        if (!arguments.ok) throw(type="Study.Validation", message="Maratonas. Conferir " & arguments.context & ".");
    }

    private string function positiveId(required any n) {
        check(reFind("^[1-9][0-9]{0,17}$",toString(arguments.n)) EQ 1, "o identificador da fonte");
        return toString(arguments.n);
    }

    private string function profile(required struct meta, required string marathonSql, required string ageSql) {
        var m=arguments.meta.maratonas;
        var guard=new estudo.includes.SqlReadGuard();
        var race=guard.validate(arguments.marathonSql);
        var age=guard.validate(arguments.ageSql);
        // Herdar as regras de seleção da execução indicada pela edição, inclusive a
        // exclusão de revezamentos quando já fizer parte do recorte de 42 km.
        var startRace=reFindNoCase("\bcandidatos\s+AS\s*\(",race);
        var source=reFindNoCase("\bFROM\s+fato_pr\s+r\b",race,max(1,startRace));
        var endRace=reFindNoCase("\)\s*,\s*totais\s+AS\s*\(",race,max(1,source));
        check(startRace>0 && source>startRace && endRace>source, "a seleção de 42 km");
        var prefix=left(race,source-1)&",r.data_evento,r.idade_range "&mid(race,source,endRace-source+1);

        // Reutilizar o cálculo anual de idade e seus complementos somente nas
        // chegadas da maratona. Não recalcular a idade da lista oficial de Floripa.
        var startAge=reFindNoCase("\bdados_idade\s+AS\s+",age);
        if (!startAge) startAge=reFindNoCase("\bbruto\s+AS\s*\(",age);
        var endAge=reFindNoCase("\)\s*,\s*classificados\s+AS\s+",age,max(1,startAge));
        check(startAge>0 && endAge>startAge,"o cálculo de idade");
        var agePart=mid(age,startAge,endAge-startAge+1);
        check(reFindNoCase("\bFROM\s+fato_pr\s+f\b",agePart)>0,"a base de idade");
        agePart=reReplaceNoCase(agePart,"\bFROM\s+fato_pr\s+f\b","FROM mar_idades f","one");
        var restored=structKeyExists(m,"floripa") && isStruct(m.floripa) && m.floripa.status=="restaurado";
        var officialRun=restored ? positiveId(m.floripa.execucao) : "0";
        var officialCell=restored ? positiveId(m.floripa.celula) : "0";
        var sql=prefix&",
        mar_auditoria AS (
            SELECT (x->>'id_evento')::int AS id_evento,(x->>'elegiveis')::int AS n,
                   (x->>'revezamentos_no_recorte')::int AS revezamentos
            FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows'->0->'payload'->'auditoria') x
            WHERE r.id="&positiveId(m.execucao)&" AND r.cell_id="&positiveId(m.celula)&"
              AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=1
        ), mar_oficial AS (
            SELECT (result->'rows'->0->'payload'->>'id_evento')::int AS id_evento,
                   (result->'rows'->0->'payload'->'classificados_geral_elite'->>'concluintes')::int AS total,
                   (result->'rows'->0->'payload'->'classificados_geral_elite'->>'feminino')::int AS f,
                   (result->'rows'->0->'payload'->'classificados_geral_elite'->>'masculino')::int AS m
            FROM estudo.notebook_runs
            WHERE id="&officialRun&" AND cell_id="&officialCell&" AND result->'rows'->0->'payload'->>'ano'='2026'
              AND frozen AND status='ok' AND NOT truncated AND row_count=1
        ), mar_provas AS (
            SELECT id_evento,count(*) AS n FROM base GROUP BY id_evento
        ), mar_idades AS (
            SELECT * FROM base b WHERE NOT EXISTS (SELECT 1 FROM mar_oficial o WHERE b.id_evento=o.id_evento)
        ), "&agePart&",
        mar_perfil AS (
            SELECT coalesce(d.ordem,8) AS ordem,n.sexo,n.n,n.idade IS NOT NULL AS nascimento
            FROM normal n LEFT JOIN decadas d ON n.intervalo <@ d.limite
            UNION ALL SELECT 8,'F',f,false FROM mar_oficial
            UNION ALL SELECT 8,'M',m,false FROM mar_oficial
            UNION ALL SELECT 8,NULL,total-f-m,false FROM mar_oficial
        ), mar_faixas AS (
            SELECT d.ordem,d.rotulo,coalesce(sum(n),0)::int AS total,
                   coalesce(sum(n) FILTER (WHERE sexo='F'),0)::int AS ""F"",
                   coalesce(sum(n) FILTER (WHERE sexo='M'),0)::int AS ""M"",
                   coalesce(sum(n) FILTER (WHERE sexo IS NULL OR sexo NOT IN ('F','M')),0)::int AS ignorado
            FROM (SELECT ordem,rotulo FROM decadas UNION ALL SELECT 8,'Sem idade definida') d
            LEFT JOIN mar_perfil USING (ordem) GROUP BY d.ordem,d.rotulo
        )
        SELECT jsonb_build_object(
            'confere',NOT EXISTS (SELECT 1 FROM mar_provas a FULL JOIN mar_auditoria b USING (id_evento)
                                  WHERE coalesce(a.n,0)<>coalesce(b.n,0)),
            'total',sum(total),'F',sum(""F""),'M',sum(""M""),'ignorado',sum(ignorado),
            'idade_conhecida',sum(total) FILTER (WHERE ordem<8),
            'idade_ignorada',sum(total) FILTER (WHERE ordem=8),
            'por_nascimento',(SELECT coalesce(sum(n),0) FROM mar_perfil WHERE nascimento),
            'por_categoria',(SELECT coalesce(sum(n),0) FROM mar_perfil WHERE NOT nascimento AND ordem<8),
            'floripa',(SELECT jsonb_build_object('total',total,'F',f,'M',m,'idade_ignorada',total,
                       'id_evento',id_evento,'execucao',"&officialRun&") FROM mar_oficial),
            'revezamentos_excluidos',(SELECT sum(revezamentos) FROM mar_auditoria),
            'provas',(SELECT jsonb_object_agg(id_evento::text,n) FROM mar_provas),
            'faixas',jsonb_agg(to_jsonb(t) ORDER BY ordem)
        )::text AS payload FROM mar_faixas t";
        sql=guard.validate(sql);
        var result=queryNew("");
        cfquery(name="local.result",datasource="runner_dba",timeout=50){writeOutput(preserveSingleQuotes(sql));}
        check(result.recordCount==1, "a distribuição por idade e sexo");
        return result.payload[1];
    }

    public string function build(required struct meta, required struct growth, required struct events, required string marathonSql, required string ageSql) {
        var places={};
        var pairs=[];
        var row={};
        var id="";
        var event={};
        for (row in arguments.meta.maratonas_cadastro.auditoria) {
            if (row.elegiveis<=0) continue;
            id=positiveId(row.id_evento);
            check(structKeyExists(arguments.events,id) && !structKeyExists(places,id),"o calendário de maratonas");
            event=arguments.events[id];
            check(event.ano==row.ano && event.data_final==row.data_final && len(trim(event.cidade))>0 &&
                  reFind("^[A-Z]{2}$",event.estado)==1,"a data e a sede da maratona");
            places[id]=[event.cidade,event.estado];
        }
        for (row in arguments.growth.pares) {
            if (structKeyExists(places,row.ids[1]) && structKeyExists(places,row.ids[2])) arrayAppend(pairs,row.ids);
        }
        var payload='{"edicao":' & positiveId(arguments.growth.edicao) & ',"sedes":' & serializeJSON(places) &
                    ',"pares":' & serializeJSON(pairs) & ',"perfil":' & profile(arguments.meta,arguments.marathonSql,arguments.ageSql) & '}';
        validate(arguments.meta,arguments.growth,deserializeJSON(payload));
        return payload;
    }

    public boolean function validate(required struct meta, required struct growth, required struct extra) {
        var m=arguments.meta.maratonas;
        var c=arguments.meta.maratonas_cadastro;
        var p=arguments.extra.perfil;
        var restored=structKeyExists(m,"floripa") && isStruct(m.floripa) && m.floripa.status=="restaurado";
        var n=0;
        var row={};
        var id="";
        var ids={};
        var races={"2025":0,"2026":0};
        var sums={"2025":0,"2026":0};
        check(arguments.growth.edicao==arguments.extra.edicao && m.corte==arguments.meta.anual_r2.corte &&
              m.corte==c.corte && m.corte==arguments.meta.idades_anual.corte && p.confere &&
              !arrayLen(m.bloqueadas) && m.elegiveis_podio==10 && m.eventos>=10 && m.top10_concluintes>0 &&
              m.top10_concluintes<=m.concluintes, "a edição e a cobertura de desempenho");
        check((restored && !isNull(p.floripa) && isStruct(p.floripa) && p.floripa.execucao==m.floripa.execucao &&
              p.floripa.total==m.floripa.concluintes && p.floripa.F+p.floripa.M<=p.floripa.total) ||
              (!restored && isNull(p.floripa)), "a lista oficial");
        // A primeira edição não carregava o identificador da fonte oficial.
        var officialId=restored ? (structKeyExists(p.floripa,"id_evento") ? p.floripa.id_evento : 34529) : 0;
        for (row in c.auditoria) {
            if (row.elegiveis<=0) continue;
            id=positiveId(row.id_evento);
            check(!structKeyExists(ids,id) && structKeyExists(arguments.extra.sedes,id) &&
                  structKeyExists(races,row.ano),"as provas de 42 km");
            ids[id]=row.ano;
            races[row.ano]++;
            // A lista da edição pode vir ajustada. O controle anual do cadastro
            // e a consulta por evento sempre usam a base operacional.
            var original=id==officialId ? m.floripa.concluintes_operacionais : row.elegiveis;
            check(row.elegiveis==original || (id==officialId && row.elegiveis==m.floripa.concluintes), "o volume oficial");
            sums[row.ano]+=original;
            if (row.ano==2026 && structKeyExists(p,"provas")) check(p.provas[id]==original, "o volume por prova");
        }
        check(arrayLen(c.linhas)==2 && structCount(arguments.extra.sedes)==structCount(ids) && m.eventos==races["2026"],
              "o número de provas e sedes");
        for (row in c.linhas) check(row.elegiveis_total==races[row.ano] && row.participacoes_elegiveis==sums[row.ano],
                                   "as contagens do cadastro");
        if (restored) {
            check(ids[officialId]==2026, "a substituição de Floripa");
            sums["2026"]+=m.floripa.concluintes-m.floripa.concluintes_operacionais;
        }
        check(sums["2026"]==m.concluintes && (structKeyExists(p,"provas") ? structCount(p.provas)==m.eventos : true) &&
              p.total==m.concluintes && arrayLen(p.faixas)==8 && p.total==p.idade_conhecida+p.idade_ignorada &&
              p.idade_ignorada==p.faixas[8].total && p.por_nascimento+p.por_categoria==p.idade_conhecida, "as idades");
        var totals={"F":0,"M":0,"ignorado":0};
        var k="";
        for (row in p.faixas) {
            n++;
            check(row.ordem==n && row.total==row.F+row.M+row.ignorado,"a distribuição das faixas");
            for (k in totals) {
                check(row[k]>=0,"o saldo por gênero");
                totals[k]+=row[k];
            }
        }
        for (k in totals) check(totals[k]==p[k],"a classificação por gênero");
        var used={};
        var registered={};
        for (row in arguments.growth.pares) {
            if (structKeyExists(ids,row.ids[1]) && structKeyExists(ids,row.ids[2])) registered[row.ids[1]]=row.ids[2];
        }
        for (row in arguments.extra.pares) {
            check(ids[row[1]]==2025 && ids[row[2]]==2026 && registered[row[1]]==row[2] &&
                  !structKeyExists(used,row[1]) && !structKeyExists(used,row[2]) &&
                  arguments.extra.sedes[row[1]][2]==arguments.extra.sedes[row[2]][2], "os pares de maratonas");
            used[row[1]]=true;
            used[row[2]]=true;
        }
        check(arrayLen(arguments.extra.pares)==structCount(registered),"a quantidade de pares de maratonas");
        return true;
    }
}

component output=false {
    private void function check(required boolean ok,required string message) {
        if (!arguments.ok) throw(type="Study.Validation",message=arguments.message);
    }

    // O calendário possui códigos municipais ausentes ou divergentes. A resolução
    // pelo nome da sede e UF usa a mesma referência IBGE nos dois anos do leitor.
    public struct function build(required numeric runId,required string cutoff,required struct events) {
        var output={"edicao":arguments.runId,"corte":cutoff,"locais":[],"eventos":[],"comparador":[]};
        var cities={};
        var ids=structKeyArray(events);
        arraySort(ids,"numeric");
        for (var id in ids) {
            var e=events[id];
            if (!e.na_janela) continue;
            var uf=uCase(trim(e.estado ?: ""));
            var name=trim(e.cidade ?: "");
            var key=uf & "|" & name;
            if (!structKeyExists(cities,key)) {
                // Por sede e ano, oito contagens etárias, seguidas das cinco faixas de distância.
                arrayAppend(output.locais,[uf,name,[0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0]]);
                cities[key]=arrayLen(output.locais);
            }
            var place=cities[key];
            var n=e.concluintes ?: 0;
            var road=e.tipo_corrida=="rua";
            // id, data final, nome, índice local (base zero), coleta, chegadas, femininas, rua.
            arrayAppend(output.eventos,[e.id_evento,left(e.data_final,10),e.nome_evento ?: "",place-1,
                (e.registros_coletados ?: 0)>0 ? 1 : 0,n,e.feminino ?: 0,road ? 1 : 0]);
            if (!n) continue;
            var profile=output.locais[place][e.ano-2022];
            for (var i=1;i<=8;i++) profile[i]+=e.webAges[i];
            // Marginais distintas por prova. Não cruzar faixas de idade com distância ou sexo.
            var distances=[];
            for (var leg in e.percursos) {
                var km=leg.percurso ?: 0;
                var col=!road || km<=0 ? 13 : (km<6 ? 9 : (km<11 ? 10 : (km<30 ? 11 : 12)));
                profile[col]+=leg.concluintes;
                if (e.ano==2026 && leg.concluintes>0) arrayAppend(distances,[km,leg.concluintes]);
            }
            if (e.ano==2026) arrayAppend(output.comparador,[e.id_evento,e.webAges,distances]);
            output.locais[place][e.ano-2022]=profile;
        }
        return output;
    }

    // Aplica-se tanto ao cálculo inicial como ao reaproveitamento da mesma fonte congelada.
    private void function validateComparison(required struct geo) {
        var pending={};
        var byPlace={};
        for (var e in geo.eventos) {
            if (left(e[2],4)!=2026 || !e[6]) continue;
            pending[e[1]]=e;
            if (!structKeyExists(byPlace,e[4])) byPlace[e[4]]=duplicate(geo.locais[e[4]+1][4]);
        }
        for (var row in geo.comparador) {
            check(arrayLen(row)==3 && structKeyExists(pending,row[1]) && arrayLen(row[2])==8,
                "Identificação de prova inválida no comparador.");
            var race=pending[row[1]];
            var remaining=byPlace[race[4]];
            var ages=row[2];
            check(arrayMin(ages)>=0 && arraySum(ages)==race[6],"Faixas etárias divergentes no comparador.");
            for (var i=1;i<=8;i++) remaining[i]-=ages[i];
            var volume=0;
            for (var leg in row[3]) {
                check(arrayLen(leg)==2 && isNumeric(leg[1]) && leg[2]>0,"Distância inválida no comparador.");
                var km=leg[1];
                var col=!race[8] || km<=0 ? 13 : (km<6 ? 9 : (km<11 ? 10 : (km<30 ? 11 : 12)));
                remaining[col]-=leg[2];
                volume+=leg[2];
            }
            check(volume==race[6],"Chegadas por distância divergentes no comparador.");
            byPlace[race[4]]=remaining;
            structDelete(pending,row[1]);
        }
        check(structIsEmpty(pending),"Provas ausentes no comparador.");
        for (var key in byPlace) check(!arrayMin(byPlace[key]) && !arrayMax(byPlace[key]),
            "Perfil do comparador divergente da ficha territorial.");
    }

    public void function validate(required struct geo,required struct annual,required struct growth,required struct details) {
        check(geo.edicao==growth.edicao && geo.corte==annual.meta.corte && arrayLen(geo.locais)>0,
            "Corte ou edição territorial divergente.");
        var months={};
        var states={};
        var ids={};
        var totals={};
        for (var e in geo.eventos) {
            var day=e[2];
            var yr=left(day,4);
            var slot=left(day,7);
            var uf=geo.locais[e[4]+1][1];
            var n=e[6];
            check(arrayLen(e)==8 && !structKeyExists(ids,e[1]) && n>=0 && e[7]>=0 && e[7]<=n &&
                reFind("^202[56]-[0-9]{2}-[0-9]{2}$",day)==1 && isDate(day) && compare(right(day,5),right(geo.corte,5))<=0,
                "Registro inválido no calendário territorial.");
            ids[e[1]]=[yr,uf,n];
            if (yr==2026) states[uf]=(states[uf] ?: 0)+n;
            var key=yr & "/" & e[4];
            totals[key]=(totals[key] ?: 0)+n;
            if (!structKeyExists(months,slot)) months[slot]=[0,0,0,0,0];
            var m=months[slot];
            m[1]++;
            m[2]+=e[5];
            if (n>0) m[3]++;
            m[4]+=n;
            m[5]+=e[7];
            months[slot]=m;
        }
        for (var pair in growth.pares) {
            var a=ids[pair.ids[1]];
            var b=ids[pair.ids[2]];
            check(a[1]==2025 && b[1]==2026 && a[2]==b[2] && a[2]==pair.uf && a[3]>0 && b[3]>0,
                "Vínculo territorial inconsistente entre edições.");
        }
        validateComparison(geo);
        var checked=0;
        for (var item in annual.comparacoes) {
            if (item.serie!="ufs") continue;
            check((states[item.categoria] ?: 0)==item.atual.contagem,"UF divergente da série nacional.");
            checked++;
        }
        check(checked>0,"Série territorial indisponível.");
        for (yr in [2025,2026]) {
            var women=0;
            for (var j=1;j<=12;j++) {
                var month=annual.comparativo.provas.mensais[j];
                slot=yr & "-" & numberFormat(j,"00");
                m=months[slot] ?: [0,0,0,0,0];
                check(m[1]==month["cadastradas_" & yr] && m[2]==month["coletadas_" & yr] &&
                    m[3]==month["elegiveis_" & yr] && m[4]==annual.comparativo.mensais[j]["resultados_" & yr],
                    "Calendário territorial divergente em " & slot & ".");
                women+=m[5];
            }
            var expected=[0,0,0,0,0,0,0,0,0,0,0,0,0];
            var bins=[9,9,10,10,11,11,11,12,12,12,13];
            for (var row in details.linhas) {
                if (row[1]!="brasil" || row[2]!=yr) continue;
                for (var k=1;k<=8;k++) {
                    expected[k]+=row[k+5];
                    expected[bins[row[4]+1]]+=row[k+5];
                    if (row[5]=="F") women-=row[k+5];
                }
            }
            for (var i=1;i<=arrayLen(geo.locais);i++) {
                var values=geo.locais[i][yr-2022];
                var amount=totals[yr & "/" & (i-1)] ?: 0;
                check(arraySum(values)==2*amount && arrayMin(values)>=0,"Perfil municipal inconsistente.");
                for (k=1;k<=13;k++) expected[k]-=values[k];
            }
            check(!women && !arrayMin(expected) && !arrayMax(expected),"Diferença de idade, gênero ou distância nas fichas territoriais.");
        }
    }
}

<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="_guard.cfm"/>
<cfscript>
// A fixed notebook run and an optional single-row receipt. This page never
// scans results, reruns notebook SQL or switches the annual reader's source.
function cargaNumero(required numeric valor) {
    return replace(numberFormat(arguments.valor,","),",",".","all");
}
function cargaData(required string iso) {
    return right(arguments.iso,2) & "/" & mid(arguments.iso,6,2) & "/" & left(arguments.iso,4);
}
function cargaPercentual(required numeric parte,required numeric total) {
    if(!arguments.total) return "—";
    return replace(numberFormat(100*arguments.parte/arguments.total,"0.0"),".",",") & "%";
}
cargaMeses=["Janeiro","Fevereiro","Março","Abril","Maio","Junho","Julho","Agosto","Setembro","Outubro","Novembro","Dezembro"];
cargaOpcoes={datasource="runner_dba",timeout=5};
cargaAnos=[2025,2026];
cargaTotais={};
cargaControleOK=false;
cargaEstado="pending";
cargaDivergencias=[];
cargaReciboData="";
cargaStatus="";
cargaFisica={};
try {
    cargaControle=queryExecute("
        SELECT CAST(r.result->'rows' AS text) AS meses_json,
            to_char(r.frozen_at AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS congelado,
            to_regclass('estudo.fat_perfil_br_2026_20261216_audit') IS NOT NULL AS tem_recibo
        FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
        JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id
        WHERE r.id=360 AND r.cell_id=460 AND r.cell_version=1 AND n.notebook_id=69 AND n.caderno_id=6
          AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=24
          AND jsonb_array_length(r.result->'rows')=24",{},cargaOpcoes);
    if(cargaControle.recordCount!=1) throw(type="Study.Missing",message="Conferir congelamento.");
    cargaLinhas=deserializeJSON(cargaControle.meses_json[1]);
    for(cargaAno in cargaAnos) {
        cargaResumo={cadastradas=0,coletadas=0,com_conclusoes=0,participacoes=0,femininas=0};
        for(cargaMes=1;cargaMes<=12;cargaMes++) {
            cargaItem=cargaLinhas[(cargaAno-2025)*12+cargaMes];
            if(cargaItem.ano!=cargaAno || cargaItem.mes!=cargaMes || compare(cargaItem.corte,cargaAno&"-12-16")!=0
                || cargaItem.coletadas>cargaItem.cadastradas || cargaItem.com_conclusoes>cargaItem.coletadas
                || cargaItem.femininas>cargaItem.participacoes || cargaItem.participacoes<=0)
                throw(type="Study.Invalid",message="Conferir competência.");
            for(cargaCampo in cargaResumo) cargaResumo[cargaCampo]+=cargaItem[cargaCampo];
        }
        cargaResumo.ultima_prova=cargaItem.ultima_prova;
        cargaTotais[cargaAno]=cargaResumo;
    }
    cargaControleOK=true;
} catch(any cargaErroControle) {
    cfheader(statuscode=409);
}
if(cargaControleOK && cargaControle.tem_recibo[1]) {
    try {
        cargaRecibo=queryExecute("
            SELECT status,to_char(loaded_at AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS hora,
                   to_char(cutoff,'YYYY-MM-DD') AS corte, CAST(periodos AS text) AS periodos_json,
                   CAST(monthly_rows AS text) AS meses_json, CAST(quality->>'fact' AS bigint) AS total_fato
            FROM estudo.fat_perfil_br_2026_20261216_audit WHERE singleton",{},cargaOpcoes);
        if(cargaRecibo.recordCount!=1) throw(type="Study.Missing",message="Recibo ausente.");
        cargaReciboData=cargaRecibo.hora[1];
        cargaStatus=cargaRecibo.status[1];
        if(compare(cargaRecibo.corte[1],"2026-12-16")!=0) arrayAppend(cargaDivergencias,"Corte da carga diferente de 16/12/2026.");
        if(cargaStatus!="ready_for_review") arrayAppend(cargaDivergencias,"Conferir o estado da carga.");
        // The receipt also includes full-year 2025. Never use that row against partial December 2026.
        for(cargaPeriodo in deserializeJSON(cargaRecibo.periodos_json[1])) {
            if(listFind("2025,2026",cargaPeriodo.ano) && compare(cargaPeriodo.fim,cargaPeriodo.ano&"-12-16")==0) {
                if(structKeyExists(cargaFisica,cargaPeriodo.ano)) throw(type="Study.Invalid",message="Período repetido.");
                cargaFisica[cargaPeriodo.ano]=cargaPeriodo;
            }
        }
        for(cargaAno in cargaAnos) {
            cargaPeriodo=cargaFisica[cargaAno];
            cargaResumo=cargaTotais[cargaAno];
            if(cargaPeriodo.cadastradas!=cargaResumo.cadastradas || cargaPeriodo.com_coleta!=cargaResumo.coletadas
                || cargaPeriodo.com_concluintes!=cargaResumo.com_conclusoes || cargaPeriodo.participacoes!=cargaResumo.participacoes
                || compare(cargaPeriodo.ultima_prova,cargaResumo.ultima_prova)!=0)
                arrayAppend(cargaDivergencias,"Conferir totais ou última prova de "&cargaAno&".");
        }
        cargaMesesFisicos=deserializeJSON(cargaRecibo.meses_json[1]);
        if(arrayLen(cargaMesesFisicos)!=12 || cargaRecibo.total_fato[1]!=cargaTotais[2026].participacoes)
            arrayAppend(cargaDivergencias,"Conferir o total de linhas da tabela de 2026.");
        for(cargaMes=1;cargaMes<=12;cargaMes++) {
            if(compare(cargaMesesFisicos[cargaMes].month,"2026-"&numberFormat(cargaMes,"00")&"-01")!=0
                || cargaMesesFisicos[cargaMes].rows!=cargaLinhas[12+cargaMes].participacoes)
                arrayAppend(cargaDivergencias,"Conferir "&lCase(cargaMeses[cargaMes])&" de 2026.");
        }
        cargaEstado=arrayLen(cargaDivergencias)?"review":"matched";
    } catch(any cargaErroRecibo) {
        cargaEstado="unavailable";
    }
}
// Each comparison is bound to a reviewed cell version, never the most recent live query.
cargaAnaliseOK=false;
if(cargaControleOK && cargaEstado=="matched") {
    try {
        cargaAnalise=queryExecute("
            SELECT CAST(r.result->'rows'->0 AS text) AS indicador,r.row_count
            FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
            WHERE c.notebook_id=69 AND r.cell_version=1 AND r.frozen AND r.status='ok' AND NOT r.truncated
              AND ((r.id=362 AND r.cell_id=465 AND r.row_count=1)
                OR (r.id=363 AND r.cell_id=466 AND r.row_count=1)
                OR (r.id=364 AND r.cell_id=467 AND r.row_count>0))
            ORDER BY r.id",{},cargaOpcoes);
        if(cargaAnalise.recordCount!=3) throw(type="Study.Missing",message="Conferir análises congeladas.");
        cargaQualidade=deserializeJSON(cargaAnalise.indicador[1]);
        cargaRecorte=deserializeJSON(cargaAnalise.indicador[2]).payload;
        cargaMesmas=cargaRecorte.coorte_pareada;
        cargaGrupos=[cargaMesmas,cargaRecorte.somente_vinculo_cadastrado,cargaRecorte.somente_nome_normalizado,cargaRecorte.coorte_mesmos_percursos];
        cargaRotulos=["Todas as provas pareadas","Por vínculo cadastrado","Por nome normalizado","Com as mesmas distâncias"];
        cargaAnaliseOK=cargaQualidade.divergencias==0 && cargaQualidade.provas==cargaTotais[2026].com_conclusoes
            && cargaQualidade.participacoes==cargaTotais[2026].participacoes && cargaRecorte.totais[2026]==cargaTotais[2026].participacoes
            && cargaRecorte.totais[2025]==cargaTotais[2025].participacoes && cargaRecorte.corte=="2026-12-16"
            && cargaRecorte.referencia=="2025-12-16" && cargaMesmas.pares==cargaGrupos[2].pares+cargaGrupos[3].pares;
    } catch(any cargaErroAnalise) {
        cargaAnaliseOK=false;
    }
}
function variacaoCarga(required numeric anterior,required numeric atual) {
    if(!arguments.anterior) return "—";
    return (arguments.atual>arguments.anterior?"+":"") & replace(numberFormat((arguments.atual/arguments.anterior-1)*100,"0.00"),".",",") & "%";
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow">
<title>Conferência da carga anual · Brasil que Corre Provas 2026</title>
<link rel="stylesheet" href="/assets/css/business-ui.css">
<link rel="stylesheet" href="/estudos/lancamento/lancamento.css?v=anual-20261216">
<style>
section{margin-top:26px}
.summary strong{display:block;text-decoration:none;font:900 clamp(29px,3.3vw,42px)/1.15 LibreFranklin,sans-serif;margin:12px 0 9px}
.summary span{letter-spacing:.4px}
.summary p{font-size:14px;color:var(--muted);margin:0}
.receipt{padding:20px 22px;background:white;border-radius:12px;border-left:5px solid var(--yellow)}
.receipt.matched{border-color:var(--ok)}
.receipt.review,.receipt.unavailable{border-color:var(--error)}
.receipt h2{font-size:22px}
.receipt p,.receipt .utility,.table-wrap,section>.note{margin-top:10px}
.table-wrap{overflow:auto;border:1px solid var(--line);border-radius:10px;background:white}
.table-wrap:focus-visible{outline:3px solid var(--yellow)}
table{border-spacing:0;width:100%;font-size:14px;font-variant-numeric:tabular-nums;text-align:right;white-space:nowrap}
th,td{padding:10px 13px;border-bottom:1px solid #ddd}
thead th,tfoot th,tfoot td{background:#eee;font-weight:600}
th:first-child{text-align:left}
tbody th,tfoot th{position:sticky;left:0;background:white}
tfoot th,tfoot td{background:#fff3d5}
tbody tr:last-child>*{border-bottom:0}
tbody tr:hover>*{background:#fffaed}
.details{margin-top:18px}
.details summary{font-weight:600}
.details p{margin-top:8px}
@media(min-width:801px){.summary{grid-template-columns:repeat(3,minmax(0,1fr))}}
@media(max-width:800px){.summary{grid-template-columns:1fr;gap:10px}.summary .card{padding:16px}th,td{padding:8px 12px}.receipt{padding:16px}}
</style>
</head>
<body>
<header><div class="wrap top">
<a href="/estudos/" class="brand">ROAD RUNNERS <small>BUSINESS</small></a>
<a href="/estudos/lancamento/">← Central de lançamento</a>
</div></header>
<main class="wrap">
<div class="launch-intro">
  <div><p class="eyebrow">BRASIL QUE CORRE PROVAS · USO INTERNO</p>
    <h1>Conferência da carga anual</h1>
    <p><strong>De 1º de janeiro a 16 de dezembro</strong> em 2025 e 2026. Os dois períodos são parciais. O fechamento exige uma nova coleta até 31/12.</p>
  </div>
  <a class="button" href="/estudo/?caderno=6&amp;secao=69">Abrir controle no notebook →</a>
</div>
<cfif NOT cargaControleOK>
<section class="receipt unavailable"><h2>Controle mensal indisponível</h2><p>Confira a seção 69 do notebook, célula 460, execução 360. São necessários 12 meses válidos em cada ano.</p></section>
<cfelse>
<cfoutput>
<section aria-labelledby="source">
<h2 id="source">Controle congelado no notebook</h2>
<p class="note">Seção 69 · Célula 460 · Execução 360 · #encodeForHTML(cargaControle.congelado[1])# em Brasília</p>
<div class="cards summary">
  <div class="card"><span>PARTICIPAÇÕES EM 2026</span><strong>#cargaNumero(cargaTotais[2026].participacoes)#</strong><p>Em 2025, #cargaNumero(cargaTotais[2025].participacoes)# no mesmo período.</p></div>
  <div class="card"><span>PROVAS COM COLETA EM 2026</span><strong>#cargaNumero(cargaTotais[2026].coletadas)#</strong><p>#cargaPercentual(cargaTotais[2026].coletadas,cargaTotais[2026].cadastradas)# das #cargaNumero(cargaTotais[2026].cadastradas)# provas cadastradas.</p></div>
  <div class="card"><span>ÚLTIMA PROVA COM CONCLUSÕES</span><strong>#encodeForHTML(cargaData(cargaTotais[2026].ultima_prova))#</strong><p>Data da prova mais recente com participações elegíveis no recorte de 2026.</p></div>
</div>
<p class="note">Uma mesma pessoa pode concluir várias provas. As diferenças de volume entre os anos também refletem a cobertura da coleta.</p>
<div class="table-wrap" tabindex="0" role="region" aria-label="Totais do controle por ano">
<table aria-label="Controle de 1º de janeiro a 16 de dezembro">
<thead><tr><th scope="col">Ano</th><th scope="col">Cadastradas</th><th scope="col">Com coleta</th><th scope="col">Com conclusões</th><th scope="col">Participações</th><th scope="col">Femininas</th><th scope="col">Última prova</th></tr></thead>
<tbody>
<cfloop array="#cargaAnos#" index="cargaAno">
<cfset cargaResumo=cargaTotais[cargaAno]/>
<tr><th scope="row">#cargaAno#</th><td>#cargaNumero(cargaResumo.cadastradas)#</td><td>#cargaNumero(cargaResumo.coletadas)#</td><td>#cargaNumero(cargaResumo.com_conclusoes)#</td><td>#cargaNumero(cargaResumo.participacoes)#</td><td>#cargaNumero(cargaResumo.femininas)# · #cargaPercentual(cargaResumo.femininas,cargaResumo.participacoes)#</td><td>#encodeForHTML(cargaData(cargaResumo.ultima_prova))#</td></tr>
</cfloop>
</tbody></table>
</div>
</section>
<section class="receipt #cargaEstado#" aria-labelledby="receipt-title">
<cfif cargaEstado EQ "pending">
<h2 id="receipt-title">Carga física · aguardando recibo</h2>
<p>O controle do notebook está disponível. O banco ainda não registrou o recibo da carga provisória de 16/12. Após a execução do SQL, recarregue esta página para comparar os totais.</p>
<cfelseif cargaEstado EQ "unavailable">
<h2 id="receipt-title">Carga física · recibo indisponível</h2>
<p>A tabela de auditoria existe. Confira as permissões e os períodos do recibo antes de prosseguir.</p>
<cfelse>
<h2 id="receipt-title">Carga física · <cfif cargaEstado EQ "matched">totais conferidos<cfelse>revisão necessária</cfif></h2>
<p class="note">Carga de #encodeForHTML(cargaReciboData)# em Brasília · Estado no banco <code>#encodeForHTML(cargaStatus)#</code></p>
<cfif cargaEstado EQ "matched">
<p>O recibo confere com o controle dos dois anos até 16/12 e com os 12 totais mensais de participações de 2026.</p>
<cfelse>
<p>Houve diferenças entre a carga e o controle ou o recibo ainda precisa de revisão. Confira se houve novas coletas entre as execuções.</p>
<ul><cfloop array="#cargaDivergencias#" index="cargaAviso"><li>#encodeForHTML(cargaAviso)#</li></cfloop></ul>
</cfif>
<div class="table-wrap" tabindex="0" role="region" aria-label="Recibo da carga física">
<table aria-label="Totais do recibo da carga física até 16 de dezembro">
<thead><tr><th scope="col">Ano</th><th scope="col">Cadastradas</th><th scope="col">Com coleta</th><th scope="col">Com conclusões</th><th scope="col">Participações</th><th scope="col">Última prova</th></tr></thead>
<tbody>
<cfloop array="#cargaAnos#" index="cargaAno">
<cfset cargaPeriodo=cargaFisica[cargaAno]/>
<tr><th scope="row">#cargaAno#</th><td>#cargaNumero(cargaPeriodo.cadastradas)#</td><td>#cargaNumero(cargaPeriodo.com_coleta)#</td><td>#cargaNumero(cargaPeriodo.com_concluintes)#</td><td>#cargaNumero(cargaPeriodo.participacoes)#</td><td>#encodeForHTML(cargaData(cargaPeriodo.ultima_prova))#</td></tr>
</cfloop>
</tbody></table>
</div>
</cfif>
<p class="note">A conferência da carga é interna. O leitor anual usa uma saída própria do notebook e depende de revisão e publicação separadas.</p>
</section>
<cfif cargaAnaliseOK>
<section aria-labelledby="comparison-title" id="pares">
<h2 id="comparison-title">O calendário e as mesmas provas</h2>
<p class="note">Comparação provisória entre 1º de janeiro e 16 de dezembro de cada ano. Execução 363.</p>
<div class="cards summary">
  <div class="card"><span>CALENDÁRIO CADASTRADO</span><strong>#variacaoCarga(cargaTotais[2025].cadastradas,cargaTotais[2026].cadastradas)#</strong><p>De #cargaNumero(cargaTotais[2025].cadastradas)# para #cargaNumero(cargaTotais[2026].cadastradas)# provas. A cobertura do cadastro pode mudar.</p></div>
  <div class="card"><span>PROVAS COM COLETA</span><strong>#variacaoCarga(cargaTotais[2025].coletadas,cargaTotais[2026].coletadas)#</strong><p>De #cargaNumero(cargaTotais[2025].coletadas)# para #cargaNumero(cargaTotais[2026].coletadas)# provas com pelo menos um resultado registrado.</p></div>
  <div class="card"><span>CONCLUSÕES NAS MESMAS PROVAS</span><strong>#variacaoCarga(cargaMesmas.concluintes_2025,cargaMesmas.concluintes_2026)#</strong><p>#cargaNumero(cargaMesmas.pares)# pares. Em #cargaNumero(cargaMesmas.cresceram)# houve aumento, em #cargaNumero(cargaMesmas.cairam)# houve queda e em #cargaNumero(cargaMesmas.iguais)# o total ficou igual.</p></div>
</div>
<div class="table-wrap" tabindex="0" role="region" aria-label="Comparativo por método de pareamento">
<table aria-label="Conclusões em provas pareadas">
<thead><tr><th scope="col">Recorte</th><th scope="col">Pares</th><th scope="col">2025</th><th scope="col">2026</th><th scope="col">Variação</th></tr></thead>
<tbody>
<cfloop from="1" to="#arrayLen(cargaGrupos)#" index="cargaIndice">
<cfset cargaGrupo=cargaGrupos[cargaIndice]/>
<tr><th scope="row">#cargaRotulos[cargaIndice]#</th><td>#cargaNumero(cargaGrupo.pares)#</td><td>#cargaNumero(cargaGrupo.concluintes_2025)#</td><td>#cargaNumero(cargaGrupo.concluintes_2026)#</td><td>#variacaoCarga(cargaGrupo.concluintes_2025,cargaGrupo.concluintes_2026)#</td></tr>
</cfloop>
</tbody></table>
</div>
<p class="note">Cada par reúne duas edições da mesma prova com conclusões nos dois anos. Somamos as conclusões de cada ano antes de calcular a variação. A última linha reúne um subconjunto dos dois métodos. Diferenças na captura de resultados também influenciam a comparação.</p>
</section>
<section class="receipt" id="pendencias" aria-labelledby="quality-title">
<h2 id="quality-title">O que revisar antes do fechamento</h2>
<p>Os totais de conclusões e de participações femininas conferem por prova nas duas tabelas de 2026. As execuções 362 e 364 identificaram pendências em #cargaNumero(cargaAnalise.row_count[3])# provas distintas.</p>
<ul>
<li><strong>Geografia</strong> · #cargaNumero(cargaQualidade.sem_localidade)# participações em #cargaNumero(cargaQualidade.provas_sem_localidade)# provas ficaram sem vínculo de localidade no BI. Dessas participações, #cargaNumero(cargaQualidade.com_cidade_uf)# têm cidade e UF preenchidas no cadastro.</li>
<li><strong>Ritmo</strong> · #cargaNumero(cargaQualidade.tempo_zero)# participações de #cargaNumero(cargaQualidade.provas_tempo_zero)# provas têm tempo zerado. Preservar no panorama e conferir antes dos cálculos de desempenho.</li>
</ul>
<a href="/estudo/?caderno=6&amp;secao=69">Consultar e exportar a lista de provas no notebook · célula 467 →</a>
</section>
<cfelseif cargaEstado EQ "matched">
<p class="note">Análises complementares indisponíveis. Conferir as execuções 362 a 364 na seção 69.</p>
</cfif>
<section aria-labelledby="months-title">
<h2 id="months-title">Controle por mês</h2>
<p class="note">Dezembro inclui provas até o dia 16 nos dois anos. Deslize a tabela para conferir todas as colunas.</p>
<cfloop array="#cargaAnos#" index="cargaAno">
<div class="table-wrap" tabindex="0" role="region" aria-label="Meses de #cargaAno#">
<table aria-label="Controle mensal de #cargaAno#">
<thead><tr><th scope="col">#cargaAno#</th><th scope="col">Cadastradas</th><th scope="col">Com coleta</th><th scope="col">Com conclusões</th><th scope="col">Participações</th><th scope="col">Femininas</th><th scope="col">Última prova</th></tr></thead>
<tbody>
<cfloop from="1" to="12" index="cargaMes">
<cfset cargaItem=cargaLinhas[(cargaAno-2025)*12+cargaMes]/>
<tr><th scope="row">#cargaMeses[cargaMes]#<cfif cargaMes EQ 12> · até 16</cfif></th><td>#cargaNumero(cargaItem.cadastradas)#</td><td>#cargaNumero(cargaItem.coletadas)#</td><td>#cargaNumero(cargaItem.com_conclusoes)#</td><td>#cargaNumero(cargaItem.participacoes)#</td><td>#cargaNumero(cargaItem.femininas)#</td><td>#encodeForHTML(cargaData(cargaItem.ultima_prova))#</td></tr>
</cfloop>
</tbody></table>
</div>
</cfloop>
<details class="details"><summary>Critérios da conferência</summary>
<p>O calendário inclui eventos do Brasil pela data final da prova, inclusive inativos e cancelados. Uma prova com coleta tem ao menos uma linha de resultado.</p>
<p>Uma participação elegível exige conclusão confirmada, homologação do resultado e status final zero. A contagem geral inclui registros sem tempo positivo. A coluna de participações femininas usa o sexo F.</p>
<p>Os dados mensais vêm da execução 360. O recibo usa apenas as linhas com término em 16/12 de cada ano. A referência completa de 2025 fica fora desta comparação.</p>
</details>
</section>
</cfoutput>
</cfif>
<footer><a href="/estudos/lancamento/">Central de lançamento</a> · <a href="/estudo/?caderno=6&amp;secao=69">Notebook</a> · <a href="/estudo/anual/?ano=2026">Rascunho do leitor</a></footer>
</main>
</body></html>

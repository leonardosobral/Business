<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="_guard.cfm"/>
<cfscript>
// Congelamentos da edição interna de 27/12. O recibo compara os valores anteriores
// às deduções do caderno. A página não lê resultados individuais nem executa as células.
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
        WITH fontes AS (
            SELECT r.id,r.result->'rows' AS linhas,r.frozen_at
            FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
            JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id
            WHERE n.caderno_id=6 AND NOT n.archived AND NOT c.archived
              AND c.version=r.cell_version AND r.sql_text=trim(c.content)
              AND r.frozen AND r.status='ok' AND NOT r.truncated
              AND jsonb_array_length(r.result->'rows')=r.row_count
              AND ((r.id=852 AND r.cell_id=615 AND c.notebook_id =69 AND r.cell_version=1 AND r.row_count=24 AND md5(CAST(r.result AS text))='feb11c7df5c3cf65ae9adfe8dde61f1c')
                OR (r.id=854 AND r.cell_id=589 AND c.notebook_id =69 AND r.cell_version=4 AND r.row_count=24 AND md5(CAST(r.result AS text))='2faa3cc6a401b6ea8e348a347f5cab11')
                OR (r.id=859 AND r.cell_id=618 AND c.notebook_id IN (69,70) AND r.cell_version=1 AND r.row_count=24 AND md5(CAST(r.result AS text))='a19193a5e27fa626b6a812e8b1f2476b'))
        )
        SELECT CAST(m.linhas AS text) AS meses_json, CAST(b.linhas AS text) AS bruto_json,
            CAST(d.linhas AS text) AS ajustes_json,
            to_char(m.frozen_at AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI') AS congelado,
            to_regclass('estudo.fat_perfil_br_2026_20261227_audit') IS NOT NULL AS tem_recibo
        FROM fontes m JOIN fontes b ON b.id=852 JOIN fontes d ON d.id=859
        WHERE m.id=854",{},cargaOpcoes);
    if(cargaControle.recordCount!=1) throw(type="Study.Missing",message="Conferir congelamentos e controles.");
    cargaLinhas=deserializeJSON(cargaControle.meses_json[1]);
    cargaAntes=deserializeJSON(cargaControle.bruto_json[1]);
    cargaTotaisAntes={};
    cargaCopias=deserializeJSON(cargaControle.ajustes_json[1]);
    for(cargaAno in cargaAnos) {
        cargaResumo={cadastradas=0,coletadas=0,com_conclusoes=0,participacoes=0,femininas=0};
        cargaResumoAntes=duplicate(cargaResumo);
        for(cargaMes=1;cargaMes<=12;cargaMes++) {
            cargaItem=cargaLinhas[(cargaAno-2025)*12+cargaMes];
            if(cargaItem.ano!=cargaAno || cargaItem.mes!=cargaMes || compare(cargaItem.corte,cargaAno&"-12-26")!=0
                || cargaItem.coletadas>cargaItem.cadastradas || cargaItem.com_conclusoes>cargaItem.coletadas
                || cargaItem.femininas>cargaItem.participacoes || cargaItem.participacoes<=0)
                throw(type="Study.Invalid",message="Conferir competência.");
            // O controle independente verifica os dois calendários e a fato por prova.
            // A coluna de ajuste pode ter sinal negativo quando uma revisão acrescenta chegadas.
            cargaOrigem=cargaAntes[(cargaAno-2025)*12+cargaMes];
            cargaAjuste=cargaCopias[(cargaAno-2025)*12+cargaMes];
            if(cargaOrigem.ano!=cargaAno || cargaOrigem.mes!=cargaMes || compare(cargaOrigem.corte,cargaItem.corte)!=0
                || cargaAjuste.ano!=cargaAno || cargaAjuste.mes!=cargaMes || compare(cargaAjuste.corte,cargaItem.corte)!=0
                || !cargaAjuste.confere || cargaAjuste.divergencias!=0
                || compare(cargaOrigem.ultima_prova,cargaAjuste.fis_ultima_prova)!=0
                || compare(cargaItem.ultima_prova,cargaAjuste.ultima_prova)!=0)
                throw(type="Study.Invalid",message="Conferir a competência e as provas do controle de 27/12.");
            for(cargaCampo in cargaResumo) {
                if(cargaOrigem[cargaCampo]!=cargaAjuste["fis_" & cargaCampo]
                    || cargaItem[cargaCampo]!=cargaAjuste[cargaCampo]
                    || cargaOrigem[cargaCampo]-cargaItem[cargaCampo]!=cargaAjuste["ajuste_" & cargaCampo])
                    throw(type="Study.Invalid",message="Diferença na revisão mensal.");
                cargaResumo[cargaCampo]+=cargaItem[cargaCampo];
                cargaResumoAntes[cargaCampo]+=cargaOrigem[cargaCampo];
            }
        }
        cargaResumo.ultima_prova=cargaItem.ultima_prova;
        cargaTotais[cargaAno]=cargaResumo;
        cargaResumoAntes.ultima_prova=cargaOrigem.ultima_prova;
        cargaTotaisAntes[cargaAno]=cargaResumoAntes;
    }
    if(cargaTotaisAntes[2025].participacoes!=5287174 || cargaTotaisAntes[2026].participacoes!=7106816
        || cargaTotais[2025].participacoes!=5217284 || cargaTotais[2026].participacoes!=7057468
        || cargaTotais[2025].femininas!=2761890 || cargaTotais[2026].femininas!=3840925
        || cargaTotais[2025].cadastradas!=9231 || cargaTotais[2026].cadastradas!=12744
        || cargaTotais[2025].coletadas!=5078 || cargaTotais[2026].coletadas!=8349
        || cargaTotais[2025].com_conclusoes!=5076 || cargaTotais[2026].com_conclusoes!=8299)
        throw(type="Study.Invalid",message="Totais da revisão divergentes.");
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
            FROM estudo.fat_perfil_br_2026_20261227_audit WHERE singleton
              AND snapshot_id='364999991:364999991:'
              AND quality->'manutencao'->>'controle_mensal'='852'
              AND quality->'duplicidades'->>'execucao'='851'
              AND quality->'duplicidades'->>'md5_resultado'='de065af83492eac8d3506e1f6f90a9ae'",{},cargaOpcoes);
        if(cargaRecibo.recordCount!=1) throw(type="Study.Missing",message="Recibo ausente.");
        cargaReciboData=cargaRecibo.hora[1];
        cargaStatus=cargaRecibo.status[1];
        if(compare(cargaRecibo.corte[1],"2026-12-26")!=0) arrayAppend(cargaDivergencias,"Corte da carga diferente de 26/12/2026.");
        if(cargaStatus!="ready_for_review") arrayAppend(cargaDivergencias,"Conferir o estado da carga.");
        // O recibo anual de 2025 fica fora do comparativo parcial.
        for(cargaPeriodo in deserializeJSON(cargaRecibo.periodos_json[1])) {
            if(listFind("2025,2026",cargaPeriodo.ano) && compare(cargaPeriodo.fim,cargaPeriodo.ano&"-12-26")==0) {
                if(structKeyExists(cargaFisica,cargaPeriodo.ano)) throw(type="Study.Invalid",message="Período repetido.");
                cargaFisica[cargaPeriodo.ano]=cargaPeriodo;
            }
        }
        for(cargaAno in cargaAnos) {
            cargaPeriodo=cargaFisica[cargaAno];
            cargaResumo=cargaTotaisAntes[cargaAno];
            if(cargaPeriodo.cadastradas!=cargaResumo.cadastradas || cargaPeriodo.com_coleta!=cargaResumo.coletadas
                || cargaPeriodo.com_concluintes!=cargaResumo.com_conclusoes || cargaPeriodo.participacoes!=cargaResumo.participacoes
                || compare(cargaPeriodo.ultima_prova,cargaResumo.ultima_prova)!=0)
                arrayAppend(cargaDivergencias,"Conferir totais ou última prova de "&cargaAno&".");
        }
        cargaMesesFisicos=deserializeJSON(cargaRecibo.meses_json[1]);
        if(arrayLen(cargaMesesFisicos)!=12 || cargaRecibo.total_fato[1]!=cargaTotaisAntes[2026].participacoes)
            arrayAppend(cargaDivergencias,"Conferir o total de linhas da tabela de 2026.");
        for(cargaMes=1;cargaMes<=12;cargaMes++) {
            if(compare(cargaMesesFisicos[cargaMes].month,"2026-"&numberFormat(cargaMes,"00")&"-01")!=0
                || cargaMesesFisicos[cargaMes].rows!=cargaAntes[12+cargaMes].participacoes)
                arrayAppend(cargaDivergencias,"Conferir "&lCase(cargaMeses[cargaMes])&" de 2026.");
        }
        cargaEstado=arrayLen(cargaDivergencias)?"review":"matched";
    } catch(any cargaErroRecibo) {
        cargaEstado="unavailable";
    }
}
// A análise depende dos congelamentos conferidos e independe da existência do recibo.
cargaAnaliseOK=false;
if(cargaControleOK) {
    try {
        cargaAnalise=queryExecute("
            SELECT CAST(r.result->'rows'->0 AS text) AS indicador,r.row_count
            FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
            JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id
            JOIN estudo.notebook_runs x ON x.id=889 AND x.cell_id=418
            WHERE n.caderno_id=6 AND NOT n.archived AND NOT c.archived
              AND c.version=r.cell_version AND r.sql_text=trim(c.content)
              AND r.frozen AND r.status='ok' AND NOT r.truncated AND jsonb_array_length(r.result->'rows')=r.row_count
              AND x.status='ok' AND x.frozen AND NOT x.truncated AND x.row_count=1
              AND x.cell_version=20
              AND md5(CAST(x.result AS text))='a3adfc724073ac3dfd665adae6b64194'
              AND x.result->'rows'->0->'payload'->'meta'->>'corte'='2026-12-26'
              AND x.result->'rows'->0->'payload'->'meta'->'bi_fonte_versionada'->>'snapshot_id'='364999991:364999991:'
              AND x.result->'rows'->0->'payload'->'meta'->'anual_r2'->>'pares_execucao'='858'
              AND ((r.id=855 AND r.cell_id=574 AND c.notebook_id =69 AND r.cell_version=4 AND r.row_count=1 AND md5(CAST(r.result AS text))='143f9c42f29ecebe27e1073129a1e836')
                OR (r.id=858 AND r.cell_id=590 AND c.notebook_id =69 AND r.cell_version=5 AND r.row_count=1 AND md5(CAST(r.result AS text))='7bddf9a697dd7b892c52d618caa351d4')
                OR (r.id=857 AND r.cell_id=575 AND c.notebook_id =69 AND r.cell_version=4 AND r.row_count=19 AND md5(CAST(r.result AS text))='efe814ba90f306d6907d762c56c84f3f'))
            ORDER BY CASE r.id WHEN 855 THEN 1 WHEN 858 THEN 2 WHEN 857 THEN 3 END",{},cargaOpcoes);
        if(cargaAnalise.recordCount!=3) throw(type="Study.Missing",message="Conferir análises congeladas.");
        cargaQualidade=deserializeJSON(cargaAnalise.indicador[1]);
        cargaRecorte=deserializeJSON(cargaAnalise.indicador[2]).payload;
        cargaMesmas=cargaRecorte.coorte_pareada;
        cargaGrupos=[cargaMesmas,cargaRecorte.somente_vinculo_cadastrado,cargaRecorte.somente_nome_normalizado,cargaRecorte.coorte_mesmos_percursos];
        cargaRotulos=["Todas as provas pareadas","Por vínculo cadastrado","Por nome normalizado","Com as mesmas distâncias"];
        cargaAnaliseOK=cargaQualidade.divergencias==0 && cargaQualidade.provas==cargaTotais[2026].com_conclusoes
            && cargaQualidade.participacoes==cargaTotais[2026].participacoes && cargaRecorte.totais[2026]==cargaTotais[2026].participacoes
            && cargaRecorte.totais[2025]==cargaTotais[2025].participacoes && cargaRecorte.corte=="2026-12-26"
            && cargaRecorte.referencia=="2025-12-26" && cargaMesmas.pares==cargaGrupos[2].pares+cargaGrupos[3].pares
            && cargaMesmas.pares==cargaMesmas.cresceram+cargaMesmas.cairam+cargaMesmas.iguais
            && cargaMesmas.concluintes_2025==cargaGrupos[2].concluintes_2025+cargaGrupos[3].concluintes_2025
            && cargaMesmas.concluintes_2026==cargaGrupos[2].concluintes_2026+cargaGrupos[3].concluintes_2026;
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
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow">
<title>Conferência da carga anual · Brasil que Corre Provas 2026</title>
<link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1">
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
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body>
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
<header><div class="wrap top">
<a href="/estudos/" class="brand">ROAD RUNNERS <small>BUSINESS</small></a>
<a href="/estudo/central/?aba=lancamentos">← Cronograma de lançamento</a>
</div></header>
<main class="wrap">
<div class="launch-intro">
  <div><p class="eyebrow">BRASIL QUE CORRE PROVAS · USO INTERNO</p>
    <h1>Conferência da carga anual</h1>
    <p><strong>De 1º de janeiro a 26 de dezembro</strong> em 2025 e 2026. Os dois períodos são parciais. O fechamento exige uma nova coleta até 31/12.</p>
  </div>
  <div><a class="button" href="/estudo/?caderno=6&amp;secao=69">Abrir notebook →</a> <a class="button" href="/estudo/bases/">Bases e espaço</a></div>
</div>
<cfif NOT cargaControleOK>
<section class="receipt unavailable"><h2>Controle mensal indisponível</h2><p>Confira o controle físico 852, o consolidado 854 e a conciliação 859 no notebook.</p></section>
<cfelse>
<cfoutput>
<section aria-labelledby="source">
<h2 id="source">Eventos ativos · consolidado de 27/12</h2>
<p class="note">Seção 69 · Célula 589, execução 854 · Leitor anual 889 · #encodeForHTML(cargaControle.congelado[1])# em Brasília</p>
<div class="cards summary">
  <div class="card"><span>PARTICIPAÇÕES EM 2026</span><strong>#cargaNumero(cargaTotais[2026].participacoes)#</strong><p>Em 2025, #cargaNumero(cargaTotais[2025].participacoes)# no mesmo período.</p></div>
  <div class="card"><span>PROVAS COM COLETA EM 2026</span><strong>#cargaNumero(cargaTotais[2026].coletadas)#</strong><p>#cargaPercentual(cargaTotais[2026].coletadas,cargaTotais[2026].cadastradas)# das #cargaNumero(cargaTotais[2026].cadastradas)# provas cadastradas.</p></div>
  <div class="card"><span>ÚLTIMA PROVA COM CONCLUSÕES</span><strong>#encodeForHTML(cargaData(cargaTotais[2026].ultima_prova))#</strong><p>Data da prova mais recente com participações elegíveis no recorte de 2026.</p></div>
</div>
<p class="note">Entram apenas eventos ativos no Brasil. Cada edição com duplicidade confirmada conta uma vez. Uma mesma pessoa pode concluir várias provas. As diferenças de volume entre os anos também refletem a cobertura da coleta.</p>
<div class="table-wrap" tabindex="0" role="region" aria-label="Totais do controle por ano">
<table aria-label="Controle de 1º de janeiro a 26 de dezembro">
<thead><tr><th scope="col">Ano</th><th scope="col">Cadastradas</th><th scope="col">Com coleta</th><th scope="col">Com conclusões</th><th scope="col">Participações</th><th scope="col">Femininas</th><th scope="col">Última prova</th></tr></thead>
<tbody>
<cfloop array="#cargaAnos#" index="cargaAno">
<cfset cargaResumo=cargaTotais[cargaAno]/>
<tr><th scope="row">#cargaAno#</th><td>#cargaNumero(cargaResumo.cadastradas)#</td><td>#cargaNumero(cargaResumo.coletadas)#</td><td>#cargaNumero(cargaResumo.com_conclusoes)#</td><td>#cargaNumero(cargaResumo.participacoes)#</td><td>#cargaNumero(cargaResumo.femininas)# · #cargaPercentual(cargaResumo.femininas,cargaResumo.participacoes)#</td><td>#encodeForHTML(cargaData(cargaResumo.ultima_prova))#</td></tr>
</cfloop>
</tbody></table>
</div>
</section>
<section class="receipt" aria-labelledby="adjustment-title">
<h2 id="adjustment-title">Revisão de 2026 · #cargaNumero(cargaTotaisAntes[2026].cadastradas-cargaTotais[2026].cadastradas)# cadastros e #cargaNumero(cargaTotaisAntes[2026].participacoes-cargaTotais[2026].participacoes)# conclusões descontados</h2>
<p>O recorte passou de <strong>#cargaNumero(cargaTotaisAntes[2026].participacoes)#</strong> para <strong>#cargaNumero(cargaTotais[2026].participacoes)# conclusões</strong>. O estudo preserva as classificações oficiais e os vínculos dos usuários.</p>
<p><strong>R09 · 1.007 conclusões em 38 provas.</strong> A conferência dos identificadores da execução 783 confirmou os registros de desclassificação, ausência ou abandono. Essa dedução já faz parte do saldo acima. Os três casos divergentes e os 28 alertas pelo nome permanecem no estudo.</p>
<p class="note">A carga física já considera apenas eventos ativos e retira as cópias confirmadas na execução 851. O controle 859 confere os demais ajustes por mês, inclusive nas fichas com duplicidades confirmadas.</p>
<h2>Referência de 2025 · mesmo período</h2>
<p>A revisão das duplicidades e das classificações reduziu o calendário em #cargaNumero(cargaTotaisAntes[2025].cadastradas-cargaTotais[2025].cadastradas)# cadastros. O total passou de <strong>#cargaNumero(cargaTotaisAntes[2025].participacoes)#</strong> para <strong>#cargaNumero(cargaTotais[2025].participacoes)#</strong>. A edição pública de 2025 permanece igual.</p>
<details class="details"><summary>Revisão anterior e decisões mantidas</summary>
<p>A <a href="/estudo/anual/?ano=2026&amp;edicao=835&amp;pacote=11##resumo">edição 835</a> tinha corte em 22/12. O novo corte inclui mais quatro dias nos dois anos. O total de conclusões de 2026 ficou igual ao da edição anterior. O calendário de 2026 tem 16 provas a mais. Coletas posteriores e revisões de cadastro também podem alterar os meses anteriores.</p>
<p>As execuções 689, 703, 715 e 727 documentam os 139 pares de 2025, as recoletas e a separação das etapas de Forças da Natureza. A carga considera as correções já aplicadas na origem. O estudo conta as chegadas de Tubarão uma única vez e mantém a etapa presencial Água em agosto.</p>
<p>Para 2026, as execuções 502, 589, 608, 621, 642, 665 e 783 identificam as fichas e os resultados revistos. A seleção individual dos 42 km separa os revezamentos sem retirar as equipes do panorama geral.</p>
</details>
<a href="/estudo/?caderno=6&amp;secao=70">Ver histórico e fontes no notebook →</a>
</section>
<section class="receipt #cargaEstado#" aria-labelledby="receipt-title">
<cfif cargaEstado EQ "pending">
<h2 id="receipt-title">Carga física de 27/12 · aguardando recibo</h2>
<p>O banco ainda não disponibilizou o recibo da carga de 27/12. Os números desta página vêm dos controles congelados no notebook. A conferência da tabela física está pendente.</p>
<cfelseif cargaEstado EQ "unavailable">
<h2 id="receipt-title">Carga física de 27/12 · recibo indisponível</h2>
<p>A tabela de auditoria existe, mas o recibo não pôde ser validado. Confira as permissões, os períodos e a versão das decisões. O consolidado do notebook continua disponível.</p>
<cfelse>
<h2 id="receipt-title">Carga física de 27/12 · <cfif cargaEstado EQ "matched">totais conferidos<cfelse>revisão necessária</cfif></h2>
<p class="note">Carga de #encodeForHTML(cargaReciboData)# em Brasília · Estado no banco <code>#encodeForHTML(cargaStatus)#</code></p>
<cfif cargaEstado EQ "matched">
<p>O recibo confere com a célula 615, execução 852, nos totais de ambos os anos até 26/12 e nas 12 contagens mensais de 2026.</p>
<cfelse>
<p>Houve diferenças entre a carga e o controle ou o recibo ainda precisa de revisão. Confira se houve novas coletas entre as execuções.</p>
<ul><cfloop array="#cargaDivergencias#" index="cargaAviso"><li>#encodeForHTML(cargaAviso)#</li></cfloop></ul>
</cfif>
<p class="note">Valores físicos antes das deduções posteriores à carga.</p>
<div class="table-wrap" tabindex="0" role="region" aria-label="Recibo da carga física">
<table aria-label="Totais do recibo da carga física até 26 de dezembro">
<thead><tr><th scope="col">Ano</th><th scope="col">Cadastradas</th><th scope="col">Com coleta</th><th scope="col">Com conclusões</th><th scope="col">Participações</th><th scope="col">Última prova</th></tr></thead>
<tbody>
<cfloop array="#cargaAnos#" index="cargaAno">
<cfset cargaPeriodo=cargaFisica[cargaAno]/>
<tr><th scope="row">#cargaAno#</th><td>#cargaNumero(cargaPeriodo.cadastradas)#</td><td>#cargaNumero(cargaPeriodo.com_coleta)#</td><td>#cargaNumero(cargaPeriodo.com_concluintes)#</td><td>#cargaNumero(cargaPeriodo.participacoes)#</td><td>#encodeForHTML(cargaData(cargaPeriodo.ultima_prova))#</td></tr>
</cfloop>
</tbody></table>
</div>
</cfif>
<p class="note">A conferência é interna. A aprovação editorial e a publicação têm etapas próprias.</p>
</section>
<cfif cargaAnaliseOK>
<section aria-labelledby="comparison-title" id="pares">
<h2 id="comparison-title">O calendário e as mesmas provas</h2>
<p class="note">Comparação provisória entre 1º de janeiro e 26 de dezembro de cada ano. Execução 858.</p>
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
<p class="note">Cada par reúne duas edições ativas da mesma prova com conclusões nos dois anos. Somamos as conclusões de cada ano antes de calcular a variação. A última linha reúne um subconjunto dos dois métodos. Diferenças na captura de resultados também influenciam a comparação.</p>
</section>
<section class="receipt" id="pendencias" aria-labelledby="quality-title">
<h2 id="quality-title">O que revisar antes do fechamento</h2>
<p class="note">Acompanhe a revisão dos cadastros no <a href="/estudo/?caderno=6&amp;secao=70">painel de manutenção</a>. A lista considera a carga de 27/12 com corte em 26/12. A falta de vínculo no BI não significa necessariamente que o cadastro esteja sem cidade.</p>
<p>Os totais de conclusões e de participações femininas conferem por prova nas consultas de 2026. As execuções 855 e 857 identificaram pendências em #cargaNumero(cargaAnalise.row_count[3])# provas distintas.</p>
<ul>
<li><strong>Geografia</strong> · #cargaNumero(cargaQualidade.sem_localidade)# participações em #cargaNumero(cargaQualidade.provas_sem_localidade)# provas estavam sem vínculo de localidade na carga física de 27/12. Dessas participações, #cargaNumero(cargaQualidade.com_cidade_uf)# têm cidade e UF preenchidas no cadastro.</li>
<li><strong>Ritmo</strong> · #cargaNumero(cargaQualidade.tempo_zero)# participações de #cargaNumero(cargaQualidade.provas_tempo_zero)# provas têm tempo zerado. Preservar no panorama e conferir antes dos cálculos de desempenho.</li>
</ul>
<a href="/estudo/?caderno=6&amp;secao=69">Consultar e exportar a lista de provas no notebook · célula 575 →</a>
</section>
<cfelse>
<p class="note">Análises complementares indisponíveis. Conferir as execuções 855, 858 e 857 na seção 69.</p>
</cfif>
<section aria-labelledby="months-title">
<h2 id="months-title">Controle por mês</h2>
<p class="note">Dezembro inclui provas até o dia 26 nos dois anos. Deslize a tabela para conferir todas as colunas.</p>
<cfloop array="#cargaAnos#" index="cargaAno">
<div class="table-wrap" tabindex="0" role="region" aria-label="Meses de #cargaAno#">
<table aria-label="Controle mensal de #cargaAno#">
<thead><tr><th scope="col">#cargaAno#</th><th scope="col">Cadastradas</th><th scope="col">Com coleta</th><th scope="col">Com conclusões</th><th scope="col">Participações</th><th scope="col">Femininas</th><th scope="col">Última prova</th></tr></thead>
<tbody>
<cfloop from="1" to="12" index="cargaMes">
<cfset cargaItem=cargaLinhas[(cargaAno-2025)*12+cargaMes]/>
<tr><th scope="row">#cargaMeses[cargaMes]#<cfif cargaMes EQ 12> · até 26</cfif></th><td>#cargaNumero(cargaItem.cadastradas)#</td><td>#cargaNumero(cargaItem.coletadas)#</td><td>#cargaNumero(cargaItem.com_conclusoes)#</td><td>#cargaNumero(cargaItem.participacoes)#</td><td>#cargaNumero(cargaItem.femininas)#</td><td>#encodeForHTML(cargaData(cargaItem.ultima_prova))#</td></tr>
</cfloop>
</tbody></table>
</div>
</cfloop>
<details class="details"><summary>Critérios da conferência</summary>
<p>O calendário exige evento ativo no Brasil pela data final da prova. Atividade no portal e realização da prova são informações distintas. As cópias confirmadas em 2026 saem depois do filtro de atividade. Uma prova com coleta tem ao menos uma linha de resultado.</p>
<p>Uma participação elegível exige conclusão confirmada, homologação do resultado e status final zero. A contagem geral inclui registros sem tempo positivo. A coluna de participações femininas usa o sexo F.</p>
<p>O consolidado mensal 854 foi conferido na célula 618, execução 859. A conferência do recibo usa os valores da execução 852 até 26/12 de cada ano, antes das deduções posteriores à carga. A referência completa de 2025 fica fora desta comparação.</p>
</details>
</section>
</cfoutput>
</cfif>
<footer><a href="/estudo/central/?aba=lancamentos">Cronograma de lançamento</a> · <a href="/estudo/?caderno=6&amp;secao=69">Notebook</a> · <a href="/estudo/anual/?ano=2026">Rascunho do leitor</a></footer>
</main>
</body></html>

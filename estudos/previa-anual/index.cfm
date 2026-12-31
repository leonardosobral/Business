<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="../_context.cfm"/>
<cfif NOT studyActor><cflocation url="/estudos/primeiro-acesso/" addtoken="false"/></cfif>
<cfscript>
annualHighlights=[];
try {
    if(studyService.partnerReady()) {
        annualDoc=studyService.read(studyActor,"previa-anual-2026");
        excerpt=deserializeJSON(annualDoc.payload_json);
        if(excerpt.edicao=="previa-anual-2026" && excerpt.periodo_inicio=="2026-01-01" && excerpt.periodo_fim=="2026-12-31") {
            for(indicator in excerpt.indicadores) {
                if(!isSimpleValue(indicator.rotulo) || !len(trim(indicator.rotulo)) || !isSimpleValue(indicator.descricao)
                    || !len(trim(indicator.descricao)) || !reFind("^[+-]?[0-9]{1,4}([,.][0-9]{1,2})?%$",indicator.percentual)) {
                    annualHighlights=[];break;
                }
                arrayAppend(annualHighlights,{"title":indicator.rotulo,"value":indicator.percentual,"description":indicator.descricao});
            }
        }
    }
} catch(any errorReadingHighlights) {
    annualHighlights=[];
    if(errorReadingHighlights.type!="StudyAccess.Access")
        writeLog(file="application",type="error",text="Falha ao conferir a prévia anual de 2026. Tipo " & errorReadingHighlights.type);
}
</cfscript>
<cfif NOT arrayLen(annualHighlights)><cflocation url="/estudos/primeiro-acesso/" addtoken="false"/></cfif>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Brasil que Corre Provas 2026 · Destaques do ano</title>
<link rel="stylesheet" href="/estudos/biblioteca.css?v=anual-20261216">
<style>
.highlights{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr));gap:1.25rem;margin-block:2rem}
.highlights .card{margin:0;overflow-wrap:anywhere;background:#d6e9e2}
.highlights .card:nth-child(3n+2){background:#e2d8f5}
.highlights .card:nth-child(3n){background:#ffc526}
.highlights strong{display:block;font:900 clamp(2.5rem,4.4vw,4rem)/1.2 LibreFranklin,sans-serif;letter-spacing:-.04em}
.highlights h2{font-size:1.35rem;margin:1rem 0}
</style>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body class="study-library">
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
<header class="top"><a href="/estudos/?interesse=anual#biblioteca" class="brand">ROAD RUNNERS <span>BUSINESS</span></a><a href="/estudos/?interesse=anual#biblioteca">Minha biblioteca →</a></header>
<main>
<section class="intro"><span class="eyebrow">LEITURA ANTECIPADA · ABRACEO</span><h1>Brasil que Corre Provas 2026</h1>
<p>Uma seleção dos destaques de janeiro a dezembro de 2026, antes da divulgação pública.</p></section>
<section class="highlights" aria-label="Destaques do ano">
<cfoutput><cfloop array="#annualHighlights#" index="highlight">
<article class="card"><strong>#encodeForHTML(highlight.value)#</strong><h2>#encodeForHTML(highlight.title)#</h2><p>#encodeForHTML(highlight.description)#</p></article>
</cfloop></cfoutput>
</section>
<section class="card"><span class="tag">EDIÇÃO COMPLETA</span><h2>Aprofunde a análise.</h2>
<p>Consulte na biblioteca o benefício registrado na sua conta para a compra do estudo completo.</p><a class="button" href="/estudos/?interesse=anual#anual">Ver meu benefício →</a></section>
<footer>Road Runners Business · Brasil que Corre Provas 2026</footer>
</main></body></html>

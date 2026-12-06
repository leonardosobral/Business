<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "simulador-precos"/>
<cfif NOT listFindNoCase("GET,HEAD,POST",CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD, POST"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
pricingPreviewPath = "/administracao/gorunners/simulador-precos.cfm";
pricingPreview = new administracao.gorunners.PricingPreview(new ads.gorunners.CommerceClient());
pricingSubmitted = CGI.request_method EQ "POST";
pricingIdentity = request.businessIdentity.id;
pricingTokenName = "gorunners-admin-pricing-preview-" & pricingIdentity;
pricingToken = csrfGenerateToken(pricingTokenName);
if (pricingSubmitted && (!isSimpleValue(FORM.csrf ?: "") || !csrfVerifyToken(FORM.csrf ?: "",pricingTokenName))) {
    cfheader(statuscode=403);
    writeOutput("Atualize a página para continuar.");
    abort;
}
pricingDraft = {};
pricingDraftId = pricingSubmitted ? (FORM.rascunho ?: "") : (URL.rascunho ?: "");
pricingDraftRequested = pricingSubmitted ? structKeyExists(FORM,"rascunho") : structKeyExists(URL,"rascunho");
if (pricingDraftRequested && isSimpleValue(pricingDraftId) && isValid("uuid",pricingDraftId)) {
    lock scope="session" type="readonly" timeout=4 {
        pricingReview = SESSION.goRunnersPriceReview ?: {};
        if (isStruct(pricingReview) && compare(pricingReview.id ?: "",pricingDraftId) EQ 0 &&
            compare(pricingReview.owner ?: "","gorunners-admin-pricing-" & pricingIdentity) EQ 0 &&
            isDate(pricingReview.expiresAt ?: "") && pricingReview.expiresAt GT now() &&
            isNumeric(pricingReview.version ?: "") && len(pricingReview.configJSON ?: "")) {
            pricingDraft = {version:pricingReview.version,configJSON:pricingReview.configJSON};
        }
    }
}
pricingCompare = !structIsEmpty(pricingDraft);
pricingFields = pricingSubmitted ? pricingPreview.fields(FORM) : pricingPreview.defaults();
if (pricingSubmitted) {
    pricingResult = pricingPreview.simulate(pricingFields,pricingDraft);
    if (pricingResult.current.status EQ "invalid" && pricingResult.draft.status NEQ "ready") cfheader(statuscode=422);
    if (pricingResult.current.status EQ "unavailable") cfheader(statuscode=503);
}
pricingShowTerritories = pricingFields.produto NEQ "sponsored_competition";
pricingShowTargets = pricingFields.produto EQ "sponsored_challenge";
zoneMapDemo = false;
zoneMapSelectionOnly = true;

function previewBRL(required numeric amount) {
    return lsCurrencyFormat(arguments.amount,"local","pt_BR");
}
function previewNumber(required numeric amount, string mask=",0") {
    return lsNumberFormat(arguments.amount,arguments.mask,"pt_BR");
}
function previewConflictDay(required string value) {
    if (!reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}",arguments.value)) return "—";
    return mid(arguments.value,9,2) & "/" & mid(arguments.value,6,2) & "/" & left(arguments.value,4);
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Simulador de preços do GoRunners</h1>
                <div class="d-flex flex-wrap gap-2">
                    <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/precos.cfm">Tabela de preços</a>
                    <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/precos"
                       target="_blank" rel="noopener noreferrer">Abrir preços no GoRunners</a>
                </div>
            </header>
            <cfif pricingDraftRequested AND NOT pricingCompare>
                <p class="alert alert-warning" role="alert">O rascunho expirou ou está indisponível nesta sessão. Revise a tabela de preços para retomar a comparação.</p>
            </cfif>
            <section class="business-panel mb-3" aria-labelledby="pricing-form-title">
                <h2 class="h5 mb-2" id="pricing-form-title">Parâmetros da simulação</h2>
                <cfoutput>
                    <p class="small text-muted">O motor de preços do GoRunners calcula o valor e verifica conflitos nas áreas selecionadas.</p>
                    <cfif pricingCompare><p class="small text-muted">Comparação com o rascunho da versão #previewNumber(pricingDraft.version)#.</p></cfif>
                    <form action="#pricingPreviewPath#" method="post" id="pricing-preview" autocomplete="off">
                        <input name="csrf" type="hidden" value="#encodeForHTMLAttribute(pricingToken)#">
                        <cfif pricingCompare><input name="rascunho" type="hidden" value="#encodeForHTMLAttribute(pricingDraftId)#"></cfif>
                        <div class="row g-3 mb-3">
                            <div class="col-md-4">
                                <label class="form-label" for="pricing-product">Produto</label>
                                <select class="form-select" name="produto" id="pricing-product">
                                    <cfloop array="#pricingPreview.products()#" item="pricingProduct">
                                        <option value="#pricingProduct.id#"<cfif pricingProduct.id EQ pricingFields.produto> selected</cfif>>#pricingProduct.label#</option>
                                    </cfloop>
                                </select>
                            </div>
                            <div class="col-md-4">
                                <label class="form-label" for="pricing-start">Início</label>
                                <input class="form-control" id="pricing-start" name="inicio" type="date" required
                                       value="#encodeForHTMLAttribute(left(pricingFields.inicio,10))#">
                            </div>
                            <div class="col-md-4">
                                <label class="form-label" for="pricing-end">Término</label>
                                <input class="form-control" id="pricing-end" name="fim" type="date" required
                                       aria-describedby="pricing-exclusive" value="#encodeForHTMLAttribute(left(pricingFields.fim,10))#">
                                <div class="form-text" id="pricing-exclusive">Primeiro dia fora do período.</div>
                            </div>
                        </div>
                        <div data-pricing-territories class="mb-3"<cfif NOT pricingShowTerritories> hidden</cfif>>
                            <fieldset id="pricing-presets" class="mb-3" data-endpoint="/administracao/gorunners/simulador-areas.cfm" hidden>
                                <legend class="h6 mb-2">Atalhos de seleção</legend>
                                <div class="d-flex flex-wrap gap-2">
                                    <button type="button" class="btn btn-sm btn-outline-light" id="pricing-preset-low" aria-describedby="pricing-viewport-hint" disabled>Faixa baixa</button>
                                    <button type="button" class="btn btn-sm btn-outline-light" id="pricing-preset-mixed" aria-describedby="pricing-viewport-hint" disabled>Faixas variadas</button>
                                </div>
                                <p id="pricing-viewport-hint" class="form-text mt-1 mb-2">Aproxime o mapa para escolher áreas por faixa de tráfego.</p>
                                <details id="pricing-zone-presets" class="mb-2">
                                    <summary class="mb-2">Zona cadastrada</summary>
                                    <div class="row align-items-end g-2">
                                        <div class="col-md-5">
                                            <label class="form-label" for="pricing-zone-search">Nome da zona</label>
                                            <div class="input-group">
                                                <input type="search" class="form-control" id="pricing-zone-search" maxlength="120">
                                                <button type="button" class="btn btn-outline-light" id="pricing-zone-find">Buscar</button>
                                            </div>
                                        </div>
                                        <div class="col-md-7">
                                            <label class="form-label" for="pricing-zone-list">Zonas disponíveis</label>
                                            <div class="input-group">
                                                <select class="form-select" id="pricing-zone-list" disabled><option value="">Selecione uma zona</option></select>
                                                <button type="button" class="btn btn-outline-light" id="pricing-zone-use" disabled>Usar zona</button>
                                            </div>
                                        </div>
                                    </div>
                                    <button type="button" class="btn btn-sm btn-outline-light mt-2" id="pricing-zone-more" hidden>Mais zonas</button>
                                    <p id="pricing-zone-feedback" class="form-text mb-0" role="status"></p>
                                </details>
                                <p id="pricing-preset-feedback" class="small mb-0" role="status"></p>
                            </fieldset>
                            <cfinclude template="../../ads/gorunners/zone_map.cfm"/>
                            <label class="form-label mt-3" for="pricing-hex-ids">IDs das áreas</label>
                            <textarea id="pricing-hex-ids" name="areas" rows="2" maxlength="2048" class="form-control font-monospace"
                                      spellcheck="false" aria-describedby="pricing-hex-hint"<cfif NOT pricingShowTerritories> disabled</cfif>>#encodeForHTML(left(pricingFields.areas,2048))#</textarea>
                            <div class="form-text" id="pricing-hex-hint">Use o mapa ou informe até 96 IDs H3 de resolução 9, separados por vírgulas ou espaços. Para direito de nome, selecione uma área.</div>
                        </div>
                        <div class="row g-3 mb-3">
                            <div class="col-md-4" data-pricing-targets<cfif NOT pricingShowTargets> hidden</cfif>>
                                <label class="form-label" for="pricing-target-count">Quantidade de áreas-alvo</label>
                                <input class="form-control" id="pricing-target-count" name="alvos" type="number" min="0" max="2500" step="1"
                                       aria-describedby="pricing-target-hint" value="#encodeForHTMLAttribute(left(pricingFields.alvos,4))#"<cfif NOT pricingShowTargets> disabled</cfif>>
                                <div class="form-text" id="pricing-target-hint">Use uma quantidade para simular sem selecionar áreas no mapa.</div>
                            </div>
                            <div class="col-md-4">
                                <label class="form-label" for="pricing-discount">Desconto do vendedor (%)</label>
                                <input class="form-control" id="pricing-discount" name="desconto" inputmode="decimal" maxlength="6"
                                       value="#encodeForHTMLAttribute(left(pricingFields.desconto,6))#">
                            </div>
                            <div class="col-md-4">
                                <label class="form-label" for="pricing-override">Preço negociado (R$)</label>
                                <input class="form-control" id="pricing-override" name="valor_fechado" inputmode="decimal" maxlength="13"
                                       value="#encodeForHTMLAttribute(left(pricingFields.valor_fechado,13))#">
                            </div>
                        </div>
                        <button type="submit" class="btn btn-primary">Simular preço</button>
                    </form>
                </cfoutput>
            </section>
            <cfif pricingSubmitted>
                <section class="mb-3" id="pricing-result" aria-labelledby="pricing-result-heading">
                    <h2 class="h5 mb-3" id="pricing-result-heading">Resultado da simulação</h2>
                    <cfset pricingColumns = [{label:"Tabela vigente",data:pricingResult.current}]/>
                    <cfif pricingCompare>
                        <cfset arrayAppend(pricingColumns,{label:"Rascunho",data:pricingResult.draft})/>
                        <cfif pricingResult.current.status EQ "ready" AND pricingResult.draft.status EQ "ready">
                            <cfset pricingDelta = pricingResult.draft.quote.total_brl - pricingResult.current.quote.total_brl/>
                            <cfoutput><p class="small">Diferença no rascunho <strong>#pricingDelta GT 0 ? "+" : ""##previewBRL(pricingDelta)#</strong></p></cfoutput>
                        </cfif>
                    </cfif>
                    <div class="row g-3">
                        <cfloop array="#pricingColumns#" item="pricingColumn">
                            <div class="col-12<cfif pricingCompare> col-xl-6</cfif>">
                                <cfinclude template="_pricing-preview-result.cfm"/>
                            </div>
                        </cfloop>
                    </div>
                </section>
            </cfif>
        </div>
    </main>
    <script src="/assets/js/gorunners-pricing-preview.js?v=2" defer></script>
</body>
</html>

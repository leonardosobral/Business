<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="precos"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
if (!listFind("GET,HEAD,POST",cgi.request_method)) {cfheader(name="Allow",value="GET, HEAD, POST");cfheader(statuscode=405);abort;}
api=new ads.gorunners.CommerceClient();
service=new ads.gorunners.ZonePricing(api);
proof=new administracao.gorunners.BusinessActorProof();
changes=new administracao.gorunners.CommercialPriceChanges(api,proof);
actor={};
try { actor=proof.verifiedActor(session,request.businessIdentity); }
catch (any identityUnavailable) {}
tokenName="gorunners-admin-pricing-" & request.businessIdentity.id;
token=csrfGenerateToken(tokenName);
isPost=cgi.request_method=="POST";
if (isPost && (!isSimpleValue(form.csrf ?: "") || !csrfVerifyToken(form.csrf ?: "",tokenName))) {cfheader(statuscode=403);writeOutput("Atualize a página para continuar.");abort;}
pricing={}; editor={available:false}; draft={}; fault=""; notice=""; writeUnconfirmed=false;
fullSubmission=isPost && (form.editor ?: "")=="form_v2";
try {
    pricing=service.current();
    pricing.canWrite=pricing.canWrite && changes.canReview(actor);
    editor=service.editorFields(pricing);
    if (isPost && !pricing.canWrite) throw(type="Pricing.Scope",message="A publicação exige um superadministrador ativo no GoRunners.");
    if (isPost && (form.op ?: "")=="publicar") {
        lock scope="session" type="exclusive" timeout=4 {
            if (structKeyExists(session,"goRunnersPriceReview") && session.goRunnersPriceReview.owner==tokenName
                && isSimpleValue(form.draft_id ?: "") && compare(session.goRunnersPriceReview.id,form.draft_id ?: "")==0) {
                if (isDate(session.goRunnersPriceReview.expiresAt ?: "") && session.goRunnersPriceReview.expiresAt GT now()
                    && !isNull(session.goRunnersPriceReview.nonce) && !isNull(session.goRunnersPriceReview.actorSub)
                    && compare(session.goRunnersPriceReview.actorSub,actor.sub)==0) {
                    draft=session.goRunnersPriceReview;
                    publishReason=changes.checkedReason(form.reason ?: "");
                }
                structDelete(session,"goRunnersPriceReview");
            }
        }
        if (structIsEmpty(draft)) throw(type="Pricing.Input",message="Abra a tabela e revise as alterações para publicar.");
        writeUnconfirmed=true;
        saved=changes.publish(draft,actor,publishReason);
        lock scope="session" type="exclusive" timeout=4 {session.goRunnersPriceNotice={owner:tokenName,version:saved};}
        location(url="/administracao/gorunners/precos.cfm",addtoken=false,statuscode=303);
    }
    if (isPost) {
        if ((form.op ?: "")!="revisar") throw(type="Pricing.Input",message="Ação de preços inválida.");
        draft=fullSubmission ? service.reviewFull(pricing,form) : service.review(pricing,form);
        draft.id=createUUID();draft.owner=tokenName;
        draft.actorSub=actor.sub;
        draft.nonce=lCase(hash(generateSecretKey("AES",256),"SHA-256"));
        draft.expiresAt=dateAdd("n",30,now());
        lock scope="session" type="exclusive" timeout=4 {session.goRunnersPriceReview=draft;}
    } else {
        lock scope="session" type="exclusive" timeout=4 {
            if (structKeyExists(session,"goRunnersPriceNotice") && session.goRunnersPriceNotice.owner==tokenName) {
                notice="Versão " & session.goRunnersPriceNotice.version & " publicada.";
                structDelete(session,"goRunnersPriceNotice");
            }
        }
    }
} catch (Pricing.Input invalid) {
    fault=invalid.message;
    if (writeUnconfirmed || (form.op ?: "")!="publicar") draft={};
} catch (Pricing.Scope denied) {
    if (isPost) cfheader(statuscode=403);
    fault=denied.message;draft={};
}
  catch (any failure) {
    draft={};
    fault=writeUnconfirmed ? "O GoRunners não confirmou a publicação. Consulte a tabela vigente antes de tentar novamente." : "Não foi possível consultar a tabela de preços do GoRunners.";
    cflog(file="gorunners_zones",type="warning",text="Falha na tabela de preços (#failure.type#).");
}
function priceField(required string name,required string label,any value="",boolean optional=false,string suffix="") {
    var actual=value & "";
    if (!pricing.canWrite) return len(actual) ? encodeForHTML(replace(actual,".",",")) & encodeForHTML(suffix) : "Sem limite";
    // Keep the submitted value on a validation error so the admin can correct it.
    if (isPost && (form.op ?: "")=="revisar" && (!len(fault) || (isNumeric(form.version ?: "") && form.version==pricing.version)) && structKeyExists(form,name))
        actual=left(form[name] & "",80);
    return '<input class="form-control" type="number" step="any" min="0" aria-label="' & encodeForHTMLAttribute(label)
        & '" name="' & encodeForHTMLAttribute(name) & '" value="' & encodeForHTMLAttribute(actual) & '"'
        & (optional ? ' placeholder="Sem limite"' : ' required') & '>';
}

retryEditor=editor.available && fullSubmission && (form.op ?: "")=="revisar" && !structIsEmpty(pricing)
    && isNumeric(form.version ?: "") && form.version==pricing.version;

function editorValue(required string fieldName, any original="") {
    if (retryEditor && structKeyExists(form,arguments.fieldName) && isSimpleValue(form[arguments.fieldName])) {
        return left(form[arguments.fieldName] & "",200);
    }
    return arguments.original & "";
}

function editorControl(required struct spec, string binding="") {
    var currentValue=editorValue(spec.name,spec.value);
    var fieldId="pricing-" & spec.name;
    if (spec.kind=="choice") {
        if (!pricing.canWrite) {
            for (var option in spec.options) if (!compare(option.value,currentValue)) return encodeForHTML(option.label);
            return encodeForHTML(currentValue);
        }
        var choices='<select class="form-select" name="' & encodeForHTMLAttribute(spec.name) & '" id="'
            & encodeForHTMLAttribute(fieldId) & '" required>';
        for (var option in spec.options) {
            choices &= '<option value="' & encodeForHTMLAttribute(option.value) & '"'
                & (!compare(option.value,currentValue) ? ' selected' : '') & '>' & encodeForHTML(option.label) & '</option>';
        }
        return choices & '</select>';
    }
    if (!pricing.canWrite) {
        if (!len(currentValue)) return encodeForHTML(spec.blankLabel ?: "Não definido");
        return encodeForHTML(spec.kind=="text" ? currentValue : replace(currentValue,".",","));
    }
    var control='<input class="form-control" name="' & encodeForHTMLAttribute(spec.name) & '" id="'
        & encodeForHTMLAttribute(fieldId) & '" value="' & encodeForHTMLAttribute(currentValue) & '"'
        & ' aria-label="' & encodeForHTMLAttribute(spec.label) & '"';
    if (len(binding)) control &= ' data-pricing-field="' & encodeForHTMLAttribute(binding) & '"';
    if (spec.kind=="text") {
        control &= ' type="text"';
        if (!isNull(spec.maxLength)) control &= ' maxlength="' & max(fix(spec.maxLength),len(currentValue)) & '"';
    } else {
        control &= ' type="number" step="' & encodeForHTMLAttribute(spec.step ?: (spec.kind=="integer" ? "1" : "any")) & '"';
        if (!isNull(spec.min) && len(spec.min & "")) control &= ' min="' & encodeForHTMLAttribute(spec.min) & '"';
        if (!isNull(spec.max) && len(spec.max & "")) control &= ' max="' & encodeForHTMLAttribute(spec.max) & '"';
    }
    if (!(spec.required ?: false)) control &= ' placeholder="' & encodeForHTMLAttribute(spec.blankLabel ?: "Não definido") & '"';
    else control &= ' required';
    return control & '>';
}

function editedRows(required array original, required string prefix, required array columns, required numeric maximum) {
    if (!retryEditor || !structKeyExists(form,prefix & "_count") || !isSimpleValue(form[prefix & "_count"])) return original;
    var rawCount=form[prefix & "_count"] & "";
    if (!reFind("^(0|[1-9][0-9]{0,5})$",rawCount) || val(rawCount)>maximum || (prefix=="tier" && val(rawCount)<1)) return original;
    var rows=[];
    for (var rowIndex=1;rowIndex<=val(rawCount);rowIndex++) {
        var row={};
        for (var column in columns) {
            var key=(column=="multiplier" ? "mult" : column);
            row[column]=editorValue(prefix & "_" & key & "_" & rowIndex,"");
        }
        arrayAppend(rows,row);
    }
    return rows;
}

function chartDays() {
    return [1,7,14,21,30,45,60,90,120,180,270,365];
}

function discountAt(required struct rule, required numeric dayCount) {
    return round(min(rule.cap_pct,round(rule.rate_per_day_pct*(dayCount-1)*10000)/10000)*100)/100;
}

function discountChart(required struct current, struct proposed={}) {
    var labels=[];
    var live=[];
    var draftValues=[];
    // Keep a uniformly spaced day axis. Chart.js omits crowded ticks.
    for (var dayIndex=1;dayIndex<=365;dayIndex++) {
        arrayAppend(labels,toString(dayIndex));
        arrayAppend(live,discountAt(current,dayIndex));
        if (!structIsEmpty(proposed)) arrayAppend(draftValues,discountAt(proposed,dayIndex));
    }
    var datasets=[{"label":"Vigente","data":live}];
    if (arrayLen(draftValues)) arrayAppend(datasets,{"label":"Rascunho","data":draftValues});
    return {"type":"line","labels":labels,"datasets":datasets};
}

pricingDiscount={};
proposedDiscount={};
if (!structIsEmpty(pricing) && isStruct(pricing.zone.duration_discount ?: "")) {
    pricingDiscount=pricing.zone.duration_discount;
    if (!structIsEmpty(draft) && len(draft.configJSON ?: "")) {
        proposedConfig=deserializeJSON(draft.configJSON);
        alternate=proposedConfig.products.sponsor_zone.duration_discount;
        if (alternate.rate_per_day_pct NEQ pricingDiscount.rate_per_day_pct || alternate.cap_pct NEQ pricingDiscount.cap_pct) {
            proposedDiscount=alternate;
        }
    }
}
</cfscript>
<!doctype html><html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
<cfinclude template="../../includes/estrutura/header.cfm"/>
<main><div class="container-fluid px-4 pb-5">
    <header class="d-flex flex-wrap align-items-start justify-content-between gap-2 mb-3">
        <div><h1 class="h4 mb-1">Preços do GoRunners</h1>
            <cfif !structIsEmpty(pricing)><p class="text-muted small mb-0">GoRunners · Tabela vigente · Versão <cfoutput>#int(pricing.version)#</cfoutput></p></cfif>
        </div><div class="d-flex flex-wrap gap-2">
            <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/simulador-precos.cfm">Simulador de preços</a>
            <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/historico-precos.cfm">Histórico de preços</a>
            <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/zonas.cfm">Gestão de zonas</a>
            <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/precos" target="_blank" rel="noopener noreferrer">Abrir preços no GoRunners</a>
        </div>
    </header>
    <cfif len(notice)><p class="alert alert-success" role="status"><cfoutput>#encodeForHTML(notice)#</cfoutput></p></cfif>
    <cfif len(fault)><p class="alert alert-warning" role="alert"><cfoutput>#encodeForHTML(fault)#</cfoutput>
        <cfif structIsEmpty(pricing)><a class="alert-link" href="/administracao/gorunners/precos.cfm">Consultar tabela vigente</a></cfif></p></cfif>
    <cfif !structIsEmpty(draft)>
        <cfoutput><section class="card p-3 p-md-4">
            <h2 class="h5">Revisar alterações</h2>
            <p>A publicação cria uma versão da tabela comercial para todo o GoRunners.<cfif draft.coversNaming> O cálculo do direito de nome acompanha as faixas de tráfego quando essa modalidade está ativa.</cfif> Cotações já emitidas mantêm os valores originais.</p>
            <cfif !isNull(draft.warnings) AND isArray(draft.warnings) AND arrayLen(draft.warnings)>
                <ul class="alert alert-warning ps-4" role="status">
                    <cfloop array="#draft.warnings#" index="warning"><li>#encodeForHTML(warning)#</li></cfloop>
                </ul>
            </cfif>
            <div class="table-responsive"><table class="table"><thead><tr><th scope="col">Campo</th><th scope="col">Vigente</th><th scope="col">Proposto</th></tr></thead><tbody>
                <cfloop array="#draft.changes#" index="change"><tr><th scope="row">#encodeForHTML(change.label)#</th><td>#encodeForHTML(change.before)#</td><td>#encodeForHTML(change.after)#</td></tr></cfloop>
            </tbody></table></div>
            <form method="post" action="/administracao/gorunners/precos.cfm">
                <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(token)#"><input type="hidden" name="draft_id" value="#encodeForHTMLAttribute(draft.id)#">
                <div class="mb-3">
                    <label class="form-label" for="pricing-reason">Motivo da publicação</label>
                    <input type="text" class="form-control" name="reason" id="pricing-reason" minlength="5" maxlength="500" required>
                </div>
                <div class="d-flex flex-wrap gap-2">
                    <button class="btn btn-warning" name="op" value="publicar">Publicar nova versão</button>
                    <a class="btn btn-outline-light" href="/administracao/gorunners/simulador-precos.cfm?rascunho=#encodeForURL(draft.id)#">Simular com o rascunho</a>
                    <a class="btn btn-outline-light" href="/administracao/gorunners/precos.cfm">Voltar à tabela</a>
                </div>
            </form>
        </section></cfoutput>
    <cfelseif editor.available>
        <cfset pricingTierLimit=editor.tierLimit ?: 100/>
        <cfset pricingCityLimit=editor.cityLimit ?: 200/>
        <cfset pricingTiers=editedRows(editor.tiers,"tier",["id","label","min","max","multiplier"],pricingTierLimit)/>
        <cfset pricingCities=editedRows(editor.cities,"city",["name","multiplier"],pricingCityLimit)/>
        <cfif !pricing.canWrite>
            <p class="alert alert-secondary py-2">Tabela em modo de leitura. A edição é reservada a superadministradores com acesso comercial no GoRunners.</p>
        </cfif>
        <cfoutput>
        <nav aria-label="Seções da tabela de preços" class="mb-3">
            <ul class="list-unstyled d-flex flex-wrap gap-2 mb-0">
                <cfloop array="#editor.sections#" index="section">
                    <li><a class="btn btn-sm btn-outline-light" href="##pricing-section-#encodeForHTMLAttribute(section.id)#">#encodeForHTML(section.label)#</a></li>
                </cfloop>
            </ul>
        </nav>
        <form method="post" action="/administracao/gorunners/precos.cfm" id="pricing-editor">
            <cfif pricing.canWrite>
                <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(token)#">
                <input type="hidden" name="version" value="#int(pricing.version)#">
                <input type="hidden" name="editor" value="form_v2">
            </cfif>
            <cfloop array="#editor.sections#" index="section">
                <section class="business-panel p-3 p-md-4 mb-3" aria-labelledby="pricing-section-#encodeForHTMLAttribute(section.id)#">
                    <h2 id="pricing-section-#encodeForHTMLAttribute(section.id)#" class="h5 mb-3">#encodeForHTML(section.label)#</h2>
                    <cfif section.id EQ "sponsored_competition" OR section.id EQ "sponsored_challenge">
                        <p class="small text-muted">Campos de valor em branco ficam sem tarifa. Quando todas as tarifas estiverem em branco, a simulação solicitará um preço negociado.</p>
                    <cfelseif section.id EQ "naming_right">
                        <p class="small text-muted">O modo por tráfego usa as faixas, os multiplicadores e os descontos da zona patrocinada. Os valores mensal e anual se aplicam no modo de preço fixo.</p>
                    </cfif>
                    <div class="row g-3 mb-1">
                        <cfloop array="#section.fields#" index="field">
                            <div class="col-sm-6 col-lg-4">
                                <cfif pricing.canWrite>
                                    <label class="form-label" for="pricing-#encodeForHTMLAttribute(field.name)#">#encodeForHTML(field.label)#</label>
                                <cfelse>
                                    <div class="text-muted small">#encodeForHTML(field.label)#</div>
                                </cfif>
                                #editorControl(field)#
                                <cfif len(field.help ?: "")><div class="form-text">#encodeForHTML(field.help)#</div></cfif>
                            </div>
                        </cfloop>
                    </div>
                    <cfif section.id EQ "sponsor_zone">
                        <h3 class="h6 mt-4" id="pricing-tier-title">Faixas de tráfego</h3>
                        <p class="small text-muted" id="pricing-tier-help">As contagens devem começar em zero e cobrir todas as passagens. Deixe o fim da última faixa em branco.</p>
                        <div class="table-responsive" role="region" aria-labelledby="pricing-tier-title" tabindex="0">
                            <table class="table table-sm align-middle business-table mb-2">
                                <thead><tr><th scope="col">Faixa</th><th scope="col">De</th><th scope="col">Até</th><th scope="col">Fator</th><th scope="col">Diária</th>
                                    <cfif pricing.canWrite><th scope="col"><span class="visually-hidden">Ações</span></th></cfif>
                                </tr></thead>
                                <tbody id="pricing-tier-rows">
                                    <cfloop from="1" to="#arrayLen(pricingTiers)#" index="tierIndex">
                                        <cfset tier=pricingTiers[tierIndex]/>
                                        <cfset tierBase=editorValue("base_brl",pricing.zone.base_price_brl)/>
                                        <tr data-pricing-row>
                                            <th scope="row">
                                                <cfif pricing.canWrite><input type="hidden" data-pricing-field="id" name="tier_id_#tierIndex#" value="#encodeForHTMLAttribute(tier.id)#"></cfif>
                                                #editorControl({name:"tier_label_" & tierIndex,label:"Nome da faixa " & tierIndex,kind:"text",value:tier.label,required:true,maxLength:120},"label")#
                                            </th>
                                            <td>#editorControl({name:"tier_min_" & tierIndex,label:"Início da faixa " & tierIndex,kind:"integer",value:tier.min,required:true,min:0},"min")#</td>
                                            <td>#editorControl({name:"tier_max_" & tierIndex,label:"Fim da faixa " & tierIndex,kind:"integer",value:isNull(tier.max) ? "" : tier.max,required:false,min:0,blankLabel:"Sem limite"},"max")#</td>
                                            <td>#editorControl({name:"tier_mult_" & tierIndex,label:"Fator da faixa " & tierIndex,kind:"decimal",value:tier.multiplier,required:true,min:0},"mult")#</td>
                                            <td class="text-nowrap" data-pricing-daily><cfif isNumeric(tierBase) AND isNumeric(tier.multiplier)>#encodeForHTML(lsCurrencyFormat(tierBase*tier.multiplier,"local","pt_BR"))#<cfelse>—</cfif></td>
                                            <cfif pricing.canWrite><td><button type="button" class="btn btn-sm btn-outline-light" data-pricing-remove aria-label="Remover faixa #tierIndex#">Remover</button></td></cfif>
                                        </tr>
                                    </cfloop>
                                </tbody>
                            </table>
                        </div>
                        <cfif pricing.canWrite>
                            <input type="hidden" name="tier_count" id="pricing-tier-count" value="#arrayLen(pricingTiers)#" data-row-limit="#int(pricingTierLimit)#">
                            <button type="button" id="pricing-tier-add" class="btn btn-sm btn-outline-light" aria-describedby="pricing-tier-help">Adicionar faixa</button>
                        </cfif>
                        <h3 class="h6 mt-4" id="pricing-city-title">Multiplicadores por cidade</h3>
                        <p id="pricing-city-empty" class="small text-muted"<cfif arrayLen(pricingCities)> hidden</cfif>>Nenhuma cidade tem multiplicador próprio.</p>
                        <div id="pricing-city-table" class="table-responsive" role="region" aria-labelledby="pricing-city-title" tabindex="0"<cfif !arrayLen(pricingCities)> hidden</cfif>>
                            <table class="table table-sm align-middle business-table mb-2">
                                <thead><tr><th scope="col">Cidade</th><th scope="col">Fator</th><cfif pricing.canWrite><th scope="col"><span class="visually-hidden">Ações</span></th></cfif></tr></thead>
                                <tbody id="pricing-city-rows">
                                    <cfloop from="1" to="#arrayLen(pricingCities)#" index="cityIndex">
                                        <cfset city=pricingCities[cityIndex]/>
                                        <tr data-pricing-row>
                                            <th scope="row">#editorControl({name:"city_name_" & cityIndex,label:"Nome da cidade " & cityIndex,kind:"text",value:city.name,required:true,maxLength:200},"name")#</th>
                                            <td>#editorControl({name:"city_mult_" & cityIndex,label:"Fator da cidade " & cityIndex,kind:"decimal",value:city.multiplier,required:true,min:0},"mult")#</td>
                                            <cfif pricing.canWrite><td><button type="button" class="btn btn-sm btn-outline-light" data-pricing-remove aria-label="Remover cidade #cityIndex#">Remover</button></td></cfif>
                                        </tr>
                                    </cfloop>
                                </tbody>
                            </table>
                        </div>
                        <cfif pricing.canWrite>
                            <input type="hidden" name="city_count" id="pricing-city-count" value="#arrayLen(pricingCities)#" data-row-limit="#int(pricingCityLimit)#">
                            <button type="button" id="pricing-city-add" class="btn btn-sm btn-outline-light">Adicionar cidade</button>
                        </cfif>
                    </cfif>
                </section>
            </cfloop>
            <cfif pricing.canWrite>
                <button class="btn btn-warning" name="op" value="revisar">Revisar alterações</button>
            </cfif>
        </form>
        </cfoutput>
    <cfelseif !structIsEmpty(pricing)>
        <cfif !pricing.canWrite><p class="alert alert-secondary py-2">
            Tabela em modo de leitura.
            <cfif pricing.needsRead AND !api.pricingScope("write")>Para editar e publicar, habilite <code>pricing:read</code> e <code>pricing:write</code>
            <cfelseif pricing.needsRead>Para carregar a configuração completa, habilite <code>pricing:read</code>
            <cfelse>Para publicar, habilite <code>pricing:write</code></cfif> na chave do GoRunners e na configuração do Business.
        </p></cfif>
        <cfoutput><form method="post" action="/administracao/gorunners/precos.cfm" class="card p-3 p-md-4">
            <cfif pricing.canWrite><input type="hidden" name="csrf" value="#encodeForHTMLAttribute(token)#"><input type="hidden" name="version" value="#int(pricing.version)#"></cfif>
            <h2 class="h5 mb-3">Diária e desconto por duração</h2>
            <div class="row gy-3 mb-4">
                <div class="col-md-4"><div class="text-muted small">Preço-base por hexágono/dia (R$)</div>#priceField("base_brl","Preço-base por hexágono/dia",pricing.zone.base_price_brl)#</div>
                <div class="col-md-4"><div class="text-muted small">Desconto por dia (%)</div>#priceField("discount_rate","Desconto por dia",pricing.zone.duration_discount.rate_per_day_pct)#</div>
                <div class="col-md-4"><div class="text-muted small">Desconto máximo por duração (%)</div>#priceField("discount_cap","Desconto máximo por duração",pricing.zone.duration_discount.cap_pct)#</div>
            </div>
            <h2 class="h5 mb-1">Faixas de movimento</h2>
            <p class="small text-muted"><cfif pricing.zone.traffic_metric EQ "visits_90d">A faixa usa as passagens nos últimos 90 dias.<cfelseif pricing.zone.traffic_metric EQ "captured_count">A faixa usa o histórico acumulado de passagens.</cfif> O preço da faixa é a diária base multiplicada pelo fator.</p>
            <div class="table-responsive"><table class="table table-sm align-middle"><thead><tr><th scope="col">Faixa</th><th scope="col">De</th><th scope="col">Até</th><th scope="col">Fator</th><th scope="col">Diária vigente</th></tr></thead><tbody>
                <cfloop from="1" to="#arrayLen(pricing.zone.tiers)#" index="tierIndex"><cfset tier=pricing.zone.tiers[tierIndex]>
                    <tr><th scope="row">#encodeForHTML(tier.label)#</th><td>#priceField("min_"&tierIndex,tier.label & " · início",tier.min)#</td>
                        <td>#priceField("max_"&tierIndex,tier.label & " · fim",isNull(tier.max) ? "" : tier.max,tierIndex==arrayLen(pricing.zone.tiers))#</td>
                        <td>#priceField("mult_"&tierIndex,tier.label & " · multiplicador",tier.multiplier)#</td>
                        <td class="text-nowrap">#encodeForHTML(lsCurrencyFormat(pricing.zone.base_price_brl*tier.multiplier,"local","pt_BR"))#</td></tr>
                </cfloop>
            </tbody></table></div>
            <cfif pricing.canWrite><div><button class="btn btn-warning" name="op" value="revisar">Revisar alterações</button></div></cfif>
        </form></cfoutput>
    </cfif>
    <cfif !structIsEmpty(pricingDiscount)>
        <cfset pricingChart=discountChart(pricingDiscount,proposedDiscount)/>
        <cfoutput><section class="business-panel p-3 p-md-4 mt-3" aria-labelledby="pricing-discount-title">
            <h2 class="h5" id="pricing-discount-title">Curva de desconto por duração</h2>
            <p class="small text-muted">Percentual de desconto automático conforme o número de dias.</p>
            <div class="position-relative">
                <canvas hidden role="img" aria-label="Desconto automático por quantidade de dias. A tabela abaixo mostra os percentuais para durações de exemplo."
                    data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(pricingChart))#"></canvas>
            </div>
            <details class="mt-2" open>
                <summary>Valores de exemplo</summary>
                <div class="table-responsive mt-2" role="region" aria-label="Percentuais de desconto por duração" tabindex="0">
                    <table class="table table-sm business-table mb-0">
                        <thead><tr><th scope="col">Duração</th><th scope="col" class="text-end">Vigente</th>
                            <cfif !structIsEmpty(proposedDiscount)><th scope="col" class="text-end">Rascunho</th></cfif>
                        </tr></thead>
                        <tbody>
                            <cfloop array="#chartDays()#" index="dayIndex">
                                <tr><th scope="row">#dayIndex# <cfif dayIndex EQ 1>dia<cfelse>dias</cfif></th>
                                    <td class="text-end">#encodeForHTML(lsNumberFormat(discountAt(pricingDiscount,dayIndex),"0.00","pt_BR"))#%</td>
                                    <cfif !structIsEmpty(proposedDiscount)><td class="text-end">#encodeForHTML(lsNumberFormat(discountAt(proposedDiscount,dayIndex),"0.00","pt_BR"))#%</td></cfif>
                                </tr>
                            </cfloop>
                        </tbody>
                    </table>
                </div>
            </details>
        </section></cfoutput>
        <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
    </cfif>
</div></main>
<cfif editor.available AND !structIsEmpty(pricing) AND pricing.canWrite AND structIsEmpty(draft)>
    <script src="/assets/js/gorunners-pricing-editor.js" defer></script>
</cfif>
<cfinclude template="../../includes/estrutura/footer.cfm"/>
</body></html>

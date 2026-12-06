<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "historico-precos"/>
<cfif NOT listFindNoCase("GET,HEAD,POST", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD, POST"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
function grPricingHistoryValue(required struct change, required string field) {
    if (isNull(arguments.change[arguments.field])) return "—";
    var value = arguments.change[arguments.field];
    return isSimpleValue(value) ? toString(value) : serializeJSON(value);
}

function grPricingHistoryIsVersion(required any value) {
    return isSimpleValue(arguments.value) && reFind("^[1-9][0-9]{0,9}$", arguments.value)
        && val(arguments.value) LTE 2147483647;
}

historyPath = "/administracao/gorunners/historico-precos.cfm";
historyActor = {};
historyRestoreState = {status:"unavailable"};
historyCurrentVersion = 0;
restoreTicket = {};
restoreReview = {};
restoreError = "";
restoreNotice = {};
restoreAttempted = false;
historyIsPost = CGI.request_method EQ "POST";
historyIsGet = CGI.request_method EQ "GET";
historyReviewRequested = historyIsGet && structKeyExists(URL, "restaurar");
restoreTokenName = "gorunners-pricing-restore-" & request.businessIdentity.id;

if (historyIsPost && (!isSimpleValue(FORM.csrf ?: "") || !csrfVerifyToken(FORM.csrf ?: "", restoreTokenName))) {
    cfheader(statuscode=403);
    writeOutput("Atualize a página para continuar.");
    abort;
}

historyState = "unavailable";
historyVersions = [];
try {
    historyApi = new ads.gorunners.CommerceClient();
    historyProof = new administracao.gorunners.BusinessActorProof();
    restorer = new administracao.gorunners.PricingVersionRestore(historyApi, historyProof);
    try { historyActor = historyProof.verifiedActor(session, request.businessIdentity); }
    catch (any identityUnavailable) {}
    if (!structIsEmpty(historyActor)) historyRestoreState = restorer.capability(historyActor);
    else historyRestoreState = {status:"forbidden"};
    if (historyRestoreState.status EQ "ready" && grPricingHistoryIsVersion(historyRestoreState.version ?: "")) {
        historyCurrentVersion = historyRestoreState.version;
    }

    if (historyReviewRequested || historyIsPost) {
        if (historyRestoreState.status EQ "forbidden") {
            throw(type="Pricing.Scope", message="A restauração exige um superadministrador ativo no GoRunners.");
        }
        if (!historyCurrentVersion) {
            throw(type="Pricing.Unconfirmed", message="Não foi possível conferir a permissão para restaurar preços agora.");
        }
    }

    if (historyReviewRequested) {
        if (!grPricingHistoryIsVersion(URL.restaurar) || val(URL.restaurar) GTE historyCurrentVersion) {
            throw(type="Pricing.Input", message="Selecione uma versão anterior à tabela vigente para revisar a restauração.");
        }
        restoreReview = restorer.review(val(URL.restaurar), historyActor);
        historyCurrentVersion = restoreReview.currentVersion;
        restoreTicket = {
            id:createUUID(), actorId:historyActor.id, actorSub:historyActor.sub, review:restoreReview,
            nonce:lCase(hash(generateSecretKey("AES", 256), "SHA-256")), expiresAt:dateAdd("n", 30, now())
        };
        lock scope="session" type="exclusive" timeout=4 { session.goRunnersPriceRestoreReview = restoreTicket; }
    } else if (historyIsPost) {
        if (!isSimpleValue(FORM.op ?: "") || compare(FORM.op ?: "", "restaurar") NEQ 0) {
            throw(type="Pricing.Input", message="Ação inválida para o histórico de preços.");
        }
        lock scope="session" type="exclusive" timeout=4 {
            if (structKeyExists(session, "goRunnersPriceRestoreReview")
                && isSimpleValue(FORM.review_id ?: "")
                && compare(session.goRunnersPriceRestoreReview.id, FORM.review_id ?: "") EQ 0
                && session.goRunnersPriceRestoreReview.actorId EQ historyActor.id
                && compare(session.goRunnersPriceRestoreReview.actorSub, historyActor.sub) EQ 0) {
                if (session.goRunnersPriceRestoreReview.expiresAt GT now()) {
                    restoreTicket = session.goRunnersPriceRestoreReview;
                    restoreReview = restoreTicket.review;
                    restoreReason = restorer.checkedReason(FORM.reason ?: "");
                }
                structDelete(session, "goRunnersPriceRestoreReview");
            }
        }
        if (structIsEmpty(restoreTicket)) {
            throw(type="Pricing.Input", message="A confirmação expirou ou já foi usada. Revise a restauração novamente.");
        }
        restoreAttempted = true;
        restoredVersion = restorer.publish(restoreReview, historyActor, restoreTicket.nonce, restoreReason);
        lock scope="session" type="exclusive" timeout=4 {
            session.goRunnersPriceRestoreNotice = {
                actorId:historyActor.id, actorSub:historyActor.sub,
                version:restoredVersion, sourceVersion:restoreReview.sourceVersion
            };
        }
        location(url=historyPath, addtoken=false, statuscode=303);
    } else if (historyIsGet && !structIsEmpty(historyActor)) {
        lock scope="session" type="exclusive" timeout=4 {
            if (structKeyExists(session, "goRunnersPriceRestoreNotice")
                && session.goRunnersPriceRestoreNotice.actorId EQ historyActor.id
                && compare(session.goRunnersPriceRestoreNotice.actorSub, historyActor.sub) EQ 0) {
                restoreNotice = session.goRunnersPriceRestoreNotice;
                structDelete(session, "goRunnersPriceRestoreNotice");
            }
        }
    }
} catch (Pricing.Input invalid) {
    cfheader(statuscode=(restoreAttempted ? 409 : 400));
    restoreError = invalid.message;
    if (restoreAttempted || !historyIsPost) { restoreReview = {}; restoreTicket = {}; }
} catch (Pricing.Scope denied) {
    cfheader(statuscode=403);
    restoreError = denied.message;
    restoreReview = {}; restoreTicket = {};
} catch (Pricing.Unconfirmed unavailable) {
    cfheader(statuscode=503);
    restoreError = unavailable.message;
    restoreReview = {}; restoreTicket = {};
} catch (any restoreFailure) {
    if (historyReviewRequested || historyIsPost) {
        cfheader(statuscode=503);
        restoreError = restoreAttempted ? "O GoRunners não confirmou a restauração. Consulte a tabela vigente antes de revisar novamente."
            : "Não foi possível preparar a restauração de preços agora.";
    }
    restoreReview = {}; restoreTicket = {};
    cflog(file="gorunners_zones", type="warning", text="Restauração de preços indisponível (#restoreFailure.type#).");
}

try {
    if (historyApi.enabled() && !historyApi.pricingScope("read")) {
        historyState = "unconfigured";
    } else if (historyApi.pricingScope("read")) {
        historyPayload = historyApi.call("GET", "/pricing/history");
        if (isNull(historyPayload.versions) || !isArray(historyPayload.versions)) throw(type="Pricing.History");
        historyFormatter = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        for (revision in historyPayload.versions) {
            if (!isStruct(revision) || !grPricingHistoryIsVersion(revision.version ?: "")
                || isNull(revision.diff) || !isArray(revision.diff)) throw(type="Pricing.History");
            publishedAt = createObject("java", "java.time.Instant").parse(revision.created_at);
            changes = [];
            for (difference in revision.diff) {
                if (!isStruct(difference) || !isSimpleValue(difference.path ?: "") || !len(difference.path ?: "")) {
                    throw(type="Pricing.History");
                }
                arrayAppend(changes, {
                    path=difference.path,
                    before=grPricingHistoryValue(difference, "from"),
                    after=grPricingHistoryValue(difference, "to")
                });
            }
            revisionAuthor = revision.created_by ?: "";
            revisionNote = revision.note ?: "";
            arrayAppend(historyVersions, {
                version=revision.version,
                publishedAt=publishedAt.toString(),
                publishedLabel=historyFormatter.format(publishedAt),
                author=isSimpleValue(revisionAuthor) ? revisionAuthor : "",
                note=isSimpleValue(revisionNote) ? revisionNote : "",
                changes=changes
            });
        }
        historyState = "ready";
    }
} catch (any unavailable) {
    cflog(file="gorunners_zones", type="warning", text="Histórico de preços indisponível (#unavailable.type#).");
}
if (!structIsEmpty(restoreReview)) restoreToken = csrfGenerateToken(restoreTokenName);
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="container-fluid px-3 px-md-4">
            <div class="business-page">
                <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                    <h1 class="business-page-title mb-0">Histórico de preços do GoRunners</h1>
                    <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/precos.cfm">Tabela de preços vigente</a>
                </header>
                <cfoutput>
                <cfif len(restoreError)><p class="alert alert-warning" role="alert">#encodeForHTML(restoreError)#</p></cfif>
                <cfif !structIsEmpty(restoreNotice)>
                    <p class="alert alert-success" role="status">A tabela da versão #numberFormat(restoreNotice.sourceVersion, "0")# foi restaurada como versão #numberFormat(restoreNotice.version, "0")#.</p>
                </cfif>
                <cfif !structIsEmpty(restoreReview)>
                    <section class="business-panel mb-3" id="gr-price-restore" aria-labelledby="gr-price-restore-title">
                        <h2 class="h5" id="gr-price-restore-title">Revisar restauração da versão #numberFormat(restoreReview.sourceVersion, "0")#</h2>
                        <p>A versão #numberFormat(restoreReview.currentVersion, "0")# está vigente. A restauração publica uma nova versão da tabela comercial. Cotações já emitidas mantêm os valores originais.</p>
                        <cfif restoreReview.truncated>
                            <p class="alert alert-warning">A comparação exibe #arrayLen(restoreReview.changes)# de #numberFormat(restoreReview.changeCount, "0")# alterações.</p>
                        </cfif>
                        <cfif arrayLen(restoreReview.changes)>
                            <div class="table-responsive mb-3" role="region" aria-label="Comparação da restauração" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Campo</th><th scope="col">Vigente</th><th scope="col">Após restaurar</th></tr></thead>
                                    <tbody>
                                        <cfloop array="#restoreReview.changes#" item="difference">
                                            <tr>
                                                <th scope="row"><code class="text-break">#encodeForHTML(difference.path)#</code></th>
                                                <td><code class="text-break">#encodeForHTML(difference.before)#</code></td>
                                                <td><code class="text-break">#encodeForHTML(difference.after)#</code></td>
                                            </tr>
                                        </cfloop>
                                    </tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p>As duas versões têm os mesmos parâmetros de preço.</p>
                        </cfif>
                        <form method="post" action="#encodeForHTMLAttribute(historyPath)#">
                            <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(restoreToken)#">
                            <input type="hidden" name="review_id" value="#encodeForHTMLAttribute(restoreTicket.id)#">
                            <div class="mb-3">
                                <label class="form-label" for="gr-price-restore-reason">Motivo da restauração</label>
                                <input type="text" id="gr-price-restore-reason" class="form-control" name="reason" minlength="5" maxlength="500" required>
                            </div>
                            <div class="d-flex flex-wrap gap-2">
                                <button type="submit" class="btn btn-warning" name="op" value="restaurar">Restaurar como nova versão</button>
                                <a class="btn btn-outline-light" href="#encodeForHTMLAttribute(historyPath)#">Voltar ao histórico</a>
                            </div>
                        </form>
                    </section>
                </cfif>
                </cfoutput>
                <cfif historyState EQ "unconfigured">
                    <p class="alert alert-warning" role="status">A integração precisa da permissão <code>pricing:read</code> para consultar o histórico de preços.</p>
                <cfelseif historyState NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar o histórico de preços do GoRunners.
                        <a class="alert-link" href="/administracao/gorunners/historico-precos.cfm">Tentar novamente</a></p>
                <cfelseif NOT arrayLen(historyVersions)>
                    <p class="business-panel text-muted mb-0">Nenhuma versão de preços registrada.</p>
                <cfelse>
                    <p class="small text-muted mb-3">Até 100 versões, da mais recente para a mais antiga. Horários de Brasília.</p>
                    <section class="business-panel" aria-label="Versões de preços">
                        <cfoutput>
                            <cfloop from="1" to="#arrayLen(historyVersions)#" index="revisionIndex">
                                <cfset revision = historyVersions[revisionIndex]/>
                                <article class="py-3<cfif revisionIndex GT 1> border-top</cfif>" aria-labelledby="gr-price-version-#numberFormat(revision.version, '0')#">
                                    <div class="d-flex flex-wrap align-items-baseline gap-2 mb-1">
                                        <h2 class="h6 mb-0" id="gr-price-version-#numberFormat(revision.version, '0')#">Versão #numberFormat(revision.version, "0")#</h2>
                                        <cfif revision.version EQ historyCurrentVersion><span class="badge text-bg-secondary">Vigente</span></cfif>
                                        <time class="small text-muted" datetime="#encodeForHTMLAttribute(revision.publishedAt)#">#encodeForHTML(revision.publishedLabel)#</time>
                                        <cfif len(revision.author)><span class="small">#encodeForHTML(revision.author)#</span></cfif>
                                    </div>
                                    <cfif len(revision.note)><p class="small mb-2">#encodeForHTML(revision.note)#</p></cfif>
                                    <cfif revision.version LT historyCurrentVersion && (structIsEmpty(restoreReview) || revision.version NEQ restoreReview.sourceVersion)>
                                        <a class="btn btn-sm btn-outline-light mb-2" href="#encodeForHTMLAttribute(historyPath & '?restaurar=' & numberFormat(revision.version, '0') & chr(35) & 'gr-price-restore')#">Revisar restauração</a>
                                    </cfif>
                                    <cfif arrayLen(revision.changes)>
                                        <details>
                                            <summary>Ver alterações em relação à versão anterior</summary>
                                            <div class="table-responsive mt-2" role="region" aria-label="Alterações da versão #numberFormat(revision.version, '0')#" tabindex="0">
                                                <table class="table table-sm business-table align-middle mb-0">
                                                    <thead><tr><th scope="col">Campo</th><th scope="col">Antes</th><th scope="col">Depois</th></tr></thead>
                                                    <tbody>
                                                        <cfloop array="#revision.changes#" item="difference">
                                                            <tr>
                                                                <th scope="row"><code class="text-break">#encodeForHTML(difference.path)#</code></th>
                                                                <td><code class="text-break">#encodeForHTML(difference.before)#</code></td>
                                                                <td><code class="text-break">#encodeForHTML(difference.after)#</code></td>
                                                            </tr>
                                                        </cfloop>
                                                    </tbody>
                                                </table>
                                            </div>
                                        </details>
                                    <cfelseif revisionIndex EQ arrayLen(historyVersions)>
                                        <p class="small text-muted mb-0">Comparação indisponível para a versão mais antiga desta lista.</p>
                                    <cfelse>
                                        <p class="small text-muted mb-0">Sem alterações de configuração registradas.</p>
                                    </cfif>
                                </article>
                            </cfloop>
                        </cfoutput>
                    </section>
                </cfif>
            </div>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>

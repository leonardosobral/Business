<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "gates"/>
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
gatesPage = "/administracao/gorunners/gates.cfm";
gatesResult = {status="unavailable"};
gateEditReady = false;
gateIsPost = CGI.request_method EQ "POST";
gateIsGet = CGI.request_method EQ "GET";
gateAction = isSimpleValue(form.acao ?: "") ? (form.acao ?: "") : "";
gateError = "";
gateNotice = "";
gateStage = "";
gateDraft = {};
gateSnapshot = {};
gateEditLevel = "";
gateEditReason = "";
gateRedirect = false;
try {
    gateApi = new ads.gorunners.CommerceClient();
    gateReader = new administracao.gorunners.AdminGates(gateApi);
    gatesResult = gateReader.load();
    if (gatesResult.minLevelEditAvailable ?: false) {
        gateActor = new administracao.gorunners.BusinessActorProof().verifiedActor(SESSION, REQUEST.businessIdentity);
        gateEditReady = !structIsEmpty(gateActor) && gateApi.gatesMinLevelReady();
    }
} catch (any unavailable) {}

if (gateIsPost && !gateEditReady) {
    cfheader(statuscode=403);
    gateError = "A edição de nível mínimo está indisponível nesta sessão.";
} else if (gateEditReady) {
    gateTokenName = "gorunners-gates-min-level-" & gateActor.id;
    try {
        gateLevelOptions = gateReader.levelOptions();
        gateChanges = new administracao.gorunners.GateMinLevelChanges(gateApi, gateLevelOptions);
        if (gateIsPost) {
            if (!isSimpleValue(form.csrf ?: "") || !csrfVerifyToken(form.csrf ?: "", gateTokenName)) {
                throw(type="GateMinLevel.Forbidden", message="Atualize a página para continuar.");
            }
            if (!listFind("revisar,confirmar", gateAction)) {
                throw(type="GateMinLevel.Input", message="Ação inválida.");
            }
            gateConfirmed = {};
            lock scope="session" type="exclusive" timeout=5 {
                gateTicket = session.businessGoRunnersGateReview ?: {};
                if (structKeyExists(gateTicket, "snapshot") && gateTicket.actor.id EQ gateActor.id
                    && compare(gateTicket.actor.sub, gateActor.sub) EQ 0 && gateTicket.expires GT now()
                    && compare(gateTicket.action, gateAction) EQ 0 && isSimpleValue(form.nonce ?: "")
                    && compare(gateTicket.nonce, form.nonce ?: "") EQ 0) {
                    gateConfirmed = gateTicket;
                    structDelete(session, "businessGoRunnersGateReview");
                }
            }
            if (structIsEmpty(gateConfirmed)) {
                throw(type="GateMinLevel.Stale", message="A revisão expirou ou já foi usada. Abra a edição novamente.");
            }
            if (gateAction EQ "revisar") {
                gateSnapshot = gateConfirmed.snapshot;
                gateEditLevel = isSimpleValue(form.nivel ?: "") ? left(form.nivel ?: "", 32) : "";
                gateEditReason = isSimpleValue(form.motivo ?: "") ? left(form.motivo ?: "", 500) : "";
                gateStage = "revisar";
                gateDraft = gateChanges.draft(gateSnapshot, form.nivel ?: "", form.motivo ?: "");
                gateStage = "confirmar";
            } else {
                gateChanges.save(gateConfirmed.snapshot, gateConfirmed.draft, gateActor, gateConfirmed.nonce);
                lock scope="session" type="exclusive" timeout=5 {
                    session.businessGoRunnersGateSaved = {actor=gateActor, feature=gateConfirmed.snapshot.label, level=gateConfirmed.draft.label};
                }
                gateRedirect = true;
            }
        } else if (gateIsGet && structKeyExists(url, "editar")) {
            gateFeatureToEdit = gateChanges.selectedFeature(gatesResult, url.editar);
            gateSnapshot = gateChanges.snapshot(gateFeatureToEdit.key, gateActor);
            gateSnapshot.label = gateFeatureToEdit.label;
            gateStage = "revisar";
        } else if (gateIsGet) {
            lock scope="session" type="exclusive" timeout=5 {
                gateSaved = session.businessGoRunnersGateSaved ?: {};
                if (structKeyExists(gateSaved, "feature") && gateSaved.actor.id EQ gateActor.id
                    && compare(gateSaved.actor.sub, gateActor.sub) EQ 0) {
                    gateNotice = "Nível mínimo de " & gateSaved.feature & " alterado para " & gateSaved.level & ".";
                    structDelete(session, "businessGoRunnersGateSaved");
                }
            }
        }
    } catch (GateMinLevel.Input invalid) {
        gateError = invalid.message;
        cfheader(statuscode=400);
    } catch (GateMinLevel.Forbidden denied) {
        gateError = denied.message;
        cfheader(statuscode=403);
    } catch (GateMinLevel.NotFound missing) {
        gateError = missing.message;
        cfheader(statuscode=404);
    } catch (GateMinLevel.Stale stale) {
        gateError = stale.message;
        cfheader(statuscode=409);
    } catch (GateMinLevel.Unconfirmed unconfirmed) {
        gateError = unconfirmed.message;
        cfheader(statuscode=502);
        gatesResult = gateReader.load();
        gateEditReady = gatesResult.minLevelEditAvailable ?: false;
    } catch (GateMinLevel.Unavailable unavailable) {
        gateError = unavailable.message;
        cfheader(statuscode=503);
    } catch (any unavailable) {
        gateError = "A edição de nível mínimo está indisponível no momento.";
        cfheader(statuscode=503);
    }
}
if (gateIsGet && !gateEditReady && structKeyExists(url, "editar")) {
    gateError = "A edição de nível mínimo está indisponível nesta sessão.";
    cfheader(statuscode=403);
}
if (gateRedirect) location(url=gatesPage, addtoken=false, statuscode=303);
if (len(gateStage)) {
    try {
        gateNonce = lCase(hash(generateSecretKey("AES", 256), "SHA-256"));
        gateCsrf = csrfGenerateToken(gateTokenName);
        lock scope="session" type="exclusive" timeout=5 {
            session.businessGoRunnersGateReview = {actor=gateActor, snapshot=gateSnapshot, draft=gateDraft,
                action=gateStage, nonce=gateNonce, expires=dateAdd("n", 10, now())};
        }
    } catch (any unavailable) {
        gateStage = "";
        gateError = "Não foi possível preparar a revisão. Abra a edição novamente.";
        cfheader(statuscode=503);
    }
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
                <h1 class="business-page-title mb-0">Permissões por nível</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/gates"
                   target="_blank" rel="noopener noreferrer">Abrir matriz no GoRunners</a>
            </header>
            <cfoutput>
                <cfif len(gateNotice)><p class="alert alert-success" role="status">#encodeForHTML(gateNotice)#</p></cfif>
                <cfif len(gateError)><p class="alert alert-warning" role="alert">#encodeForHTML(gateError)#</p></cfif>
                <cfif len(gateStage)>
                    <section class="business-panel mb-3" aria-labelledby="gr-gate-change">
                        <h2 id="gr-gate-change" class="h5">#gateStage EQ "revisar" ? "Editar nível mínimo" : "Revisar alteração de nível mínimo"#</h2>
                        <p><strong>#encodeForHTML(gateSnapshot.label)#</strong></p>
                        <form method="post" action="#gatesPage#">
                            <input type="hidden" name="acao" value="#encodeForHTMLAttribute(gateStage)#">
                            <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(gateCsrf)#">
                            <input type="hidden" name="nonce" value="#encodeForHTMLAttribute(gateNonce)#">
                            <cfif gateStage EQ "revisar">
                                <p>Nível atual <strong>#encodeForHTML(gateSnapshot.beforeLabel)#</strong></p>
                                <div class="row g-3 mb-3">
                                    <div class="col-12 col-md-4">
                                        <label for="gr-gate-level" class="form-label">Novo nível mínimo</label>
                                        <select id="gr-gate-level" name="nivel" class="form-select" required>
                                            <option value="">Selecione um nível</option>
                                            <cfloop array="#gateLevelOptions#" item="gateOption">
                                                <cfif compare(gateSnapshot.minimum, gateOption.id) NEQ 0>
                                                    <option value="#encodeForHTMLAttribute(gateOption.id)#"<cfif compare(gateEditLevel, gateOption.id) EQ 0> selected</cfif>>
                                                        #encodeForHTML(gateOption.name)#
                                                    </option>
                                                </cfif>
                                            </cfloop>
                                        </select>
                                    </div>
                                    <div class="col-12 col-md-8">
                                        <label for="gr-gate-reason" class="form-label">Motivo da alteração</label>
                                        <input type="text" name="motivo" id="gr-gate-reason" class="form-control" minlength="5" maxlength="500"
                                            value="#encodeForHTMLAttribute(gateEditReason)#" required>
                                    </div>
                                </div>
                                <button type="submit" class="btn btn-warning btn-sm">Revisar alteração</button>
                                <a href="#gatesPage#" class="btn btn-outline-light btn-sm">Voltar à matriz</a>
                            <cfelse>
                                <dl class="row g-2 mb-3">
                                    <div class="col-12 col-md-4"><dt>Nível atual</dt><dd>#encodeForHTML(gateSnapshot.beforeLabel)#</dd></div>
                                    <div class="col-12 col-md-4"><dt>Novo nível mínimo</dt><dd>#encodeForHTML(gateDraft.label)#</dd></div>
                                    <div class="col-12 col-md-4">
                                        <dt>Usuários com acesso (estimativa)</dt>
                                        <dd>De #lsNumberFormat(gateSnapshot.before, ",0", "pt_BR")# para #lsNumberFormat(gateDraft.projected, ",0", "pt_BR")#</dd>
                                    </div>
                                    <div class="col-12"><dt>Motivo</dt><dd>#encodeForHTML(gateDraft.reason)#</dd></div>
                                </dl>
                                <button type="submit" class="btn btn-warning btn-sm">Confirmar mudança de nível</button>
                                <a href="#encodeForHTMLAttribute(gatesPage & '?editar=' & gateSnapshot.key)#" class="btn btn-outline-light btn-sm">Voltar à edição</a>
                            </cfif>
                        </form>
                    </section>
                </cfif>
            </cfoutput>
            <cfif gatesResult.status NEQ "ready">
                <p class="alert alert-warning" role="alert">Não foi possível consultar as permissões do GoRunners.
                    <a class="alert-link" href="/administracao/gorunners/gates.cfm">Tentar novamente</a></p>
            <cfelse>
                <cfoutput>
                    <section class="mb-3" aria-labelledby="gr-gates-base">
                        <h2 id="gr-gates-base" class="h5">Usuários por nível</h2>
                        <dl class="business-kpi-grid mb-0">
                            <cfloop array="#gatesResult.levels#" item="gateLevel">
                                <div class="business-kpi">
                                    <dt class="business-label">#encodeForHTML(gateLevel.name)# · #encodeForHTML(gateLevel.plan)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(gateLevel.users, ",0", "pt_BR")#</dd>
                                </div>
                            </cfloop>
                        </dl>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-gates-matrix">
                        <h2 id="gr-gates-matrix" class="h5 mb-3">Matriz de permissões</h2>
                        <cfif arrayLen(gatesResult.groups)>
                            <div class="table-responsive" role="region" aria-label="Permissões e cotas por nível" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr>
                                        <th scope="col">Recurso</th>
                                        <cfloop array="#gatesResult.levels#" item="gateLevel">
                                            <th scope="col" class="text-center text-nowrap">#encodeForHTML(gateLevel.name)#</th>
                                        </cfloop>
                                        <th scope="col" class="text-end text-nowrap">Com acesso</th>
                                    </tr></thead>
                                    <cfloop array="#gatesResult.groups#" item="gateGroup">
                                        <tbody>
                                            <tr><th scope="rowgroup" colspan="7" class="small">#encodeForHTML(gateGroup.name)#</th></tr>
                                            <cfloop array="#gateGroup.features#" item="gateFeature">
                                                <tr>
                                                    <th scope="row">
                                                        #encodeForHTML(gateFeature.label)#
                                                        <code class="d-block fw-normal text-muted">#encodeForHTML(gateFeature.key)#</code>
                                                        <cfif gateFeature.isQuota><span class="d-block small fw-normal text-muted">Cota por nível</span>
                                                        <cfelseif gateFeature.hasLimit>
                                                            <span class="d-block small fw-normal text-muted">Limite numérico #lsNumberFormat(gateFeature.limit, ",0", "pt_BR")#</span>
                                                        </cfif>
                                                        <cfif gateEditReady AND gateFeature.canEditMinimum>
                                                            <a class="d-block small mt-1 fw-normal" href="#encodeForHTMLAttribute(gatesPage & '?editar=' & gateFeature.key)#"
                                                                aria-label="#encodeForHTMLAttribute('Editar nível mínimo de ' & gateFeature.label)#">Editar nível mínimo</a>
                                                        </cfif>
                                                    </th>
                                                    <cfloop array="#gateFeature.cells#" item="gateCell">
                                                        <td class="text-center text-nowrap">
                                                            <cfswitch expression="#gateCell.type#">
                                                                <cfcase value="allowed"><span class="text-success">Liberado</span>
                                                                    <cfif gateCell.minimum><small class="d-block text-muted">Nível mínimo</small></cfif>
                                                                </cfcase>
                                                                <cfcase value="unlimited">Sem limite</cfcase>
                                                                <cfcase value="quota">#lsNumberFormat(gateCell.count, ",0", "pt_BR")#</cfcase>
                                                                <cfcase value="zero"><span class="text-muted">0</span><small class="d-block text-muted">Bloqueado</small></cfcase>
                                                                <cfdefaultcase><span class="text-muted">Bloqueado</span></cfdefaultcase>
                                                            </cfswitch>
                                                        </td>
                                                    </cfloop>
                                                    <td class="text-end text-nowrap">#lsNumberFormat(gateFeature.users, ",0", "pt_BR")#
                                                        <span class="small text-muted">(#lsNumberFormat(gateFeature.percent, ",0", "pt_BR")#%)</span></td>
                                                </tr>
                                            </cfloop>
                                        </tbody>
                                    </cfloop>
                                </table>
                            </div>
                        <cfelse>
                            <p class="small text-muted mb-0">Nenhum recurso cadastrado na matriz.</p>
                        </cfif>
                    </section>
                </cfoutput>
            </cfif>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>

<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "campanhas"/>
<cfif NOT listFindNoCase("GET,HEAD,POST", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD, POST"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A gestão de campanhas está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
request.goRunnersCampaignPage = true;
campaignActor = request.businessIdentity.id;
campaignTokenName = "gorunners-sponsored-campaigns-" & campaignActor;
campaignCsrf = csrfGenerateToken(campaignTokenName);
campaignSection = isSimpleValue(url.secao ?: "") ? lCase(trim(url.secao ?: "")) : "";
if (!listFind("competicoes,desafios,nova", campaignSection)) campaignSection = "competicoes";
campaignDraft = {};
campaignForm = {};
campaignError = "";
campaignNotice = "";
campaignOrderId = 0;
campaignOrders = {state="unavailable"};
campaignCancellation = {};
campaignPayment = {};
campaignEdit = {};
campaignOwnOnly = isSimpleValue(url.escopo ?: "") && compare(url.escopo ?: "", "proprios") EQ 0;
isCampaignPost = cgi.request_method EQ "POST";
campaignAction = isSimpleValue(form.acao ?: "") ? (form.acao ?: "") : "";
campaignOrderAction = listFind("cancelar,receber,editar-pedido", campaignAction) GT 0;
if (isCampaignPost) {
    if (!isSimpleValue(form.csrf ?: "") || !csrfVerifyToken(form.csrf ?: "", campaignTokenName)) {
        cfheader(statuscode=403);
        writeOutput("Atualize a página para continuar.");
        abort;
    }
    if ((!campaignOrderAction && !listFind("simular,confirmar", campaignAction))
        || (campaignOrderAction && (campaignSection EQ "nova" || !campaignOwnOnly))) {
        cfheader(statuscode=400);
        writeOutput("Ação inválida.");
        abort;
    }
    if (!campaignOrderAction) campaignSection = "nova";
}
try {
    campaignApi = new ads.gorunners.CommerceClient();
    if (campaignSection NEQ "nova") {
        campaignProduct = campaignSection EQ "competicoes" ? "sponsored_competition" : "sponsored_challenge";
        campaignActions = {
            "cancelar":{query="cancelar", nonce="cancel_nonce", done="cancelado", review="goRunnersCampaignCancelReview", flash="goRunnersCampaignCancelled", audit="cancelado"},
            "receber":{query="pagar", nonce="payment_nonce", done="recebido", review="goRunnersCampaignPaymentReview", flash="goRunnersCampaignPaid", audit="marcado como pago"},
            "editar-pedido":{query="editar_pedido", nonce="edit_nonce", done="atualizado", review="goRunnersCampaignEditReview", flash="goRunnersCampaignEdited", audit="atualizado"}
        };
        campaignService = new administracao.gorunners.CampaignManagement(campaignApi);
        if (isCampaignPost) {
            campaignSelectedAction = campaignActions[campaignAction];
            campaignNonceField = campaignSelectedAction.nonce;
            campaignConfirmed = {};
            lock scope="session" type="exclusive" timeout=5 {
                campaignOrderReview = session[campaignSelectedAction.review] ?: {};
                if (structKeyExists(campaignOrderReview, "orderId") && campaignOrderReview.actor EQ campaignActor
                    && campaignOrderReview.product EQ campaignProduct && campaignOrderReview.expires GT now()
                    && isSimpleValue(form[campaignNonceField] ?: "") && compare(campaignOrderReview.nonce, form[campaignNonceField] ?: "") EQ 0) {
                    campaignConfirmed = campaignOrderReview;
                    if (campaignAction EQ "editar-pedido") {
                        campaignEdit = duplicate(campaignConfirmed.snapshot);
                        campaignEdit.nonce = campaignConfirmed.nonce;
                        campaignFormFields = {title={field="titulo", maxLength=120},description={field="descricao", maxLength=4000},
                            brand_name={field="marca", maxLength=80},logo_url={field="logo", maxLength=1000}};
                        if (campaignProduct EQ "sponsored_competition") {
                            campaignFormFields.rules = {field="regras", maxLength=8000};
                        } else {
                            campaignFormFields.plaque_title = {field="placa", maxLength=60};
                        }
                        for (campaignEditField in campaignFormFields) {
                            campaignFieldSpec = campaignFormFields[campaignEditField];
                            campaignRawValue = form[campaignFieldSpec.field] ?: "";
                            campaignEdit[campaignEditField] = isSimpleValue(campaignRawValue) ? left(campaignRawValue, campaignFieldSpec.maxLength + 1) : "";
                        }
                        campaignEditPayload = campaignService.editFields(form, campaignConfirmed.snapshot);
                        campaignEdit = {};
                    }
                    structDelete(session, campaignSelectedAction.review);
                }
            }
            if (structIsEmpty(campaignConfirmed)) {
                throw(type="Campaign.Input", message="A confirmação expirou ou já foi usada. Abra o pedido novamente para conferir a situação.");
            }
            if (campaignAction EQ "receber") {
                campaignService.confirmPendingPayment(campaignConfirmed.orderId, campaignProduct, campaignConfirmed.total, form.referencia ?: "");
            } else if (campaignAction EQ "editar-pedido") {
                campaignService.editPending(campaignConfirmed.snapshot, campaignEditPayload);
            } else {
                campaignService.cancelPending(campaignConfirmed.orderId, campaignProduct, form.motivo ?: "");
            }
            lock scope="session" type="exclusive" timeout=5 {
                session[campaignSelectedAction.flash] = {actor=campaignActor, orderId=campaignConfirmed.orderId, product=campaignProduct};
            }
            cflog(file="gorunners_campaigns", text="Pedido de campanha #campaignConfirmed.orderId# #campaignSelectedAction.audit# pelo administrador Business #campaignActor#.");
            location(url=campaignConfirmed.returnUrl, addtoken=false, statuscode=303);
        }
        campaignOrders = new administracao.gorunners.CommerceOrders(campaignApi).load(
            url.pagina ?: "", url.situacao ?: "", campaignProduct, campaignOwnOnly);
        campaignPreviewAction = "";
        campaignNoticeAction = "";
        if (cgi.request_method EQ "GET") {
            for (campaignActionName in campaignActions) {
                campaignActionSpec = campaignActions[campaignActionName];
                if (structKeyExists(url, campaignActionSpec.query)) {
                    if (len(campaignPreviewAction)) {
                        throw(type="Campaign.Input", message="Abra o pedido na lista de pedidos da integração.");
                    }
                    campaignPreviewAction = campaignActionName;
                }
                if (isSimpleValue(url[campaignActionSpec.done] ?: "") && compare(url[campaignActionSpec.done] ?: "", "1") EQ 0) {
                    campaignNoticeAction = campaignActionName;
                }
            }
        }
        if (len(campaignPreviewAction)) {
            if (!campaignOwnOnly) {
                throw(type="Campaign.Input", message="Abra o pedido na lista de pedidos da integração.");
            }
            campaignSelectedAction = campaignActions[campaignPreviewAction];
            campaignRequestedOrder = url[campaignSelectedAction.query];
            if (campaignPreviewAction EQ "receber") {
                campaignPreview = campaignService.pendingPayment(campaignRequestedOrder, campaignProduct);
            } else if (campaignPreviewAction EQ "editar-pedido") {
                campaignPreview = campaignService.pendingEdit(campaignRequestedOrder, campaignProduct);
            } else {
                campaignPreview = campaignService.pendingCancellation(campaignRequestedOrder, campaignProduct);
            }
            campaignPreview.nonce = lCase(replace(createUUID(), "-", "", "all"));
            campaignReturnPage = campaignOrders.page ?: 1;
            campaignReturnStatus = campaignOrders.statusFilter ?: "";
            campaignReturnUrl = "/administracao/gorunners/campanhas.cfm?secao=" & campaignSection & "&escopo=proprios&" & campaignSelectedAction.done & "=1"
                & (campaignReturnPage GT 1 ? "&pagina=" & campaignReturnPage : "")
                & (len(campaignReturnStatus) ? "&situacao=" & encodeForURL(campaignReturnStatus) : "");
            campaignSessionReview = {actor=campaignActor, orderId=campaignPreview.id, product=campaignProduct,
                nonce=campaignPreview.nonce, expires=dateAdd("n", 10, now()), returnUrl=campaignReturnUrl};
            if (campaignPreviewAction EQ "receber") {
                campaignSessionReview.total = campaignPreview.total;
                campaignPayment = campaignPreview;
            } else if (campaignPreviewAction EQ "editar-pedido") {
                campaignSessionReview.snapshot = duplicate(campaignPreview);
                campaignEdit = campaignPreview;
            } else {
                campaignCancellation = campaignPreview;
            }
            lock scope="session" type="exclusive" timeout=5 {
                session[campaignSelectedAction.review] = campaignSessionReview;
            }
        } else if (len(campaignNoticeAction)) {
            campaignSelectedAction = campaignActions[campaignNoticeAction];
            lock scope="session" type="exclusive" timeout=5 {
                campaignCompleted = session[campaignSelectedAction.flash] ?: {};
                if (structKeyExists(campaignCompleted, "orderId") && campaignCompleted.actor EQ campaignActor && campaignCompleted.product EQ campaignProduct) {
                    campaignOrderId = campaignCompleted.orderId;
                    if (campaignNoticeAction EQ "receber") {
                        campaignNotice = "Pagamento do pedido " & campaignOrderId & " confirmado.";
                    } else {
                        campaignNotice = "Pedido " & campaignOrderId & " " & campaignSelectedAction.audit & ".";
                    }
                    structDelete(session, campaignSelectedAction.flash);
                }
            }
        }
    } else if (isCampaignPost) {
        campaignService = new administracao.gorunners.CampaignManagement(campaignApi);
        if (campaignAction EQ "simular") {
            lock scope="session" type="exclusive" timeout=5 {
                structDelete(session, "goRunnersCampaignReview");
            }
            for (campaignField in listToArray("produto,marca,logo,titulo,inicio,fim,valor,descricao,cliente,regras,criterio,meta,periodo,placa,areas")) {
                if (structKeyExists(form, campaignField) && isSimpleValue(form[campaignField])) {
                    campaignForm[campaignField] = left(form[campaignField], campaignField EQ "areas" ? 45001 : 8001);
                }
            }
            campaignDraft = campaignService.prepare(form);
            campaignDraft.id = lCase(replace(createUUID(), "-", "", "all"));
            lock scope="session" type="exclusive" timeout=5 {
                session.goRunnersCampaignReview = {actor=campaignActor, expires=dateAdd("n", 10, now()), draft=campaignDraft, values=campaignForm};
            }
        } else {
            lock scope="session" type="exclusive" timeout=5 {
                campaignReview = session.goRunnersCampaignReview ?: {};
                if (structKeyExists(campaignReview, "draft") && campaignReview.actor EQ campaignActor
                    && campaignReview.expires GT now()
                    && isSimpleValue(form.draft_id ?: "") && compare(campaignReview.draft.id, form.draft_id ?: "") EQ 0) {
                    campaignDraft = campaignReview.draft;
                    campaignForm = campaignReview.values;
                    structDelete(session, "goRunnersCampaignReview");
                }
            }
            if (structIsEmpty(campaignDraft)) throw(type="Campaign.Input", message="A revisão expirou ou já foi usada. Faça uma nova simulação.");
            campaignQuoteId = campaignService.createQuote(campaignDraft);
            campaignOrder = campaignService.createOrder(campaignDraft, campaignQuoteId, "RHGR-CAMP-" & campaignDraft.id);
            cflog(file="gorunners_campaigns", text="Pedido de campanha #campaignOrder.id# criado pelo administrador Business #campaignActor#.");
            lock scope="session" type="exclusive" timeout=5 {
                session.goRunnersCampaignCreated = {actor=campaignActor, orderId=campaignOrder.id};
            }
            location(url="/administracao/gorunners/campanhas.cfm?secao=nova&concluido=1", addtoken=false, statuscode=303);
        }
    } else if (isSimpleValue(url.concluido ?: "") && (url.concluido ?: "") EQ "1") {
        lock scope="session" type="exclusive" timeout=5 {
            campaignCreated = session.goRunnersCampaignCreated ?: {};
            if (structKeyExists(campaignCreated, "orderId") && campaignCreated.actor EQ campaignActor) {
                campaignOrderId = campaignCreated.orderId;
                campaignNotice = "Pedido criado e aguardando pagamento. A campanha está em rascunho.";
                structDelete(session, "goRunnersCampaignCreated");
            }
        }
    } else if (isSimpleValue(url.editar ?: "") && len(url.editar ?: "")) {
        lock scope="session" type="readonly" timeout=5 {
            campaignReview = session.goRunnersCampaignReview ?: {};
            if (structKeyExists(campaignReview, "draft") && campaignReview.actor EQ campaignActor
                && campaignReview.expires GT now() && compare(campaignReview.draft.id, url.editar) EQ 0) {
                campaignForm = campaignReview.values;
            }
        }
    }
} catch (Campaign.Input invalid) {
    campaignDraft = {};
    campaignCancellation = {};
    campaignPayment = {};
    campaignError = invalid.message;
} catch (Campaign.CancelUnconfirmed unconfirmed) {
    campaignError = unconfirmed.message;
    cflog(file="gorunners_campaigns", type="warning", text="Cancelamento não confirmado do pedido #campaignConfirmed.orderId# pelo administrador Business #campaignActor#.");
} catch (Campaign.PaymentUnconfirmed unconfirmed) {
    campaignError = unconfirmed.message;
    cflog(file="gorunners_campaigns", type="warning", text="Recebimento não confirmado do pedido #campaignConfirmed.orderId# pelo administrador Business #campaignActor#.");
} catch (Campaign.EditUnconfirmed unconfirmed) {
    campaignError = unconfirmed.message;
    cflog(file="gorunners_campaigns", type="warning", text="Atualização não confirmada do pedido #campaignConfirmed.orderId# pelo administrador Business #campaignActor#.");
} catch (any unavailable) {
    campaignDraft = {};
    campaignCancellation = {};
    campaignPayment = {};
    campaignEdit = {};
    campaignError = campaignAction EQ "confirmar"
        ? "Não foi possível confirmar a criação. Confira a lista de pedidos antes de tentar novamente."
        : "Não foi possível consultar o GoRunners. Tente novamente.";
    cflog(file="gorunners_campaigns", type="warning", text="Consulta de campanhas indisponível (#unavailable.type#).");
}
if (isCampaignPost && campaignOrderAction && len(campaignError) && structKeyExists(VARIABLES, "campaignApi")) {
    campaignOrders = new administracao.gorunners.CommerceOrders(campaignApi).load(
        url.pagina ?: "", url.situacao ?: "", campaignProduct, campaignOwnOnly);
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="container-fluid px-3 px-md-4">
            <cfinclude template="campaigns_home.cfm"/>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>

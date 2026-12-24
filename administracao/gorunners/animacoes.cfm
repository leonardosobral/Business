<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false" requesttimeout="65"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "animacoes"/>
<cfif NOT listFindNoCase("GET,HEAD,POST", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD, POST"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed><cfheader statuscode="403"/><cfabort/></cfif>
<cfscript>
path = "/administracao/gorunners/animacoes.cfm";
actor = request.businessIdentity.id;
tokenName = "gorunners-map-animations-" & actor;
isPost = cgi.request_method == "POST";
if (isPost && (!isSimpleValue(form.csrf ?: "") || !csrfVerifyToken(form.csrf ?: "",tokenName))) {
    cfheader(statuscode=403);
    writeOutput("Atualize a página para continuar.");
    abort;
}
if (isPost && val(cgi.content_length ?: 0) > 6500000) {
    cfheader(statuscode=413);
    writeOutput("Envie até 3 MB por arte.");
    abort;
}

function paramText(required struct source,required string key) {
    if (!structKeyExists(arguments.source,arguments.key) || isNull(arguments.source[arguments.key])
        || !isSimpleValue(arguments.source[arguments.key])) return "";
    return trim(arguments.source[arguments.key]);
}
function goToSale(required string reference, required string notice) {
    location(url=variables.path & "?ref=" & encodeForURL(arguments.reference) & "&feito=" & arguments.notice,
        addtoken=false,statuscode=303);
}
function apiFailure(required struct reply) {
    var messages = {
        "409":"A peça mudou no GoRunners. Atualize a página antes de reenviar.",
        "413":"As artes ultrapassam o limite de envio.",
        "422":"O GoRunners recusou os dados ou uma das artes. Confira o formato, as dimensões e o período.",
        "401":"O GoRunners recusou a credencial deste ambiente.",
        "403":"A credencial deste ambiente precisa da permissão media:write."
    };
    throw(type="MapAnimation.Input",message=messages[toString(arguments.reply.statusCode)] ?: "Não foi possível concluir a operação no GoRunners. Consulte a peça antes de tentar novamente.");
}

formats = {rocket="Foguete", airliner="Avião comercial", tow="Avião com faixa", fireworks="Fogos"};
environments = {test="Homologação",live="Veiculação"};
notices = {venda="Venda registrada.",recebido="Recebimento registrado.",arte="Arte enviada. A nova versão aguarda aprovação no GoRunners.",
    pausada="Peça pausada.",retomada="Peça retomada."};
notice = notices[paramText(url,"feito")] ?: "";
fault = "";
apiFault = "";
reference = isPost ? paramText(form,"reference") : paramText(url,"ref");
action = paramText(form,"action");
section = paramText(url,"view") == "nova" || (isPost && action == "create") ? "nova" : (len(reference) ? "detalhe" : "lista");
sales = new administracao.gorunners.MapAnimationSales();
media = new ads.gorunners.MapAnimationClient();
databaseReady = false;
sale = {};
remote = {};
accounts = [];
listing = {rows=[],page=1,hasNext=false};
environmentFilter = paramText(url,"ambiente");
if (!structKeyExists(environments,environmentFilter)) environmentFilter = "";
pageInput = paramText(url,"pagina");
page = reFind("^[1-9][0-9]{0,3}$",pageInput) ? val(pageInput) : 1;
creationReference = "";

try {
    databaseReady = sales.available();
    if (databaseReady && isPost) {
        if (action == "create") {
            sale = sales.create({
                accountId=paramText(form,"account_id"),name=paramText(form,"name"),format=paramText(form,"format"),
                startsOn=paramText(form,"starts_on"),endsOn=paramText(form,"ends_on"),environment=paramText(form,"environment"),
                amountCents=sales.amountInCents(paramText(form,"amount")),orderReference=paramText(form,"order_reference"),
                reference=reference
            },actor);
            goToSale(sale.reference,"venda");
        } else {
            sale = sales.find(reference);
            if (structIsEmpty(sale)) throw(type="MapAnimation.Input",message="Venda não encontrada.");
            if (action == "payment") {
                if (paramText(form,"confirm_payment") != "1") throw(type="MapAnimation.Input",message="Confirme que a operação comercial conferiu o pagamento.");
                sales.confirmPayment(reference,actor,paramText(form,"payment_reference"));
                goToSale(reference,"recebido");
            }
            if (!listFind("creative,pause,resume",action)) throw(type="MapAnimation.Input",message="Ação inválida.");
            if (!media.configured(sale.environment)) throw(type="MapAnimation.Input",message="A credencial deste ambiente ainda precisa ser configurada.");
            if (sale.environment == "live" && !len(sale.paidAt ?: "") && action != "pause")
                throw(type="MapAnimation.Input",message="Registre o recebimento conferido antes de enviar ou retomar a peça de veiculação.");
            lock name="business-gorunners-animation-#reference#" type="exclusive" timeout=10 {
                current = media.get(sale.environment, reference);
                if (!current.success && (current.statusCode != 404 || action != "creative")) apiFailure(current);
                if (!current.success && sale.remoteVersion > 0)
                    throw(type="MapAnimation.Input",message="A peça já foi enviada com outra credencial ou ficou indisponível. Confira o ambiente no GoRunners.");
                if (current.success && !matchesSale(current.data,sale))
                    throw(type="MapAnimation.Input",message="Formato ou período da peça divergem da venda. Confira os dados no GoRunners.");
                version = current.success ? current.data.version : 0;
                submitted = paramText(form,"version");
                if (!reFind("^(0|[1-9][0-9]{0,9})$",submitted) || val(submitted) != version)
                    throw(type="MapAnimation.Input",message="A peça mudou desde a última consulta. Confira a versão antes de continuar.");
                if (action == "creative") {
                    if (version > 0 && paramText(form,"confirm_replace") != "1")
                        throw(type="MapAnimation.Input",message="Confirme a substituição integral da peça e o envio para nova aprovação.");
                    result = media.save(sale.environment,reference,new administracao.gorunners.MapAnimationCreative().payload(sale,version,form));
                } else {
                    result = media.pause(sale.environment,reference,action == "pause");
                }
                if (!result.success) apiFailure(result);
                if (!matchesSale(result.data,sale)) apiFailure({statusCode=200});
                sales.recordRemoteVersion(reference,result.data.version,actor);
            }
            goToSale(reference, action == "creative" ? "arte" : (action == "pause" ? "pausada" : "retomada"));
        }
    }
} catch (MapAnimation.Input err) { fault = err.message; }
  catch (MapAnimationSales.Input err) { fault = err.message; }
  catch (MapAnimationSales.Conflict err) { fault = err.message; }
  catch (any err) {
    fault = "Não foi possível concluir a operação. Consulte a venda antes de tentar novamente.";
    cflog(file="gorunners_map_animations",type="error",text="Falha em operação comercial de animação (#err.type#).");
}

if (databaseReady) {
    try {
        switch (section) {
            case "nova":
                accounts = sales.accounts();
                creationReference = isPost && reFind("^RHMA-[0-9a-f]{32}$",reference) ? reference : sales.newReference();
                break;
            case "detalhe":
                if (structIsEmpty(sale)) sale = sales.find(reference);
                if (structIsEmpty(sale)) {
                    cfheader(statuscode=404);
                    fault = "Venda não encontrada.";
                } else if (media.configured(sale.environment)) {
                    current = media.get(sale.environment,sale.reference);
                    if (current.success && matchesSale(current.data,sale)) remote = current.data;
                    else if (current.success) apiFault = "Formato ou período da peça divergem da venda. Confira os dados no GoRunners.";
                    else if (current.statusCode != 404 || sale.remoteVersion > 0) apiFault = "O estado da peça não pôde ser confirmado no GoRunners.";
                } else apiFault = "A credencial deste ambiente ainda precisa ser configurada.";
                break;
            default:
                listing = sales.list(page,environmentFilter);
        }
    } catch (any err) {
        fault = "Não foi possível consultar as vendas ou a peça agora.";
        cflog(file="gorunners_map_animations",type="error",text="Falha na consulta de animações (#err.type#).");
    }
}
csrf = csrfGenerateToken(tokenName);

function h(required any value) { return encodeForHTML(arguments.value); }
function a(required any value) { return encodeForHTMLAttribute(arguments.value); }
function shortDate(required string value) { return right(arguments.value,2) & "/" & mid(arguments.value,6,2) & "/" & left(arguments.value,4); }
function amountBRL(required numeric cents) { return lsCurrencyFormat(arguments.cents / 100,"local","pt_BR"); }
function matchesSale(required struct campaign,required struct sale) {
    return compare(arguments.campaign.format,arguments.sale.format) == 0
        && compare(arguments.campaign.starts_on,arguments.sale.startsOn) == 0
        && compare(arguments.campaign.ends_on,arguments.sale.endsOn) == 0;
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
<cfinclude template="../../includes/estrutura/header.cfm"/>
<main><div class="container-fluid px-3 px-md-4 pb-5">
<cfinclude template="_animacoes-view.cfm"/>
</div></main>
<cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>

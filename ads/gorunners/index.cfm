<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.zoneAdminWorkspace=REQUEST.goRunnersAdminZoneWorkspace ?: false/>
<cfset VARIABLES.template=zoneAdminWorkspace ? "/administracao/gorunners/" : "/ads/gorunners/"/>
<cfif zoneAdminWorkspace><cfset VARIABLES.goRunnersAdminTab="nova-zona"/></cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../includes/access.cfm"/>
<cfset quoteJSON=CGI.request_method EQ "POST" AND (form.zone_action ?: "") EQ "quote" AND findNoCase("application/json",CGI.http_accept ?: "") GT 0/>
<cfif NOT adsAccessCanViewZones>
    <cfif structKeyExists(url,"inventory") OR structKeyExists(url,"audience") OR quoteJSON><cfset inventoryReply(403,{"error":"Selecione uma conta com acesso à publicidade."})/></cfif>
    <cfheader statuscode="403"/><cfcontent reset="true"/><p>Selecione uma conta com acesso à publicidade.</p><cfabort/>
</cfif>
<cfscript>
function inventoryReply(required numeric status,required struct body) {
    cfheader(statuscode=arguments.status);
    cfheader(name="X-Content-Type-Options",value="nosniff");
    cfcontent(type="application/json; charset=utf-8",reset=true);
    writeOutput(serializeJSON(arguments.body));
    abort;
}
function inventoryReadAllowed() {
    var minuteBucket=int(getTickCount()/60000);
    var allowed=false;
    lock scope="session" type="exclusive" timeout=2 {
        if (!structKeyExists(session,"goRunnersInventoryReads") || session.goRunnersInventoryReads.minute!=minuteBucket)
            session.goRunnersInventoryReads={minute:minuteBucket,count:0};
        session.goRunnersInventoryReads.count++;
        allowed=session.goRunnersInventoryReads.count<=45;
    }
    return allowed;
}
if (zoneAdminWorkspace) {
    include "../../includes/backend/gorunners_admin_access.cfm";
    if (!goRunnersAdminAllowed) {
        if (structKeyExists(url,"inventory") || structKeyExists(url,"audience") || quoteJSON)
            inventoryReply(403,{"error":"Abra a Administração RunnerHub para criar uma zona por aqui."});
        cfheader(statuscode=403);
        writeOutput("Abra a Administração RunnerHub para criar uma zona por aqui.");
        abort;
    }
}
api=new ads.gorunners.CommerceClient();
sales=new ads.gorunners.ZoneSales(api);
zoneWorkspacePath=zoneAdminWorkspace ? "/administracao/gorunners/nova-zona.cfm" : "/ads/gorunners/";
zoneWorkspaceQuery="?";
function zoneWorkspaceUrl(required string queryString) {
    return variables.zoneWorkspacePath & variables.zoneWorkspaceQuery & arguments.queryString;
}
zoneAccountId=0;
zoneAccountName="";
zonePickerFault="";
if (zoneAdminWorkspace) {
    if (structKeyExists(url,"conta")) {
        varAccount=isSimpleValue(url.conta) ? trim(url.conta) : "";
        if (reFind("^[1-9][0-9]{0,18}$",varAccount) && (len(varAccount)<19 || compare(varAccount,"9223372036854775807")<=0)) {
            selectedAccount=queryExecute("SELECT id_conta,nome_conta FROM public.tb_contas WHERE id_conta=:account AND status='ATIVA'",
                {account:{value:varAccount,cfsqltype:"cf_sql_bigint"}},{datasource:"runnerhub",timeout:5});
            if (selectedAccount.recordCount==1 && api.allows(selectedAccount.id_conta[1])) {
                zoneAccountId=selectedAccount.id_conta[1];
                zoneAccountName=selectedAccount.nome_conta[1];
                zoneWorkspaceQuery="?conta=" & encodeForURL(varAccount) & "&";
            }
        }
        if (!zoneAccountId) zonePickerFault="Esta conta não está habilitada para criar zonas. Escolha uma das empresas abaixo.";
    }
} else {
    zoneAccountId=adsAccessHasAccount ? api.workspaceAccountId(adsAccessAccountId,false,adsAccessRole) : 0;
    zoneAccountName=businessActiveAccountName ?: "";
}
pilot=zoneAccountId GT 0 && adsAccessHasActor && !(businessAccountSimulationActive ?: false)
    && !structKeyExists(session,"businessSupportSession");
canBuy=pilot && (zoneAdminWorkspace || listFindNoCase(adsAccessPurchaseRoles,adsAccessRole)>0);
if (structKeyExists(url,"inventory") || structKeyExists(url,"audience")) {
    if (CGI.request_method!="GET") {
        cfheader(name="Allow",value="GET");
        inventoryReply(405,{"error":"Método não permitido."});
    }
    if (!canBuy) inventoryReply(403,{"error":"Selecione uma conta autorizada a escolher zonas."});
    if (!api.inventoryReady()) inventoryReply(503,{"error":"O inventário do GoRunners aguarda configuração."});
    if (!inventoryReadAllowed()) {
        cfheader(name="Retry-After",value="60");
        inventoryReply(429,{"error":"Aguarde um minuto para consultar o mapa novamente."});
    }
    try {
        activityScope=zoneAccountId & (api.usesLiveInventory() ? "-live" : "-test");
        if (structKeyExists(url,"audience")) {
            inventory=sales.audience(url.hex_id ?: "",url.bbox ?: "",activityScope);
        } else {
            inventory=sales.inventory(url.bbox ?: "",url.starts_on ?: "",url.ends_on ?: "",
                url.activity_period ?: "",url.activity_year ?: "",activityScope);
        }
    } catch (Zones.Input e) {
        inventoryReply(400,{"error":e.message});
    } catch (Zones.InventoryHistory e) {
        inventoryReply(503,{"code":"history_unavailable","error":"O GoRunners ainda não confirmou o histórico de passagens desta região."});
    } catch (any e) {
        cflog(file="gorunners_zones",text="Falha na consulta ao inventário (#e.type#)");
        inventoryReply(503,{"error":"O inventário do GoRunners está indisponível. Tente novamente."});
    }
    inventoryReply(200,inventory);
}
if (zoneAdminWorkspace && !listFindNoCase("GET,HEAD,POST",CGI.request_method)) {
    cfheader(name="Allow",value="GET, HEAD, POST");
    cfheader(statuscode=405);
    abort;
}
ref=isSimpleValue(url.ref ?: "") ? trim(url.ref ?: "") : "";
if (!zoneAdminWorkspace && !adsAccessHasAccount && listFindNoCase("GET,HEAD",CGI.request_method)) {
    include "../../includes/backend/gorunners_admin_access.cfm";
    if (goRunnersAdminAllowed) {
        adminZonesUrl="/administracao/gorunners/zonas.cfm";
        if (reFind("^RHGR-[0-9a-f]{32}$",ref)) adminZonesUrl &= "?busca=" & encodeForURL(ref);
        location(url=adminZonesUrl,addtoken=false,statuscode=302);
    }
}
zoneDraftScope=(zoneAdminWorkspace ? "admin-" : "") & zoneAccountId & "-" & adsAccessActorId;
tokenName="gorunners-zone-" & zoneDraftScope;
csrf=csrfGenerateToken(tokenName);
view=canBuy && !len(ref) && (url.view ?: "nova")!="pedidos" ? "nova" : "pedidos";
row={}; stats={}; rows=queryNew("reference"); fault="";
function mayChangeZoneSale(required struct sale) {
    return variables.canBuy && (!variables.zoneAdminWorkspace || val(arguments.sale.actor_id ?: 0)==variables.adsAccessActorId);
}
zoneDraft=sales.quoteDraft();
function esc(any value="") {return encodeForHTML(arguments.value & "");}
function money(required numeric cents) {return lsCurrencyFormat(arguments.cents/100,"local","pt_BR");}
function expiredQuote(required struct sale) {
    return !val(sale.order_id ?: 0) && isDate(sale.expires_at ?: "") && dateCompare(now(),sale.expires_at,"s")>=0;
}
function saleTitle(required struct sale) {
    if (val(sale.order_id ?: 0)) return len(sale.sponsor_name ?: "") ? sale.sponsor_name : "Pedido " & sale.order_id;
    return listFind("held,reserving,releasing,ordering",sale.game_status ?: "") ? "Reserva de zona" : "Cotação de zona";
}
closeOptions={
    "discard":{label:"Descartar cotação",question:"Descartar esta cotação?",effect:"A cotação sairá da lista da conta.",done:"Cotação descartada.",keep:"Manter cotação"},
    "release":{label:"Liberar reserva",question:"Liberar esta reserva?",effect:"O GoRunners liberará os hexágonos desta reserva para outros anunciantes.",done:"Reserva liberada.",keep:"Manter reserva"},
    "cancel":{label:"Cancelar pedido",question:"Cancelar este pedido?",effect:"O GoRunners cancelará o pedido e liberará a área reservada.",done:"Pedido cancelado.",keep:"Manter pedido"},
    "end":{label:"Encerrar veiculação",question:"Encerrar definitivamente esta veiculação?",effect:"O logo sairá do mapa e os hexágonos serão liberados. O pedido continua no histórico. Esta ação não gera estorno automático.",done:"Veiculação encerrada.",keep:"Voltar ao pedido"}
};
notice="";
if (view=="pedidos" && !len(ref) && structKeyExists(closeOptions,url.concluido ?: ""))
    notice=closeOptions[url.concluido].done;
function gameLabel(required struct sale) {
    switch(sale.game_status ?: "") {
        case "held": return expiredQuote(sale) ? "Reserva expirada" : "Área reservada";
        case "reserving": return "Reserva em confirmação";
        case "ordering": return "Pedido em confirmação";
        case "releasing": return "Liberação em confirmação";
        case "cancelling": return "Cancelamento em confirmação";
        case "expiring_checkout": return "Confirmando vencimento do checkout";
        case "ending": return "Encerramento em confirmação";
        case "closed": return "Encerrada";
        case "draft": case "pending_payment": return "Aguardando confirmação";
        case "active": return len(sale.activated_at ?: "") ? "No ar" : "Pagamento confirmado pelo jogo";
        case "expired": return "Pedido encerrado";
        case "cancelled": return len(sale.received_at ?: "") ? "Veiculação encerrada" : "Pedido cancelado";
        case "refunded": return "Pedido estornado";
        default: return expiredQuote(sale) ? "Cotação expirada" : "Cotação em aberto";
    }
}
function paymentLabel(required struct sale) {
    if ((sale.checkout_state ?: "")=="review") return "Conferência necessária";
    if (len(sale.received_at ?: "")) return "Recebido";
    switch(sale.checkout_state ?: "") {
        case "creating": return "Em processamento";
        case "ready": return "Aguardando pagamento";
        default: return "Sem cobrança";
    }
}
if (CGI.request_method=="POST") {
    if (!pilot || !canBuy || !csrfVerifyToken(form.zone_csrf ?: "",tokenName)) {
        if (quoteJSON) inventoryReply(403,{"error":"Atualize a página e confira a conta ativa antes de consultar o preço."});
        cfheader(statuscode=403); writeOutput("Operação não autorizada nesta conta."); abort;
    }
    varAction=form.zone_action ?: "";
    actionStatus=200;
    ref=varAction=="quote" ? "" : trim(form.zone_ref ?: "");
    zoneEndProof=form.zone_end_confirmation ?: "";
    if (varAction=="end" && (!isSimpleValue(zoneEndProof) || !len(zoneEndProof)
        || !reFind("^RHGR-[0-9a-f]{32}$",ref) || !csrfVerifyToken(zoneEndProof,tokenName & "-end-" & ref))) {
        cfheader(statuscode=403); writeOutput("Abra o pedido e confirme o encerramento da veiculação."); abort;
    }
    try {
        if (varAction=="quote") {
            ref=sales.quote(zoneAccountId,adsAccessActorId,form);
        } else {
            row=sales.sale(zoneAccountId,ref);
            if (!mayChangeZoneSale(row)) {
                actionStatus=403;
                fault="Você pode acompanhar este pedido. As ações de compra ficam com quem iniciou a cotação.";
            } else if (structKeyExists(closeOptions,varAction)) {
                sales.closeSale(zoneAccountId,ref,varAction);
            } else {
                switch(varAction) {
                    case "reserve": sales.reserve(row); break;
                    case "order": sales.order(row,form); break;
                    case "checkout": sales.checkout(row); break;
                    case "checkout_live": sales.checkout(row,true); break;
                    case "sync": sales.reconcile(row); break;
                    default: throw(type="Zones.Input",message="Ação desconhecida.");
                }
            }
        }
    } catch (Zones.Input e) {actionStatus=422; fault=e.message;}
      catch (Zones.CheckoutUnavailable e) {actionStatus=503; cfheader(statuscode=503); fault=e.message;}
      catch (Zones.Missing e) {actionStatus=404; fault=e.message; ref="";}
      catch (any e) {
          actionStatus=503;
          fault=varAction=="quote" ? "Não foi possível concluir a consulta de preço. Sua seleção foi mantida." : "O serviço não confirmou a operação. Consulte o pedido antes de tentar novamente.";
          cflog(file="gorunners_zones",text="Falha na operação de venda (#e.type#)");
      }
    if (quoteJSON) {
        if (len(fault)) inventoryReply(actionStatus,{"error":fault});
        inventoryReply(200,{"reference":ref});
    }
    if (!len(fault)) {
        if (structKeyExists(closeOptions,varAction))
            location(url=zoneWorkspaceUrl("view=pedidos&concluido=" & encodeForURL(varAction)),addtoken=false,statuscode=303);
        location(url=zoneWorkspaceUrl("ref=" & encodeForURL(ref)),addtoken=false,statuscode=303);
    }
    if (actionStatus==404) {cfheader(statuscode=404); view="pedidos";}
    if (actionStatus==403) cfheader(statuscode=403);
    if (varAction=="quote" && len(fault)) {
        zoneDraft=sales.quoteDraft(form);
        view="nova";
    }
}
if (pilot) {
    try {
        if (len(ref)) {
            row=sales.sale(zoneAccountId,ref);
            if ((url.report ?: "")=="1" && val(row.order_id ?: 0) && api.reportsReady()) stats=sales.report(row);
        } else if (view=="pedidos") rows=sales.recent(zoneAccountId);
    } catch (Zones.Missing e) {cfheader(statuscode=404); fault=e.message; row={};}
      catch (any e) {fault="Não foi possível carregar os dados da venda."; cflog(file="gorunners_zones",text="Falha na consulta de venda (#e.type#)");}
}
canChangeZoneSale=mayChangeZoneSale(row);
if (zoneAdminWorkspace && !pilot) {
    if (len(zonePickerFault)) cfheader(statuscode=404);
    zoneAccountChoices=queryExecute("SELECT id_conta,nome_conta FROM public.tb_contas WHERE status='ATIVA' ORDER BY lower(nome_conta),id_conta",
        {},{datasource:"runnerhub",timeout:5});
    zoneEligibleAccounts=[];
    for (candidate in zoneAccountChoices) if (api.allows(candidate.id_conta)) arrayAppend(zoneEligibleAccounts,candidate);
}
</cfscript>
<!doctype html><html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
<cfinclude template="../../includes/estrutura/header.cfm"/>
<main>
  <div class="container-fluid px-4 pb-5">
    <cfif pilot>
        <header class="d-flex align-items-center justify-content-between gap-2 flex-wrap mb-3">
            <div>
                <h1 class="h4 mb-0"><cfif !structIsEmpty(row)>Detalhes da venda<cfelseif view EQ "nova">Nova zona patrocinada<cfelse>Cotações e pedidos</cfif></h1>
                <small class="text-muted"><cfif zoneAdminWorkspace>Conta anunciante<cfelse>GoRunners</cfif> <cfif len(zoneAccountName)>· <cfoutput>#esc(zoneAccountName)#</cfoutput> </cfif>· <cfif api.usesLiveInventory()>Inventário real<cfelse>Homologação</cfif></small>
            </div>
            <nav class="d-flex flex-wrap align-items-center gap-2" aria-label="Zonas patrocinadas">
                <cfif zoneAdminWorkspace>
                    <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/nova-zona.cfm">Escolher outra conta</a>
                    <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/zonas.cfm">Gestão de zonas</a>
                </cfif>
                <cfoutput>
                <cfif view EQ "nova">
                    <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(zoneWorkspaceUrl('view=pedidos'))#">Cotações e pedidos</a>
                <cfelse>
                    <cfif !structIsEmpty(row)><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(zoneWorkspaceUrl('view=pedidos'))#">Voltar à lista</a></cfif>
                    <cfif canBuy><a class="btn btn-sm btn-warning" href="#encodeForHTMLAttribute(zoneWorkspaceUrl('view=nova'))#">Nova zona no mapa</a></cfif>
                </cfif>
                </cfoutput>
                <cfif !zoneAdminWorkspace AND adsAccessCanViewPayments><a class="btn btn-sm btn-outline-light" href="/ads/gorunners/gestao.cfm">Áreas da conta</a></cfif>
                <a class="small" href="/ads/gorunners/demo.cfm">Simulador</a>
            </nav>
        </header>
        <cfif len(fault)><cfoutput><div class="alert alert-warning py-2" role="alert">#esc(fault)#</div></cfoutput></cfif>
        <cfif len(notice)><cfoutput><div class="alert alert-success py-2" role="status">#esc(notice)#</div></cfoutput></cfif>
        <cfif !len(fault) OR !structIsEmpty(row) OR view EQ "nova" OR rows.recordCount><cfinclude template="workspace.cfm"/></cfif>
    <cfelseif zoneAdminWorkspace>
        <header class="d-flex align-items-center justify-content-between gap-2 flex-wrap mb-3">
            <h1 class="h4 mb-0">Nova zona patrocinada</h1>
            <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/zonas.cfm">Gestão de zonas</a>
        </header>
        <cfif len(zonePickerFault)><cfoutput><p class="alert alert-warning" role="alert">#esc(zonePickerFault)#</p></cfoutput></cfif>
        <cfif arrayLen(zoneEligibleAccounts)>
            <form method="get" action="/administracao/gorunners/nova-zona.cfm" class="card p-3 p-md-4" style="max-width: 36rem">
                <label class="form-label" for="zone-company">Conta anunciante</label>
                <select class="form-select mb-3" id="zone-company" name="conta" required>
                    <option value="">Selecione a conta</option>
                    <cfoutput><cfloop array="#zoneEligibleAccounts#" item="zoneCandidate">
                        <option value="#encodeForHTMLAttribute(zoneCandidate.id_conta)#">#esc(zoneCandidate.nome_conta)#</option>
                    </cfloop></cfoutput>
                </select>
                <button class="btn btn-warning align-self-start" type="submit">Abrir mapa</button>
            </form>
        <cfelse>
            <p class="card p-3">Nenhuma conta ativa está habilitada para criar zonas.</p>
        </cfif>
    <cfelse>
    <a href="/ads/" class="text-muted">Publicidade</a>
    <h1 class="h3 mt-2">Zonas patrocinadas GoRunners</h1>
    <p class="my-3"><a href="/ads/gorunners/demo.cfm" class="btn btn-outline-warning">Testar mapa e compra em demonstração</a></p>
    <cfif NOT adsAccessHasAccount>
        <section class="card p-4 mt-4">
            <cfif api.enabled()>
                <h2 class="h5">Homologação em andamento</h2>
                <p class="mb-0">Use <strong>Trocar conta</strong> no topo da página para consultar as zonas de uma conta participante.</p>
            <cfelseif api.configured()>
                <h2 class="h5">Piloto privado configurado</h2>
                <p class="mb-0">A primeira conta do piloto ainda precisa ser definida. O mapa de demonstração já está disponível.</p>
            <cfelse>
                <h2 class="h5">Vendas em preparação</h2>
                <p class="mb-0">A venda de zonas patrocinadas no mapa do GoRunners aguarda a homologação com o jogo.</p>
            </cfif>
        </section>
    <cfelse>
        <div class="card p-4 mt-4"><h2 class="h5">Vendas em preparação</h2><p class="mb-0">A seleção de áreas e a compra serão liberadas para esta conta após a homologação com o GoRunners.</p></div>
    </cfif>
    </cfif>
  </div>
</main>
<cfinclude template="../../includes/estrutura/footer.cfm"/>
</body></html>

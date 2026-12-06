// Isolated CFML contract fixture. No network or real payment methods.
component output=false {
    public any function init() {
        this.quoteId=createObject("java","java.util.UUID").randomUUID().toString();
        this.ref=""; this.paymentOrders=[]; this.marks=0; this.links=0; this.failure="";
        this.authorizedLiveRef=""; this.sandboxReady=true; this.liveReady=true; this.quoteBRL=109.91;
        this.liveAccounts=[]; this.allowNewLiveQuotes=true;
        this.merchantMode=""; this.linkModes=[]; this.lookupModes=[];
        this.holdReleases=0; this.holds=0; this.cancels=0; this.orderId=501; this.remoteStatus="pending_payment";
        this.quoteExpires="2027-02-01T15:30:00Z"; this.holdExpires="2027-02-01T15:35:00Z";
        this.quotes=[]; this.sponsorRequests=[]; this.inventoryCalls=[]; this.catalogCalls=0; this.summaryCalls=[]; this.extraHexes=[];
        return this;
    }
    public boolean function allows(required numeric accountId) {return accountId==21;}
    public boolean function inventoryReady() {return this.failure!="no_catalog";}
    public boolean function reportsReady() {return this.failure!="no_reports";}
    public boolean function liveCheckoutAccount(required numeric accountId) {return arrayFind(this.liveAccounts,accountId)>0;}
    public boolean function acceptsLiveQuotes() {return this.allowNewLiveQuotes;}
    public boolean function isPreparedPayment(required struct row) {
        return len(this.authorizedLiveRef) && compare(row.reference,this.authorizedLiveRef)==0 && row.account_id==21 && row.amount_cents==500;
    }
    public boolean function isLivePayment(required struct row) {
        return (row.payment_mode ?: "")=="live" || isPreparedPayment(row);
    }
    public boolean function paymentsReady(required struct row) {return isLivePayment(row) ? this.liveReady : this.sandboxReady;}
    public any function payments(required struct row) {
        if (!paymentsReady(row)) throw(message="unexpected merchant request");
        this.merchantMode=isLivePayment(row) ? "live" : "test";
        return this;
    }
    public numeric function getMinimumAmountCents() {return this.merchantMode=="live" ? 100 : 1;}
    public boolean function isCheckoutUrlAllowed(required string address) {return address=="https://example.invalid/" & this.merchantMode;}
    public struct function createPaymentLink(required string code,required numeric cents,required string title,numeric maximumExpiryMinutes=0) {
        if (compare(code,this.ref) || cents!=round(this.quoteBRL*100)) throw(message="checkout contract");
        if (arguments.maximumExpiryMinutes<5) throw(message="checkout expiry contract");
        this.links++;
        arrayAppend(this.linkModes,this.merchantMode);
        if (this.failure=="checkout_uncertain") throw(type="Zones.Unavailable",message="Simulated checkout timeout");
        return {success=true,paymentLink={url="https://example.invalid/" & this.merchantMode}};
    }
    public struct function listOrdersByCode(required string code) {
        arrayAppend(this.lookupModes,this.merchantMode);
        return {success=true,orders=this.paymentOrders};
    }
    public struct function call(required string method,required string path,struct payload={}) {
        if (this.failure=="unavailable") throw(type="Zones.Unavailable",message="Simulated outage");
        if (method=="DELETE" && path==("/holds/" & this.quoteId)) {
            this.holdReleases++;
            if (this.failure=="wrong_hold") return {hold_id:"different",released:true};
            return {hold_id:this.quoteId,released:this.holdReleases==1};
        }
        if (method=="GET" && path==("/orders/" & this.orderId)) return snapshot(this.remoteStatus);
        if (method=="POST" && path==("/orders/" & this.orderId & "/mark-paid")) {
            if (payload.amount_brl!=this.quoteBRL || compare(payload.external_reference,this.ref)) throw(message="paid contract");
            this.marks++; this.remoteStatus="active"; return snapshot(this.remoteStatus);
        }
        if (method=="POST" && path==("/orders/" & this.orderId & "/cancel")) {
            this.cancels++;
            this.remoteStatus="cancelled";
            return snapshot(this.remoteStatus);
        }
        switch(path) {
            case "/analytics/areas/summary":
                if (method!="POST" || structCount(payload)!=1 || !isArray(payload.hex_ids ?: "") ||
                    !arrayLen(payload.hex_ids) || arrayLen(payload.hex_ids)>100) throw(message="area summary contract");
                arrayAppend(this.summaryCalls,duplicate(payload.hex_ids));
                if (this.failure=="summary_down" || (this.failure=="summary_second_batch" && arrayLen(this.summaryCalls)==2))
                    throw(type="Zones.Unavailable",message="simulated activity timeout");
                var hexes=[];
                for (var id in payload.hex_ids) {
                    var firstId=id=="89a91b5506bffff"; var secondId=id=="89a91b5507bffff";
                    var summary={hex_id:id,passes_total:firstId?970:(secondId?120:0),periods:{},by_year:[]};
                    summary.all_time={passes:summary.passes_total,unique_runners:firstId?"<5":(secondId?23:0)};
                    for (var days in [7,30,90,180,365])
                        summary.periods["last_" & days & "d"]={passes:days,unique_runners:firstId?3:(secondId?12:0)};
                    if (firstId) summary.by_year=[{year:2025,passes:8,unique_runners:"<5"}];
                    arrayPrepend(hexes,summary);
                }
                if (this.failure=="summary_bad_count") hexes[1].all_time.unique_runners=-1;
                if (this.failure=="summary_missing") arrayDeleteAt(hexes,1);
                if (this.failure=="summary_other_id") hexes[1].hex_id="89a91b55c53ffff";
                return {as_of:"2026-12-04T11:30:00Z",timezone:"America/Sao_Paulo",hexes:hexes};
            case "/inventory":
                arrayAppend(this.inventoryCalls,duplicate(payload));
                if (method!="GET" || payload.product!="sponsor_zone" || payload.include_occupancy!="1"
                    || structKeyExists(payload,"sparse")) throw(message="inventory contract");
                var base={tier_id="base",tier_label="Base",daily_brl=2.50,traffic=0};
                var first=duplicate(base); first.hex_id="89a91b5506bffff"; first.held=true; first.sponsored_by="Marca teste";
                var second=duplicate(base); second.hex_id="89a91b5507bffff"; second.held=true; second.traffic=5;
                var third=duplicate(base); third.hex_id="89a91b552a7ffff"; third.held=true;
                var data={hexes=[first,second,third],default_hex=base,product="sponsor_zone",
                    window={starts_on=payload.starts_on,ends_on=payload.ends_on},pricing_version=2};
                if (left(this.failure,6)=="legacy") {
                    second.naming_right_until="2027-03-01";
                    return data;
                }
                first.passes_total=970; second.passes_total=120; third.passes_total=0; base.passes_total=0;
                var instant=createObject("java","java.time.Instant").now();
                var live=instant.plusSeconds(3600).toString(); var expired=instant.minusSeconds(60).toString();
                data.occupancy={zones=[{hex_id=first.hex_id,starts_at="2026-04-10T12:00:00Z",ends_at=live}],
                    naming_rights=[
                        {hex_id=first.hex_id,starts_on="2027-01-10",ends_on="2027-02-10"},
                        {hex_id=first.hex_id,starts_on="2027-03-12",ends_on="2027-04-01"},
                        {hex_id=second.hex_id,starts_on="2027-02-20",ends_on="2027-03-01"}],
                    holds=[
                        {hex_id=first.hex_id,product="sponsor_zone",starts_on="2027-08-01",ends_on="2027-08-10",expires_at=live},
                        {hex_id=second.hex_id,product="naming_right",starts_on="2027-03-01",ends_on="2027-03-12",expires_at=live},
                        {hex_id=third.hex_id,product="naming_right",starts_on="2027-03-12",ends_on="2027-04-01",expires_at=live},
                        {hex_id=third.hex_id,product="sponsor_zone",starts_on="2027-02-10",ends_on="2027-03-12",expires_at=expired}]};
                for (var extraId in this.extraHexes) {
                    var extraCell=duplicate(third); extraCell.hex_id=extraId; arrayAppend(data.hexes,extraCell);
                }
                switch (this.failure) {
                    case "incomplete": structDelete(data.occupancy,"holds"); break;
                    case "no_occupancy": structDelete(data,"occupancy"); break;
                    case "missing_history": structDelete(first,"passes_total"); break;
                    case "invalid_count": second.passes_total=-1; break;
                    case "wrong_window": data.window.ends_on="2030-01-01"; break;
                    case "bad_hold": data.occupancy.holds[1].expires_at="sem data"; break;
                    case "bad_period": data.occupancy.naming_rights[1].starts_on="2027-02-30"; break;
                    case "unknown_cell": data.occupancy.zones[1].hex_id="89a91b55c53ffff"; break;
                }
                return data;
            case "/catalog":
                if (method!="GET") throw(message="catalog contract");
                this.catalogCalls++;
                return {pricing_summary={pricing_version=this.failure=="legacy_wrong_version" ? 3 : 2,
                    sponsor_zone={traffic_metric=this.failure=="legacy_recent" ? "visits_90d" : "captured_count"}}};
            case "/quotes":
                arrayAppend(this.quotes,duplicate(payload));
                if (method!="POST" || payload.product!="sponsor_zone" ||
                    structKeyExists(payload,"geojson")==structKeyExists(payload,"hex_ids")) throw(message="quote contract");
                if (structKeyExists(payload,"geojson") && (payload.geojson.type!="Polygon" ||
                    arrayLen(payload.geojson.coordinates[1])!=4)) throw(message="polygon contract");
                var cellCount=structKeyExists(payload,"hex_ids") ? arrayLen(payload.hex_ids) : 3;
                if (this.failure=="wrong_count") cellCount++;
                return {product="sponsor_zone",quote_id=this.quoteId,total_brl=this.quoteBRL,hex_count=cellCount,
                    expires_at=this.quoteExpires,conflicts=this.failure=="conflict" ? [{}] : []};
            case "/holds":
                if (this.failure=="expired") throw(type="Zones.Input",message="A cotação venceu.");
                if (payload.quote_id!=this.quoteId) throw(message="hold contract");
                this.holds++;
                return {quote_id=this.quoteId,expires_at=this.holdExpires};
            case "/orders":
                if (payload.quote_id!=this.quoteId || payload.payment.mode!="external" || payload.sponsor.display_name!="Marca piloto") throw(message="order contract");
                arrayAppend(this.sponsorRequests,duplicate(payload.sponsor));
                this.ref=payload.payment.external_reference;
                this.remoteStatus="pending_payment";
                return snapshot(this.remoteStatus);
            case "/analytics/orders/501":
                return {order_id=501,summary={passes=10,unique_runners="<5"}};
        }
        throw(message="Unexpected fixture path");
    }
    public struct function snapshot(required string status) {
        return {product="sponsor_zone",source="api",id=this.orderId,total_brl=this.quoteBRL,external_reference=this.ref,status=arguments.status,sponsor_name="Marca piloto"};
    }
}

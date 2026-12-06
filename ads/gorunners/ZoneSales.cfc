component output=false {
    public any function init(required any api, string datasource="runnerhub") {
        variables.api = arguments.api;
        variables.dsn = arguments.datasource;
        return this;
    }
    // Adobe CF returns no result set for INSERT or UPDATE without RETURNING.
    private any function db(required string sql, struct params={}) {
        var bindings={};
        for (var name in arguments.params) {
            bindings[name]={value=arguments.params[name],cfsqltype=listFindNoCase("account,actor,id,cents,hexes",name) ? "cf_sql_bigint" : "cf_sql_varchar"};
        }
        return queryExecute(arguments.sql,bindings,{datasource=variables.dsn,timeout=8});
    }
    private void function requireInput(required boolean valid, required string message) {
        if (!arguments.valid) throw(type="Zones.Input",message=arguments.message);
    }
    private numeric function epochDay(required any value) {
        var message="Confira as datas de início e término.";
        requireInput(isSimpleValue(value) && len(value)==10 && left(value,4)!="0000"
            && reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",value),message);
        try {
            return createObject("java","java.time.LocalDate").parse(value).toEpochDay();
        } catch (any invalidDate) {throw(type="Zones.Input",message=message);}
    }
    private numeric function periodDays(required any start,required any finish) {
        var days=epochDay(finish)-epochDay(start);
        requireInput(days>0,"Confira as datas de início e término.");
        return days;
    }
    private boolean function isZoneCell(required any value,required any integers) {
        if (!isSimpleValue(value) || len(value)!=15 || !reFind("^89[0-9a-f]{13}$",value)) return false;
        // The low 45 H3 bits contain fifteen octal digits. Six are unused at resolution nine.
        var digits=right(integers.init(javaCast("string",value),javaCast("int",16)).toString(8),15);
        var baseCell=int(inputBaseN(mid(value,3,2),16)/2);
        if (baseCell>121 || !reFind("^[0-6]{9}777777$",digits)) return false;
        // Pentagon base cells omit the subtree whose first nonzero direction is 1.
        return !listFind("4,14,24,38,49,58,63,72,83,97,107,117",baseCell) || !reFind("^0*1",left(digits,9));
    }
    private array function selectedCells(required any raw) {
        requireInput(isSimpleValue(raw) && len(raw)<=64000 && isJSON(raw),"Selecione os hexágonos no mapa.");
        var cells=deserializeJSON(raw);
        requireInput(isArray(cells) && arrayLen(cells)>=1 && arrayLen(cells)<=2500,"Selecione de 1 a 2.500 hexágonos.");
        var seen={};
        var integers=createObject("java","java.math.BigInteger");
        for (var i=1;i<=arrayLen(cells);i++) {
            requireInput(!isNull(cells[i]) && isZoneCell(cells[i],integers),"A seleção contém um hexágono inválido.");
            requireInput(!structKeyExists(seen,cells[i]),"A seleção contém um hexágono repetido.");
            seen[cells[i]]=true;
        }
        return cells;
    }
    public struct function quoteDraft(struct fields={}) {
        var draft={"hex_ids":[],"starts_on":"","ends_on":""};
        if (structKeyExists(fields,"zone_hex_ids") && isSimpleValue(fields.zone_area ?: "") && !len(fields.zone_area ?: "")) {
            try {draft["hex_ids"]=selectedCells(fields.zone_hex_ids);} catch (Zones.Input invalidSelection) {}
        }
        for (var field in ["zone_start","zone_end"]) {
            if (!structKeyExists(fields,field)) continue;
            try {
                epochDay(fields[field]);
                draft[field=="zone_start" ? "starts_on" : "ends_on"]=fields[field];
            } catch (Zones.Input invalidDate) {}
        }
        return draft;
    }
    private void function requireInventory(required boolean valid) {
        if (!valid) throw(type="Zones.Unavailable",message="O GoRunners não confirmou o inventário da área.");
    }
    private struct function inventoryPrice(required struct cell) {
        requireInventory(!isNull(cell.daily_brl) && isNumeric(cell.daily_brl) && cell.daily_brl>=0
            && !isNull(cell.tier_id) && isSimpleValue(cell.tier_id)
            && !isNull(cell.tier_label) && isSimpleValue(cell.tier_label));
        return {"daily_brl":javaCast("double",cell.daily_brl),"tier_id":left(cell.tier_id ?: "",80),
            "tier_label":left(cell.tier_label ?: "",120)};
    }
    private boolean function validCount(required any value) {
        return isNumeric(value) && value>=0 && value<=9007199254740991 && fix(value)==value;
    }
    private boolean function overlapsInventoryPeriod(required struct entry,required string start,required string finish) {
        try {
            periodDays(entry.starts_on ?: "",entry.ends_on ?: "");
        } catch (Zones.Input invalidPeriod) {
            requireInventory(false);
        }
        return compare(entry.starts_on,finish)<0 && compare(start,entry.ends_on)<0;
    }
    private any function inventoryInstant(required any value) {
        try {
            return createObject("java","java.time.Instant").parse(javaCast("string",value));
        } catch (any invalidTimestamp) {
            throw(type="Zones.Unavailable",message="O GoRunners não confirmou as datas de ocupação da área.");
        }
    }
    private void function confirmLegacyHistory(required struct data) {
        requireInventory(isStruct(data.default_hex ?: "") && !structKeyExists(data.default_hex,"passes_total")
            && !isNull(data.default_hex.traffic) && validCount(data.default_hex.traffic) && data.default_hex.traffic==0);
        var catalog=variables.api.call("GET","/catalog");
        var summary=catalog.pricing_summary ?: {};
        if (!isStruct(summary) || !isStruct(summary.sponsor_zone ?: "")
            || (summary.sponsor_zone.traffic_metric ?: "")!="captured_count"
            || !isNumeric(data.pricing_version ?: "") || data.pricing_version<1 || !validCount(data.pricing_version)
            || !isNumeric(summary.pricing_version ?: "") || summary.pricing_version!=data.pricing_version)
            throw(type="Zones.InventoryHistory",message="O GoRunners não confirmou o total histórico de passagens para esta versão de preços.");
    }
    private void function validateBounds(required string bbox,required numeric maxSide) {
        var coordinate="-?[0-9]{1,3}(\.[0-9]{1,7})?";
        requireInput(len(bbox)<=64 && !reFind("[^0-9.,-]",bbox)
            && reFind("^" & coordinate & "(," & coordinate & "){3}$",bbox),"Limites de mapa inválidos.");
        var bounds=listToArray(bbox);
        var width=bounds[3]-bounds[1]; var height=bounds[4]-bounds[2];
        requireInput(bounds[1]>=-180 && bounds[3]<=180 && bounds[2]>=-90 && bounds[4]<=90 && width>0 && height>0,
            "Limites de mapa inválidos.");
        requireInput(width<=maxSide && height<=maxSide && width*height<=0.1,"Aproxime o mapa para carregar os hexágonos.");
    }
    // Inventory and activity use different clocks. The campaign dates only affect availability.
    public struct function inventory(required string bbox,required string start,required string finish,
            string activityPeriod="",string activityYear="",string cacheScope="") {
        if (len(activityPeriod) || len(activityYear)) {
            requireInput(listFind("all,7d,30d,90d,180d,365d,year",activityPeriod)>0,"Confira o intervalo de movimento.");
            if (activityPeriod=="year") {
                requireInput(reFind("^[0-9]{4}$",activityYear) && val(activityYear)>=1900 &&
                    val(activityYear)<=val(dateTimeFormat(now(),"yyyy","America/Sao_Paulo")),"Confira o ano de movimento.");
            } else requireInput(!len(activityYear),"O ano se aplica somente ao filtro por ano civil.");
        }
        var result=fetchInventory(bbox,start,finish);
        if (!len(activityPeriod)) return result;
        var activity={"period":activityPeriod,"year":val(activityYear),"available":false};
        result["activity"]=activity;
        if (arrayLen(result.hexes)>3200) {activity["reason"]="zoom"; return result;}
        var ids=[];
        for (var row in result.hexes) arrayAppend(ids,row.hex_id);
        var metrics=mapSummaries(ids,cacheScope);
        if (!metrics.available) {activity["reason"]=metrics.reason; return result;}
        for (var row in result.hexes) {
            var cell=metrics.cells[row.hex_id];
            var counts={};
            if (activityPeriod=="year") counts=cell.years[activityYear] ?: {"passes":0,"unique_runners":0};
            else counts=(activityPeriod=="all" ? cell.all_time : cell.periods["last_" & activityPeriod]);
            row["period_passes"]=counts.passes;
            row["unique_runners"]=counts.unique_runners;
        }
        activity["available"]=true;
        return result;
    }
    private struct function fetchInventory(required string bbox,required string start,required string finish) {
        requireInput(periodDays(start,finish)<=730,"Consulte um período de até 730 dias.");
        validateBounds(bbox,1);
        var data=variables.api.call("GET","/inventory",{"bbox":bbox,"starts_on":start,"ends_on":finish,
            "product":"sponsor_zone","include_occupancy":"1"});
        requireInventory(!isNull(data.hexes) && isArray(data.hexes) && arrayLen(data.hexes)<=30000 && isStruct(data.default_hex ?: "")
            && (data.product ?: "")=="sponsor_zone" && isStruct(data.window ?: "")
            && compare(data.window.starts_on ?: "",start)==0 && compare(data.window.ends_on ?: "",finish)==0);
        var detailed=structKeyExists(data,"occupancy");
        if (detailed) requireInventory(isStruct(data.occupancy) && isArray(data.occupancy.zones ?: "")
            && isArray(data.occupancy.naming_rights ?: "") && isArray(data.occupancy.holds ?: ""));
        else confirmLegacyHistory(data);
        var result={"hexes":[],"window":{"starts_on":start,"ends_on":finish},"occupancy_detail":detailed,
            "default_hex":inventoryPrice(data.default_hex)};
        requireInventory(!isNull(data.default_hex.traffic) && validCount(data.default_hex.traffic));
        result.default_hex["traffic"]=javaCast("long",data.default_hex.traffic);
        var byId={};
        var integers=createObject("java","java.math.BigInteger");
        for (var cell in data.hexes) {
            requireInventory(isStruct(cell) && isZoneCell(cell.hex_id ?: "",integers) && !structKeyExists(byId,cell.hex_id)
                && !isNull(cell.traffic) && validCount(cell.traffic) && isSimpleValue(cell.sponsored_by ?: ""));
            var item=inventoryPrice(cell);
            item["hex_id"]=cell.hex_id;
            item["traffic"]=javaCast("long",cell.traffic);
            item["sponsored_by"]=left(cell.sponsored_by ?: "",160);
            item["zone_occupied"]=false;
            item["held"]=false;
            item["naming_right_until"]="";
            item["naming_right_held"]=false;
            if (detailed) {
                requireInventory(!isNull(cell.passes_total) && validCount(cell.passes_total));
                item["passes_total"]=javaCast("long",cell.passes_total);
            } else {
                requireInventory(!structKeyExists(cell,"passes_total") && !isNull(cell.held) && isBoolean(cell.held)
                    && isSimpleValue(cell.naming_right_until ?: ""));
                item["passes_total"]=item.traffic;
                item["zone_occupied"]=len(trim(cell.sponsored_by ?: ""))>0;
                item["held"]=javaCast("boolean",cell.held);
                item["naming_right_until"]=cell.naming_right_until ?: "";
                if (len(item.naming_right_until)) {
                    try {epochDay(item.naming_right_until);} catch (Zones.Input invalidDate) {requireInventory(false);}
                    requireInventory(compare(item.naming_right_until,start)>0);
                }
            }
            byId[cell.hex_id]=item;
            arrayAppend(result.hexes,item);
        }
        if (!detailed) return result;
        // The provider only lists live zones. Its per-cell "held" summary includes holds for other products.
        var nowInstant=createObject("java","java.time.Instant").now();
        for (var zone in data.occupancy.zones) {
            requireInventory(isStruct(zone) && structKeyExists(byId,zone.hex_id ?: ""));
            if (isNull(zone.ends_at) || inventoryInstant(zone.ends_at).isAfter(nowInstant))
                byId[zone.hex_id]["zone_occupied"]=true;
        }
        for (var naming in data.occupancy.naming_rights) {
            requireInventory(isStruct(naming) && structKeyExists(byId,naming.hex_id ?: ""));
            var namedCell=byId[naming.hex_id];
            if (overlapsInventoryPeriod(naming,start,finish) && compare(naming.ends_on,namedCell.naming_right_until)>0)
                namedCell["naming_right_until"]=naming.ends_on;
        }
        for (var hold in data.occupancy.holds) {
            requireInventory(isStruct(hold) && structKeyExists(byId,hold.hex_id ?: "")
                && listFind("sponsor_zone,naming_right",hold.product ?: "") && !isNull(hold.expires_at));
            var overlaps=overlapsInventoryPeriod(hold,start,finish);
            if (!inventoryInstant(hold.expires_at).isAfter(nowInstant)) continue;
            if (hold.product=="sponsor_zone") byId[hold.hex_id]["held"]=true;
            else if (overlaps) byId[hold.hex_id]["naming_right_held"]=true;
        }
        return result;
    }
    private struct function summaryCounts(required any data) {
        requireInventory(isStruct(data) && !isNull(data.passes) && validCount(data.passes)
            && !isNull(data.unique_runners) && isSimpleValue(data.unique_runners));
        var runners=data.unique_runners;
        if (toString(runners)!="<5") {
            requireInventory(validCount(runners));
            runners=runners>0 && runners<5 ? "<5" : javaCast("long",runners);
        }
        return {"passes":javaCast("long",data.passes),"unique_runners":runners};
    }

    // Call under the application lock. Two half-minute generations cap both age and storage.
    private struct function activityCache() {
        var bucket=int(getTickCount()/30000);
        if (!structKeyExists(application,"goRunnersActivitySummary"))
            application.goRunnersActivitySummary={bucket:bucket,current:{},previous:{},reads:[]};
        var cache=application.goRunnersActivitySummary;
        if (cache.bucket!=bucket) {
            cache.previous=(cache.bucket==bucket-1 ? cache.current : {});
            cache.current={};
            cache.bucket=bucket;
        }
        return cache;
    }
    private boolean function allowSummaryRead() {
        var allowed=false;
        lock scope="application" type="exclusive" timeout=2 {
            var cache=activityCache();
            var tick=getTickCount();
            while (arrayLen(cache.reads) && cache.reads[1]<=tick-60000) arrayDeleteAt(cache.reads,1);
            // The shared commerce key allows 120 requests/minute across all routes.
            if (arrayLen(cache.reads)<24) {arrayAppend(cache.reads,tick); allowed=true;}
        }
        return allowed;
    }
    private struct function mapSummaries(required array ids,required string cacheScope) {
        var cells={}; var missing=[];
        try {
            if (len(cacheScope)) {
                lock scope="application" type="exclusive" timeout=2 {
                    var cache=activityCache();
                    for (var id in ids) {
                        var key=cacheScope & ":" & id;
                        if (structKeyExists(cache.current,key)) cells[id]=cache.current[key];
                        else if (structKeyExists(cache.previous,key)) cells[id]=cache.previous[key];
                        else {
                            arrayAppend(missing,id);
                            if (arrayLen(missing)>600) break;
                        }
                    }
                }
            } else missing=ids;
            if (arrayLen(missing)>600) return {"available":false,"reason":"zoom"};
            var deadline=getTickCount()+9000;
            for (var offset=1;offset<=arrayLen(missing);offset+=100) {
                if (getTickCount()>=deadline) return {"available":false,"reason":"unavailable"};
                if (len(cacheScope) && !allowSummaryRead()) return {"available":false,"reason":"busy"};
                var batch=arraySlice(missing,offset,min(100,arrayLen(missing)-offset+1));
                var summaries=summaryBatch(batch);
                structAppend(cells,summaries);
                if (len(cacheScope)) {
                    lock scope="application" type="exclusive" timeout=2 {
                        var cache=activityCache();
                        for (var id in batch) cache.current[cacheScope & ":" & id]=summaries[id];
                    }
                }
            }
        } catch (any unavailable) {
            // Outstanding windows and a failed batch must not be interpreted as zero traffic.
            return {"available":false,"reason":"unavailable"};
        }
        return {"available":true,"cells":cells};
    }
    private struct function summaryBatch(required array ids) {
        var response=variables.api.call("POST","/analytics/areas/summary",{"hex_ids":ids});
        requireInventory((response.timezone ?: "")=="America/Sao_Paulo" && len(response.as_of ?: "") &&
            isArray(response.hexes ?: "") && arrayLen(response.hexes)==arrayLen(ids));
        var summaries={};
        var requested={};
        for (var id in ids) requested[id]=true;
        for (var row in response.hexes) {
            requireInventory(isStruct(row) && structKeyExists(requested,row.hex_id ?: "") &&
                !structKeyExists(summaries,row.hex_id) && isStruct(row.periods ?: "") && isArray(row.by_year ?: ""));
            var cell={"all_time":summaryCounts(row.all_time ?: ""),"periods":{},"years":{}};
            requireInventory(!isNull(row.passes_total) && validCount(row.passes_total) && row.passes_total==cell.all_time.passes);
            for (var days in [7,30,90,180,365]) {
                var window="last_" & days & "d";
                cell.periods[window]=summaryCounts(row.periods[window] ?: "");
            }
            for (var annual in row.by_year) {
                requireInventory(isStruct(annual) && !isNull(annual.year) && reFind("^[0-9]{4}$",annual.year) &&
                    !structKeyExists(cell.years,annual.year));
                cell.years[annual.year]=summaryCounts(annual);
            }
            summaries[row.hex_id]=cell;
        }
        return summaries;
    }

    // Compatibility with older Business map clients that inspected only the 90-day metric.
    public struct function audience(required string hexId,required string bbox,string cacheScope="") {
        requireInput(isZoneCell(hexId,createObject("java","java.math.BigInteger")),"Hexágono inválido.");
        validateBounds(bbox,0.01);
        if (!variables.api.inventoryReady()) return {"available":false};
        var data=mapSummaries([hexId],cacheScope);
        if (!data.available) return {"available":false};
        return {"available":true,"unique_runners":data.cells[hexId].periods.last_90d.unique_runners};
    }
    public query function recent(required numeric accountId) {
        return db("SELECT reference,account_id,actor_id,order_id,sponsor_name,amount_cents,hex_count,starts_on,ends_on,
            received_at,activated_at,game_status,checkout_state,checkout_url,provider_order,expires_at,
            coalesce(to_jsonb(s)->>'payment_mode','sandbox') AS payment_mode FROM public.business_gorunners_zone_sales s
            WHERE account_id=:account AND coalesce(game_status,'') <> 'closed'
            AND (order_id IS NOT NULL OR expires_at > now() OR game_status IN ('reserving','ordering','releasing'))
            ORDER BY created_at DESC LIMIT 100",{account=arguments.accountId});
    }
    public struct function sale(required numeric accountId, required string reference) {
        return readSale(accountId,reference);
    }
    private struct function readSale(required numeric accountId,required string reference,boolean forUpdate=false) {
        var rows=db("SELECT * FROM public.business_gorunners_zone_sales WHERE account_id=:account AND reference=:ref"
            & (forUpdate ? " FOR UPDATE" : ""), {account=accountId,ref=reference});
        if (!rows.recordCount) throw(type="Zones.Missing",message="Pedido não encontrado nesta conta.");
        return queryGetRow(rows,1);
    }
    public string function closeAction(required struct row) {
        var state=row.game_status ?: "";
        if (!val(row.order_id ?: 0)) {
            if (!len(state)) return "discard";
            if (listFind("held,releasing",state)) return "release";
        } else if (listFind("draft,pending_payment,cancelling",state) && (row.checkout_state ?: "")=="new"
            && !len(row.received_at ?: "") && !len(row.activated_at ?: "") && !len(row.provider_order ?: "") && !len(row.checkout_url ?: "")) {
            return "cancel";
        } else if (listFind("active,ending",state) && (row.checkout_state ?: "")=="ready"
            && len(row.received_at ?: "") && len(row.provider_order ?: "") && variables.api.isLivePayment(row)) {
            return "end";
        }
        return "";
    }
    private void function setState(required struct row,required string state) {
        db("UPDATE public.business_gorunners_zone_sales SET game_status=nullif(:state,'') WHERE account_id=:account AND reference=:ref",
            {account=row.account_id,ref=row.reference,state=state});
    }
    public void function closeSale(required numeric accountId,required string reference,required string action) {
        requireInput(listFind("discard,release,cancel,end",action)>0,"Ação de encerramento inválida.");
        // Commit intent before contacting the game. A timeout can be retried without reopening checkout or order creation.
        transaction {
            var current=readSale(accountId,reference,true);
            var state=current.game_status ?: "";
            if ((state=="closed" && listFind("discard,release",action))
                || (state=="cancelled" && listFind("cancel,end",action))) return;
            requireInput(closeAction(current)==action,"A situação mudou. Abra os detalhes para ver as ações disponíveis.");
            var nextState={discard:"closed",release:"releasing",cancel:"cancelling",end:"ending"};
            setState(current,nextState[action]);
        }
        if (action=="discard") return;
        var problem="";
        transaction {
            current=readSale(accountId,reference,true);
            if (current.game_status=="closed" || current.game_status=="cancelled") return;
            requireInput(closeAction(current)==action,"A situação mudou. Abra os detalhes para ver as ações disponíveis.");
            if (action=="release") {
                var released=variables.api.call("DELETE","/holds/" & current.quote_id);
                requireInput(compareNoCase(released.hold_id ?: "",current.quote_id)==0
                    && !isNull(released.released) && isBoolean(released.released),
                    "O jogo não confirmou a liberação desta reserva. Tente novamente.");
                setState(current,"closed");
            } else {
                var orderPath="/orders/" & int(current.order_id);
                var remote=variables.api.call("GET",orderPath);
                requireInput(matches(current,remote),"O jogo não confirmou a identidade do pedido.");
                var unpaidCancel=action=="cancel" && listFind("draft,pending_payment",remote.status) && !len(remote.paid_at ?: "");
                var paidEnd=action=="end" && remote.status=="active" && len(remote.paid_at ?: "");
                if (unpaidCancel || paidEnd) {
                    var reason=paidEnd ? "Encerramento solicitado pela conta no Business" : "Cancelamento solicitado no Business";
                    remote=variables.api.call("POST",orderPath & "/cancel",{"reason":reason});
                    requireInput(matches(current,remote) && remote.status=="cancelled","O jogo não confirmou o cancelamento. Tente novamente.");
                }
                if (action=="end") requireInput(listFind("cancelled,expired,refunded",remote.status)>0,
                    "O jogo não confirmou que a zona estava paga ou encerrada. Confira a situação do pedido.");
                requireInput(listFind("active,expired,refunded,cancelled",remote.status)>0,"Confira a situação do pagamento antes de cancelar.");
                setState(current,remote.status);
                if (remote.status!="cancelled") problem="O jogo atualizou a situação do pedido. Confira os detalhes.";
            }
        }
        requireInput(!len(problem),problem);
    }
    private struct function area(required string raw) {
        requireInput(len(arguments.raw) <= 12000 && isJSON(arguments.raw),"Selecione a área no mapa.");
        var points=deserializeJSON(arguments.raw);
        requireInput(isArray(points) && arrayLen(points)>=3 && arrayLen(points)<=100,"Marque de 3 a 100 pontos no mapa.");
        var west=180; var east=-180; var south=90; var north=-90;
        var ring=[];
        for (var point in points) {
            requireInput(isArray(point) && arrayLen(point)==2 && isNumeric(point[1]) && isNumeric(point[2]),"Coordenadas inválidas.");
            var x=val(point[1]); var y=val(point[2]);
            requireInput(abs(x)<=180 && abs(y)<=85,"Coordenadas fora do mapa.");
            west=min(west,x); east=max(east,x); south=min(south,y); north=max(north,y);
            arrayAppend(ring,[x,y]);
        }
        // Bound work before the provider converts the polygon into H3 cells.
        requireInput((east-west)*(north-south) <= 0.1,"A seleção é muito extensa. Aproxime o mapa e reduza a área.");
        arrayAppend(ring,ring[1]);
        return {"type":"Polygon","coordinates":[ring]};
    }
    public string function quote(required numeric accountId,required numeric actorId,required struct fields,string reference="",numeric expectedCents=0) {
        var liveQuote=false;
        var minimumCents=1;
        if (len(arguments.reference) || arguments.expectedCents) {
            requireInput(reFind("^RHGR-[0-9a-f]{32}$",arguments.reference)>0 && arguments.expectedCents==500 &&
                variables.api.isPreparedPayment({reference:arguments.reference,account_id:accountId,amount_cents:arguments.expectedCents}),
                "A referência, a conta ou o valor não corresponde ao pedido autorizado.");
        } else if (variables.api.liveCheckoutAccount(accountId)) {
            if (!variables.api.acceptsLiveQuotes()) throw(type="Zones.CheckoutUnavailable",message="Novas vendas estão temporariamente indisponíveis.");
            var storage=db("SELECT 1 FROM information_schema.columns WHERE table_schema='public'
                AND table_name='business_gorunners_zone_sales' AND column_name='payment_mode'");
            if (!storage.recordCount) throw(type="Zones.CheckoutUnavailable",message="A cobrança real aguarda a atualização do Business.");
            var merchant=paymentClient({account_id:accountId,payment_mode:"live"});
            minimumCents=merchant.getMinimumAmountCents();
            liveQuote=true;
        }
        var start=fields.zone_start ?: ""; var finish=fields.zone_end ?: "";
        periodDays(start,finish);
        var payload={"product":"sponsor_zone","starts_on":start,"ends_on":finish};
        if (structKeyExists(fields,"zone_hex_ids")) {
            requireInput(!len(fields.zone_area ?: ""),"Envie uma única seleção de área.");
            payload["hex_ids"]=selectedCells(fields.zone_hex_ids);
        } else {
            payload["geojson"]=area(fields.zone_area ?: "");
        }
        var quote=variables.api.call("POST","/quotes",payload);
        requireInput(isArray(quote.conflicts) && !arrayLen(quote.conflicts),"Há hexágonos ocupados nesse período. Altere a seleção ou as datas.");
        requireInput(isNumeric(quote.total_brl ?: "") && quote.total_brl>0,"Cotação inválida.");
        var cents=round(quote.total_brl*100);
        requireInput(quote.product=="sponsor_zone" && isValid("guid",quote.quote_id) && cents>0 && cents<=2147483647
            && quote.total_brl==cents/100
            && quote.hex_count>0 && quote.hex_count<=2500
            && (!structKeyExists(payload,"hex_ids") || quote.hex_count==arrayLen(payload.hex_ids)),"Cotação inválida.");
        requireInput(cents>=minimumCents,"O total da cotação é inferior ao valor mínimo aceito no checkout. Amplie a seleção ou o período.");
        requireInput(!arguments.expectedCents || (cents==arguments.expectedCents && quote.total_brl==arguments.expectedCents/100),
            "O GoRunners retornou um valor diferente de R$ 5,00. Confira a área e a tabela de preços.");
        var ref=len(arguments.reference) ? arguments.reference : "RHGR-" & lCase(replace(createObject("java","java.util.UUID").randomUUID().toString(),"-","","all"));
        // O modo pertence à cotação persistida. Uma alteração de acesso nunca muda o ambiente de um pedido antigo.
        db("INSERT INTO public.business_gorunners_zone_sales(reference,account_id,actor_id,quote_id,amount_cents,hex_count,starts_on,ends_on,expires_at"
            & (liveQuote ? ",payment_mode" : "") & ")
            VALUES(:ref,:account,:actor,cast(:quote as uuid),:cents,:hexes,cast(:start as date),cast(:finish as date),cast(:expiry as timestamptz)"
            & (liveQuote ? ",'live'" : "") & ")"
            & (len(arguments.reference) ? " ON CONFLICT (reference) DO NOTHING" : ""),
            {ref=ref,account=accountId,actor=actorId,quote=quote.quote_id,cents=cents,hexes=quote.hex_count,
            start=start,finish=finish,expiry=quote.expires_at});
        return ref;
    }
    public struct function preparedSale(required struct plan) {
        try {var row=readSale(plan.accountId,plan.reference);}
        catch (Zones.Missing missing) {return {};}
        requireInput(variables.api.isLivePayment(row) && row.amount_cents==plan.amountCents && row.hex_count==1
            && dateFormat(row.starts_on,"yyyy-mm-dd")==plan.start && dateFormat(row.ends_on,"yyyy-mm-dd")==plan.end
            && (!len(row.sponsor_name ?: "") || compare(row.sponsor_name,plan.sponsor)==0),
            "Os dados registrados diferem da campanha preparada. Confira o pedido na gestão de zonas.");
        return row;
    }
    public string function preparedBlock(required struct plan,required struct row) {
        if (!structIsEmpty(row)) {
            if (listFind("closed,cancelled,expired,refunded,cancelling,ending,releasing",row.game_status ?: ""))
                return "Este pedido está encerrado ou em encerramento. Consulte a gestão de zonas.";
            if (listFind("review,creating",row.checkout_state ?: ""))
                return "A emissão do link está em conferência. Abra o pedido para verificar a cobrança existente.";
            if (!val(row.order_id ?: 0) && dateCompare(now(),row.expires_at,"s")>=0)
                return "A cotação ou a reserva expirou. Consulte a gestão de zonas.";
        }
        var today=createObject("java","java.time.LocalDate").now(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
        return epochDay(plan.end)<=today.toEpochDay() ? "O período preparado já terminou. Consulte a gestão de zonas." : "";
    }
    public void function checkoutPrepared(required struct plan,required numeric actorId,required string buyerName,required string buyerEmail) {
        requireInput(plan.amountCents==500 && variables.api.isLivePayment({reference:plan.reference,account_id:plan.accountId,amount_cents:plan.amountCents}),
            "A cobrança real ainda não foi habilitada para este pedido.");
        requireInput(len(trim(buyerName))>0 && len(buyerName)<=200 && len(buyerEmail)<=200 && isValid("email",buyerEmail),
            "Confira o nome e o e-mail no perfil do Business antes de gerar o link.");
        lock name="gorunners-pedido-preparado-#plan.reference#" type="exclusive" timeout=40 {
            var row=preparedSale(plan);
            var blocked=preparedBlock(plan,row);
            requireInput(!len(blocked),blocked);
            if (!structIsEmpty(row) && (len(row.checkout_url ?: "") || len(row.received_at ?: "") || (row.game_status ?: "")=="active")) return;
            paymentClient({reference:plan.reference,account_id:plan.accountId,amount_cents:plan.amountCents});
            if (structIsEmpty(row)) {
                quote(plan.accountId,actorId,{zone_hex_ids:serializeJSON([plan.hex]),zone_start:plan.start,zone_end:plan.end},plan.reference,plan.amountCents);
                row=preparedSale(plan);
                blocked=preparedBlock(plan,row);
                requireInput(!structIsEmpty(row) && !len(blocked),len(blocked) ? blocked : "Não foi possível recuperar a cotação do piloto.");
            }
            if (!val(row.order_id ?: 0) && (!len(row.game_status ?: "") || row.game_status=="reserving")) {
                reserve(row);
                row=preparedSale(plan);
            }
            if (!val(row.order_id ?: 0)) {
                blocked=preparedBlock(plan,row); requireInput(!len(blocked),blocked);
                order(row,{zone_brand:plan.sponsor,zone_logo:plan.logo,zone_customer:buyerName,zone_email:buyerEmail});
                row=preparedSale(plan);
            }
            blocked=preparedBlock(plan,row); requireInput(!len(blocked),blocked);
            if (!len(row.checkout_url ?: "") && !len(row.received_at ?: "") && row.game_status!="active") {
                checkout(row,true);
                row=preparedSale(plan);
                requireInput(len(row.checkout_url ?: "") || len(row.received_at ?: ""),
                    "A emissão do link precisa de conferência. Abra o pedido para consultar a cobrança.");
            }
        }
    }
    public void function reserve(required struct row) {
        if (val(row.order_id ?: 0)) return;
        db("UPDATE public.business_gorunners_zone_sales SET game_status='reserving'
            WHERE account_id=:account AND reference=:ref AND order_id IS NULL AND coalesce(game_status,'')=''",
            {account=row.account_id,ref=row.reference});
        var rejected="";
        transaction {
            var current=readSale(row.account_id,row.reference,true);
            if (val(current.order_id ?: 0) || (current.game_status ?: "")=="held") return;
            requireInput((current.game_status ?: "")=="reserving","Esta cotação não está aberta para reserva.");
            try {var hold=variables.api.call("POST","/holds",{"quote_id":current.quote_id & ""});}
            catch (Zones.Input e) {setState(current,""); rejected=e.message;}
            if (!len(rejected)) {
                requireInput(compareNoCase(hold.quote_id ?: "",current.quote_id)==0,"A reserva não corresponde à cotação.");
                db("UPDATE public.business_gorunners_zone_sales SET expires_at=cast(:expiry as timestamptz),game_status='held'
                    WHERE account_id=:account AND reference=:ref",{expiry=hold.expires_at,account=current.account_id,ref=current.reference});
            }
        }
        requireInput(!len(rejected),rejected);
    }
    private boolean function matches(required struct row,required struct order) {
        return (order.product ?: "")=="sponsor_zone" && (order.source ?: "")=="api"
            && compare(order.external_reference ?: "",row.reference)==0
            && isNumeric(order.id ?: "") && int(order.id)>0
            && (!val(row.order_id ?: 0) || val(row.order_id)==val(order.id))
            && isNumeric(order.total_brl ?: "") && order.total_brl==row.amount_cents/100;
    }
    private string function sponsorUrl(required string value,required numeric maxLength,required string label) {
        var address=trim(arguments.value);
        if (!len(address)) return "";
        var message="Informe um endereço HTTPS válido para " & arguments.label & ".";
        requireInput(len(address)<=arguments.maxLength && reFindNoCase("^https://",address) && isValid("url",address),message);
        try {
            var uri=createObject("java","java.net.URI").init(address);
            requireInput(!isNull(uri.getHost()) && isNull(uri.getUserInfo()),message);
        } catch (any invalidAddress) {throw(type="Zones.Input",message=message);}
        return address;
    }
    private struct function sponsorDetails(required struct fields) {
        var brand=trim(fields.zone_brand ?: "");
        var name=trim(fields.zone_name ?: "");
        var color=uCase(trim(fields.zone_color ?: ""));
        requireInput(len(brand)>=2 && len(brand)<=80,"Informe uma marca com 2 a 80 caracteres.");
        requireInput(len(name)<=120,"O nome da zona pode ter até 120 caracteres.");
        requireInput(!len(color) || reFind("^##[0-9A-F]{6}$",color),"Escolha uma cor no formato hexadecimal.");
        requireInput(!listFind("##FAB120,##222222",color),"Escolha outra cor. O amarelo e o cinza-escuro do GoRunners são reservados.");
        var sponsor={"display_name":brand,"logo_url":sponsorUrl(fields.zone_logo ?: "",1000,"o logo")};
        if (len(name)) sponsor["zone_name"]=name;
        if (len(color)) sponsor["color"]=color;
        var links={};
        var linkLabels={"website":"o site","instagram":"o Instagram","facebook":"o Facebook",
            "twitter":"o X (Twitter)","tiktok":"o TikTok","youtube":"o YouTube"};
        for (var key in ["website","instagram","facebook","twitter","tiktok","youtube"]) {
            var address=sponsorUrl(fields["zone_" & key] ?: "",500,linkLabels[key]);
            if (len(address)) links[key]=address;
        }
        if (!structIsEmpty(links)) sponsor["links"]=links;
        return sponsor;
    }
    public void function order(required struct row,required struct fields) {
        if (val(row.order_id ?: 0)) return;
        requireInput(listFind("held,ordering",row.game_status ?: "")>0,"Reserve a cotação antes de fechar o pedido.");
        var customer=trim(fields.zone_customer ?: "");
        var email=trim(fields.zone_email ?: ""); var document=trim(fields.zone_document ?: "");
        requireInput(len(customer)>0 && len(customer)<=200
            && len(email)<=200 && isValid("email",email),"Confira o nome e o e-mail do comprador.");
        var sponsor=sponsorDetails(fields);
        db("UPDATE public.business_gorunners_zone_sales SET game_status='ordering'
            WHERE account_id=:account AND reference=:ref AND order_id IS NULL AND game_status='held'",
            {account=row.account_id,ref=row.reference});
        var rejected="";
        transaction {
            var current=readSale(row.account_id,row.reference,true);
            if (val(current.order_id ?: 0)) return;
            requireInput((current.game_status ?: "")=="ordering","A reserva já foi encerrada.");
            try {
                var data=variables.api.call("POST","/orders",{"quote_id":current.quote_id & "",
                    "customer":{"name":customer,"email":email,"document":document},
                    "sponsor":sponsor,
                    "payment":{"mode":"external","external_reference":current.reference}});
            } catch (Zones.Input e) {setState(current,"held"); rejected=e.message;}
            if (!len(rejected)) {
                requireInput(matches(current,data),"O pedido recebido não corresponde à cotação.");
                db("UPDATE public.business_gorunners_zone_sales SET order_id=:id,sponsor_name=:brand,game_status=:status
                    WHERE account_id=:account AND reference=:ref",
                    {id=data.id,brand=data.sponsor_name,status=data.status,account=current.account_id,ref=current.reference});
            }
        }
        requireInput(!len(rejected),rejected);
    }
    private any function paymentClient(required struct row) {
        if (!variables.api.paymentsReady(row))
            throw(type="Zones.CheckoutUnavailable",message=variables.api.isLivePayment(row)
                ? "O checkout real deste pedido aguarda configuração." : "O checkout de teste aguarda configuração.");
        return variables.api.payments(row);
    }
    private any function campaignDeadline(required struct row) {
        return createObject("java","java.time.LocalDate").parse(dateFormat(row.ends_on,"yyyy-mm-dd"))
            .atStartOfDay(createObject("java","java.time.ZoneId").of("America/Sao_Paulo")).toInstant();
    }
    public numeric function paymentWindowMinutes(required struct row) {
        var nowUtc=createObject("java","java.time.Instant").now();
        var remainingSeconds=campaignDeadline(row).getEpochSecond()-nowUtc.getEpochSecond();
        // Um Pix pode ser iniciado perto do vencimento do link e pagar até seu próprio vencimento.
        return max(0,floor((remainingSeconds-120)/120));
    }
    public void function checkout(required struct row,boolean liveCheckout=false) {
        requireInput(val(row.order_id ?: 0)>0 && listFind("draft,pending_payment",row.game_status ?: ""),
            "Este pedido não está aguardando pagamento.");
        row=readSale(row.account_id,row.reference);
        requireInput(arguments.liveCheckout==variables.api.isLivePayment(row),
            "A modalidade de pagamento mudou. Confira o pedido antes de gerar a cobrança.");
        if ((row.checkout_state ?: "")!="new" || !listFind("draft,pending_payment",row.game_status ?: "")) return;
        var merchant=paymentClient(row);
        var windowMinutes=paymentWindowMinutes(row);
        requireInput(windowMinutes>=5,"O período da campanha está terminando. Faça uma nova cotação com outras datas.");
        var orderPath="/orders/" & int(row.order_id);
        var remote=variables.api.call("GET",orderPath);
        requireInput(matches(row,remote) && listFind("draft,pending_payment",remote.status ?: "") && !len(remote.paid_at ?: ""),
            "O GoRunners não confirmou que o pedido ainda aguarda pagamento.");
        var claim=db("UPDATE public.business_gorunners_zone_sales s SET checkout_state='creating'
            WHERE reference=:ref AND account_id=:account AND order_id=:id AND amount_cents=:cents
                AND coalesce(to_jsonb(s)->>'payment_mode','sandbox')=:mode
                AND checkout_state='new' AND received_at IS NULL AND game_status IN ('draft','pending_payment')
            RETURNING reference",{ref:row.reference,account:row.account_id,id:row.order_id,cents:row.amount_cents,mode:row.payment_mode ?: "sandbox"});
        if (!claim.recordCount) return;
        // Claim is committed before contacting the provider. Ambiguous timeouts must never issue a second link.
        try {
            var result=merchant.createPaymentLink(row.reference,row.amount_cents,"Zona patrocinada GoRunners",windowMinutes);
            if (!result.success || !merchant.isCheckoutUrlAllowed(result.paymentLink.url ?: ""))
                throw(type="Zones.Unavailable",message="O provedor não confirmou a criação da cobrança.");
            db("UPDATE public.business_gorunners_zone_sales SET checkout_state='ready',checkout_url=:url
                WHERE reference=:ref AND checkout_state='creating'",{url:result.paymentLink.url,ref:row.reference});
        } catch (any failure) {
            db("UPDATE public.business_gorunners_zone_sales SET checkout_state='review' WHERE reference=:ref AND checkout_state='creating'",{ref:row.reference});
            rethrow;
        }
    }
    // The event only triggers a lookup. The saved sale determines which merchant must confirm the payment.
    public string function reconcile(required struct row) {
        requireInput(val(row.order_id ?: 0)>0,"Crie o pedido antes de consultar o pagamento.");
        if (!listFind("creating,ready,review",row.checkout_state ?: "")) return "IGNORED";
        var payments=paymentClient(row).listOrdersByCode(row.reference);
        if (!payments.success) throw(type="Zones.Unavailable",message="Não foi possível consultar o pagamento.");
        var payment={};
        for (var item in payments.orders) {
            if (compare(item.code,row.reference)!=0) continue;
            if (listFindNoCase("refunded,chargedback,partial_canceled",item.chargeStatus)
                || listFindNoCase("refunded,chargedback,partial_canceled",item.status)
                || (item.status=="paid" && (item.chargeStatus!="paid" || item.chargeCount!=1 || item.currency!="BRL"
                || item.amountCents!=row.amount_cents || item.chargePaidCents!=row.amount_cents || !len(item.paidAt) || !structIsEmpty(payment)))) {
                return paymentReview(row.reference);
            }
            if (item.status=="paid" && item.chargeStatus=="paid") payment=item;
        }
        if (structIsEmpty(payment)) return "IGNORED";
        var paidAtUtc="";
        try {paidAtUtc=createObject("java","java.time.OffsetDateTime").parse(payment.paidAt).toInstant();}
        catch (any invalidPaidAt) {return paymentReview(row.reference);}
        var acknowledged=db("UPDATE public.business_gorunners_zone_sales SET provider_order=:provider,received_at=cast(:paid as timestamptz)
            WHERE reference=:ref AND checkout_state IN ('creating','ready','review')
                AND (provider_order IS NULL OR provider_order=:provider) RETURNING game_status",
            {provider:payment.id,paid:payment.paidAt,ref:row.reference});
        if (!acknowledged.recordCount) return paymentReview(row.reference);
        if (acknowledged.game_status[1]=="active") return "PROCESSED";
        if (acknowledged.game_status[1]=="expired" && (row.provider_order ?: "")==payment.id && (row.checkout_state ?: "")=="ready")
            return "PROCESSED";
        if (!listFind("draft,pending_payment",acknowledged.game_status[1])) return paymentReview(row.reference);
        var deadline=campaignDeadline(row);
        if (!paidAtUtc.isBefore(deadline) || !createObject("java","java.time.Instant").now().isBefore(deadline))
            return paymentReview(row.reference);
        var orderPath="/orders/" & int(row.order_id);
        var confirmed=variables.api.call("GET",orderPath);
        requireInput(matches(row,confirmed),"O GoRunners não confirmou o pedido correspondente ao pagamento.");
        if (!listFind("draft,pending_payment,active",confirmed.status ?: "")) return paymentReview(row.reference);
        if (confirmed.status!="active") {
            confirmed=variables.api.call("POST",orderPath & "/mark-paid",
                {"paid_at":payment.paidAt,"amount_brl":row.amount_cents/100,"external_reference":row.reference});
        }
        requireInput(matches(row,confirmed) && confirmed.status=="active","O jogo ainda não confirmou o pagamento.");
        db("UPDATE public.business_gorunners_zone_sales SET game_status='active'
            WHERE reference=:ref AND game_status IN ('draft','pending_payment')",{ref:row.reference});
        return "PROCESSED";
    }
    private string function paymentReview(required string reference) {
        db("UPDATE public.business_gorunners_zone_sales SET checkout_state='review'
            WHERE reference=:ref AND checkout_state IN ('creating','ready','review')",{ref:arguments.reference});
        return "REVIEW";
    }
    public struct function report(required struct row) {
        requireInput(val(row.order_id ?: 0)>0,"Pedido sem relatório.");
        var report=variables.api.call("GET","/analytics/orders/" & int(row.order_id));
        requireInput(val(report.order_id ?: 0)==row.order_id && isStruct(report.summary ?: ""),"Relatório indisponível.");
        return report.summary;
    }
    public string function paymentEvent(required string ref,string merchantMode="") {
        if (!reFind("^RHGR-[0-9a-f]{32}$",arguments.ref) || !listFind("production,test",arguments.merchantMode)) return "IGNORED";
        var rows=db("SELECT * FROM public.business_gorunners_zone_sales WHERE reference=:ref AND order_id IS NOT NULL",{ref:arguments.ref});
        if (!rows.recordCount) return "IGNORED";
        var row=queryGetRow(rows,1);
        var expected=variables.api.isLivePayment(row) ? "production" : "test";
        if (arguments.merchantMode!=expected || !listFind("creating,ready,review",row.checkout_state ?: "")) return "IGNORED";
        try {
            var result=reconcile(row);
            return result=="IGNORED" ? "FAILED" : result;
        } catch (any unavailable) {
            cflog(file="gorunners_zones",type="warning",text="Falha na conciliação do GoRunners (#unavailable.type#).");
            return "FAILED";
        }
    }
    public void function gameEvent(required struct event) {
        var order=event.data.order;
        var ref=order.external_reference ?: "";
        if (!reFind("^RHGR-[0-9a-f]{32}$",ref) || (order.product ?: "")!="sponsor_zone") return;
        var rows=db("SELECT * FROM public.business_gorunners_zone_sales WHERE reference=:ref",{ref=ref});
        if (!rows.recordCount) return;
        var row=queryGetRow(rows,1);
        if ((!variables.api.allows(row.account_id) && !variables.api.isLivePayment(row)) || !matches(row,order)) return;
        requireInput(listFind("draft,pending_payment,active,expired,cancelled,refunded",order.status)>0,"Estado de pedido inválido.");
        // Creation can arrive before the POST returns. Later/repeated deliveries must not rewind a terminal order.
        db("UPDATE public.business_gorunners_zone_sales SET order_id=:id,sponsor_name=:brand,game_status=:status,
            last_game_event=cast(:stamp as timestamptz),
            activated_at=CASE WHEN :kind='order.activated' THEN coalesce(activated_at,cast(:stamp as timestamptz)) ELSE activated_at END
            WHERE reference=:ref AND (order_id IS NULL OR order_id=:id)
            AND (last_game_event IS NULL OR last_game_event <= cast(:stamp as timestamptz))
            AND coalesce(game_status,'') <> 'closed'
            AND (coalesce(game_status,'') NOT IN ('ending','expiring_checkout') OR :status IN ('expired','cancelled','refunded'))
            AND (coalesce(game_status,'') NOT IN ('cancelling','active','expired','cancelled','refunded') OR :status NOT IN ('pending_payment','draft'))
            AND (coalesce(game_status,'') NOT IN ('expired','cancelled','refunded') OR :status IN ('expired','cancelled','refunded'))",
            {id=order.id,brand=order.sponsor_name,status=order.status,stamp=event.created_at,kind=event.event,ref=ref});
    }
}

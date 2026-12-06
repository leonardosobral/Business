component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.saoPaulo = createObject("java", "java.time.ZoneId").of("America/Sao_Paulo");
        variables.yearMonth = createObject("java", "java.time.YearMonth");
        variables.instant = createObject("java", "java.time.Instant");
        variables.monthFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("MM/yyyy");
        variables.orderDateFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
            .withZone(variables.saoPaulo);
        variables.productNames = {sponsor_zone="Zona patrocinada", naming_right="Direito de nome", user_plan="Plano de atleta",
            sponsored_competition="Competição patrocinada", sponsored_challenge="Desafio patrocinado"};
        variables.sourceNames = {api="API", admin="Admin", app="App", widget="Widget"};
        variables.statusNames = {draft="Rascunho", pending_payment="Aguardando pagamento", active="Ativo",
            expired="Expirado", cancelled="Cancelado", refunded="Estornado"};
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var response = variables.api.call("GET", "/admin/commerce/overview");
            return {
                status="ready",
                activeZones=wholeNumber(response.active_zones),
                activeNamingRights=wholeNumber(response.active_naming_rights),
                activeCampaigns=wholeNumber(response.active_campaigns),
                pendingOrders=wholeNumber(response.pending_orders),
                revenue=revenue(response.revenue_by_month),
                orders=recentOrders(response.last_orders)
            };
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function revenue(required array rows) {
        var current = variables.yearMonth.now(variables.saoPaulo);
        var captured = {};
        for (var row in arguments.rows) {
            var month = variables.yearMonth.parse(row.month);
            requireValid(compare(month.toString(), row.month) EQ 0 && !structKeyExists(captured, row.month));
            captured[row.month] = {
                zones=amount(row.sponsor_zone_brl), namingRights=amount(row.naming_right_brl)
            };
        }

        var result = {months=[], total=0, current=0, previous=0, hasRevenue=false};
        for (var back=11; back GTE 0; back--) {
            var period = current.minusMonths(javaCast("long", back));
            var values = captured[period.toString()] ?: {zones=0, namingRights=0};
            var combined = values.zones + values.namingRights;
            result.total += combined;
            result.hasRevenue = result.hasRevenue || combined GT 0;
            if (back EQ 0) result.current = combined;
            if (back EQ 1) result.previous = combined;
            arrayAppend(result.months, {
                key=period.toString(), label=period.format(variables.monthFormat),
                zones=values.zones, namingRights=values.namingRights, total=combined
            });
        }
        return result;
    }

    private array function recentOrders(required array rows) {
        requireValid(arrayLen(arguments.rows) LTE 10);
        var result = [];
        for (var row in arguments.rows) {
            var id = wholeNumber(row.id);
            var created = variables.instant.parse(row.created_at);
            var sponsor = row.sponsor_name ?: "";
            requireValid(id GT 0 && isSimpleValue(sponsor));
            arrayAppend(result, {
                id=id,
                sponsor=left(trim(sponsor), 160),
                product=variables.productNames[row.product] ?: "Outro produto",
                source=variables.sourceNames[row.source ?: ""] ?: "Outra origem",
                status=variables.statusNames[row.status] ?: "Outra situação",
                total=amount(row.total_brl),
                areaCount=wholeNumber(row.hex_count),
                createdAt=created.toString(),
                createdLabel=variables.orderDateFormat.format(created)
            });
        }
        return result;
    }

    private numeric function amount(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0 && arguments.value LTE 9007199254740991);
        return arguments.value;
    }

    private numeric function wholeNumber(required any value) {
        var number = amount(arguments.value);
        requireValid(fix(number) EQ number);
        return number;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidCommerceOverview", message="Visão comercial inválida.");
    }
}

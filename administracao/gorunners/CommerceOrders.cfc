component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.pageSize = 25;
        variables.lastPage = 10000;
        variables.statuses = [
            {id="draft", label="Rascunho"},
            {id="pending_payment", label="Aguardando pagamento"},
            {id="active", label="Ativo"},
            {id="expired", label="Expirado"},
            {id="cancelled", label="Cancelado"},
            {id="refunded", label="Estornado"}
        ];
        variables.products = [
            {id="sponsor_zone", label="Zona patrocinada"},
            {id="naming_right", label="Naming right"},
            {id="sponsored_competition", label="Competição patrocinada"},
            {id="sponsored_challenge", label="Desafio patrocinado"},
            {id="user_plan", label="Plano de atleta"}
        ];
        variables.statusLabels = optionLabels(variables.statuses);
        variables.productLabels = optionLabels(variables.products);
        variables.sources = {admin="Admin", app="App", api="API", widget="Widget"};
        variables.planLabels = {"Plano Intermediário"="Plano Intermediário", "Plano Avançado"="Plano Avançado", "Plano Elite"="Plano Elite"};
        return this;
    }

    public struct function load(any page="", any statusFilter="", any productFilter="", boolean ownOnly=false, any search="") {
        var result = {
            state="unavailable",
            page=1,
            hasNext=false,
            statusFilter="",
            statusOptions=duplicate(variables.statuses),
            productFilter="",
            productOptions=duplicate(variables.products),
            search="",
            rows=[]
        };
        if (isSimpleValue(arguments.page) && reFind("^[1-9][0-9]{0,4}$", arguments.page)) {
            result.page = min(val(arguments.page), variables.lastPage);
        }
        // Request one extra row because the API returns no total.
        var requestLimit = variables.pageSize+1;
        var offset = (result.page-1)*variables.pageSize;
        // Keep parameter casing on Adobe ColdFusion. The commerce API reads lowercase keys.
        var path = "/orders?scope=" & (arguments.ownOnly ? "mine" : "all") & "&limit=" & requestLimit & "&offset=" & offset;
        if (isSimpleValue(arguments.statusFilter) && structKeyExists(variables.statusLabels, arguments.statusFilter)) {
            result.statusFilter = lCase(arguments.statusFilter);
            path &= "&status=" & encodeForURL(result.statusFilter);
        }
        if (isSimpleValue(arguments.productFilter) && structKeyExists(variables.productLabels, arguments.productFilter)) {
            result.productFilter = lCase(arguments.productFilter);
            path &= "&product=" & encodeForURL(result.productFilter);
        }
        if (isSimpleValue(arguments.search)) {
            result.search=left(trim(arguments.search),100);
            if (len(result.search)) path &= "&q=" & encodeForURL(result.search);
        }
        try {
            if (!variables.api.enabled()) return result;
            var response = variables.api.call("GET", path);
            if (!isArray(response.orders) || arrayLen(response.orders) GT requestLimit) return result;
            var rows = [];
            var formatter = createObject("java","java.time.format.DateTimeFormatter")
                .ofPattern("dd/MM/yyyy").withZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
            for (var index=1; index LTE min(arrayLen(response.orders), variables.pageSize); index++) {
                var row = response.orders[index];
                if (!isStruct(row) || !isInstanceOf(row.id,"java.lang.Number") || row.id LTE 0 || fix(row.id) NEQ row.id
                    || !isInstanceOf(row.total_brl,"java.lang.Number")) return result;
                var product = variables.productLabels[row.product] ?: "Outro produto";
                if (row.product EQ "user_plan") product = variables.planLabels[row.sponsor_name ?: ""] ?: product;
                var paidAt = row.paid_at ?: "";
                var item = {
                    id=row.id,
                    product=product,
                    source=variables.sources[row.source] ?: "Outra origem",
                    status=variables.statusLabels[row.status] ?: "Outra situação",
                    statusCode=structKeyExists(variables.statusLabels, row.status) ? row.status : "",
                    unpaid=isSimpleValue(paidAt) && !len(trim(paidAt)),
                    created=formatDate(formatter, row.created_at),
                    starts=formatDate(formatter, row.starts_at ?: ""),
                    ends=formatDate(formatter, row.ends_at ?: ""),
                    total=row.total_brl
                };
                if (row.product EQ "naming_right") {
                    var namingSponsor=row.sponsor_name ?: "";
                    item.namingSponsor=isSimpleValue(namingSponsor) ? left(trim(namingSponsor),160) : "";
                    item.namedAreas=isNumeric(row.hex_count ?: "") && row.hex_count GTE 0 ? fix(row.hex_count) : 0;
                }
                if (listFind("sponsored_competition,sponsored_challenge", row.product)) {
                    item.paymentEligible = compare(serializeJSON(row.payment_confirmation_eligible ?: false),"true") EQ 0;
                    item.editEligible = compare(serializeJSON(row.campaign_edit_eligible ?: false),"true") EQ 0;
                    if (isStruct(row.campaign ?: "")) {
                        var title = row.campaign.title ?: "";
                        var brand = row.campaign.brand ?: {};
                        var sponsor = isStruct(brand) ? (brand.name ?: "") : "";
                        item.title = isSimpleValue(title) ? left(trim(title), 120) : "";
                        item.sponsor = isSimpleValue(sponsor) ? left(trim(sponsor), 80) : "";
                    }
                }
                arrayAppend(rows, item);
            }
            result.rows = rows;
            result.hasNext = arrayLen(response.orders) GT variables.pageSize && result.page LT variables.lastPage;
            result.state = "ready";
        } catch (any unavailable) {
            return result;
        }
        return result;
    }

    private struct function optionLabels(required array options) {
        var labels = {};
        for (var option in arguments.options) {
            labels[option.id] = option.label;
        }
        return labels;
    }

    private string function formatDate(required any formatter, required string value) {
        if (!len(arguments.value)) return "";
        return arguments.formatter.format(createObject("java","java.time.Instant").parse(arguments.value));
    }
}

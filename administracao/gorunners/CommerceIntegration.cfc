component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {state="unconfigured"};
            if (!variables.api.inventoryReady()) return {state="missing_catalog_scope"};

            var catalog = variables.api.call("GET", "/catalog");
            if (compare(catalog.currency ?: "", "BRL") NEQ 0 || !isArray(catalog.products ?: "")) return {state="unavailable"};
            var result = {
                state="ready",
                version=wholeNumber(catalog.pricing_version),
                quoteMinutes=wholeNumber(catalog.rules.quote_ttl_minutes),
                holdMinutes=wholeNumber(catalog.rules.hold_ttl_minutes),
                paymentModes=paymentModes(catalog.rules.payment_modes),
                products=[]
            };
            for (var row in catalog.products) {
                var minimum = wholeNumber(row.min_days);
                var maximum = wholeNumber(row.max_days);
                if (maximum LT minimum) return {state="unavailable"};
                arrayAppend(result.products, {
                    name=displayText(row.label ?: row.name, 120),
                    description=displayText(row.description ?: "", 450),
                    unit=displayText(row.unit, 40),
                    minDays=minimum,
                    maxDays=maximum,
                    negotiated=compare(serializeJSON(row.requires_override ?: false), "true") EQ 0
                });
            }
            return result;
        } catch (any unavailable) {
            return {state="unavailable"};
        }
    }

    private numeric function wholeNumber(required any value) {
        if (!isInstanceOf(arguments.value, "java.lang.Number") || arguments.value LT 1
            || arguments.value GT 9007199254740991 || fix(arguments.value) NEQ arguments.value) {
            throw(type="GoRunners.InvalidCatalog", message="Número inválido no catálogo.");
        }
        return arguments.value;
    }

    private string function displayText(required any value, required numeric maximum) {
        if (!isSimpleValue(arguments.value)) {
            throw(type="GoRunners.InvalidCatalog", message="Texto inválido no catálogo.");
        }
        return left(trim(arguments.value), arguments.maximum);
    }

    private array function paymentModes(required array modes) {
        var labels = [];
        if (arrayFind(arguments.modes, "external")) arrayAppend(labels, "Pagamento externo");
        if (arrayFind(arguments.modes, "gorunners_checkout")) arrayAppend(labels, "Checkout GoRunners");
        return labels;
    }
}

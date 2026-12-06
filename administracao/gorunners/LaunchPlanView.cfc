component output=false {
    public any function init(required any transport) {
        variables.transport = arguments.transport;
        variables.sectionOrder = ["convites", "roadrunners", "patrocinio", "planos", "email", "checklist"];
        variables.nativeItems = {
            convites="conv_qtd_inicial,conv_validade,conv_streak_dias,conv_limite,conv_beta,conv_fase2",
            roadrunners="rr_link,rr_lgpd,rr_banco",
            patrocinio="pat_formula,pat_provedor,pat_expiracao",
            planos="plan_tiers,plan_provedor,plan_beta,plan_webhook",
            email="email_upgrade,email_prioridade",
            checklist="mkt_numeros,mkt_convidados,mkt_comunicacao_beta,mkt_lgpd,mkt_patrocinio,mkt_fase2,tech_banco,tech_migration,tech_backfill"
        };
        return this;
    }

    public struct function load(required struct actor) {
        if (structIsEmpty(arguments.actor)) return {status="forbidden"};
        try {
            var response = variables.transport.launchPlan(arguments.actor);
            if ((response.status ?: "") EQ "forbidden") return {status="forbidden"};
            if ((response.status ?: "") NEQ "ready") return {status="unavailable"};
            return readPlan(response.data);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function readPlan(required struct data) {
        var totals = readCounts(arguments.data);
        var sum = {total=0, checked=0, criticalPending=0};
        var sections = [];
        requireValid(isArray(arguments.data.sections) && arrayLen(arguments.data.sections) EQ arrayLen(variables.sectionOrder));
        for (var index=1; index LTE arrayLen(variables.sectionOrder); index++) {
            var section = readSection(arguments.data.sections[index], variables.sectionOrder[index]);
            arrayAppend(sections, section);
            sum.total += section.counts.total;
            sum.checked += section.counts.checked;
            sum.criticalPending += section.counts.criticalPending;
        }
        requireValid(sum.total EQ totals.total && sum.checked EQ totals.checked && sum.criticalPending EQ totals.criticalPending);
        return {status="ready", counts=totals, sections=sections};
    }

    private struct function readSection(required struct section, required string key) {
        requireValid(isInstanceOf(arguments.section.key, "java.lang.String") && compare(arguments.section.key, arguments.key) EQ 0);
        var expected = variables.nativeItems[arguments.key];
        var counts = readCounts(arguments.section);
        var custom = readCounts(arguments.section.custom);
        var known = {};
        var items = [];
        var checked = custom.checked;
        var criticalPending = custom.criticalPending;
        requireValid(isArray(arguments.section.items) && arrayLen(arguments.section.items) EQ listLen(expected));
        for (var item in arguments.section.items) {
            requireValid(isInstanceOf(item.key, "java.lang.String") && listFind(expected, item.key) && !structKeyExists(known, item.key)
                && isInstanceOf(item.checked, "java.lang.Boolean") && isInstanceOf(item.critical, "java.lang.Boolean"));
            known[item.key] = true;
            if (item.checked) checked++;
            if (item.critical && !item.checked) criticalPending++;
            arrayAppend(items, {label=textValue(item.label, 300), checked=item.checked, critical=item.critical});
        }
        requireValid(counts.total EQ arrayLen(items) + custom.total && counts.checked EQ checked && counts.criticalPending EQ criticalPending);
        var title = reReplace(textValue(arguments.section.title, 120), "^[0-9]+[.][ ]+", "");
        requireValid(len(title));
        return {key=arguments.key, title=title, counts=counts, custom=custom, items=items};
    }

    private struct function readCounts(required struct data) {
        var counts = {total=countValue(arguments.data.total), checked=countValue(arguments.data.checked),
            criticalPending=countValue(arguments.data.critical_pending)};
        requireValid(counts.checked LTE counts.total && counts.criticalPending LTE counts.total - counts.checked);
        return counts;
    }

    private numeric function countValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991 && fix(arguments.value) EQ arguments.value);
        return arguments.value;
    }

    private string function textValue(required any value, required numeric limit) {
        requireValid(isInstanceOf(arguments.value, "java.lang.String")
            && len(trim(arguments.value)) GT 0 && len(arguments.value) LTE arguments.limit);
        return trim(arguments.value);
    }

    private void function requireValid(required boolean valid) {
        if (!arguments.valid) throw(type="GoRunners.InvalidLaunchPlan");
    }
}

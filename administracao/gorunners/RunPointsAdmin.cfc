component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.day = createObject("java", "java.time.LocalDate");
        variables.shortDate = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM");
        variables.reasons = {
            yield_collect="Rendimento coletado", run="Corrida", revenge="Vingança", mission="Missão", minigame="Minigame",
            streak_roulette="Roleta de RP", streak_bonus="Bônus de sequência", bounty_deposit="Recompensa depositada",
            bounty_win="Recompensa ganha", bounty_refund="Reembolso de recompensa", flag="Bandeira", shop="Loja",
            radar="Radar", reversal="Estorno", admin_adjust="Ajuste administrativo"
        };
        return this;
    }

    public struct function load(any period="") {
        var days = isSimpleValue(arguments.period) && listFind("14,30,90", arguments.period) ? val(arguments.period) : 30;
        var unavailable = {status="unavailable", days=days};
        try {
            if (!variables.api.enabled()) return unavailable;
            var response = variables.api.call("GET", "/admin/game/run-points?days=" & days);
            requireValid(wholeNumber(response.days) EQ days && isArray(response.daily) && arrayLen(response.daily) EQ days
                && isArray(response.by_reason_7d) && isArray(response.shop));
            var result = {
                status="ready", days=days, daily=[], reasons=[], items=[], earned=0, spent=0,
                metrics=[
                    {label="Carteiras", value=wholeNumber(response.totals.wallets)},
                    {label="RP em circulação", value=wholeNumber(response.totals.circulating)},
                    {label="Rendimento a coletar (RP)", value=numberValue(response.totals.pending_yield), decimal=true},
                    {label="Recompensas ativas", value=wholeNumber(response.totals.active_bounties)},
                    {label="Bandeiras ativas", value=wholeNumber(response.totals.active_flags)},
                    {label="Carteiras com divergência", value=wholeNumber(response.totals.mismatches)},
                    {label="Bandeiras denunciadas em análise", value=wholeNumber(response.flags.open)},
                    {label="Bandeiras denunciadas revisadas", value=wholeNumber(response.flags.reviewed)}
                ]
            };
            var previous = "";
            for (var row in response.daily) {
                var datePoint = variables.day.parse(row.day);
                requireValid(compare(row.day, datePoint.toString()) EQ 0);
                if (isObject(previous)) requireValid(previous.plusDays(javaCast("long", 1)).equals(datePoint));
                previous = datePoint;
                var earned = wholeNumber(row.earned);
                var spent = wholeNumber(row.spent);
                result.earned += earned;
                result.spent += spent;
                arrayAppend(result.daily, {date=row.day, label=datePoint.format(variables.shortDate),
                    earned=earned, spent=spent, users=wholeNumber(row.users)});
            }
            for (var reason in response.by_reason_7d) {
                requireValid(reFind("^[a-z0-9_]{1,80}$", reason.reason) GT 0);
                arrayAppend(result.reasons, {label=variables.reasons[reason.reason] ?: replace(reason.reason, "_", " ", "all"),
                    total=wholeNumber(reason.total, true), entries=wholeNumber(reason.entries), users=wholeNumber(reason.users)});
            }
            for (var item in response.shop) {
                arrayAppend(result.items, {code=boundedText(item.id, 120), name=boundedText(item.name, 180),
                    kind=boundedText(item.kind, 80), price=wholeNumber(item.price), owners=wholeNumber(item.owners),
                    active=booleanValue(item.active), requiresPlan=booleanValue(item.requires_plan)});
            }
            return result;
        } catch (any invalidResponse) {
            return unavailable;
        }
    }

    private numeric function numberValue(required any value, boolean signed=false) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && abs(arguments.value) LTE 9007199254740991
            && (arguments.signed || arguments.value GTE 0));
        return arguments.value;
    }

    private numeric function wholeNumber(required any value, boolean signed=false) {
        var units = numberValue(arguments.value, arguments.signed);
        requireValid(fix(units) EQ units);
        return units;
    }

    private string function boundedText(required any value, required numeric maxLength) {
        requireValid(isSimpleValue(arguments.value) && len(trim(arguments.value)) GT 0 && len(arguments.value) LTE arguments.maxLength);
        return trim(arguments.value);
    }

    private boolean function booleanValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Boolean"));
        return arguments.value;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidRunPointsOverview", message="Dados de Run Points inválidos.");
    }
}

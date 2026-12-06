component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.date = createObject("java", "java.time.LocalDate");
        variables.dateLabel = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy");
        variables.fields = [
            {key="pace_min", label="Ritmo mínimo", unit="pace", example="4:30"},
            {key="pace_max", label="Ritmo máximo", unit="pace", example="7:00"},
            {key="dist_min", label="Distância mínima (km)", unit="km", example="5"},
            {key="dist_max", label="Distância máxima (km)", unit="km", example="21,1"},
            {key="time_min", label="Duração mínima (min)", unit="min", example="20"},
            {key="time_max", label="Duração máxima (min)", unit="min", example="90"}
        ];
        variables.sorts = [
            {key="date_desc",label="Mais recentes"}, {key="pace_asc",label="Ritmo mais rápido"},
            {key="pace_desc",label="Ritmo mais lento"}, {key="dist_desc",label="Maior distância"},
            {key="dist_asc",label="Menor distância"}
        ];
        return this;
    }

    public struct function load(required struct filters) {
        var result = {status="invalid", form={}, fields=variables.fields, sorts=variables.sorts,
            warning=false, sort="date_desc", page=1, pageQuery=""};
        var pageText = arguments.filters.pagina ?: "1";
        var sortText = arguments.filters.ordem ?: "date_desc";
        var warningText = arguments.filters.alertas ?: "";
        for (var field in variables.fields) {
            var raw = arguments.filters[field.key] ?: "";
            result.form[field.key] = isSimpleValue(raw) ? left(trim(raw),24) : "";
        }
        if (!isSimpleValue(pageText) || !reFind("^[1-9][0-9]{0,9}$",pageText) || val(pageText) GT 2147483647
            || !isSimpleValue(sortText) || !listFind("date_desc,pace_asc,pace_desc,dist_asc,dist_desc",sortText)
            || !isSimpleValue(warningText) || (len(warningText) && compare(warningText,"1") NEQ 0)) return result;
        result.page = val(pageText);
        result.sort = sortText;
        result.warning = warningText EQ "1";
        var displayQuery = "ordem=" & result.sort;
        var apiQuery = "page=" & pageText & "&sort=" & result.sort;
        if (result.warning) {
            displayQuery &= "&alertas=1";
            apiQuery &= "&has_warnings=1";
        }
        var quantities = {};
        for (var field in variables.fields) {
            var raw = arguments.filters[field.key] ?: "";
            if (!isSimpleValue(raw) || len(raw) GT 24) return result;
            var entered = result.form[field.key];
            if (!len(entered)) continue;
            var normalized = quantity(entered, field.unit);
            if (normalized LT 0) return result;
            quantities[field.key] = normalized;
            displayQuery &= "&" & field.key & "=" & encodeForURL(entered);
            apiQuery &= "&" & field.key & "=" & normalized;
        }
        for (var metric in ["pace","dist","time"]) {
            var minimum = quantities[metric & "_min"] ?: 0;
            var maximum = structKeyExists(quantities,metric & "_max") ? quantities[metric & "_max"] : minimum;
            if (minimum GT maximum) return result;
        }
        result.pageQuery = displayQuery;
        result.status = "unavailable";
        try {
            if (!variables.api.enabled()) return result;
            var response = variables.api.call("GET", "/admin/operations/activities?" & apiQuery);
            var pageCount = wholeNumber(response.pages);
            var total = wholeNumber(response.total);
            requireValid(wholeNumber(response.page) EQ result.page && pageCount EQ ceiling(total/25)
                && arrayLen(response.items) EQ min(25,max(0,total-(result.page-1)*25)));
            var items = [];
            for (var row in response.items) arrayAppend(items, itemView(row));
            result.items = items;
            result.total = total;
            result.pages = pageCount;
            result.status = "ready";
        } catch (any invalidResponse) {
            return result;
        }
        return result;
    }

    private numeric function quantity(required string inputValue, required string unit) {
        if (arguments.unit EQ "pace") {
            if (!reFind("^[0-9]{1,3}(:[0-5][0-9])?$",arguments.inputValue)) return -1;
            return val(listFirst(arguments.inputValue,":"))*60
                + (find(":",arguments.inputValue) ? val(listLast(arguments.inputValue,":")) : 0);
        }
        if (!reFind("^[0-9]{1,5}([.,][0-9]{1,3})?$",arguments.inputValue)) return -1;
        return round(val(replace(arguments.inputValue,",",".")) * (arguments.unit EQ "km" ? 1000 : 60));
    }

    private struct function itemView(required struct raw) {
        var idText = arguments.raw.id;
        requireValid(isSimpleValue(idText) && reFind("^-?[0-9]{1,19}$",idText) GT 0);
        var dayText = arguments.raw.day ?: "";
        var datePoint = len(dayText) ? variables.date.parse(dayText) : "";
        if (len(dayText)) requireValid(compare(dayText,datePoint.toString()) EQ 0);
        var pace = wholeNumber(arguments.raw.pace_sec_per_km);
        var distance = arguments.raw.distance_m;
        requireValid(isInstanceOf(distance,"java.lang.Number") && distance GT 0 && distance LTE 9007199254740991);
        var type = arguments.raw.sport_type;
        requireValid(listFind("Run,TrailRun,unknown",type) GT 0);
        return {id=idText, date=dayText, label=len(dayText) ? datePoint.format(variables.dateLabel) : "—",
            sport=type EQ "Run" ? "Corrida" : (type EQ "TrailRun" ? "Corrida em trilha" : "Não informado"),
            km=distance/1000, seconds=wholeNumber(arguments.raw.moving_sec),
            pace=int(pace/60) & ":" & numberFormat(pace MOD 60,"00"), warnings=wholeNumber(arguments.raw.warning_count)};
    }

    private numeric function wholeNumber(required any numberValue) {
        requireValid(isInstanceOf(arguments.numberValue,"java.lang.Number") && arguments.numberValue GTE 0
            && arguments.numberValue LTE 9007199254740991 && fix(arguments.numberValue) EQ arguments.numberValue);
        return arguments.numberValue;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidActivityOperations", message="Lista de atividades inválida.");
    }
}

component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.calendar = createObject("java", "java.time.LocalDate");
        variables.utc = createObject("java", "java.time.ZoneId").of("UTC");
        variables.dateFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy");
        variables.options = {
            days=[7, 30, 90, 365],
            environments=[
                {id="production", name="Produção"}, {id="staging", name="Homologação"},
                {id="development", name="Desenvolvimento"}, {id="all", name="Todos"}
            ],
            platforms=[
                {id="all", name="Todas"}, {id="web", name="Navegador"}, {id="pwa", name="PWA"},
                {id="capacitor", name="Capacitor"}, {id="webview", name="WebView nativa"},
                {id="ios", name="iOS"}, {id="android", name="Android"}, {id="server", name="Servidor"}
            ],
            services=[
                {id="web_load", name="Cargas GL JS"}, {id="native_mount", name="Aberturas nativas"},
                {id="static_image", name="Imagens estáticas"}, {id="directions", name="Rotas"},
                {id="geocoding", name="Geocodificação"}, {id="local_render", name="Mapas locais"}
            ]
        };
        variables.featureNames = {
            territory_map="Mapa principal", territory_replay="Replay territorial", flyover_preview="AirRun · prévia",
            flyover_export="AirRun · exportação", flyover_auto_export="AirRun · geração automática",
            activity_share="Card de atividade", sales_widget="Widget comercial", admin_hex_picker="Seleção de hexágonos no admin",
            admin_polygon="Desenho de polígonos no admin", admin_zone_preview="Prévia de zona no admin",
            admin_import="Importação no admin", admin_pricing="Simulador de preços no admin",
            monthly_report="Relatório mensal", annual_recap="Retrospectiva anual", territory_video="Vídeo do replay territorial",
            route_builder="Criação de rotas", sales_search="Busca no widget comercial",
            share_location="Compartilhamento de localização", flyover_city="AirRun · geocodificação de cidade",
            hex_boundary="Localização de hexágonos"
        };
        variables.providerNames = {mapbox="Mapbox", natural_earth="Natural Earth"};
        variables.platformNames = {};
        for (var platform in variables.options.platforms) {
            variables.platformNames[platform.id] = platform.name;
        }
        return this;
    }

    public struct function load(any days="30", any environment="production", any platform="all", any service="web_load") {
        var result = {
            status="unavailable",
            filters={days=30, environment="production", platform="all", service="web_load"},
            options=variables.options
        };
        for (var filter in result.filters) {
            if (!isSimpleValue(arguments[filter])) {
                result.status = "invalid";
                return result;
            }
        }
        if (!listFind("7,30,90,365", arguments.days)
            || !listFind("production,staging,development,all", arguments.environment)
            || !listFind("all,web,pwa,capacitor,webview,ios,android,server", arguments.platform)
            || !listFind("web_load,native_mount,static_image,directions,geocoding,local_render", arguments.service)) {
            result.status = "invalid";
            return result;
        }
        result.filters = {days=val(arguments.days), environment=arguments.environment, platform=arguments.platform, service=arguments.service};
        try {
            if (!variables.api.enabled()) return result;
            var response = variables.api.call("GET", "/admin/maps?days=" & result.filters.days & "&environment=" & result.filters.environment);
            result.data = summarize(response, result.filters);
            result.status = "ready";
        } catch (any unavailable) {
            return result;
        }
        return result;
    }

    private struct function summarize(required struct response, required struct filters) {
        var today = variables.calendar.now(variables.utc);
        var oldest = today.minusDays(javaCast("long", arguments.filters.days - 1));
        var lastDay = today.toString();
        var oldestDay = oldest.toString();
        var coverage = arguments.response.firstRecordedAt ?: "";
        var firstDay = "";
        if (len(coverage)) {
            firstDay = createObject("java", "java.time.Instant").parse(coverage).atZone(variables.utc).toLocalDate().toString();
            requireValid(compare(firstDay, lastDay) LTE 0);
        }
        var totals = {};
        var serviceName = "";
        for (var service in variables.options.services) {
            totals[service.id] = 0;
            if (service.id EQ arguments.filters.service) serviceName = service.name;
        }
        requireValid(isArray(arguments.response.rows ?: "") && (len(firstDay) || !arrayLen(arguments.response.rows)));
        var daily = {};
        var grouped = {};
        for (var row in arguments.response.rows) {
            var day = variables.calendar.parse(row.day).toString();
            requireValid(compare(day, row.day) EQ 0 && compare(day, oldestDay) GTE 0
                && compare(day, lastDay) LTE 0 && compare(day, firstDay) GTE 0);
            requireValid(structKeyExists(totals, row.service) && row.platform NEQ "all"
                && structKeyExists(variables.platformNames, row.platform));
            var count = row.total;
            requireValid(isInstanceOf(count, "java.lang.Number") && fix(count) EQ count
                && count GTE 0 && count LTE 2147483647);
            var provider = categoryCode(row.provider);
            var feature = categoryCode(row.feature);
            if (arguments.filters.platform NEQ "all" && row.platform NEQ arguments.filters.platform) continue;
            totals[row.service] += count;
            if (row.service NEQ arguments.filters.service) continue;
            daily[day] = (daily[day] ?: 0) + count;
            var groupKey = provider & "|" & feature & "|" & row.platform;
            if (!structKeyExists(grouped, groupKey)) {
                grouped[groupKey] = {
                    feature=variables.featureNames[feature] ?: feature,
                    provider=variables.providerNames[provider] ?: provider,
                    platform=variables.platformNames[row.platform],
                    count=0
                };
            }
            grouped[groupKey].count += count;
        }
        var breakdown = structValueArray(grouped);
        arraySort(breakdown, function(left, right) {
            if (left.count NEQ right.count) return left.count GT right.count ? -1 : 1;
            return compare(left.feature & left.provider & left.platform, right.feature & right.provider & right.platform);
        });

        var history = [];
        var peak = 1;
        for (var offset=0; offset LT arguments.filters.days; offset++) {
            var date = oldest.plusDays(javaCast("long", offset));
            var iso = date.toString();
            var events = daily[iso] ?: 0;
            arrayAppend(history, {
                iso=iso, label=date.format(variables.dateFormat), count=events,
                covered=len(firstDay) && compare(iso, firstDay) GTE 0
            });
            peak = max(peak, events);
        }
        return {
            firstDay=firstDay,
            firstLabel=len(firstDay) ? variables.calendar.parse(firstDay).format(variables.dateFormat) : "",
            serviceName=serviceName, totals=totals, breakdown=breakdown, history=history, peak=peak
        };
    }

    private string function categoryCode(required any value) {
        requireValid(isSimpleValue(arguments.value) && reFind("^[a-z][a-z0-9_]{0,63}$", arguments.value) GT 0);
        return arguments.value;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidMapUsage", message="Registros de mapas inválidos.");
    }
}

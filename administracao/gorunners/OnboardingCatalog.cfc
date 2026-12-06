component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.mediaTypes = {image="Imagem", video="Vídeo"};
        variables.locales = [
            {id="pt-BR", label="Português"}, {id="en-US", label="Inglês"}, {id="es-ES", label="Espanhol"}
        ];
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var data = variables.api.call("GET", "/admin/operations/onboarding");
            return {status="ready", steps=readSteps(data.steps)};
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function loadPreview(required struct catalog, required struct filters) {
        if (!structKeyExists(arguments.filters, "etapa")) return {status="idle"};
        var id = arguments.filters.etapa;
        var locale = structKeyExists(arguments.filters, "idioma") ? arguments.filters.idioma : "pt-BR";
        if (!isValidId(id) || !isSimpleValue(locale) || !len(localeLabel(locale))) return {status="invalid"};
        var unavailable = {status="unavailable", id=id, locale=locale};
        if (arguments.catalog.status NEQ "ready") return unavailable;

        for (var step in arguments.catalog.steps) {
            if (step.active && compare(step.id, id) EQ 0) {
                return readPreview(id, locale, unavailable);
            }
        }
        return {status="not_found"};
    }

    private struct function readPreview(required string id, required string locale, required struct unavailableResult) {
        try {
            var response = variables.api.call("GET", "/admin/operations/onboarding/" & arguments.id
                & "/preview?locale=" & arguments.locale);
            requireValid(isInstanceOf(response.id, "java.lang.Number") && isValidId(response.id)
                && compare(response.id, arguments.id) EQ 0 && compare(response.locale, arguments.locale) EQ 0
                && isInstanceOf(response.title, "java.lang.String") && len(response.title) LTE 400
                && isInstanceOf(response.content_md, "java.lang.String") && len(response.content_md) LTE 24000
                && isStruct(response.fallback));
            var titleFallback = booleanValue(response.fallback.title);
            var contentFallback = booleanValue(response.fallback.content);
            requireValid(compare(arguments.locale, "pt-BR") NEQ 0 || (!titleFallback && !contentFallback));
            var metadata = stepMetadata(response);
            var hasTitle = len(trim(response.title)) GT 0;

            return {
                status="ready", id=arguments.id, locale=arguments.locale, locales=duplicate(variables.locales),
                title=hasTitle ? response.title : "Sem título", content=response.content_md,
                titleLanguage=titleFallback || !hasTitle ? "pt-BR" : arguments.locale,
                titleFallback=titleFallback, contentFallback=contentFallback,
                media=metadata.media, action=metadata.action
            };
        } catch (any unavailable) {
            return arguments.unavailableResult;
        }
    }

    private array function readSteps(required array rows) {
        var steps = [];
        for (var row in arguments.rows) {
            var title = row.title ?: "";
            requireValid(isSimpleValue(title) && isArray(row.locales ?: ""));
            var metadata = stepMetadata(row);
            var id = row.id ?: "";
            var names = [];
            for (var locale in row.locales) {
                requireValid(isSimpleValue(locale));
                var name = localeLabel(locale);
                requireValid(len(name) GT 0);
                if (!arrayFind(names, name)) arrayAppend(names, name);
            }
            arrayAppend(steps, {
                id=isInstanceOf(id, "java.lang.Number") && isValidId(id) ? numberFormat(id, "0") : "",
                title=len(trim(title)) ? left(trim(title), 400) : "Sem título",
                active=booleanValue(row.is_active),
                action=metadata.action,
                media=metadata.media,
                languages=arrayToList(names, ", ")
            });
        }
        return steps;
    }

    private struct function stepMetadata(required struct step) {
        var media = arguments.step.media_type ?: "";
        var action = arguments.step.action ?: "";
        requireValid(isSimpleValue(media) && isSimpleValue(action));
        return {
            media=booleanValue(arguments.step.has_media) ? (variables.mediaTypes[media] ?: "Mídia cadastrada") : "",
            action=compare(action, "push_permission") EQ 0 ? "Permissão de notificações" : ""
        };
    }

    private boolean function isValidId(required any id) {
        return isSimpleValue(arguments.id) && reFind("^[1-9][0-9]{0,9}$", arguments.id) GT 0
            && val(arguments.id) LTE 2147483647 && compare(numberFormat(val(arguments.id), "0"), arguments.id) EQ 0;
    }

    private string function localeLabel(required string id) {
        for (var locale in variables.locales) {
            if (compare(locale.id, arguments.id) EQ 0) return locale.label;
        }
        return "";
    }

    private boolean function booleanValue(required any value) {
        var token = serializeJSON(arguments.value);
        requireValid(compare(token, "true") EQ 0 || compare(token, "false") EQ 0);
        return compare(token, "true") EQ 0;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidOnboarding", message="Catálogo de onboarding inválido.");
    }
}

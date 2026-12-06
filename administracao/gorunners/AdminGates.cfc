component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.levels = [
            {id="iniciante", name="Iniciante", plan="Grátis"},
            {id="intermediario", name="Intermediário", plan="Legado"},
            {id="avancado", name="Avançado", plan="Legado"},
            {id="elite", name="Elite", plan="GO+"},
            {id="admin", name="Só admin", plan="Equipe"}
        ];
        variables.categoryNames = {map="Mapa", customization="Personalização", quotas="Cotas", clubs="Clubes", general="Geral"};
        variables.featureNames = {
            club_public_visibility="Clube com visibilidade pública", chat_custom_background="Chat: fundo personalizado",
            chat_custom_color="Chat: cor personalizada", custom_avatar_upload="Enviar foto de avatar própria",
            custom_border_color="Cor da borda da área", custom_map_style="Estilo de mapa personalizado",
            custom_zone_color="Cor da área", map_avatar_pins="Avatares no mapa", map_photo_zone="Foto na área",
            rp_shop_exclusive="Loja RP: itens exclusivos GO+", activity_gpx_export="Exportar GPX da atividade",
            flyover="Go AirRun 3D (vídeo da corrida)", flyover_remove_outro="Go AirRun 3D: remover a vinheta final",
            map_context_menu="Menu de contexto do mapa", map_ctx_copy_coords="Mapa: copiar coordenadas",
            map_ctx_share_location="Mapa: compartilhar local", map_gpx_export="Mapa: exportar GPX",
            map_measure_tool="Mapa: régua de distância", map_route_builder="Mapa: criar rota",
            hex_history_depth="Histórico da área (profundidade)", max_clubs_owned="Clubes que pode criar",
            rp_flags_max="RP: bandeiras de pé ao mesmo tempo"
        };
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var response = variables.api.call("GET", "/admin/game/gates");
            var byLevel = baseLevels(response);
            return {
                status="ready",
                levels=byLevel.levels,
                groups=featureGroups(response.features, byLevel.total),
                minLevelEditAvailable=compare(serializeJSON(response.min_level_edit_available ?: false), "true") EQ 0
            };
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public array function levelOptions() {
        return duplicate(variables.levels);
    }

    private struct function baseLevels(required struct response) {
        requireValid(isArray(arguments.response.levels ?: "") && arrayLen(arguments.response.levels) EQ 4
            && isStruct(arguments.response.users_by_level ?: ""));
        var info = duplicate(variables.levels);
        var count = 0;
        for (var index=1; index LTE arrayLen(info); index++) {
            var level = info[index];
            if (level.id EQ "admin") {
                level.users = countValue(arguments.response.admins);
            } else {
                requireValid(compare(level.id, arguments.response.levels[index]) EQ 0);
                level.users = countValue(arguments.response.users_by_level[level.id]);
            }
            count += level.users;
        }
        requireValid(count EQ countValue(arguments.response.total_users));
        return {levels=info, total=count};
    }

    private array function featureGroups(required array rows, required numeric totalUsers) {
        var groups = [];
        var groupIndex = {};
        for (var row in arguments.rows) {
            var key = row.feature_key;
            var category = row.category;
            var minimum = rankOf(row.min_level);
            var withAccess = countValue(row.users_with_access);
            requireValid(isSimpleValue(key) && reFind("^[a-z0-9_]{1,64}$", key) && isSimpleValue(category)
                && len(category) && len(category) LTE 64 && withAccess LTE arguments.totalUsers);
            var description = row.description ?: "";
            requireValid(isSimpleValue(description));
            var label = variables.featureNames[key] ?: trim(description);
            var quota = serializeJSON(row.is_quota);
            requireValid(compare(quota, "true") EQ 0 || compare(quota, "false") EQ 0);
            var isQuota = compare(quota, "true") EQ 0;
            var hasLimit = !isQuota && !isNull(row.numeric_limit);
            var cells = isQuota ? quotaByLevel(row.limits_by_level) : accessByLevel(minimum);
            if (!structKeyExists(groupIndex, category)) {
                groupIndex[category] = arrayLen(groups) + 1;
                arrayAppend(groups, {name=variables.categoryNames[category] ?: category, features=[]});
            }
            arrayAppend(groups[groupIndex[category]].features, {
                key=key, label=len(label) ? left(label, 240) : key, isQuota=isQuota,
                limit=hasLimit ? configuredLimit(row.numeric_limit) : 0, hasLimit=hasLimit,
                canEditMinimum=!isQuota && !hasLimit && reFind("^[a-z][a-z0-9_]{0,63}$", key) GT 0,
                cells=cells, users=withAccess,
                percent=arguments.totalUsers ? round(100 * withAccess / arguments.totalUsers) : 0
            });
        }
        return groups;
    }

    private array function quotaByLevel(required struct limits) {
        var cells = [];
        for (var level in variables.levels) {
            if (level.id EQ "admin") {
                arrayAppend(cells, {type="unlimited"});
                continue;
            }
            requireValid(structKeyExists(arguments.limits, level.id));
            var value = arguments.limits[level.id];
            if (isSimpleValue(value) && compare(value, "unlimited") EQ 0) {
                arrayAppend(cells, {type="unlimited"});
            } else {
                var limit = countValue(value);
                arrayAppend(cells, {type=limit EQ 0 ? "zero" : "quota", count=limit});
            }
        }
        return cells;
    }

    private array function accessByLevel(required numeric minimum) {
        var cells = [];
        for (var index=1; index LTE arrayLen(variables.levels); index++) {
            arrayAppend(cells, {
                type=index LT arguments.minimum ? "blocked" : "allowed",
                minimum=index EQ arguments.minimum
            });
        }
        return cells;
    }

    private numeric function rankOf(required string level) {
        for (var index=1; index LTE arrayLen(variables.levels); index++) {
            if (compare(arguments.level, variables.levels[index].id) EQ 0) return index;
        }
        throw(type="GoRunners.InvalidGates", message="Nível inválido.");
    }

    private numeric function configuredLimit(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && fix(arguments.value) EQ arguments.value
            && abs(arguments.value) LTE 9007199254740991);
        return arguments.value;
    }

    private numeric function countValue(required any value) {
        var amount = configuredLimit(arguments.value);
        requireValid(amount GTE 0);
        return amount;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidGates", message="Matriz de permissões inválida.");
    }
}

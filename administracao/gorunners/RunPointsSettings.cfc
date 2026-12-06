component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        var locale = createObject("java", "java.util.Locale").init("pt", "BR");
        variables.formatter = createObject("java", "java.text.NumberFormat").getNumberInstance(locale);
        variables.formatter.setMaximumFractionDigits(javaCast("int", 16));
        variables.groups = [
            {id="general", label="Geral", fields=[
                {key="rp_enabled", label="Economia Run Points", unit="", toggle=true}
            ]},
            {id="yield", label="Rendimento do território", fields=[
                {key="rp_yield_k", label="Rendimento (k)", unit=""},
                {key="rp_yield_exponent", label="Expoente do rendimento", unit=""},
                {key="rp_yield_window_days", label="Janela do rendimento", unit="dias"},
                {key="rp_yield_count_cap", label="Teto de áreas no rendimento", unit="áreas"},
                {key="rp_yield_cap_hours", label="Horas até o rendimento encher", unit="h"},
                {key="rp_yield_notify_min_rp", label="Saldo mínimo para notificar território cheio", unit="RP"}
            ]},
            {id="running", label="Corrida", fields=[
                {key="rp_run_per_km", label="RP por km corrido", unit="RP"},
                {key="rp_run_max_km", label="Km máximos por corrida", unit="km"},
                {key="rp_run_new_hex", label="RP por área nova", unit="RP"},
                {key="rp_run_new_hex_max", label="Áreas novas máx. por corrida", unit="áreas"},
                {key="rp_run_loop_hex", label="RP por área de polígono", unit="RP"},
                {key="rp_run_loop_hex_max", label="Áreas de polígono máx.", unit="áreas"},
                {key="rp_revenge_hex", label="RP por área retomada", unit="RP"},
                {key="rp_revenge_hex_max", label="Áreas retomadas por corrida", unit="áreas"},
                {key="rp_revenge_window_h", label="Janela de vingança", unit="h"}
            ]},
            {id="missions", label="Missões", fields=[
                {key="rp_mission_reward_habit", label="Missão hábito", unit="RP"},
                {key="rp_mission_reward_social", label="Missão social", unit="RP"},
                {key="rp_mission_reward_run", label="Missão corrida", unit="RP"},
                {key="rp_mission_reward_challenge", label="Missão desafio", unit="RP"},
                {key="rp_missions_require_run", label="Corrida obrigatória para missões", unit="", toggle=true}
            ]},
            {id="minigames", label="Minigames", fields=[
                {key="rp_minigame_enabled", label="Recompensas de minigames", unit="", toggle=true},
                {key="rp_minigame_rp_per_round", label="RP por partida", unit="RP"},
                {key="rp_minigame_rounds_per_day", label="Partidas premiadas por dia", unit="qtd."},
                {key="rp_minigame_daily_cap", label="Teto diário por jogo", unit="RP"}
            ]},
            {id="upgrade", label="Troca por plano", fields=[
                {key="rp_upgrade_enabled", label="Troca por plano ligada", unit="", toggle=true},
                {key="rp_upgrade_price_intermediario", label="Preço do Intermediário", unit="RP"},
                {key="rp_upgrade_price_avancado", label="Preço do Avançado", unit="RP"},
                {key="rp_upgrade_days", label="Duração do plano trocado", unit="dias"},
                {key="rp_upgrade_cooldown_days", label="Intervalo entre trocas", unit="dias"}
            ]},
            {id="bounties", label="Recompensas", fields=[
                {key="rp_bounty_min", label="Depósito mínimo", unit="RP"},
                {key="rp_bounty_max", label="Depósito máximo", unit="RP"},
                {key="rp_bounty_days", label="Validade", unit="dias"},
                {key="rp_bounty_refund_pct", label="Reembolso ao expirar", unit="%"},
                {key="rp_bounty_max_active", label="Ativas por usuário", unit="qtd."}
            ]},
            {id="flags", label="Bandeiras", fields=[
                {key="rp_flag_price", label="Preço base", unit="RP"},
                {key="rp_flag_step", label="Aumento por lance", unit="RP"},
                {key="rp_flag_topple_share_pct", label="Parte de quem perde a bandeira", unit="%"},
                {key="rp_flag_roat_discount_pct", label="Desconto da Lenda Local", unit="%"},
                {key="rp_flag_days", label="Dias sem corrida até cair", unit="dias"},
                {key="rp_flag_warn_days", label="Aviso antes de cair", unit="dias"},
                {key="rp_flag_run_bonus", label="Bônus por bandeira na corrida", unit="RP"},
                {key="rp_flag_run_bonus_max", label="Teto do bônus por corrida", unit="RP"},
                {key="rp_flag_toll", label="Pedágio", unit="RP"},
                {key="rp_flag_toll_cap_flag", label="Teto de pedágio por bandeira ao dia", unit="RP"},
                {key="rp_flag_toll_cap_user", label="Teto de pedágio por dono ao dia", unit="RP"}
            ]},
            {id="radar", label="Radar", fields=[
                {key="rp_radar_price", label="Preço", unit="RP"},
                {key="rp_radar_ring_k", label="Raio", unit="anéis"},
                {key="rp_radar_lookback_h", label="Janela", unit="h"}
            ]}
        ];
        return this;
    }

    public struct function load() {
        var unavailable = {status="unavailable"};
        try {
            if (!variables.api.enabled()) return unavailable;
            var data = variables.api.call("GET", "/admin/game/run-points/settings");
            requireValid(isArray(data.groups) && arrayLen(data.groups) EQ arrayLen(variables.groups));
            var result = {status="ready", groups=[], count=0};
            for (var groupIndex = 1; groupIndex LTE arrayLen(variables.groups); groupIndex++) {
                var group = variables.groups[groupIndex];
                var response = data.groups[groupIndex];
                requireValid(isStruct(response) && compare(response.id, group.id) EQ 0
                    && isArray(response.settings) && arrayLen(response.settings) EQ arrayLen(group.fields));
                var fields = [];
                for (var settingIndex = 1; settingIndex LTE arrayLen(group.fields); settingIndex++) {
                    arrayAppend(fields, readSetting(group.fields[settingIndex], response.settings[settingIndex]));
                }
                arrayAppend(result.groups, {id=group.id, label=group.label, settings=fields});
                result.count += arrayLen(fields);
            }
            return result;
        } catch (any invalidResponse) {
            return unavailable;
        }
    }

    private struct function readSetting(required struct field, required struct setting) {
        requireValid(compare(arguments.field.key, arguments.setting.key) EQ 0
            && listFind("configured,default", arguments.setting.source));
        var value = readNumber(arguments.setting.value);
        var defaultValue = readNumber(arguments.setting.default_value);
        requireValid(compare(arguments.setting.source, "default") NEQ 0 || value EQ defaultValue);
        return {
            key=arguments.field.key,
            label=arguments.field.label,
            unit=arguments.field.unit,
            value=value,
            defaultValue=defaultValue,
            valueLabel=valueLabel(value, arguments.field),
            defaultLabel=valueLabel(defaultValue, arguments.field),
            source=arguments.setting.source
        };
    }

    private numeric function readNumber(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number")
            && createObject("java", "java.lang.Double").isFinite(javaCast("double", arguments.value)));
        return arguments.value;
    }

    private string function valueLabel(required numeric value, required struct field) {
        if (arguments.field.toggle ?: false) {
            if (arguments.value EQ 1) return "Ativado";
            if (arguments.value EQ 0) return "Desativado";
        }
        return variables.formatter.format(javaCast("double", arguments.value))
            & (len(arguments.field.unit) ? " " & arguments.field.unit : "");
    }

    private void function requireValid(required boolean valid) {
        if (!arguments.valid) throw(type="GoRunners.InvalidRunPointsSettings");
    }
}

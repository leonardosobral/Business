component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.instant = createObject("java", "java.time.Instant");
        variables.dateFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        variables.campaignTypes = {wheel_prize="Roleta", quiz="Quiz", memory_game="Jogo da memória"};
        variables.campaignStates = {
            paused={label="Pausada", tone="secondary"}, scheduled={label="Agendada", tone="warning"},
            live={label="No ar", tone="success"}, ended={label="Encerrada", tone="secondary"}
        };
        variables.rewardTypes = {
            invite="Convite", nothing="Sem prêmio", coupon_pct="Cupom percentual", coupon_value="Cupom em reais",
            gift="Brinde", plan_upgrade="Upgrade de plano", runnerhub_points="Pontos RunnerHub"
        };
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var response = variables.api.call("GET", "/admin/commerce/activations");
            return {
                status="ready",
                campaigns=readCampaigns(response.campaigns),
                catalog=readPrizes(response.prizes)
            };
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function loadStats(required any campaignId) {
        var id = validCampaignId(arguments.campaignId);
        if (!len(id)) return {status="invalid"};
        try {
            if (!variables.api.enabled()) return {status="unavailable", id=id};
            var response = variables.api.call("GET", "/admin/commerce/activations/" & id & "/stats");
            var campaign = readCampaign(response.campaign);
            var total = countValue(response.total_spins);
            requireValid(compare(campaign.id, id) EQ 0 && isArray(response.distribution));
            var distribution = readDistribution(response.distribution, total);
            return {status="ready", id=id, campaign=campaign, total=total,
                distribution=distribution, chart=distributionChart(distribution)};
        } catch (GoRunners.ActivationNotFound missing) {
            return {status="not_found", id=id};
        } catch (any unavailable) {
            return {status="unavailable", id=id};
        }
    }

    private array function readCampaigns(required array rows) {
        var campaigns = [];
        for (var row in arguments.rows) {
            var campaign = readCampaign(row);
            campaign.hasCount = !isNull(row.participation_count);
            campaign.participations = campaign.hasCount ? countValue(row.participation_count) : 0;
            arrayAppend(campaigns, campaign);
        }
        return campaigns;
    }

    private struct function readCampaign(required struct row) {
        var starts = variables.instant.parse(arguments.row.starts_at);
        var ends = variables.instant.parse(arguments.row.ends_at);
        var name = displayText(arguments.row.name, 240);
        var status = variables.campaignStates[arguments.row.status ?: ""] ?: {};
        requireValid(len(name) && !structIsEmpty(status) && ends.isAfter(starts));
        return {
            id=validCampaignId(arguments.row.id ?: ""), name=name,
            sponsor=displayText(arguments.row.sponsor_name ?: "", 240),
            type=variables.campaignTypes[arguments.row.kind ?: ""] ?: "Outro tipo",
            status=status.label, tone=status.tone,
            startsAt=starts.toString(), startsLabel=variables.dateFormat.format(starts),
            endsAt=ends.toString(), endsLabel=variables.dateFormat.format(ends)
        };
    }

    private array function readDistribution(required array raw, required numeric total) {
        var rows = [];
        var sum = 0;
        for (var item in arguments.raw) {
            var index = countValue(item.segment_idx);
            var label = item.segment_label;
            var count = countValue(item.count);
            var percentage = item.pct;
            requireValid(index LTE 2147483647 && isInstanceOf(label, "java.lang.String") && count GT 0
                && isInstanceOf(percentage, "java.lang.Number") && percentage GTE 0 && percentage LTE 100);
            sum += count;
            arrayAppend(rows, {segment=index+1, label=len(trim(label)) ? label : "Sem rótulo", count=count, pct=percentage});
        }
        requireValid(sum EQ arguments.total);
        return rows;
    }

    private struct function distributionChart(required array distribution) {
        if (!arrayLen(arguments.distribution)) return {};
        var chartRows = duplicate(arguments.distribution);
        arraySort(chartRows, function(leftRow, rightRow) {
            if (leftRow.count NEQ rightRow.count) return leftRow.count LT rightRow.count ? 1 : -1;
            if (leftRow.segment NEQ rightRow.segment) return leftRow.segment LT rightRow.segment ? -1 : 1;
            return compare(leftRow.label, rightRow.label);
        });
        var chart = {"type":"bar", "indexAxis":"y", "labels":[], "datasets":[{"label":"Participações", "data":[]}]};
        for (var item in arraySlice(chartRows, 1, min(arrayLen(chartRows), 10))) {
            arrayAppend(chart.labels, numberFormat(item.segment, "0") & " · " & left(item.label, 60));
            arrayAppend(chart.datasets[1].data, item.count);
        }
        return chart;
    }

    private string function validCampaignId(required any value) {
        if (!isSimpleValue(arguments.value) || len(arguments.value) NEQ 36) return "";
        var id = lCase(arguments.value);
        return reFind("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", id) ? id : "";
    }

    private struct function readPrizes(required array rows) {
        var catalog = {prizes=[], hasStock=false};
        for (var row in arguments.rows) {
            var name = displayText(row.name, 240);
            var active = serializeJSON(row.active);
            requireValid(len(name) && (compare(active, "true") EQ 0 || compare(active, "false") EQ 0));
            var hasStock = !isNull(row.stock_remaining);
            catalog.hasStock = catalog.hasStock || hasStock;
            arrayAppend(catalog.prizes, {
                name=name,
                sponsor=displayText(row.sponsor_name ?: "", 240),
                type=variables.rewardTypes[row.reward_type ?: ""] ?: "Outro tipo",
                active=compare(active, "true") EQ 0,
                hasStock=hasStock,
                remaining=hasStock ? countValue(row.stock_remaining) : 0
            });
        }
        return catalog;
    }

    private string function displayText(required any value, required numeric maximum) {
        requireValid(isSimpleValue(arguments.value));
        return left(trim(arguments.value), arguments.maximum);
    }

    private numeric function countValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991 && fix(arguments.value) EQ arguments.value);
        return arguments.value;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidActivations", message="Dados de ativações inválidos.");
    }
}

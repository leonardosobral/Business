component output=false {
    public any function init(required any api) {
        variables.api=arguments.api;
        variables.dateFormatter=createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy")
            .withZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
        var brazil=createObject("java","java.util.Locale").forLanguageTag("pt-BR");
        variables.amountFormatter=createObject("java","java.text.NumberFormat").getNumberInstance(brazil);
        variables.amountFormatter.setMaximumFractionDigits(javaCast("int",12));
        variables.states={draft="Rascunho",open="Aberta",closed="Encerrada",awarded="Premiada"};
        variables.units={km="km",hex="áreas",hexes="áreas",areas="áreas",activities="atividades",runs="corridas",seconds="segundos"};
        variables.challengeMetrics={hex_new="Novas áreas",hex_total="Áreas totais",distance_km="Distância",activities="Atividades",hex_visit_list="Áreas-alvo"};
        variables.badges={bronze="Bronze",silver="Prata",gold="Ouro",platinum="Platina"};
        return this;
    }

    public struct function load(required struct query) {
        var section=option(arguments.query.secao ?: "","competicoes,desafios","competicoes");
        var page=1;
        if (isSimpleValue(arguments.query.pagina ?: "") && reFind("^[1-9][0-9]{0,3}$",arguments.query.pagina ?: "")) page=val(arguments.query.pagina);
        var isCompetition=section EQ "competicoes";
        var status=option(arguments.query.situacao ?: "",isCompetition ? "draft,open,closed,awarded" : "published,draft","");
        var scope=isCompetition ? option(arguments.query.escopo ?: "","global,club,all","all") : "";
        var result={status="unavailable", section=section, page=page, selection=status, scope=scope};
        try {
            if (!variables.api.enabled()) return result;
            var target="/admin/game/" & (isCompetition ? "competitions" : "challenges") & "?page=" & page
                & (len(scope) ? "&scope=" & scope : "") & (len(status) ? "&status=" & status : "");
            var payload=variables.api.call("GET",target);
            if (!isArray(payload.rows) || arrayLen(payload.rows) GT 25 || integerValue(payload.page) NEQ page) return result;
            result.total=integerValue(payload.total);
            result.pages=integerValue(payload.pages);
            result.rows=[];
            for (var entry in payload.rows) {
                var item={id=integerValue(entry.id),title=entry.title,starts=dateLabel(entry.starts_at ?: ""),ends=dateLabel(entry.ends_at ?: "")};
                if (!isSimpleValue(item.title) || !len(item.title) || len(item.title) GT 240 || item.id LT 1) return result;
                if (isCompetition) {
                    item.status=option(entry.status ?: "","draft,open,closed,awarded","");
                    item.participants=integerValue(entry.entry_count);
                    item.sponsor=entry.sponsor ?: "";
                    item.club=entry.club_name ?: "";
                    if (!isSimpleValue(item.sponsor) || !isSimpleValue(item.club)) return result;
                } else {
                    item.status=compare(serializeJSON(entry.published ?: false),"true")==0 ? "published" : "draft";
                    item.participants=integerValue(entry.participant_count);
                    item.metric=option(entry.type ?: "","hex_new,hex_total,distance_km,activities,hex_visit_list","");
                    item.period=option(entry.period ?: "","week,month","");
                    item.target=isNull(entry.target) ? "" : nonNegative(entry.target);
                }
                arrayAppend(result.rows,item);
            }
            result.status="ready";
            return result;
        } catch (any unavailable) {
            return {status="unavailable",section=section,page=page,selection=status,scope=scope};
        }
    }

    public struct function detail(required struct query) {
        var section=option(arguments.query.secao ?: "","competicoes,desafios","");
        var idText=isSimpleValue(arguments.query.id ?: "") ? toString(arguments.query.id ?: "") : "";
        if (!len(section) || !reFind("^[1-9][0-9]{0,9}$",idText) || val(idText) GT 2147483647) return {status="invalid"};
        var result={status="unavailable",section=section};
        try {
            if (!variables.api.enabled()) return result;
            var competition=section EQ "competicoes";
            var apiPath="/admin/game/" & (competition ? "competitions" : "challenges") & "/" & idText;
            var payload=variables.api.call("GET",apiPath);
            if (integerValue(payload.id) NEQ val(idText) || !isSimpleValue(payload.title) || !len(trim(payload.title))) return result;
            result.id=idText;
            result.title=left(payload.title,240);
            result.starts=dateLabel(payload.starts_at ?: "");
            result.ends=dateLabel(payload.ends_at ?: "");
            result.fields=competition ? competitionFields(payload) : challengeFields(payload);
            result.status="ready";
        } catch (GoRunners.GameNotFound missing) {
            return {status="not_found",section=section};
        } catch (any invalidResponse) {
            return {status="unavailable",section=section};
        }
        return result;
    }

    public struct function competitionPrizes(required string id, struct actor={}) {
        var result={status="unavailable"};
        if (!reFind("^[1-9][0-9]{0,9}$",arguments.id) || val(arguments.id) GT 2147483647) return {status="not_found"};
        try {
            if (!variables.api.enabled()) return result;
            var response=variables.api.competitionPrizes(arguments.id,arguments.actor);
            if (response.status EQ "not_found" || response.status EQ "forbidden") return {status=response.status};
            if (response.status NEQ "ready" || integerValue(response.data.competition_id) NEQ val(arguments.id)
                || !isArray(response.data.prizes)) return result;
            var prizes=[];
            for (var row in response.data.prizes) {
                var rank=row.rank;
                var photos=integerValue(row.photo_count);
                var description=row.description ?: "";
                if (!isInstanceOf(row.title,"java.lang.String") || !isInstanceOf(description,"java.lang.String")
                    || !isInstanceOf(rank,"java.lang.Number") || rank NEQ int(rank) || rank LT -2147483648 || rank GT 2147483647
                    || !isArray(row.photo_ids) || arrayLen(row.photo_ids) GT photos) return result;
                var photoIds=[];
                for (var photoId in row.photo_ids) {
                    if (!isInstanceOf(photoId,"java.lang.Number") || integerValue(photoId) LT 1 || photoId GT 2147483647
                        || arrayFind(photoIds,photoId)) return result;
                    arrayAppend(photoIds,photoId);
                }
                arrayAppend(prizes,{rank=rank,title=len(trim(row.title)) ? row.title : "Sem título",
                    description=description,photos=photos,photoIds=photoIds});
            }
            return {status="ready",rows=prizes};
        } catch (any invalidResponse) {
            return result;
        }
    }

    private array function competitionFields(required struct payload) {
        var raw=arguments.payload;
        var rules=raw.rules;
        var ranks=raw.results;
        var modes={ranking="Ranking",first_to="Primeiro a atingir a meta"};
        var criteria={total_distance_km="Mais quilômetros percorridos",most_hexes_captured="Mais áreas conquistadas",
            most_activities="Mais corridas importadas",total_moving_time="Maior tempo em movimento",most_connected_areas="Mais áreas conectadas"};
        var unit=variables.units[rules.unit ?: ""] ?: "";
        var details=[
            {label="Situação",value=variables.states[raw.status ?: ""] ?: "—"},
            {label="Abrangência",value=raw.scope EQ "global" ? "Global" : "Clube"},
            {label="Clube",value=shortLabel(raw.club_name ?: "")},
            {label="Marca",value=shortLabel(raw.sponsor ?: "")},
            {label="Critério",value=criteria[rules.type ?: ""] ?: "—"},
            {label="Formato",value=modes[rules.mode ?: ""] ?: "—"},
            {label="Meta",value=optionalAmountLabel(rules,"target",unit)},
            {label="Contar a partir da inscrição",value=booleanLabel(rules.count_from_enrollment)},
            {label="Regulamento",value=booleanLabel(raw.rules_document_present,"Disponível no GoRunners","Sem documento")},
            {label="Inscrições",value=amountLabel(raw.entry_count)},
            {label="Limite de inscrições",value=optionalAmountLabel(raw,"max_entries")},
            {label="Prêmios cadastrados",value=amountLabel(raw.prize_count)},
            {label="Participantes com pontuação",value=amountLabel(ranks.scored_count)},
            {label="Classificados",value=amountLabel(ranks.ranked_count)},
            {label="Atingiram a meta",value=amountLabel(ranks.reached_target_count)},
            {label="Premiados",value=amountLabel(ranks.awarded_count)},
            {label="Maior pontuação",value=optionalAmountLabel(ranks,"best_score",unit)}
        ];
        return details;
    }

    private array function challengeFields(required struct payload) {
        var raw=arguments.payload;
        var phases={scheduled="Agendado",active="Em andamento",ended="Encerrado"};
        var periods={week="Semanal",month="Mensal"};
        var unit=variables.units[raw.unit ?: ""] ?: "";
        var badge=shortLabel(raw.badge_tier ?: "");
        return [
            {label="Publicação",value=booleanLabel(raw.published,"Publicado","Rascunho")},
            {label="Fase",value=phases[raw.phase ?: ""] ?: "—"},
            {label="Critério",value=variables.challengeMetrics[raw.type ?: ""] ?: "—"},
            {label="Recorrência",value=periods[raw.period ?: ""] ?: "—"},
            {label="Meta",value=optionalAmountLabel(raw,"target",unit)},
            {label="Áreas-alvo",value=optionalAmountLabel(raw,"target_area_count")},
            {label="Categoria da medalha",value=variables.badges[badge] ?: badge},
            {label="Participantes",value=amountLabel(raw.participant_count)},
            {label="Concluíram o desafio",value=amountLabel(raw.completed_count)},
            {label="Maior progresso",value=amountLabel(raw.max_progress,unit)}
        ];
    }

    private string function optionalAmountLabel(required struct data, required string field, string unit="") {
        return isNull(arguments.data[arguments.field]) ? "—" : amountLabel(arguments.data[arguments.field],arguments.unit);
    }

    private string function amountLabel(required any raw, string unit="") {
        var amount=nonNegative(arguments.raw);
        return variables.amountFormatter.format(javaCast("double",amount))
            & (len(arguments.unit) ? " " & arguments.unit : "");
    }

    private string function booleanLabel(required any raw, string affirmative="Sim", string negative="Não") {
        var token=serializeJSON(arguments.raw);
        if (compare(token,"true") EQ 0) return arguments.affirmative;
        if (compare(token,"false") EQ 0) return arguments.negative;
        return "—";
    }

    private string function shortLabel(required any raw) {
        return isSimpleValue(arguments.raw) && len(trim(arguments.raw)) ? left(trim(arguments.raw),160) : "—";
    }

    private numeric function nonNegative(required any raw) {
        if (!isInstanceOf(arguments.raw,"java.lang.Number") || arguments.raw LT 0 || arguments.raw GT 9007199254740991) {
            throw(type="GoRunners.InvalidGameCatalog");
        }
        return arguments.raw;
    }

    private string function option(required any value, required string allowed, required string fallback) {
        return isSimpleValue(arguments.value) && listFind(arguments.allowed,arguments.value) ? arguments.value : arguments.fallback;
    }

    private numeric function integerValue(required any raw) {
        if (!isSimpleValue(arguments.raw) || !reFind("^[0-9]{1,16}$",toString(arguments.raw)) || arguments.raw GT 9007199254740991) {
            throw(type="GoRunners.InvalidGameCatalog");
        }
        return val(arguments.raw);
    }

    private string function dateLabel(required any raw) {
        if (!len(arguments.raw)) return "";
        return variables.dateFormatter.format(createObject("java","java.time.Instant").parse(arguments.raw));
    }
}

<cfsetting requesttimeout="120" showdebugoutput="false" enablecfoutputonly="true" />
<cfprocessingdirective pageencoding="utf-8" />
<cfset VARIABLES.focoRequestStart = getTickCount() />

<cfscript>
function focoJsonAbort(required numeric statusCode, required struct payload) {
    var statusText = "OK";
    if (arguments.statusCode EQ 400) statusText = "Bad Request";
    else if (arguments.statusCode EQ 401) statusText = "Unauthorized";
    else if (arguments.statusCode EQ 405) statusText = "Method Not Allowed";
    else if (arguments.statusCode GTE 500) statusText = "Internal Server Error";

    cfheader(statuscode=arguments.statusCode);
    cfcontent(type="application/json; charset=utf-8", reset="true");
    writeOutput(serializeJSON(arguments.payload));
    abort;
}

function focoAuthorizationHeader() {
    var requestData = {};
    if (structKeyExists(CGI, "http_authorization") AND len(trim(CGI.http_authorization))) {
        return trim(CGI.http_authorization);
    }
    requestData = getHttpRequestData(false);
    if (structKeyExists(requestData, "headers") AND isStruct(requestData.headers)
        AND structKeyExists(requestData.headers, "Authorization")) {
        return trim(requestData.headers.Authorization & "");
    }
    return "";
}

function focoBearerToken(required string authorizationHeader) {
    if (reFindNoCase("^Bearer\s+.+$", trim(arguments.authorizationHeader))) {
        return trim(reReplaceNoCase(arguments.authorizationHeader, "^Bearer\s+", "", "one"));
    }
    return "";
}

function focoRequestPayload() {
    var requestData = getHttpRequestData();
    var rawBody = "";
    if (structKeyExists(requestData, "content") AND !isNull(requestData.content)) {
        rawBody = isBinary(requestData.content)
            ? charsetEncode(requestData.content, "utf-8")
            : requestData.content & "";
    }
    return len(trim(rawBody)) ? deserializeJSON(rawBody) : {};
}

function focoBoolean(required any value) {
    if (isBoolean(arguments.value)) return arguments.value;
    return listFindNoCase("true,t,1,yes,on", trim(arguments.value & "")) GT 0;
}

function focoInteger(required any value, numeric fallback=0) {
    var normalized = "";
    try {
        normalized = trim(toString(arguments.value));
    } catch (any conversionError) {
        return arguments.fallback;
    }
    if (!reFind("^[0-9]+([.]0+)?$", normalized)) return arguments.fallback;
    return javaCast("int", val(normalized));
}

function focoHttpCode(required any statusCode) {
    var match = reFind("^[0-9]{3}", trim(arguments.statusCode & ""), 1, true);
    return arrayLen(match.pos) AND match.pos[1] GT 0
        ? val(mid(arguments.statusCode & "", match.pos[1], match.len[1]))
        : 0;
}

function focoNormalize(required any value) {
    var textValue = isNull(arguments.value) ? "" : trim(arguments.value & "");
    var normalizer = createObject("java", "java.text.Normalizer");
    var normalizerForm = createObject("java", "java.text.Normalizer$Form");
    var normalized = normalizer.normalize(textValue, normalizerForm.NFD);
    normalized = reReplace(normalized, "[" & chr(768) & "-" & chr(879) & "]+", "", "all");
    normalized = lCase(reReplace(normalized, "[^a-zA-Z0-9]+", " ", "all"));
    return trim(reReplace(normalized, "\s+", " ", "all"));
}

function focoTokenSimilarity(required string leftText, required string rightText) {
    var leftTokens = {};
    var rightTokens = {};
    var token = "";
    var intersection = 0;
    var unionCount = 0;

    for (token in listToArray(arguments.leftText, " ")) {
        if (len(token)) leftTokens[token] = true;
    }
    for (token in listToArray(arguments.rightText, " ")) {
        if (len(token)) rightTokens[token] = true;
    }
    for (token in leftTokens) {
        unionCount++;
        if (structKeyExists(rightTokens, token)) intersection++;
    }
    for (token in rightTokens) {
        if (!structKeyExists(leftTokens, token)) unionCount++;
    }
    return unionCount GT 0 ? intersection / unionCount : 0;
}

function focoStructValue(required struct source, required string key, any fallback="") {
    if (structKeyExists(arguments.source, arguments.key) AND !isNull(arguments.source[arguments.key])) {
        return arguments.source[arguments.key];
    }
    return arguments.fallback;
}

// Evidence comes from the current provider response and the two event records.
// Region, date and a high score alone cannot establish who owns the photos.
function focoKids(required string title) {
    return reFind("(^| )(kids?|infantil|infantis|criancas|corridinha)( |$)", arguments.title) GT 0;
}

function focoEdition(required string title) {
    var first = listFirst(arguments.title, " ");
    var romans = "i,ii,iii,iv,v,vi,vii,viii,ix,x,xi,xii,xiii,xiv,xv,xvi,xvii,xviii,xix,xx";
    if (reFind("^[1-9][0-9]?$", first)) return val(first);
    return listFind(romans, first);
}

function focoTitleEvidence(required string title, required string city, required struct race) {
    var full = focoNormalize(race.name);
    var shortTitle = focoNormalize(race.shortname);
    var urls = focoNormalize(race.proof);
    var terms = {};
    var token = "";
    var hits = {name=0, proof=0, both=0, total=0, spelling=0, similarity=max(
        focoTokenSimilarity(title, full), focoTokenSimilarity(title, shortTitle))};
    var common = "corrida,corridas,caminhada,caminhadas,circuito,circuitos,corridinha,etapa,edicao,correr,run,race,night,running,series,dos,das,pelo,pela,ano,anos,cidade,com,para,prova,track,field,kids,infantil,maratona,meia,sao,santa,santo";
    for (token in listToArray(title," ")) {
        if (!reFind("^[a-z]{3,}$",token) OR structKeyExists(terms, token)
            OR listFind(city, token, " ") OR listFind(common,token)) continue;
        terms[token]=true;
        hits.total++;
        var named = listFind(full,token," ") OR listFind(shortTitle,token," ");
        // Race pages sometimes join the name and city, or omit spaces before "run".
        var proven = listFind(urls,token," ")
            OR reFind("(^| |[0-9]|corrida|para)" & token & "(run|" & replace(city," ","","all") & ")?( |$)",urls)
            OR (named AND listLen(full," ") GTE 2 AND listFind(urls,replace(full," ","","all")," "));
        // Allow one extra letter in a long word only to corroborate another exact term.
        if (!named AND len(token) GTE 7) {
            for (var word in listToArray(full," ")) {
                if (len(word) NEQ len(token)+1 OR left(word,2) NEQ left(token,2)) continue;
                for (var pos=3;pos LT len(word);pos++) {
                    if (removeChars(word,pos,1) EQ token) { hits.spelling++; break; }
                }
            }
        }
        if (named) hits.name++;
        if (proven) hits.proof++;
        if (named AND proven) hits.both++;
    }
    if (replace(title," ","","all") EQ replace(full," ","","all")) hits.similarity=1;
    return hits;
}

function focoOwnerAction(required struct c, required struct target, required struct owner,
                         required struct context, required numeric threshold, required boolean ownConfirmed) {
    var g = c.competitionId;
    var title = focoNormalize(c.competitionName);
    var city = focoNormalize(c.place);
    var oldTitle = focoNormalize(owner.name);
    var newTitle = focoNormalize(target.name);
    var sameCity = city EQ focoNormalize(owner.city) AND c.uf EQ owner.uf;
    var sameDay = c.competitionDate GTE owner.firstday AND c.competitionDate LTE owner.lastday;
    var old = focoTitleEvidence(title,city,owner);
    var proposed = focoTitleEvidence(title,city,target);
    var ownerYear = reMatch("\b20[0-9]{2}\b",oldTitle);
    var edition = focoEdition(title);
    var distinctEdition = edition AND focoEdition(oldTitle) AND edition NEQ focoEdition(oldTitle);
    var validOwner = owner.active AND !len(owner.dupe) AND sameDay AND sameCity;
    var oldKids = focoKids(oldTitle);
    var newKids = focoKids(newTitle);
    if (!len(title) OR !len(oldTitle) OR !len(owner.city) OR !len(owner.uf)
        OR !owner.eligible OR owner.state EQ "processing") return "review";

    // A general album on a children's race may contain two races. Never transfer by score.
    if ((oldKids AND !newKids) OR (focoKids(title) AND !oldKids)
        OR (owner.separate AND oldKids EQ newKids)) return "review";
    if (validOwner AND (!distinctEdition OR (old.both AND reFind("(^| )" & edition & " corrida ",focoNormalize(owner.proof))))
        AND (!arrayLen(ownerYear) OR ownerYear[1] EQ left(c.competitionDate,4))
        AND (old.similarity GTE 0.60
            OR (old.name GT 0 AND old.name GTE proposed.name)
            OR (old.name GT 0 AND old.spelling AND old.name + old.spelling EQ old.total)
            OR (target.badge EQ g AND owner.badge EQ g AND !old.total
                AND owner.runners GT 0 AND !edition AND listLen(title," ") GTE 2
                AND find(listFirst(title," ") & listGetAt(title,2," "),focoNormalize(owner.proof)))
            OR (old.proof GT 0 AND old.proof GTE proposed.name)
            OR (old.name GT 0 AND owner.runners GT 0 AND owner.runners EQ target.runners)
            OR (old.similarity GTE 0.5 AND old.both AND old.name GT 0)
            OR (old.similarity GTE 0.35 AND target.runners GT 0 AND target.runners EQ owner.runners)
            OR (old.name GTE 2 AND (old.both GTE 2 OR find(" " & oldTitle & " "," " & title & " ")))
            OR (old.name GT 0 AND owner.links[g] EQ "manual_review" AND old.both)
            OR (proposed.name EQ 0 AND ownConfirmed AND !proposed.proof))) {
        return "keep";
    }
    if (structKeyExists(context.unsafe,g) OR owner.separate OR owner.note OR target.manual OR target.note OR len(target.dupe)
        OR !listFind("auto_high_score,legacy_badge",owner.links[g])
        OR !listFind("linked,not_found,review,conflict",owner.state) OR !target.active OR oldKids NEQ newKids
        OR !c.exactDate OR !c.exactPlace OR !c.exactUf OR c.score LT max(80,threshold)
        OR !proposed.name OR (edition AND focoEdition(newTitle) AND edition NEQ focoEdition(newTitle))
        OR !reFind("^[1-9][0-9]*$", g) OR compare(g,toString(focoStructValue(c.data,"id"))) NEQ 0
        OR !len(trim(focoStructValue(c.data,"competition_path")))) return "review";

    var published = left(focoStructValue(c.data,"launch_date"),10);
    if (!isDate(published) OR abs(dateDiff("d",c.competitionDate,published)) GT 1) return "review";

    // A manual choice of a *different* gallery is preserved, including its badge.
    var another = len(owner.matched) AND owner.matched NEQ g AND structKeyExists(owner.links,owner.matched);
    if (owner.manual AND !(another AND owner.links[owner.matched] EQ "manual_review")
        AND !(owner.mode EQ "manual_review_completed" AND owner.matched EQ g
              AND owner.links[g] EQ "auto_high_score" AND owner.otherRejected)) return "review";
    if (structCount(owner.links) GT 1 AND !another) return "review";
    if (len(target.badge) AND target.badge NEQ g AND !structKeyExists(target.links,target.badge)) return "review";
    var alternative = {};
    for (alternative in context.rivals) {
        if (alternative.id NEQ owner.id AND (focoNormalize(alternative.name) EQ title
            OR focoNormalize(alternative.shortname) EQ title
            OR (alternative.runners GT 0 AND alternative.runners NEQ target.runners
                AND focoTokenSimilarity(title,focoNormalize(alternative.name)) GTE 0.65))) return "review";
    }

    // Explicit duplicate, inactive registration, rescheduling, or two distinct races.
    if (owner.dupe EQ target.id AND proposed.similarity GTE 0.75 AND proposed.both) return "move";
    if ((!owner.active OR owner.dupe EQ "duplicado") AND sameDay AND sameCity
        AND proposed.similarity GTE 0.75 AND old.similarity GTE 0.60
        AND target.runners GT 0 AND (proposed.both OR owner.sharedRegistration)) return "move";
    if (len(owner.dupe) OR !owner.active) return "review";
    if (!sameDay AND proposed.similarity GTE 0.50
        AND ((sameCity AND proposed.both AND (!owner.runners OR !old.name OR proposed.name GT old.name))
          OR (another AND proposed.similarity EQ 1 AND (target.runners GT 0 OR target.badge EQ g)))) return "move";
    if (sameDay AND sameCity AND !old.name AND !old.proof AND old.similarity LTE 0.50
        AND proposed.similarity GTE 0.60 AND proposed.name EQ proposed.total
        AND (proposed.both OR (ownConfirmed AND target.runners GT 0))) return "move";
    return "review";
}

function focoFreeMatch(required struct c, required struct context) {
    var t=context.target;
    var title=focoNormalize(c.competitionName);
    var raceName=focoNormalize(t.name);
    var years=reMatch("\b20[0-9]{2}\b",title);
    if (!len(title) OR len(t.dupe) OR focoKids(title) NEQ focoKids(raceName)
        OR (arrayLen(years) AND years[1] NEQ left(c.competitionDate,4))
        OR (focoEdition(title) AND focoEdition(raceName) AND focoEdition(title) NEQ focoEdition(raceName))) return false;
    var evidence=focoTitleEvidence(title,focoNormalize(c.place),t);
    if (evidence.total AND !evidence.name AND !evidence.proof) return false;
    for (var other in context.rivals) {
        if (focoNormalize(other.name) EQ title OR focoNormalize(other.shortname) EQ title) return false;
    }
    return true;
}

function focoPlan(required array candidates, required struct context, required numeric threshold, required boolean autoLink) {
    var t = context.target;
    var plan = {status="review",mode="candidate_review",message="Candidatos para revisão.",
                selected={},links=[],ignored=[],source=0};
    var c = {};
    var g = "";
    var confirmed = {};
    var free = [];
    var uncertain = [];
    var occupied = 0;
    var strongDispute = false;
    var owner = {};
    var action = "";
    var moved = {};
    var seen = 0;
    if (!arrayLen(candidates)) {
        plan.status="not_found";
        plan.mode="none";
        plan.message="Nenhum candidato relevante encontrado na Foco.";
        return plan;
    }
    if (!autoLink) return plan;
    for (c in candidates) {
        g = c.competitionId;
        if (structKeyExists(context.blocked,g)) continue;
        seen++;
        if (structKeyExists(t.links,g) AND c.exactPlace AND c.exactDate AND c.exactUf AND c.score GTE threshold) {
            confirmed[g]=c;
        }
    }
    for (c in candidates) {
        g = c.competitionId;
        if (structKeyExists(context.blocked,g) OR structKeyExists(t.links,g)) continue;
        if (structKeyExists(context.owners,g)) {
            occupied++;
            owner = context.owners[g];
            if (c.score GTE threshold AND c.exactDate AND c.exactUf AND c.exactPlace) strongDispute=true;
            else if (!focoTitleEvidence(focoNormalize(c.competitionName),focoNormalize(c.place),t).name) continue;
            action = focoOwnerAction(c,t,owner,context,threshold,!structIsEmpty(confirmed));
            if (action EQ "keep") continue;
            if (action EQ "move" AND structIsEmpty(moved)) {
                moved=c;
                continue;
            }
            plan.status="conflict";
            plan.mode="competition_conflict";
            plan.message="Galeria " & g & " no evento " & owner.id & ". Conferir o evento " & t.id & " antes de alterar.";
            return plan;
        }
        if (c.score GTE threshold AND c.exactDate AND c.exactUf AND c.exactPlace) {
            if (structKeyExists(context.unsafe,g)) {
                plan.status="conflict";
                plan.mode="competition_conflict";
                plan.message="Galeria " & g & " com referência anterior. Conferir o evento " & t.id & ".";
                return plan;
            }
            if (focoFreeMatch(c,context)) arrayAppend(free,c);
            else arrayAppend(uncertain,c);
        } else arrayAppend(uncertain,c);
    }
    if (structCount(t.links) GT structCount(confirmed) OR (!structIsEmpty(moved) AND arrayLen(free))
        OR (len(t.badge) AND !structKeyExists(t.links,t.badge) AND arrayLen(free)
            AND (arrayLen(free) NEQ 1 OR free[1].competitionId NEQ t.badge))) {
        plan.status="conflict";
        plan.mode="competition_conflict";
        plan.message="Há galerias concorrentes ou vínculo anterior sem confirmação no evento " & t.id & ".";
        return plan;
    }

    if (strongDispute OR !structIsEmpty(confirmed)) {
        for (c in uncertain) {
            var evidence = focoTitleEvidence(focoNormalize(c.competitionName),focoNormalize(c.place),t);
            var sourceEdition=focoEdition(focoNormalize(c.competitionName));
            var targetEdition=focoEdition(focoNormalize(t.name));
            if (evidence.proof OR !evidence.total OR c.score GTE 80 OR (evidence.name AND
                !(sourceEdition AND targetEdition AND sourceEdition NEQ targetEdition AND evidence.name * 2 LTE evidence.total))) {
                plan.ignored=[];
                if (!structIsEmpty(moved)) {
                    plan.status="conflict";
                    plan.mode="competition_conflict";
                    plan.message="Mais de uma galeria plausível para o evento " & t.id & ".";
                }
                return plan;
            }
            arrayAppend(plan.ignored,c.competitionId);
        }
    }
    if (!structIsEmpty(moved)) {
        plan.source=context.owners[moved.competitionId].id;
        plan.selected=moved;
        plan.mode="auto_conflict_verified";
        plan.message="Galeria " & moved.competitionId & " transferida do evento " & plan.source & " para " & t.id & ".";
        arrayAppend(plan.links,moved);
    } else if (arrayLen(free)) {
        plan.links=free;
        plan.selected=free[1];
        plan.mode=arrayLen(free) GT 1 ? "multiple_high_score" : "high_score_unique";
        plan.message=arrayLen(free) & " galeria(s) vinculada(s) automaticamente.";
    } else if (!structIsEmpty(confirmed)) {
        g=structKeyExists(confirmed,t.matched) ? t.matched : t.badge;
        if (!structKeyExists(confirmed,g)) g=structKeyArray(confirmed)[1];
        plan.selected=confirmed[g];
        plan.mode="auto_existing_link";
        plan.message="Vínculo confirmado no evento " & t.id & ".";
    } else if (occupied AND !strongDispute AND !arrayLen(uncertain)) {
        plan.status="not_found";
        plan.mode="none";
        plan.message="Apenas galerias ocupadas de baixa confiança. A busca será repetida.";
        return plan;
    } else if (strongDispute OR !seen) {
        plan.status="dismissed";
        plan.mode=occupied ? "auto_existing_owner" : "previously_rejected";
        plan.message=occupied ? "Galeria já atribuída ao evento compatível." : "Sugestões já rejeitadas.";
        return plan;
    } else return plan;
    plan.status="linked";
    return plan;
}

function focoSyncOwner(required struct params) {
    var updated=queryExecute("UPDATE tb_foco_event_match_state s SET matched_competition_id=v.competition_id,
            matched_competition_name=v.competition_name,match_mode='auto_existing_link',data_atualizacao=now()
        FROM tb_evento_foco_vinculos v JOIN tb_badges b ON b.id_evento=v.id_evento
            AND b.badge='foco' AND b.percurso=0 AND trim(b.valor_badge)=v.competition_id
        WHERE s.id_evento=:src AND v.id_evento=:src AND s.matched_competition_id=:gallery
            AND s.status='linked' AND s.match_mode='manual_review' AND s.review_note IS NULL
            AND v.competition_id=:replacement AND v.status='active' AND v.match_mode='auto_high_score'
        RETURNING s.id_evento",params);
    if(updated.recordCount NEQ 1)throw(type="Foco.ConcurrentChange",message="A segunda galeria foi alterada.");
}

function focoRetireLegacy(required numeric id,required string gallery) {
    var params={dst={value=id,cfsqltype="cf_sql_integer"},gallery={value=gallery,cfsqltype="cf_sql_varchar"}};
    var retired=queryExecute("UPDATE tb_evento_foco_vinculos SET status='unlinked',data_atualizacao=now(),
            review_note='Galeria cancelada ou com vendas encerradas, conforme confirmação pública da Foco.'
        WHERE id_evento=:dst AND competition_id=:gallery AND status='active' AND match_mode='legacy_badge'
          AND reviewed_by IS NULL AND created_by IS NULL AND review_note IS NULL
          AND NOT EXISTS (SELECT 1 FROM tb_evento_foco_vinculos v WHERE v.id_evento=:dst AND v.status='active' AND v.competition_id<>:gallery)
        RETURNING id_evento",params);
    if(retired.recordCount NEQ 1)throw(type="Foco.ConcurrentChange",message="Galeria anterior mudou durante a consulta.");
    var removed=queryExecute("DELETE FROM tb_badges WHERE id_evento=:dst AND badge='foco' AND percurso=0
        AND trim(valor_badge)=:gallery AND NOT EXISTS (SELECT 1 FROM tb_evento_foco_vinculos WHERE id_evento=:dst AND status='active')
        RETURNING id_evento",params);
    if(removed.recordCount NEQ 1)throw(type="Foco.ConcurrentChange",message="Marcador anterior mudou durante a consulta.");
}

// Read the two sides together. The caller locks the galleries and states first on writes.
function focoContext(required numeric id, required array candidates, required numeric attempt) {
    var ids = [];
    var candidate = {};
    for (candidate in candidates) arrayAppend(ids,candidate.competitionId);
    var params = {eventId={value=id,cfsqltype="cf_sql_integer"},
                  galleryIds={value=serializeJSON(ids),cfsqltype="cf_sql_longvarchar"}};
    if (attempt GT 0) {
        queryExecute("SET LOCAL lock_timeout='3s'");
        queryExecute("SELECT pg_advisory_xact_lock(hashtext('foco:' || g))
            FROM (SELECT value AS g FROM jsonb_array_elements_text(CAST(:galleryIds AS jsonb))
                UNION SELECT trim(competition_id) FROM tb_evento_foco_vinculos WHERE id_evento=:eventId AND status='active'
                ORDER BY g) locked",params);
        var claims = queryExecute("SELECT s.id_evento, s.attempts, s.status, s.processing_until > now() AS owned
            FROM tb_foco_event_match_state s JOIN tb_evento_corridas e USING (id_evento)
            WHERE s.id_evento=:eventId OR s.id_evento IN
                (SELECT v.id_evento FROM tb_evento_foco_vinculos v
                 JOIN jsonb_array_elements_text(CAST(:galleryIds AS jsonb)) g ON trim(v.competition_id)=g.value
                 WHERE v.status='active')
            ORDER BY s.id_evento FOR UPDATE OF s FOR SHARE OF e",params);
        var claim = {};
        var acquired = false;
        for (claim in claims) {
            if (claim.id_evento EQ id AND claim.status EQ "processing" AND claim.attempts EQ attempt AND claim.owned) acquired=true;
        }
        if (!acquired) throw(type="Foco.LostClaim",message="Processamento substituído por outra decisão.");
    }
    var ctx = queryExecute("
        WITH galleries AS (SELECT value AS g FROM jsonb_array_elements_text(CAST(:galleryIds AS jsonb))),
        owners AS (
            SELECT g.g, v.id_evento FROM galleries g
            JOIN tb_evento_foco_vinculos v ON trim(v.competition_id)=g.g AND v.status='active'
        ), target AS (SELECT * FROM tb_evento_corridas WHERE id_evento=:eventId),
        parties AS (SELECT id_evento FROM owners UNION SELECT id_evento FROM target),
        details AS (
            SELECT e.id_evento AS id, coalesce(e.nome_evento,'') AS name, coalesce(e.nome_simplificado,'') AS shortname,
                   coalesce(CAST(e.data_ultima_alteracao AS text),'') AS revision,
                   coalesce(e.cidade,'') AS city, coalesce(e.estado,'') AS uf,
                   coalesce(CAST(e.data_inicial AS text),'') AS firstday, coalesce(CAST(e.data_final AS text),'') AS lastday,
                   e.ativo IS TRUE AS active,
                   coalesce(e.pais='BR' AND e.tipo_corrida='rua' AND e.ativo IS NOT NULL
                       AND e.data_inicial IS NOT NULL AND e.data_final IS NOT NULL,false) AS eligible,
                   trim(coalesce(CAST(e.info_duplicado AS text),'')) AS dupe,
                   jsonb_build_array(coalesce(e.url_hotsite,''),coalesce(e.url_inscricao,''),coalesce(e.url_resultado,'')) AS urls,
                   coalesce((SELECT jsonb_object_agg(trim(v.competition_id),
                            coalesce(nullif(v.competition_path,''),v.payload->>'competition_path',v.identification_type))
                        FROM tb_evento_foco_vinculos v WHERE v.id_evento=e.id_evento AND v.status='active'
                            AND v.match_mode='legacy_badge'),'{}') AS paths,
                   coalesce(CAST(s.data_atualizacao AS text),'') AS state_revision,
                   EXISTS (SELECT 1 FROM tb_evento_foco_vinculos v WHERE v.id_evento=e.id_evento
                           AND v.status='unlinked' AND v.match_mode='legacy_badge') AS pastlegacy,
                   EXISTS (SELECT 1 FROM tb_evento_foco_vinculos v
                        WHERE v.id_evento=e.id_evento AND v.competition_id=s.matched_competition_id AND v.status='active'
                        AND v.match_mode='manual_review' AND v.reviewed_by=s.reviewed_by AND v.review_note IS NULL
                        AND s.match_mode='manual_review' AND s.review_note IS NULL) AS cleanmanual,
                   concat_ws(' ',split_part(e.url_inscricao,chr(63),1),split_part(e.url_hotsite,chr(63),1),
                                 split_part(e.url_resultado,chr(63),1)) AS proof,
                   coalesce((SELECT sum(concluintes) FROM tb_resultados_resumo WHERE id_evento=e.id_evento),0) AS runners,
                   coalesce(s.status,'') AS state, coalesce(s.match_mode,'') AS mode, s.reviewed_by IS NOT NULL AS manual,
                   s.review_note IS NOT NULL AS note, coalesce(s.matched_competition_id,'') AS matched,
                   EXISTS (SELECT 1 FROM tb_evento_duplicidade_descartes d
                           WHERE d.id_evento_a=least(e.id_evento,t.id_evento) AND d.id_evento_b=greatest(e.id_evento,t.id_evento)) AS separate,
                   EXISTS (SELECT 1 FROM tb_foco_event_match_candidates c
                           WHERE c.id_evento=e.id_evento AND c.status='ignored' AND c.reviewed_by IS NOT NULL
                             AND c.competition_id<>s.matched_competition_id) AS otherRejected,
                   coalesce(nullif(t.url_inscricao,'') IN (e.url_inscricao,e.url_hotsite)
                         OR nullif(t.url_hotsite,'') IN (e.url_inscricao,e.url_hotsite),false) AS sharedRegistration,
                   coalesce((SELECT trim(b.valor_badge) FROM tb_badges b
                             WHERE b.id_evento=e.id_evento AND b.badge='foco' AND b.percurso=0),'') AS badge,
                   coalesce((SELECT trim(b.complemento_badge) FROM tb_badges b
                             WHERE b.id_evento=e.id_evento AND b.badge='foco' AND b.percurso=0),'') AS badgepath,
                   coalesce((SELECT jsonb_object_agg(trim(v.competition_id),CASE
                               WHEN v.match_mode='manual_review' THEN 'manual_review'
                               WHEN v.reviewed_by IS NOT NULL OR v.created_by IS NOT NULL OR v.review_note IS NOT NULL THEN 'protected'
                               ELSE coalesce(v.match_mode,'') END)
                             FROM tb_evento_foco_vinculos v WHERE v.id_evento=e.id_evento AND v.status='active'),'{}') AS links
            FROM parties p JOIN tb_evento_corridas e USING (id_evento)
            LEFT JOIN tb_foco_event_match_state s USING (id_evento) CROSS JOIN target t
        ), blocked AS (
            SELECT trim(competition_id) AS g FROM tb_foco_event_match_candidates
              WHERE id_evento=:eventId AND status='ignored'
            UNION SELECT trim(competition_id) FROM tb_evento_foco_vinculos
              WHERE id_evento=:eventId AND status='unlinked'
        ), unsafe AS (
            SELECT g.g FROM galleries g JOIN tb_badges b ON b.badge='foco' AND trim(b.valor_badge)=g.g
              LEFT JOIN owners o ON o.g=g.g WHERE b.percurso<>0 OR b.id_evento NOT IN (:eventId,coalesce(o.id_evento,:eventId))
            UNION SELECT g FROM owners GROUP BY g HAVING count(*)>1
        ), rivals AS (
            SELECT e.id_evento AS id,coalesce(e.nome_evento,'') AS name,coalesce(e.nome_simplificado,'') AS shortname,
                coalesce((SELECT sum(concluintes) FROM tb_resultados_resumo WHERE id_evento=e.id_evento),0) AS runners
            FROM tb_evento_corridas e CROSS JOIN target t
            WHERE e.ativo AND e.id_evento<>t.id_evento AND e.estado=t.estado AND lower(e.cidade)=lower(t.cidade)
              AND e.data_inicial<=t.data_final AND e.data_final>=t.data_inicial
              AND coalesce(CAST(e.info_duplicado AS text),'')<>CAST(t.id_evento AS text)
              AND EXISTS (SELECT 1 FROM galleries)
        )
        SELECT CAST(jsonb_build_object(
            'target',(SELECT to_jsonb(d) FROM details d WHERE d.id=:eventId),
            'owners',coalesce((SELECT jsonb_object_agg(o.g,to_jsonb(d)) FROM owners o JOIN details d ON d.id=o.id_evento),'{}'),
            'blocked',coalesce((SELECT jsonb_object_agg(g,true) FROM blocked),'{}'),
            'unsafe',coalesce((SELECT jsonb_object_agg(g,true) FROM unsafe),'{}'),
            'rivals',coalesce((SELECT jsonb_agg(r ORDER BY r.id) FROM rivals r),'[]')
        ) AS text) AS facts",params);
    return deserializeJSON(ctx.facts[1]);
}

// The gallery, both match states and the compatibility badge share one transaction.
// An old link remains auditable and cannot be reactivated by a later job.
function focoAttach(required struct plan, required struct context) {
    var target = context.target;
    var item = {};
    var params = {dst={value=target.id,cfsqltype="cf_sql_integer"},
        src={value=plan.source,cfsqltype="cf_sql_integer"},
        gallery={value="",cfsqltype="cf_sql_varchar"},
        mode=plan.source ? plan.mode : "auto_high_score",
        officialStage={value=focoStructValue(plan,"officialStage",false) ? 1 : 0,cfsqltype="cf_sql_integer"},
        officialManual={value=focoStructValue(plan,"officialManual",false) ? 1 : 0,cfsqltype="cf_sql_integer"}};
    if (plan.source) {
        params.gallery.value=plan.selected.competitionId;
        var old = context.owners[params.gallery.value];
        params.replacement=len(focoStructValue(plan,"replacement")) ? plan.replacement : old.matched;
        var detached=queryExecute("UPDATE tb_evento_foco_vinculos
            SET status='unlinked', data_atualizacao=now(),
                review_note='Galeria Foco transferida automaticamente ao evento ' || CAST(:dst AS text) || '.'
            WHERE id_evento=:src AND competition_id=:gallery AND status='active'
              AND review_note IS NULL AND (
                (match_mode IN ('legacy_badge','auto_high_score') AND reviewed_by IS NULL AND created_by IS NULL
                    AND (match_mode<>'legacy_badge' OR NOT EXISTS (
                        SELECT 1 FROM tb_foco_event_match_state s WHERE s.id_evento=:src
                            AND s.reviewed_by IS NOT NULL AND s.matched_competition_id=:gallery
                            AND (:officialStage<>1 OR s.status<>'linked' OR s.match_mode IS DISTINCT FROM 'manual_review'
                                OR s.review_note IS NOT NULL))))
                OR (:officialManual=1 AND match_mode='manual_review' AND EXISTS (
                    SELECT 1 FROM tb_foco_event_match_state s WHERE s.id_evento=:src
                        AND s.matched_competition_id=:gallery AND s.match_mode='manual_review' AND s.status='linked'
                        AND s.review_note IS NULL AND s.reviewed_by=tb_evento_foco_vinculos.reviewed_by))
              ) RETURNING id_evento",params);
        if (detached.recordCount NEQ 1) throw(type="Foco.ConcurrentChange",message="Vínculo de origem alterado durante a análise.");
        if(len(focoStructValue(plan,"replacement")))focoSyncOwner(params);
        queryExecute("UPDATE tb_badges b SET valor_badge=v.competition_id,
                complemento_badge=v.identification_type,badge_raw=v.payload
            FROM tb_evento_foco_vinculos v
            WHERE b.id_evento=:src AND b.badge='foco' AND b.percurso=0 AND trim(b.valor_badge)=:gallery
              AND v.id_evento=b.id_evento AND v.competition_id=:replacement AND v.status='active'",params);
        queryExecute("DELETE FROM tb_badges WHERE id_evento=:src AND badge='foco' AND percurso=0
            AND trim(valor_badge)=:gallery
            AND NOT EXISTS (SELECT 1 FROM tb_evento_foco_vinculos WHERE id_evento=:src AND status='active')",params);
    }

    for (item in plan.links) {
        params.gallery.value=item.competitionId;
        var inserted=queryExecute("INSERT INTO tb_evento_foco_vinculos
                (id_evento,competition_id,competition_name,competition_date,place,uf,competition_path,
                 identification_type,score,match_mode,status,payload,reviewed_at)
            SELECT c.id_evento,c.competition_id,c.competition_name,c.competition_date,c.place,c.uf,
                   nullif(trim(c.payload->>'competition_path'),''),
                   CASE WHEN c.payload->>'identification_by_face'='1'
                        THEN coalesce(nullif(trim(c.payload->>'competition_path'),''),'numero') ELSE 'numero' END,
                   c.score,:mode,'active',c.payload,now()
            FROM tb_foco_event_match_candidates c
            WHERE c.id_evento=:dst AND c.competition_id=:gallery AND c.status='active'
              AND c.exact_place AND c.exact_date AND c.exact_uf AND c.reviewed_by IS NULL AND c.review_note IS NULL
              AND NOT EXISTS (SELECT 1 FROM tb_evento_foco_vinculos v WHERE v.status='active' AND trim(v.competition_id)=:gallery)
            ON CONFLICT DO NOTHING RETURNING id_evento",params);
        if (inserted.recordCount NEQ 1) throw(type="Foco.ConcurrentChange",message="Galeria alterada durante a análise.");
    }
    if (!arrayLen(plan.links)) return;
    params.gallery.value=plan.selected.competitionId;
    // Only supersede a legacy mirror when its actual link stays active and confirmed.
    params.previousBadge=(plan.source AND !target.manual AND structKeyExists(target.links,target.badge)
        AND target.links[target.badge] EQ "legacy_badge") ? target.badge : "";
    queryExecute("INSERT INTO tb_badges (id_evento,percurso,badge,valor_badge,complemento_badge,badge_raw)
        SELECT id_evento,0,'foco',competition_id,identification_type,payload FROM tb_evento_foco_vinculos
        WHERE id_evento=:dst AND competition_id=:gallery AND status='active'
        ON CONFLICT (id_evento,percurso,badge) DO UPDATE SET
            valor_badge=excluded.valor_badge,complemento_badge=excluded.complemento_badge,badge_raw=excluded.badge_raw
        WHERE trim(tb_badges.valor_badge)=excluded.valor_badge
           OR (length(:previousBadge)>0 AND trim(tb_badges.valor_badge)=:previousBadge)",params);
    if (plan.source) {
        // Leave other active matches, scheduled searches and open alternatives intact.
        var released=queryExecute("UPDATE tb_foco_event_match_state s
            SET matched_competition_id=NULL,matched_competition_name=NULL,
                status=CASE WHEN s.status='conflict' THEN 'pending'
                    WHEN EXISTS (SELECT 1 FROM tb_foco_event_match_candidates c
                    WHERE c.id_evento=:src AND c.status='active' AND c.competition_id<>:gallery
                      AND NOT EXISTS (SELECT 1 FROM tb_evento_foco_vinculos v
                            WHERE v.competition_id=c.competition_id AND v.status='active'))
                    THEN 'review' ELSE 'dismissed' END,
                match_mode='auto_wrong_gallery',data_atualizacao=now(),last_error=NULL,next_attempt_at=NULL
            WHERE s.id_evento=:src AND s.status IN ('linked','review','conflict')
              AND (s.matched_competition_id IS NULL OR s.matched_competition_id=:gallery)
              AND NOT EXISTS (SELECT 1 FROM tb_evento_foco_vinculos WHERE id_evento=:src AND status='active')
            RETURNING s.id_evento",params);
        if(params.officialStage.value AND released.recordCount NEQ 1)
            throw(type="Foco.ConcurrentChange",message="Etapa de origem alterada durante a transferência.");
    }
}
</cfscript>

<cffunction name="focoFetchCompetitions" access="private" returntype="array" output="false">
    <cfargument name="targetDate" type="string" required="true" />
    <cfargument name="targetUf" type="string" required="true" />
    <cfargument name="sport" type="string" required="true" />
    <cfargument name="authorization" type="string" required="true" />
    <cfargument name="pageSize" type="numeric" required="true" />

    <cfset var allCompetitions = [] />
    <cfset var currentPage = 1 />
    <cfset var totalPages = 1 />
    <cfset var httpResult = {} />
    <cfset var httpCode = 0 />
    <cfset var payload = {} />
    <cfset var competition = {} />

    <cfloop condition="currentPage LTE totalPages">
        <cfhttp url="https://www.focomarket.com.br/competition-api/competitions" result="httpResult" method="get" timeout="30" throwonerror="false">
            <cfhttpparam type="url" name="date" value="#arguments.targetDate#" />
            <cfhttpparam type="url" name="uf" value="#arguments.targetUf#" />
            <cfhttpparam type="url" name="place" value="" />
            <cfhttpparam type="url" name="name" value="" />
            <cfhttpparam type="url" name="sport" value="#arguments.sport#" />
            <cfhttpparam type="url" name="page" value="#currentPage#" />
            <cfhttpparam type="url" name="pageSize" value="#arguments.pageSize#" />
            <cfhttpparam type="header" name="Authorization" value="Bearer #arguments.authorization#" />
            <cfhttpparam type="header" name="Accept" value="application/json" />
        </cfhttp>

        <cfset httpCode = focoHttpCode(httpResult.statusCode) />
        <cfif httpCode LT 200 OR httpCode GTE 300>
            <cfthrow type="Foco.Upstream" message="A API da Foco retornou HTTP #httpCode#." errorcode="#httpCode#" />
        </cfif>

        <cfset payload = deserializeJSON(httpResult.fileContent) />
        <cfif !isStruct(payload) OR !structKeyExists(payload, "competitions") OR !isArray(payload.competitions)>
            <cfthrow type="Foco.Upstream" message="A API da Foco retornou uma estrutura inesperada." />
        </cfif>

        <cfloop array="#payload.competitions#" index="competition">
            <cfset arrayAppend(allCompetitions, competition) />
        </cfloop>

        <cfif structKeyExists(payload, "pagination") AND isStruct(payload.pagination)
            AND structKeyExists(payload.pagination, "totalPages")>
            <cfset totalPages = max(1, focoInteger(payload.pagination.totalPages, 1)) />
            <cfif totalPages GT 20>
                <cfthrow type="Foco.Upstream" message="A API da Foco retornou mais de 20 paginas para uma unica data e UF; refine o lote antes de continuar." />
            </cfif>
        <cfelse>
            <cfset totalPages = currentPage />
        </cfif>
        <cfset currentPage++ />
    </cfloop>

    <cfreturn allCompetitions />
</cffunction>

<cfset focoJobLocalConfig = {} />
<cfset VARIABLES.focoBusinessLocalConfig = {} />
<cfset VARIABLES.businessLocalConfigPath = expandPath("/config/business.local.cfm") />
<cfif fileExists(VARIABLES.businessLocalConfigPath)>
    <cfinclude template="../../../config/business.local.cfm" />
</cfif>
<cfif isDefined("businessLocalConfig") AND isStruct(businessLocalConfig)>
    <cfset VARIABLES.focoBusinessLocalConfig = businessLocalConfig />
<cfelseif structKeyExists(VARIABLES, "businessLocalConfig") AND isStruct(VARIABLES.businessLocalConfig)>
    <cfset VARIABLES.focoBusinessLocalConfig = VARIABLES.businessLocalConfig />
</cfif>
<cfif isStruct(VARIABLES.focoBusinessLocalConfig)>
    <cfset focoJobLocalConfig.apiToken = structKeyExists(VARIABLES.focoBusinessLocalConfig, "focoApiToken")
        ? trim(VARIABLES.focoBusinessLocalConfig.focoApiToken & "")
        : "" />
    <cfset focoJobLocalConfig.jobToken = (
        structKeyExists(VARIABLES.focoBusinessLocalConfig, "cronSecrets")
        AND isStruct(VARIABLES.focoBusinessLocalConfig.cronSecrets)
        AND structKeyExists(VARIABLES.focoBusinessLocalConfig.cronSecrets, "business_foco_eventos")
    ) ? trim(VARIABLES.focoBusinessLocalConfig.cronSecrets.business_foco_eventos & "") : "" />
    <cfif !len(focoJobLocalConfig.jobToken)
        AND structKeyExists(VARIABLES.focoBusinessLocalConfig, "cronSecrets")
        AND isStruct(VARIABLES.focoBusinessLocalConfig.cronSecrets)
        AND structKeyExists(VARIABLES.focoBusinessLocalConfig.cronSecrets, "runnerhub_foco_eventos")>
        <cfset focoJobLocalConfig.jobToken = trim(VARIABLES.focoBusinessLocalConfig.cronSecrets.runnerhub_foco_eventos & "") />
    </cfif>
</cfif>

<cfif uCase(trim(CGI.request_method & "")) NEQ "POST">
    <cfheader name="Allow" value="POST" />
    <cfset focoJsonAbort(405, {success=false, status="method_not_allowed", message="Use POST com corpo JSON."}) />
</cfif>

<cfif !isStruct(focoJobLocalConfig)
    OR !structKeyExists(focoJobLocalConfig, "jobToken")
    OR !structKeyExists(focoJobLocalConfig, "apiToken")
    OR !len(trim(focoJobLocalConfig.jobToken & ""))
    OR !len(trim(focoJobLocalConfig.apiToken & ""))>
    <cfset VARIABLES.focoMissingConfig = [] />
    <cfif !structKeyExists(focoJobLocalConfig, "apiToken") OR !len(trim(focoJobLocalConfig.apiToken & ""))>
        <cfset arrayAppend(VARIABLES.focoMissingConfig, "focoApiToken") />
    </cfif>
    <cfif !structKeyExists(focoJobLocalConfig, "jobToken") OR !len(trim(focoJobLocalConfig.jobToken & ""))>
        <cfset arrayAppend(VARIABLES.focoMissingConfig, "cronSecrets.business_foco_eventos") />
    </cfif>
    <cfset focoJsonAbort(500, {
        success=false,
        status="configuration_error",
        message="Configuracao ausente em config/business.local.cfm: " & arrayToList(VARIABLES.focoMissingConfig, ", ") & ".",
        config_file_found=fileExists(VARIABLES.businessLocalConfigPath)
    }) />
</cfif>

<cfset VARIABLES.receivedToken = focoBearerToken(focoAuthorizationHeader()) />
<cfif !len(VARIABLES.receivedToken)
    OR hash(VARIABLES.receivedToken, "SHA-256") NEQ hash(trim(focoJobLocalConfig.jobToken & ""), "SHA-256")>
    <cfset focoJsonAbort(401, {success=false, status="unauthorized", message="Token invalido ou ausente."}) />
</cfif>

<cftry>
    <cfset VARIABLES.payload = focoRequestPayload() />
    <cfcatch type="any">
        <cfset focoJsonAbort(400, {success=false, status="invalid_json", message="O corpo da requisicao nao contem JSON valido."}) />
    </cfcatch>
</cftry>

<cfif !isStruct(VARIABLES.payload)>
    <cfset focoJsonAbort(400, {success=false, status="validation_error", message="O corpo JSON deve ser um objeto."}) />
</cfif>

<cfset VARIABLES.limit = structKeyExists(VARIABLES.payload, "limit") ? focoInteger(VARIABLES.payload.limit, 5) : 5 />
<cfset VARIABLES.eventId = structKeyExists(VARIABLES.payload, "eventId") ? focoInteger(VARIABLES.payload.eventId, 0) : 0 />
<cfset VARIABLES.pageSize = structKeyExists(VARIABLES.payload, "pageSize") ? focoInteger(VARIABLES.payload.pageSize, 50) : 50 />
<cfset VARIABLES.dryRun = structKeyExists(VARIABLES.payload, "dryRun") ? focoBoolean(VARIABLES.payload.dryRun) : true />
<cfset VARIABLES.autoLink = structKeyExists(VARIABLES.payload, "autoLink") ? focoBoolean(VARIABLES.payload.autoLink) : true />
<!--- A rota exclusiva nunca pode iniciar uma segunda busca mesmo se o corpo for alterado. --->
<cfset VARIABLES.publicAuditOnly = structKeyExists(URL,"publicAuditOnly")
    OR (structKeyExists(VARIABLES.payload, "publicAuditOnly") AND focoBoolean(VARIABLES.payload.publicAuditOnly)) />
<cfset VARIABLES.fromDate = structKeyExists(VARIABLES.payload, "fromDate") ? trim(VARIABLES.payload.fromDate & "") : "2023-01-01" />
<cfset VARIABLES.minReviewScore = structKeyExists(VARIABLES.payload, "minReviewScore") ? focoInteger(VARIABLES.payload.minReviewScore, 60) : 60 />
<cfset VARIABLES.autoLinkScore = structKeyExists(VARIABLES.payload, "autoLinkScore") ? focoInteger(VARIABLES.payload.autoLinkScore, 85) : 85 />

<cfif VARIABLES.publicAuditOnly AND structKeyExists(VARIABLES.payload,"eventId") AND VARIABLES.eventId LTE 0>
    <cfset focoJsonAbort(400, {success=false, status="validation_error", message="Informe uma prova valida ou omita eventId para verificar o lote."}) />
</cfif>
<cfif VARIABLES.limit LT 1
    OR VARIABLES.limit GT 20
    OR VARIABLES.pageSize LT 1
    OR VARIABLES.pageSize GT 100
    OR VARIABLES.minReviewScore LT 1
    OR VARIABLES.minReviewScore GT 100
    OR VARIABLES.autoLinkScore LT VARIABLES.minReviewScore
    OR VARIABLES.autoLinkScore GT 100
    OR !isDate(VARIABLES.fromDate)>
    <cfset focoJsonAbort(400, {success=false, status="validation_error", message="limit deve estar entre 1 e 20, pageSize entre 1 e 100, minReviewScore entre 1 e 100, autoLinkScore entre minReviewScore e 100 e fromDate deve ser uma data valida."}) />
</cfif>

<cfquery name="qFocoTables">
    SELECT count(*) AS total
    FROM information_schema.tables
    WHERE table_schema = 'public'
      AND table_name IN ('tb_foco_event_match_state', 'tb_foco_event_match_candidates', 'tb_evento_foco_vinculos')
</cfquery>
<cfif !qFocoTables.recordcount OR val(qFocoTables.total) NEQ 3>
    <cfset focoJsonAbort(500, {success=false, status="schema_required", message="Aplique foco_match_schema.sql antes de executar o vinculador."}) />
</cfif>
<cfquery name="qFocoCandidateColumns">
    SELECT count(*) AS total
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'tb_foco_event_match_candidates'
      AND column_name IN ('status', 'reviewed_by', 'reviewed_at', 'review_note')
</cfquery>
<cfif !qFocoCandidateColumns.recordcount OR val(qFocoCandidateColumns.total) NEQ 4>
    <cfset focoJsonAbort(500, {success=false, status="schema_required", message="Reaplique foco_match_schema.sql para adicionar status e auditoria dos candidatos."}) />
</cfif>

<cfquery name="qFocoEvents">
    SELECT evt.id_evento, evt.nome_evento, evt.nome_simplificado,
           evt.cidade, evt.estado, evt.data_inicial, evt.data_final,
           coalesce(CAST(evt.data_ultima_alteracao AS text),'') AS revision
    FROM tb_evento_corridas evt
    LEFT JOIN tb_foco_event_match_state mst ON mst.id_evento = evt.id_evento
    WHERE evt.pais = 'BR'
      AND evt.ativo = true
      AND evt.tipo_corrida = 'rua'
      AND length(trim(coalesce(evt.cidade, ''))) > 0
      AND length(trim(coalesce(evt.estado, ''))) > 0
    <cfif VARIABLES.publicAuditOnly>
      AND 1 = 0
    </cfif>
    <cfif VARIABLES.eventId GT 0>
      AND evt.id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.eventId#" />
    <cfelse>
      AND evt.data_final >= <cfqueryparam cfsqltype="cf_sql_date" value="#VARIABLES.fromDate#" />
      AND (
          mst.id_evento IS NULL
          OR (
              (mst.status IN ('pending', 'not_found', 'error')
               OR (mst.status='conflict' AND mst.match_mode='official_wait_photos' AND mst.next_attempt_at IS NOT NULL
                   AND mst.reviewed_by IS NULL AND mst.review_note IS NULL)
               OR (mst.status = 'processing' AND mst.processing_until < now()))
              AND coalesce(mst.next_attempt_at, now()) <= now()
              AND coalesce(mst.processing_until, now() - interval '1 second') < now()
          )
      )
    </cfif>
    -- Intercale erros vencidos e novas buscas sem deixar uma fila bloquear a outra.
    ORDER BY CASE WHEN mst.status IN ('error', 'not_found') THEN 1 ELSE 0 END,
             row_number() OVER (
                 PARTITION BY coalesce(mst.status, 'pending')
                 ORDER BY mst.next_attempt_at NULLS FIRST, evt.data_final DESC, evt.id_evento
             ),
             mst.next_attempt_at NULLS FIRST, evt.data_final DESC, evt.id_evento
    LIMIT <cfqueryparam cfsqltype="cf_sql_integer" value="#VARIABLES.limit#" />
</cfquery>

<cfinclude template="official-fetch.cfm" />
<cfinclude template="official-review.cfm" />
<cfset VARIABLES.officialPool={cache={},remaining=16,used=0,spent=0,photoRemaining=22,photoSpent=0,started=getTickCount()} />
<cfset VARIABLES.response = {
    api_version = "2026-12-23.1",
    official_requests = 0,
    official_verified = 0,
    official_decisions = 0,
    official_retries = 0,
    retired = 0,
    success = true,
    status = VARIABLES.dryRun ? "dry_run" : "ok",
    message = "Processamento concluido.",
    dry_run = VARIABLES.dryRun,
    selected = qFocoEvents.recordcount,
    min_review_score = VARIABLES.minReviewScore,
    auto_link_score = VARIABLES.autoLinkScore,
    processed = 0,
    linked = 0,
    review = 0,
    not_found = 0,
    conflicts = 0,
    dismissed = 0,
    confirmed = 0,
    transferred = 0,
    skipped = 0,
    errors = 0,
    results = []
} />

<cfloop query="qFocoEvents">
    <cfset VARIABLES.eventResult = {
        event_id = qFocoEvents.id_evento,
        event_name = qFocoEvents.nome_evento,
        status = "pending",
        candidates = 0,
        exact_matches = 0,
        high_confidence_matches = 0,
        competition_id = "",
        competition_name = "",
        message = ""
    } />
    <cfset VARIABLES.claimed = VARIABLES.dryRun />

    <cfif !VARIABLES.dryRun>
        <cfquery name="qFocoClaim">
            INSERT INTO tb_foco_event_match_state
                (id_evento, status, attempts, processing_until, data_atualizacao)
            VALUES (
                <cfqueryparam cfsqltype="cf_sql_integer" value="#qFocoEvents.id_evento#" />,
                'processing', 1, now() + interval '5 minutes', now()
            )
            ON CONFLICT (id_evento)
            DO UPDATE SET
                status = 'processing',
                attempts = tb_foco_event_match_state.attempts + 1,
                processing_until = now() + interval '5 minutes',
                last_error = NULL,
                data_atualizacao = now()
            WHERE coalesce(tb_foco_event_match_state.processing_until, now() - interval '1 second') < now()
              AND (tb_foco_event_match_state.reviewed_by IS NULL
                   OR tb_foco_event_match_state.status IN ('pending','error','not_found','processing'))
              AND coalesce(tb_foco_event_match_state.match_mode,'') <> 'manual_dismissed'
            <cfif VARIABLES.eventId LTE 0>
              AND (tb_foco_event_match_state.status IN ('pending', 'not_found', 'error')
                   OR (tb_foco_event_match_state.status='conflict' AND tb_foco_event_match_state.match_mode='official_wait_photos'
                       AND tb_foco_event_match_state.next_attempt_at IS NOT NULL AND tb_foco_event_match_state.review_note IS NULL)
                   OR (tb_foco_event_match_state.status = 'processing' AND tb_foco_event_match_state.processing_until < now()))
              AND coalesce(tb_foco_event_match_state.next_attempt_at, now()) <= now()
            </cfif>
            RETURNING id_evento, attempts
        </cfquery>
        <cfset VARIABLES.claimed = qFocoClaim.recordcount GT 0 />
    </cfif>

    <cfif !VARIABLES.claimed>
        <cfset VARIABLES.eventResult.status = "skipped" />
        <cfset VARIABLES.eventResult.message = "Evento em processamento ou já revisado manualmente." />
        <cfset VARIABLES.response.skipped++ />
        <cfset arrayAppend(VARIABLES.response.results, VARIABLES.eventResult) />
        <cfcontinue />
    </cfif>

    <cftry>
        <cfset VARIABLES.eventNameNormalized = focoNormalize(qFocoEvents.nome_evento) />
        <cfset VARIABLES.simplifiedNameValue = isNull(qFocoEvents.nome_simplificado) ? "" : trim(qFocoEvents.nome_simplificado & "") />
        <cfset VARIABLES.simplifiedNameNormalized = len(VARIABLES.simplifiedNameValue) ? focoNormalize(VARIABLES.simplifiedNameValue) : "" />
        <cfset VARIABLES.eventPlaceNormalized = focoNormalize(qFocoEvents.cidade) />
        <cfset VARIABLES.eventUfNormalized = uCase(trim(qFocoEvents.estado & "")) />
        <cfset VARIABLES.searchDates = [] />
        <cfif dateCompare(qFocoEvents.data_inicial, qFocoEvents.data_final) NEQ 0>
            <cfset arrayAppend(VARIABLES.searchDates, dateFormat(qFocoEvents.data_inicial, "yyyy-mm-dd")) />
        </cfif>
        <cfset arrayAppend(VARIABLES.searchDates, dateFormat(qFocoEvents.data_final, "yyyy-mm-dd")) />
        <cfset VARIABLES.rawCandidates = [] />
        <cfset VARIABLES.seenCompetitionIds = {} />

        <cfloop array="#VARIABLES.searchDates#" index="VARIABLES.searchDate">
            <cfset VARIABLES.dateCandidates = focoFetchCompetitions(
                VARIABLES.searchDate,
                VARIABLES.eventUfNormalized,
                "Corrida de Rua",
                focoJobLocalConfig.apiToken,
                VARIABLES.pageSize
            ) />
            <cfloop array="#VARIABLES.dateCandidates#" index="VARIABLES.rawCandidate">
                <cfset VARIABLES.competitionId = trim(focoStructValue(VARIABLES.rawCandidate, "id", "") & "") />
                <cfif len(VARIABLES.competitionId) AND !structKeyExists(VARIABLES.seenCompetitionIds, VARIABLES.competitionId)>
                    <cfset VARIABLES.seenCompetitionIds[VARIABLES.competitionId] = true />
                    <cfset arrayAppend(VARIABLES.rawCandidates, VARIABLES.rawCandidate) />
                </cfif>
            </cfloop>
        </cfloop>

        <cfset VARIABLES.relevantCandidates = [] />
        <cfset VARIABLES.exactMatches = [] />
        <cfset VARIABLES.highConfidenceMatches = [] />

        <cfloop array="#VARIABLES.rawCandidates#" index="VARIABLES.candidate">
            <cfset VARIABLES.candidateName = trim(focoStructValue(VARIABLES.candidate, "competition_name", "") & "") />
            <cfset VARIABLES.candidatePlace = trim(focoStructValue(VARIABLES.candidate, "place", "") & "") />
            <cfset VARIABLES.candidateUf = uCase(trim(focoStructValue(VARIABLES.candidate, "UF", "") & "")) />
            <cfset VARIABLES.candidateDateRaw = trim(focoStructValue(VARIABLES.candidate, "date", "") & "") />
            <cfset VARIABLES.candidateNameNormalized = focoNormalize(VARIABLES.candidateName) />
            <cfset VARIABLES.candidatePlaceNormalized = focoNormalize(VARIABLES.candidatePlace) />
            <cfset VARIABLES.exactName = VARIABLES.candidateNameNormalized EQ VARIABLES.eventNameNormalized
                OR (len(VARIABLES.simplifiedNameNormalized) AND VARIABLES.candidateNameNormalized EQ VARIABLES.simplifiedNameNormalized) />
            <cfset VARIABLES.exactPlace = VARIABLES.candidatePlaceNormalized EQ VARIABLES.eventPlaceNormalized />
            <cfset VARIABLES.exactUf = VARIABLES.candidateUf EQ VARIABLES.eventUfNormalized />
            <cfset VARIABLES.exactDate = isDate(VARIABLES.candidateDateRaw)
                AND parseDateTime(VARIABLES.candidateDateRaw) GTE qFocoEvents.data_inicial
                AND parseDateTime(VARIABLES.candidateDateRaw) LTE qFocoEvents.data_final />
            <cfset VARIABLES.nameSimilarity = max(
                focoTokenSimilarity(VARIABLES.candidateNameNormalized, VARIABLES.eventNameNormalized),
                len(VARIABLES.simplifiedNameNormalized)
                    ? focoTokenSimilarity(VARIABLES.candidateNameNormalized, VARIABLES.simplifiedNameNormalized)
                    : 0
            ) />
            <cfset VARIABLES.score = (VARIABLES.exactDate ? 30 : 0)
                + (VARIABLES.exactUf ? 15 : 0)
                + (VARIABLES.exactPlace ? 20 : 0)
                + (VARIABLES.exactName ? 35 : VARIABLES.nameSimilarity * 35) />

            <cfif VARIABLES.exactPlace AND VARIABLES.score GTE VARIABLES.minReviewScore>
                <cfset VARIABLES.candidateEvaluation = {
                    data = VARIABLES.candidate,
                    competitionId = trim(focoStructValue(VARIABLES.candidate, "id", "") & ""),
                    competitionName = VARIABLES.candidateName,
                    competitionDate = VARIABLES.candidateDateRaw,
                    place = VARIABLES.candidatePlace,
                    uf = VARIABLES.candidateUf,
                    exactName = VARIABLES.exactName,
                    exactPlace = VARIABLES.exactPlace,
                    exactUf = VARIABLES.exactUf,
                    exactDate = VARIABLES.exactDate,
                    score = VARIABLES.score
                } />
                <cfset arrayAppend(VARIABLES.relevantCandidates, VARIABLES.candidateEvaluation) />
                <cfif VARIABLES.score GTE VARIABLES.autoLinkScore
                    AND VARIABLES.exactDate
                    AND VARIABLES.exactUf>
                    <cfset arrayAppend(VARIABLES.highConfidenceMatches, VARIABLES.candidateEvaluation) />
                </cfif>
                <cfif VARIABLES.exactName AND VARIABLES.exactPlace AND VARIABLES.exactUf AND VARIABLES.exactDate>
                    <cfset arrayAppend(VARIABLES.exactMatches, VARIABLES.candidateEvaluation) />
                </cfif>
            </cfif>
        </cfloop>

        <cfset VARIABLES.eventResult.candidates = arrayLen(VARIABLES.relevantCandidates) />
        <cfset VARIABLES.eventResult.exact_matches = arrayLen(VARIABLES.exactMatches) />
        <cfset VARIABLES.eventResult.high_confidence_matches = arrayLen(VARIABLES.highConfidenceMatches) />

        <!--- External I/O must finish before acquiring any row or advisory locks. --->
        <cfset VARIABLES.officialStudy={} />
        <cfif VARIABLES.autoLink AND arrayLen(VARIABLES.highConfidenceMatches)>
            <cfset VARIABLES.previewFacts=focoContext(qFocoEvents.id_evento,VARIABLES.relevantCandidates,0) />
            <cfset VARIABLES.previewPlan=focoPlan(VARIABLES.relevantCandidates,VARIABLES.previewFacts,VARIABLES.autoLinkScore,true) />
            <cfset VARIABLES.officialStudy=focoOfficialCollect(VARIABLES.relevantCandidates,VARIABLES.previewFacts,
                VARIABLES.previewPlan,true,VARIABLES.officialPool) />
        </cfif>
        <cftransaction>
            <cfset VARIABLES.focoFacts = focoContext(qFocoEvents.id_evento, VARIABLES.relevantCandidates,
                VARIABLES.dryRun ? 0 : qFocoClaim.attempts[1]) />
            <cfif !VARIABLES.focoFacts.target.active OR !VARIABLES.focoFacts.target.eligible
                OR compare(VARIABLES.focoFacts.target.revision,qFocoEvents.revision) NEQ 0>
                <cfthrow type="Foco.ConcurrentChange" message="Cadastro do evento alterado durante a busca." />
            </cfif>
            <cfset VARIABLES.plan = focoOfficialPlan(VARIABLES.relevantCandidates, VARIABLES.focoFacts, VARIABLES.autoLinkScore,
                VARIABLES.autoLink, VARIABLES.officialStudy) />
            <cfif !structIsEmpty(VARIABLES.officialStudy)>
                <cfset VARIABLES.eventResult.official_target=focoStructValue(VARIABLES.officialStudy.target,"host") />
                <cfset VARIABLES.eventResult.official_owner=focoStructValue(VARIABLES.officialStudy.owner,"host") />
                <cfset VARIABLES.additionalProof=focoStructValue(VARIABLES.officialStudy,"extra",{}) />
                <cfset VARIABLES.eventResult.official_additional=focoStructValue(VARIABLES.additionalProof,"host") />
                <cfset VARIABLES.eventResult.official_rule=focoStructValue(VARIABLES.additionalProof,"rule") />
                <cfif !VARIABLES.eventId>
                    <cfset VARIABLES.plan=focoResearchRetry(VARIABLES.plan,VARIABLES.focoFacts,VARIABLES.officialStudy) />
                </cfif>
            </cfif>
            <cfset VARIABLES.eventResult.retired_id=focoStructValue(VARIABLES.plan,"retire") />
            <cfset VARIABLES.eventResult.status = VARIABLES.plan.status />
            <cfset VARIABLES.eventResult.message = VARIABLES.plan.message />
            <cfset VARIABLES.eventResult.match_mode = VARIABLES.plan.mode />
            <cfif !structIsEmpty(VARIABLES.plan.selected)>
                <cfset VARIABLES.eventResult.competition_id = VARIABLES.plan.selected.competitionId />
                <cfset VARIABLES.eventResult.competition_name = VARIABLES.plan.selected.competitionName />
            </cfif>
            <cfif !VARIABLES.dryRun>
                <cfquery>
                    DELETE FROM tb_foco_event_match_candidates
                    WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#qFocoEvents.id_evento#" />
                      AND status = 'active' AND reviewed_by IS NULL AND review_note IS NULL
                </cfquery>
                <cfloop array="#VARIABLES.relevantCandidates#" index="VARIABLES.evaluatedCandidate">
                    <cfif structKeyExists(VARIABLES.focoFacts.blocked,VARIABLES.evaluatedCandidate.competitionId)>
                        <cfcontinue />
                    </cfif>
                    <cfquery>
                        INSERT INTO tb_foco_event_match_candidates
                            (id_evento, competition_id, competition_name, competition_date,
                             place, uf, score, exact_name, exact_date, exact_place,
                             exact_uf, status, payload, last_seen_at)
                        VALUES (
                            <cfqueryparam cfsqltype="cf_sql_integer" value="#qFocoEvents.id_evento#" />,
                            <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.evaluatedCandidate.competitionId#" />,
                            <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.evaluatedCandidate.competitionName#" null="#!len(VARIABLES.evaluatedCandidate.competitionName)#" />,
                            <cfqueryparam cfsqltype="cf_sql_date" value="#VARIABLES.evaluatedCandidate.competitionDate#" null="#!isDate(VARIABLES.evaluatedCandidate.competitionDate)#" />,
                            <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.evaluatedCandidate.place#" null="#!len(VARIABLES.evaluatedCandidate.place)#" />,
                            <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.evaluatedCandidate.uf#" null="#!len(VARIABLES.evaluatedCandidate.uf)#" />,
                            <cfqueryparam cfsqltype="cf_sql_decimal" scale="2" value="#VARIABLES.evaluatedCandidate.score#" />,
                            <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.evaluatedCandidate.exactName#" />,
                            <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.evaluatedCandidate.exactDate#" />,
                            <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.evaluatedCandidate.exactPlace#" />,
                            <cfqueryparam cfsqltype="cf_sql_bit" value="#VARIABLES.evaluatedCandidate.exactUf#" />,
                            'active',
                            CAST(<cfqueryparam cfsqltype="cf_sql_longvarchar" value="#serializeJSON(VARIABLES.evaluatedCandidate.data)#" /> AS jsonb),
                            now()
                        )
                        ON CONFLICT (id_evento, competition_id)
                        DO UPDATE SET
                            competition_name = excluded.competition_name,
                            competition_date = excluded.competition_date,
                            place = excluded.place,
                            uf = excluded.uf,
                            score = excluded.score,
                            exact_name = excluded.exact_name,
                            exact_date = excluded.exact_date,
                            exact_place = excluded.exact_place,
                            exact_uf = excluded.exact_uf,
                            payload = excluded.payload,
                            last_seen_at = now()
                        WHERE tb_foco_event_match_candidates.status = 'active'
                          AND tb_foco_event_match_candidates.reviewed_by IS NULL AND tb_foco_event_match_candidates.review_note IS NULL
                    </cfquery>
                </cfloop>

                <cfloop array="#VARIABLES.plan.ignored#" index="VARIABLES.ignoredId">
                    <cfquery>
                        UPDATE tb_foco_event_match_candidates
                        SET status='ignored', reviewed_at=now(), review_note='A galeria identifica outra prova.'
                        WHERE id_evento=<cfqueryparam cfsqltype="cf_sql_integer" value="#qFocoEvents.id_evento#" />
                          AND competition_id=<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.ignoredId#" />
                          AND status='active' AND reviewed_by IS NULL AND review_note IS NULL
                    </cfquery>
                </cfloop>
                <cfif len(VARIABLES.eventResult.retired_id)>
                    <cfset focoRetireLegacy(qFocoEvents.id_evento,VARIABLES.eventResult.retired_id) />
                </cfif>
                <cfset focoAttach(VARIABLES.plan, VARIABLES.focoFacts) />
                <cfquery name="qFocoFinished">
                    UPDATE tb_foco_event_match_state
                    SET status = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.plan.status#" />,
                        candidate_count = (SELECT count(*) FROM tb_foco_event_match_candidates c
                            WHERE c.id_evento=tb_foco_event_match_state.id_evento AND c.status='active'),
                        matched_competition_id = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.eventResult.competition_id#" null="#!len(VARIABLES.eventResult.competition_id)#" />,
                        matched_competition_name = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.eventResult.competition_name#" null="#!len(VARIABLES.eventResult.competition_name)#" />,
                        match_mode = <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.plan.mode#" />,
                        last_checked_at = now(),
                        next_attempt_at = <cfif VARIABLES.plan.mode EQ "official_wait_photos">
                            CAST(<cfqueryparam cfsqltype="cf_sql_date" value="#qFocoEvents.data_final#" /> AS timestamp) + interval '1 day 12 hours'
                        <cfelseif VARIABLES.plan.status EQ "not_found">now() + interval '24 hours'<cfelse>NULL</cfif>,
                        processing_until = NULL,
                        last_error = NULL,
                        data_atualizacao = now()
                    WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#qFocoEvents.id_evento#" />
                      AND status = 'processing' AND attempts = <cfqueryparam cfsqltype="cf_sql_integer" value="#qFocoClaim.attempts[1]#" />
                    RETURNING id_evento
                </cfquery>
                <cfif qFocoFinished.recordCount NEQ 1>
                    <cfthrow type="Foco.LostClaim" message="Processamento substituído por outra decisão." />
                </cfif>
            </cfif>
        </cftransaction>

        <cfif len(focoStructValue(VARIABLES.eventResult,"official_target")) OR len(focoStructValue(VARIABLES.eventResult,"official_owner"))
            OR len(focoStructValue(VARIABLES.eventResult,"official_additional"))>
            <cfset VARIABLES.response.official_verified++ />
        </cfif>
        <cfif left(VARIABLES.plan.mode,14) EQ "auto_official_"><cfset VARIABLES.response.official_decisions++ /></cfif>
        <cfif VARIABLES.plan.mode EQ "official_retry"><cfset VARIABLES.response.official_retries++ /></cfif>
        <cfif len(VARIABLES.eventResult.retired_id)><cfset VARIABLES.response.retired++ /></cfif>
        <cfif VARIABLES.plan.source GT 0><cfset VARIABLES.response.transferred++ /></cfif>
        <cfif VARIABLES.plan.mode EQ "auto_existing_link"><cfset VARIABLES.response.confirmed++ /></cfif>
        <cfif VARIABLES.plan.status EQ "dismissed"><cfset VARIABLES.response.dismissed++ />
        <cfelseif VARIABLES.plan.status EQ "linked"><cfset VARIABLES.response.linked++ />
        <cfelseif VARIABLES.plan.status EQ "review"><cfset VARIABLES.response.review++ />
        <cfelseif VARIABLES.plan.status EQ "not_found"><cfset VARIABLES.response.not_found++ />
        <cfelseif VARIABLES.plan.status EQ "conflict">
            <cfset VARIABLES.response.conflicts++ />
            <cfif VARIABLES.response.conflicts EQ 1>
                <cfset VARIABLES.firstConflictMessage = VARIABLES.plan.message />
            </cfif>
        </cfif>
        <cfset VARIABLES.response.processed++ />

        <cfcatch type="Foco.LostClaim">
            <cfset VARIABLES.eventResult.status = "skipped" />
            <cfset VARIABLES.eventResult.message = cfcatch.message />
            <cfset VARIABLES.response.skipped++ />
        </cfcatch>
        <cfcatch type="any">
            <cfset VARIABLES.eventResult.competition_id = "" />
            <cfset VARIABLES.eventResult.competition_name = "" />
            <cfset VARIABLES.eventResult.match_mode = "" />
            <cfset VARIABLES.eventResult.status = "error" />
            <cfset VARIABLES.eventResult.message = cfcatch.message />
            <cfset VARIABLES.response.errors++ />
            <cfset VARIABLES.response.status = "partial" />
            <cfif !VARIABLES.dryRun>
                <cfquery>
                    UPDATE tb_foco_event_match_state
                    SET status = 'error',
                        last_checked_at = now(),
                        next_attempt_at = now() + interval '30 minutes',
                        processing_until = NULL,
                        last_error = <cfqueryparam cfsqltype="cf_sql_longvarchar" value="#left(cfcatch.message, 2000)#" />,
                        data_atualizacao = now()
                    WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#qFocoEvents.id_evento#" />
                      AND status = 'processing' AND attempts = <cfqueryparam cfsqltype="cf_sql_integer" value="#qFocoClaim.attempts[1]#" />
                </cfquery>
            </cfif>
        </cfcatch>
    </cftry>

    <cfset arrayAppend(VARIABLES.response.results, VARIABLES.eventResult) />
</cfloop>

<cfif qFocoEvents.recordcount EQ 0>
    <cfset VARIABLES.response.status = "idle" />
    <cfset VARIABLES.response.message = "Nenhum evento elegivel para processar." />
<cfelseif VARIABLES.response.errors GT 0>
    <cfset VARIABLES.response.message = "Processamento concluido com erros parciais." />
</cfif>
<!--- O histórico compactado conserva a mensagem geral e os contadores. --->
<cfset VARIABLES.response.official_requests=VARIABLES.officialPool.used />
<cfif VARIABLES.response.official_retries>
    <cfset VARIABLES.response.message &= " Pesquisas reagendadas: #VARIABLES.response.official_retries#." />
</cfif>
<cfif VARIABLES.officialPool.used OR VARIABLES.response.official_decisions>
    <cfset VARIABLES.response.message &= " Consultas externas: #VARIABLES.officialPool.used#. Eventos com fonte confirmada: #VARIABLES.response.official_verified#. Decisões adicionais: #VARIABLES.response.official_decisions#. Galerias encerradas: #VARIABLES.response.retired#." />
</cfif>
<cfif VARIABLES.response.transferred + VARIABLES.response.confirmed + VARIABLES.response.dismissed GT 0>
    <cfset VARIABLES.response.message &= " Transferências: #VARIABLES.response.transferred#. Vínculos confirmados: #VARIABLES.response.confirmed#. Sugestões descartadas: #VARIABLES.response.dismissed#." />
</cfif>
<cfif VARIABLES.response.conflicts GT 0>
    <cfset VARIABLES.response.message &= " " & VARIABLES.firstConflictMessage />
</cfif>

<!--- Independent of the candidate queue, including idle runs. Keep a summary in the compact cron history. --->
<cftry>
    <cfinclude template="public-page.cfm" />
    <cfinclude template="public-audit.cfm" />
    <cfscript>
        VARIABLES.audit = focoPublicRun(VARIABLES.eventId,VARIABLES.publicAuditOnly ? VARIABLES.limit : 12,
            !VARIABLES.dryRun AND VARIABLES.autoLink,VARIABLES.focoRequestStart);
        VARIABLES.response.public_audit = VARIABLES.audit;
        if (VARIABLES.response.status=="idle" && VARIABLES.audit.checked) {
            VARIABLES.response.status=VARIABLES.dryRun ? "dry_run" : "ok";
            VARIABLES.response.message="Auditoria de fotos concluída.";
        }
        if (VARIABLES.audit.errors || VARIABLES.audit.retry || VARIABLES.audit.review) VARIABLES.response.status="partial";
        VARIABLES.response.message &= " Botão de fotos. Páginas verificadas: #VARIABLES.audit.checked#. Corretas: #VARIABLES.audit.ok#. Ocultas pela regra: #VARIABLES.audit.hidden#. Correções confirmadas: #VARIABLES.audit.repaired#. Nova tentativa: #VARIABLES.audit.retry#. Revisão: #VARIABLES.audit.review#.";
        if (arrayLen(VARIABLES.audit.samples)) VARIABLES.response.message &= " Provas: " & arrayToList(VARIABLES.audit.samples,", ") & ".";
        if (VARIABLES.audit.requests) VARIABLES.response.message &= " Tempo médio no portal de #VARIABLES.audit.average_ms# ms por requisição.";
        if (VARIABLES.audit.deferred) VARIABLES.response.message &= " Pausa por #VARIABLES.audit.stop_reason#.";
    </cfscript>
    <cfcatch type="any">
        <cfset VARIABLES.response.status = "partial" />
        <cfset VARIABLES.response.public_audit = {errors=1,status="unavailable"} />
        <cfset VARIABLES.response.message &= " Auditoria de fotos indisponível. Verifique o estado da fila." />
    </cfcatch>
</cftry>

<cfcontent type="application/json; charset=utf-8" reset="true" />
<cfoutput>#serializeJSON(VARIABLES.response)#</cfoutput>

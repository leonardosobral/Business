<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<cfscript>
// Opening the tab starts with the original priority list. A partial filter link
// constrains only the dimensions it specifies, e.g. si_desafios=sem&si_go=sem.
function userManagerStravaFilters(required struct source) {
    var options = {
        desafios="todos,sem,com", go="todos,sem,com", atividade="todos,sem90,sem6,com90,com6",
        cadastro="todos,antigo,recente", vinculo="todos,regular"
    };
    var priority = {desafios="sem",go="sem",atividade="sem6",cadastro="antigo",vinculo="regular"};
    var result = {};
    var custom = false;
    for (var key in options) {
        var field = "si_" & key;
        result[key] = "todos";
        if (structKeyExists(arguments.source,field)) {
            var choice = lcase(trim(arguments.source[field] & ""));
            if (!listFind(options[key],choice)) throw(type="Strava.InvalidFilter",message="Filtro inválido.");
            result[key] = choice;
            custom = true;
        }
    }
    if (!custom) result = priority;
    result.busca = structKeyExists(arguments.source,"si_busca") ? left(trim(arguments.source.si_busca & ""),120) : "";
    return result;
}

// On POST the filters come from the signed view that was reviewed. Reapply
// them under the account lock, including the search across all pages.
query function userManagerStravaInactive(numeric targetId=0,struct filters={},numeric requestedPage=1) {
    var selection = structIsEmpty(arguments.filters) ? userManagerStravaFilters({}) : arguments.filters;
    var params = {pageNumber={value=arguments.requestedPage,cfsqltype="cf_sql_integer"}};
    for (var key in selection) {
        params[key] = {value=selection[key],cfsqltype="cf_sql_varchar"};
    }
    var target = "";
    var requireEligible = "";
    if (arguments.targetId GT 0) {
        target = " AND usr.id = :targetId";
        requireEligible = " AND eligible";
        params.targetId = {value=arguments.targetId,cfsqltype="cf_sql_integer"};
    }
    // Probe the existing (activity_date, athlete_id) index in two disjoint
    // ranges. Include webhook records without activity_date via start_date.
    return queryExecute("WITH calendar AS (
            SELECT CAST(now() AT TIME ZONE 'America/Sao_Paulo' AS date) AS today
        ), bounds AS (
            SELECT today, CAST(today - interval '6 months' AS date) AS first_day FROM calendar
        ), filters AS (
            SELECT :desafios AS challenge, :go AS go_filter, :atividade AS activity,
                   :cadastro AS age_filter, :vinculo AS link_filter, lower(:busca) AS term
        ), links AS MATERIALIZED (
            SELECT usr.id, usr.name, usr.email, usr.strava_id, usr.data_criacao,
                   concat(usr.id,':',usr.strava_id,':',usr.xmin) AS strava_revision,
                   coalesce(g.ativo,true) AND NOT coalesce(g.excluido,false) AS rr_enabled,
                   CASE WHEN coalesce(g.excluido,false) THEN 'deleted'
                        WHEN dup.strava_id IS NOT NULL THEN 'shared'
                        WHEN nullif(trim(usr.strava_refresh_token),'') IS NULL AND
                             (nullif(trim(usr.strava_access_token),'') IS NULL OR
                              coalesce(usr.strava_expires_at,0)<=extract(epoch FROM clock_timestamp()))
                          THEN 'credentials'
                        ELSE '' END AS block_reason,
                   (" & VARIABLES.businessStravaStatusSql & ") AS link_status,
                   dup.strava_id IS NOT NULL AS shared,
                   EXISTS (SELECT 1 FROM public.desafios ch WHERE ch.id_usuario=usr.id) AS has_challenge,
                   (EXISTS (SELECT 1 FROM gorunners.users gr WHERE gr.deleted_at IS NULL AND gr.rr_user_id=usr.id)
                     OR EXISTS (SELECT 1 FROM gorunners.users gr WHERE gr.deleted_at IS NULL
                                AND CAST(gr.strava_id AS text)=CAST(usr.strava_id AS text))) AS has_go
            FROM public.tb_usuarios usr
            LEFT JOIN public.tb_usuarios_gestao g ON g.id_usuario=usr.id
            LEFT JOIN (SELECT strava_id FROM public.tb_usuarios WHERE strava_id>0
                       GROUP BY strava_id HAVING count(*)>1) dup ON dup.strava_id=usr.strava_id
            CROSS JOIN filters f
            WHERE usr.strava_id > 0" & target & "
              AND (f.term='' OR strpos(lower(usr.name),f.term)>0 OR strpos(lower(usr.email),f.term)>0
                   OR strpos(CAST(usr.id AS text),f.term)>0 OR strpos(CAST(usr.strava_id AS text),f.term)>0)
        ), classified AS (
            SELECT l.*, l.data_criacao<b.first_day AS old_account,
                   (l.rr_enabled AND NOT l.shared AND l.link_status='ativo') AS regular,
                   b.today, b.first_day
            FROM links l CROSS JOIN bounds b
        ), candidates AS MATERIALIZED (
            SELECT c.*
            FROM classified c CROSS JOIN filters f
            WHERE (f.challenge='todos' OR c.has_challenge=(f.challenge='com'))
              AND (f.go_filter='todos' OR c.has_go=(f.go_filter='com'))
              AND (f.age_filter='todos' OR c.old_account=(f.age_filter='antigo'))
              AND (f.link_filter='todos' OR c.regular)
        ), signals AS MATERIALIZED (
            SELECT c.*, coalesce((
                SELECT min(span.band)
                FROM (VALUES (1,c.today-89,c.today), (2,c.first_day,c.today-90)) AS span(band,lo,hi)
                WHERE EXISTS (
                    SELECT 1 FROM public.tb_strava_activities a
                    WHERE a.athlete_id=c.strava_id AND a.activity_source='strava'
                      AND a.activity_date IS NULL AND a.start_date>=span.lo AND a.start_date<span.hi+1
                    UNION ALL
                    SELECT 1 FROM generate_series(0,span.hi-span.lo) AS days(n)
                    CROSS JOIN LATERAL (
                        SELECT 1 FROM public.tb_strava_activities a
                        WHERE a.athlete_id=c.strava_id AND a.activity_source='strava'
                          AND a.activity_date=span.hi-days.n
                        LIMIT 1
                    ) hit
                )
            ),3) AS activity_band
            FROM candidates c
        ), results AS (
            SELECT s.id,s.name,s.email,s.strava_id,s.data_criacao,s.strava_revision,
                   s.rr_enabled,s.link_status,s.shared,s.has_challenge,s.has_go,s.activity_band,
                   to_char(s.first_day,'YYYY-MM-DD') AS cutoff,
                   s.block_reason, s.block_reason='' AS eligible
            FROM signals s CROSS JOIN filters f
            WHERE f.activity='todos' OR (f.activity='sem6' AND s.activity_band=3)
               OR (f.activity='sem90' AND s.activity_band<>1)
               OR (f.activity='com6' AND s.activity_band<>3)
               OR (f.activity='com90' AND s.activity_band=1)
        ), numbered AS (
            SELECT r.*,count(*) FILTER (WHERE eligible) OVER () AS eligible_total,
                   count(*) OVER () AS total_rows,
                   row_number() OVER (ORDER BY eligible DESC, data_criacao, id) AS position_no
            FROM results r WHERE true" & requireEligible & "
        ), paged AS (
            SELECT n.*,least(:pageNumber, (total_rows+299)/300) AS page_no, (total_rows+299)/300 AS pages
            FROM numbered n
        )
        SELECT * FROM paged
        WHERE page_no=0 OR position_no BETWEEN (page_no-1)*300+1 AND page_no*300
        ORDER BY position_no",
        params, {timeout=arguments.targetId GT 0 ? 6 : 35});
}

// Bind the applied filters to this operator and session without keeping a
// potentially large roster in session memory or exposing the signing key.
function userManagerStravaView(required struct filters,required numeric pageNumber) {
    var payload = toBase64(serializeJSON({filters=arguments.filters,pageNumber=arguments.pageNumber}),"utf-8");
    return payload & "." & hmac("view:" & payload,VARIABLES.siSigningKey,"HmacSHA256");
}

function userManagerStravaReadView(required string context) {
    var payload = listFirst(arguments.context,".");
    if (!len(payload) || len(arguments.context)>4096 ||
        compare(arguments.context,payload & "." & hmac("view:" & payload,VARIABLES.siSigningKey,"HmacSHA256")))
        throw(type="Strava.InvalidView",message="Atualize a lista para revisar os filtros.");
    return deserializeJSON(toString(binaryDecode(payload,"base64"),"utf-8"));
}

// Each ticket covers exactly one account in one preview. A new connection
// changes the revision and cannot inherit approval for the previous link.
function userManagerStravaTicket(required string revision) {
    return hmac("row:" & arguments.revision,VARIABLES.siPreviewKey,"HmacSHA256");
}

function userManagerStravaPreview(required struct view,required string scope,required string selection) {
    if (!listFind("page,all",arguments.scope) || len(arguments.selection)>50000)
        throw(type="Strava.InvalidSelection",message="Seleção inválida.");
    var selected = deserializeJSON(arguments.selection);
    var allPages = arguments.scope EQ "all";
    if (!isArray(selected) || arrayLen(selected)>300 || (allPages AND arrayLen(selected)) ||
            (!allPages AND !arrayLen(selected)))
        throw(type="Strava.InvalidSelection",message="Seleção inválida.");
    var requested = {};
    for (var entry in selected) {
        if (!isStruct(entry) || !isSimpleValue(entry.id) || !isSimpleValue(entry.revision) ||
                !reFind("^[1-9][0-9]{0,9}$",entry.id) || structKeyExists(requested,entry.id))
            throw(type="Strava.InvalidSelection",message="Seleção inválida.");
        requested[entry.id] = entry.revision;
    }
    // Page zero is private to the all-pages preview. Capture the full set
    // once, before any removal can shift page boundaries.
    var matches = userManagerStravaInactive(filters=arguments.view.filters,
        requestedPage=allPages ? 0 : arguments.view.pageNumber);
    var items = [];
    for (var row in matches) {
        if (!userManagerBoolean(row.eligible)) continue;
        var uid = toString(row.id);
        if (!allPages AND (!structKeyExists(requested,uid) OR compare(requested[uid],row.strava_revision))) continue;
        arrayAppend(items,{
            "id"=uid, "revision"=row.strava_revision,
            "name"=len(trim(row.name ?: "")) ? toString(row.name) : "Sem nome",
            "strava_id"=toString(row.strava_id), "ticket"=userManagerStravaTicket(row.strava_revision),
            "recent"=row.activity_band NEQ 3, "challenge"=javaCast("boolean",userManagerBoolean(row.has_challenge)),
            "go"=javaCast("boolean",userManagerBoolean(row.has_go))
        });
    }
    return {"status"="ok","items"=items,"skipped"=(allPages ? matches.recordCount : arrayLen(selected))-arrayLen(items)};
}
</cfscript>

<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false" requesttimeout="50"/>
<cfinclude template="../../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../../includes/backend/require_real_platform_context.cfm"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="X-Content-Type-Options" value="nosniff"/>
<cfcontent type="application/json; charset=utf-8" reset="true"/>
<cfscript>
function recapFilter(required string key, required string fallback, string choices="") {
    if (!structKeyExists(URL,key)) return fallback;
    if (!isSimpleValue(URL[key])) throw(type="RecapInput",message="Filter");
    var value=trim(URL[key] & "");
    if (!len(value) || (len(choices) && !listFind(choices,value))) throw(type="RecapInput",message="Filter");
    return value;
}
function recapDate(required string value) {
    if (!reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",value)) throw(type="RecapInput",message="Date");
    try {
        var d=createDate(val(left(value,4)),val(mid(value,6,2)),val(right(value,2)));
        if (dateFormat(d,"yyyy-mm-dd") != value || year(d)<2000) throw(type="RecapInput",message="Date");
        return d;
    } catch(any invalidDate) { throw(type="RecapInput",message="Date"); }
}
if (CGI.request_method != "GET") {
    cfheader(statuscode=405); cfheader(name="Allow",value="GET"); writeOutput('{"ok":false,"error":"method"}'); abort;
}
try {
    recapToday=dateTimeFormat(now(),"yyyy-mm-dd","America/Sao_Paulo");
    recapEnd=recapDate(recapFilter("ate",recapToday));
    recapStart=recapDate(recapFilter("de",dateFormat(dateAdd("d",-29,recapEnd),"yyyy-mm-dd")));
    recapYear=recapFilter("ano",left(recapToday,4));
    recapEnv=recapFilter("ambiente","prod","prod,dev,beta");
    recapBadge=recapFilter("selo","todos","todos,com,sem");
    recapInternalFilter=recapFilter("internos",recapEnv == "dev" ? "1" : "0","0,1");
    if (recapStart>recapEnd || recapEnd>recapDate(recapToday) || dateDiff("d",recapStart,recapEnd)>=90 ||
        !reFind("^[0-9]{4}$",recapYear) || val(recapYear)<2026 || val(recapYear)>year(recapDate(recapToday))) {
        throw(type="RecapInput",message="Period");
    }
    recapBindings={
        de={value=dateFormat(recapStart,"yyyy-mm-dd"),cfsqltype="cf_sql_varchar"},
        ate={value=dateFormat(recapEnd,"yyyy-mm-dd"),cfsqltype="cf_sql_varchar"},
        ano={value=val(recapYear),cfsqltype="cf_sql_integer"},
        ambiente={value=recapEnv,cfsqltype="cf_sql_varchar"},
        selo={value=recapBadge,cfsqltype="cf_sql_varchar"},
        internos={value=val(recapInternalFilter),cfsqltype="cf_sql_integer"}
    };
    recapQuery=queryExecute("
/* begin-recap */
WITH bounds AS (
    SELECT cast(:de as date) AS d1, cast(:ate as date) AS d2, cast(:ano as integer) AS edition,
           cast(:ambiente as text) AS env, cast(:selo as text) AS badge_filter, cast(:internos as integer) AS staff
), events AS MATERIALIZED (
    SELECT e.page_view_id AS flow, e.visitor_id AS athlete, e.occurred_at AS ts, e.device_class AS device,
           cast(split_part(e.event_key,':',3) as integer) AS seq,
           split_part(e.content_id,':',1) AS kind, cast(split_part(e.content_id,':',2) as integer) AS attempt,
           split_part(e.content_id,':',3) AS reason, split_part(e.content_id,':',4) AS badge,
           split_part(e.content_id,':',5) AS browser, split_part(e.content_id,':',6) AS os
    FROM audience.events e CROSS JOIN bounds b
    WHERE e.environment=b.env AND (b.staff=1 OR NOT e.is_internal)
      AND e.page_family='retrospective' AND e.content_type='retrospective' AND e.event_kind='content_open'
      AND e.occurred_at >= (cast(b.d1 as timestamp) AT TIME ZONE 'America/Sao_Paulo') - interval '1 minute'
      AND e.occurred_at < (cast((b.d2+2) as timestamp) AT TIME ZONE 'America/Sao_Paulo')
      AND e.event_key LIKE concat('recap1:',b.edition,':%')
), openings AS (
    SELECT e.*, cast(e.ts AT TIME ZONE 'America/Sao_Paulo' as date) AS day
    FROM events e CROSS JOIN bounds b
    WHERE e.seq=1 AND e.kind='modal_open' AND e.attempt=0
      AND e.ts >= (cast(b.d1 as timestamp) AT TIME ZONE 'America/Sao_Paulo') AND e.ts < (cast((b.d2+1) as timestamp) AT TIME ZONE 'America/Sao_Paulo')
      AND (b.badge_filter='todos' OR e.badge=b.badge_filter)
), ordered AS (
    -- Browser sequence is authoritative even if keepalive requests arrive out of order.
    SELECT e.flow, e.ts, e.kind, e.seq, e.attempt, e.reason,
           min(e.seq) FILTER (WHERE e.kind IN ('generate_start','cache_hit')) OVER part AS start_seq,
           min(e.seq) FILTER (WHERE e.kind='modal_close') OVER (PARTITION BY e.flow) AS close_seq
    FROM events e JOIN openings o ON o.flow=e.flow AND o.athlete=e.athlete
    WHERE e.ts BETWEEN o.ts-interval '1 minute' AND o.ts+interval '24 hours'
    WINDOW part AS (PARTITION BY e.flow,e.attempt)
), outcomes AS (
    SELECT *,
           bool_or(kind='generate_start' AND seq=start_seq) OVER part AS fresh,
           min(seq) FILTER (WHERE seq>start_seq AND kind IN ('generate_complete','generate_cancel','generate_error')) OVER part AS end_seq
    FROM ordered
    WHERE close_seq IS NULL OR seq<=close_seq OR kind IN ('share_success','share_cancel','share_error')
    WINDOW part AS (PARTITION BY flow,attempt)
), delivery AS (
    SELECT *,
           coalesce(fresh AND seq=end_seq, false) AS terminal,
           min(seq) FILTER (WHERE (seq=start_seq AND kind='cache_hit') OR (fresh AND seq=end_seq AND kind='generate_complete')) OVER part AS ready_seq
    FROM outcomes
    WINDOW part AS (PARTITION BY flow,attempt)
), interactions AS (
    SELECT *, max(seq) FILTER (WHERE seq>ready_seq AND kind='share_click')
         OVER (PARTITION BY flow,attempt ORDER BY seq ROWS UNBOUNDED PRECEDING) AS share_seq
    FROM delivery
), steps AS MATERIALIZED (
    SELECT *, coalesce(share_seq IS NOT NULL AND kind IN ('share_success','share_error','share_cancel') AND
        seq=min(seq) FILTER (WHERE kind IN ('share_success','share_error','share_cancel')) OVER (PARTITION BY flow,share_seq),false) AS share_result
    FROM interactions
), per_open AS (
    SELECT flow, bool_or(kind='preview_ready') AS preview, count(*) FILTER (WHERE kind='preview_error') AS previewerror,
           count(*) FILTER (WHERE kind='generate_start' AND seq=start_seq) AS attempts,
           count(*) FILTER (WHERE kind='generate_complete' AND terminal) AS success,
           count(*) FILTER (WHERE kind='generate_error' AND terminal) AS failed,
           count(*) FILTER (WHERE kind='generate_cancel' AND terminal) AS cancelled,
           count(*) FILTER (WHERE kind='cache_hit' AND seq=start_seq) AS cachehits,
           count(*) FILTER (WHERE kind='download_click' AND seq>ready_seq) AS downloads,
           count(*) FILTER (WHERE kind='share_click' AND seq>ready_seq) AS shares,
           count(*) FILTER (WHERE kind='share_success' AND share_result) AS shareok,
           count(*) FILTER (WHERE kind='share_cancel' AND share_result) AS sharecancel,
           count(*) FILTER (WHERE kind='share_error' AND share_result) AS shareerror,
           bool_or(kind='modal_close') OR max(ts)<=now()-interval '30 minutes' AS finished
    FROM steps GROUP BY flow
), calendar AS (
    SELECT d1+generate_series(0,d2-d1) AS day FROM bounds
), totals AS (
    SELECT grouping(c.day,o.badge,o.device) AS slice, to_char(c.day,'YYYY-MM-DD') AS day, o.badge, o.device, o.browser, o.os,
           count(DISTINCT o.athlete) AS athletes, count(f.flow) AS opened,
           count(*) FILTER (WHERE preview) AS previews, count(*) FILTER (WHERE attempts>0) AS started,
           count(*) FILTER (WHERE success>0) AS completed, count(*) FILTER (WHERE cachehits>0) AS cached,
           count(*) FILTER (WHERE success+cachehits>0) AS ready, count(*) FILTER (WHERE downloads>0) AS downloaded,
           count(*) FILTER (WHERE shares>0) AS shared, count(*) FILTER (WHERE downloads+shares>0) AS converted,
           count(*) FILTER (WHERE success+cachehits=0 AND finished) AS abandoned,
           count(*) FILTER (WHERE success+cachehits=0 AND NOT finished) AS pending,
           coalesce(sum(attempts),0) AS attempts, coalesce(sum(success),0) AS success, coalesce(sum(failed),0) AS failed,
           coalesce(sum(cancelled),0) AS cancelled, coalesce(sum(cachehits),0) AS cachehits, coalesce(sum(downloads),0) AS downloads,
           coalesce(sum(shares),0) AS shares, coalesce(sum(shareok),0) AS shareok, coalesce(sum(shareerror),0) AS shareerror,
           coalesce(sum(sharecancel),0) AS sharecancel, coalesce(sum(previewerror),0) AS previewerror
    FROM calendar c LEFT JOIN openings o ON c.day=o.day LEFT JOIN per_open f ON o.flow=f.flow
    GROUP BY GROUPING SETS ((),(c.day),(o.badge),(o.device,o.browser,o.os))
), errors AS (
    SELECT kind,reason,count(*) AS total FROM steps
    WHERE kind='preview_error' OR (kind='generate_error' AND terminal) OR (kind='share_error' AND share_result)
    GROUP BY kind,reason
)
SELECT cast(jsonb_build_object(
    'summary',(SELECT to_jsonb(t)-'slice' FROM totals t WHERE slice=7),
    'daily',(SELECT jsonb_agg(to_jsonb(t)-'slice' ORDER BY day) FROM totals t WHERE slice=3),
    'firstday',coalesce((SELECT min(day) FROM totals WHERE slice=3 AND opened>0),''),
    'badges',coalesce((SELECT jsonb_agg(to_jsonb(t)-'slice' ORDER BY badge) FROM totals t WHERE slice=5 AND badge IS NOT NULL),'[]'),
    'devices',coalesce((SELECT jsonb_agg(to_jsonb(t)-'slice' ORDER BY opened DESC) FROM totals t WHERE slice=6 AND device IS NOT NULL),'[]'),
    'errors',coalesce((SELECT jsonb_agg(to_jsonb(e) ORDER BY total DESC) FROM errors e),'[]')
) as text) AS payload
/* end-recap */
    ",recapBindings,{datasource="runnerhub",timeout=40});
    recapFilters={"de"=recapBindings.de.value,"ate"=recapBindings.ate.value,"hoje"=recapToday,
        "ano"=val(recapYear),"ambiente"=recapEnv,"selo"=recapBadge,"internos"=val(recapInternalFilter)};
    // PostgreSQL emits the aggregate as JSON. Preserve case and numeric zeroes in Adobe CF.
    writeOutput('{"ok":true,"filters":' & serializeJSON(recapFilters) & ',' & removeChars(recapQuery.payload[1],1,1));
} catch (RecapInput badFilter) {
    cfheader(statuscode=400); writeOutput('{"ok":false,"error":"filters"}');
} catch (any unavailable) {
    writeLog(file="application",type="warning",text="Recap funnel report unavailable");
    cfheader(statuscode=503); writeOutput('{"ok":false,"error":"unavailable"}');
}
</cfscript>

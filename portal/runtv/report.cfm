<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false" requesttimeout="25"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/require_real_platform_context.cfm"/>
<cfheader name="X-Content-Type-Options" value="nosniff"/>
<cfcontent type="application/json; charset=utf-8" reset="true"/>
<cfscript>
function rtField(required string key, string fallback="") {
    if (!structKeyExists(form, key)) return fallback;
    if (!isSimpleValue(form[key])) throw(type="RunTVFilter", message="Field");
    return trim(form[key]);
}
function rtDate(required string key) {
    var value = rtField(key);
    if (!len(value)) return "";
    if (!reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", value)) throw(type="RunTVFilter", message="Date");
    try {
        var dayValue = createDate(val(left(value,4)),val(mid(value,6,2)),val(right(value,2)));
        if (dateFormat(dayValue,"yyyy-mm-dd") != value) throw(type="RunTVFilter", message="Date");
    } catch (any invalidDate) { throw(type="RunTVFilter", message="Date"); }
    return value;
}

// A pesquisa contém dados de contato. Não colocar os filtros na URL.
if (cgi.request_method != "POST") {
    cfheader(statuscode=405);
    cfheader(name="Allow",value="POST");
    writeOutput('{"ok":false,"error":"method"}');
    abort;
}
try {
    rtProduct = rtField("produto","todos");
    rtPage = rtField("pagina","1");
    rtSearch = rtField("busca");
    rtStart = rtDate("de");
    rtEnd = rtDate("ate");
    if (!listFind("todos,runtv,pacote",rtProduct) || !reFind("^[1-9][0-9]{0,6}$",rtPage)
        || len(rtSearch) > 120 || (len(rtStart) && len(rtEnd) && compare(rtStart,rtEnd) > 0)) {
        throw(type="RunTVFilter",message="Filters");
    }
    rtBindings = {
        produto={value=rtProduct,cfsqltype="cf_sql_varchar"},
        pagina={value=val(rtPage),cfsqltype="cf_sql_integer"},
        busca={value=rtSearch,cfsqltype="cf_sql_varchar"},
        de={value=rtStart,cfsqltype="cf_sql_varchar"},
        ate={value=rtEnd,cfsqltype="cf_sql_varchar"}
    };
    // O formulário anterior à separação das ofertas só recebia pedidos do pacote.
    rtReport = queryExecute("
/* begin-runtv */
WITH filtros AS (
    SELECT cast(:produto AS text) AS produto, cast(:pagina AS integer) AS pagina,
           lower(cast(:busca AS text)) AS busca,
           cast(nullif(cast(:de AS text),'') AS date) AS inicio,
           cast(nullif(cast(:ate AS text),'') AS date) AS fim
), entradas AS (
    SELECT l.id_lead, l.data_inclusao, l.empresa AS evento, l.nome, l.email, l.telefone,
           replace(l.body,chr(13),'') AS mensagem
    FROM public.tb_leads l CROSS JOIN filtros f
    WHERE (l.body LIKE 'Produto: %' OR l.body LIKE 'Orçamento detalhado do pacote de transmissão%')
      AND (f.inicio IS NULL OR l.data_inclusao >= f.inicio)
      AND (f.fim IS NULL OR l.data_inclusao < f.fim + 1)
), ofertas AS (
    SELECT e.*,
        CASE
          WHEN mensagem LIKE 'Produto: RunTV' || chr(10) || 'Origem: /runtv/' || chr(10) || '%' THEN 'runtv'
          WHEN mensagem LIKE 'Produto: Pacote RunTV' || chr(10) || 'Origem: /runtv/pacote/' || chr(10) || '%' THEN 'pacote'
          WHEN mensagem LIKE 'Orçamento detalhado do pacote de transmissão com o RunTV, o Canal Corrida no Ar e a Produção de Vídeo.'
               || chr(10) || 'Evento: %' THEN 'pacote'
        END AS produto
    FROM entradas e
), pedidos AS (
    SELECT o.*
    FROM ofertas o CROSS JOIN filtros f
    WHERE o.produto IS NOT NULL AND (f.produto='todos' OR o.produto=f.produto)
      AND (f.busca='' OR strpos(lower(concat_ws(' ',o.evento,o.nome,o.email,o.telefone)),f.busca)>0
           OR (f.busca ~ '^[+0-9 ().-]*[0-9][+0-9 ().-]*$'
               AND strpos(regexp_replace(o.telefone,'[^0-9]','','g'),regexp_replace(f.busca,'[^0-9]','','g'))>0))
), totais AS (
    SELECT count(*) AS total, count(*) FILTER (WHERE produto='runtv') AS runtv,
           count(*) FILTER (WHERE produto='pacote') AS pacote,
           count(*) FILTER (WHERE data_inclusao >= current_date-6 AND data_inclusao < current_date+1) AS recentes,
           greatest(1,(count(*)+19)/20) AS paginas
    FROM pedidos
), resumo AS (
    SELECT t.*, least(f.pagina,t.paginas) AS pagina FROM totais t CROSS JOIN filtros f
), lote AS (
    SELECT * FROM pedidos ORDER BY data_inclusao DESC, id_lead DESC
    LIMIT 20 OFFSET (SELECT (pagina-1)*20 FROM resumo)
), registros AS MATERIALIZED (
    SELECT id_log,cast(log_item_id AS jsonb) AS doc
    FROM public.tb_log
    WHERE log_item='runtv_orcamento_email' AND site='RunTV' AND log_user='RunTV'
      AND pg_input_is_valid(log_item_id,'jsonb')
), ultimo AS (
    SELECT DISTINCT ON (doc->>'id_lead',doc->>'destino')
           id_log,cast(doc->>'id_lead' AS integer) AS id_lead,doc->>'destino' AS destino,doc
    FROM registros ORDER BY doc->>'id_lead',doc->>'destino',id_log DESC
), emails AS (
    SELECT m.id_lead, jsonb_object_agg(m.destino,jsonb_build_object(
        'envio',m.doc->>'envio','entrega',m.doc->>'entrega',
        'enviado_em',to_char(to_timestamp(cast(m.doc->>'enviado_em' AS bigint)) AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI'),
        'entrega_em',to_char(to_timestamp(cast(m.doc->>'entrega_em' AS bigint)) AT TIME ZONE 'America/Sao_Paulo','DD/MM/YYYY HH24:MI')
    )) AS estados
    FROM ultimo m INNER JOIN lote USING(id_lead)
    GROUP BY m.id_lead
)
SELECT cast(to_jsonb(r) || jsonb_build_object('ok',true,'pedidos',coalesce((
    SELECT jsonb_agg(jsonb_build_object(
        'produto',produto,'evento',evento,'nome',nome,'email',email,'telefone',telefone,
        'prevista',substring(rtrim(mensagem,chr(10)||' ') FROM 'Data prevista: ([0-9]{2}/[0-9]{2}/[0-9]{4})$'),
        'recebido',to_char(data_inclusao,'DD/MM/YYYY HH24:MI'),
        'comercial',estados->'comercial','organizador',estados->'organizador'
    ) ORDER BY data_inclusao DESC,id_lead DESC) FROM lote LEFT JOIN emails USING(id_lead)
),'[]')) AS text) AS payload FROM resumo r
/* end-runtv */
    ",rtBindings,{datasource="runner_dba",timeout=15});
    writeOutput(rtReport.payload[1]);
} catch (RunTVFilter invalidFilter) {
    cfheader(statuscode=400);
    writeOutput('{"ok":false,"error":"filters"}');
} catch (any unavailable) {
    writeLog(file="application",type="warning",text="RunTV quote report unavailable");
    cfheader(statuscode=503);
    writeOutput('{"ok":false,"error":"unavailable"}');
}
</cfscript>

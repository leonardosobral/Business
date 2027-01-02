component output="false" {
    variables.editionPattern="^[[:space:]]*([0-9]{1,3})[[:space:]]*(?:[ªº°]|[ao]\M|edicao\M)";
    variables.stateCodes="AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SP,SE,TO";
    // These are suggestions only. This component never updates the queue or
    // creates links; callers must still use the explicit confirmation flow.
    public struct function match(required string name, required string city, required string state,
        required date eventStart, required date eventEnd, boolean expanded=false) {
        var title=left(trim(arguments.name),256);
        var location=left(trim(arguments.city),128);
        var uf=uCase(trim(arguments.state));
        if (NOT len(title) OR (!arguments.expanded AND (!len(location) OR !len(uf)))
            OR (len(uf) AND NOT listFind(variables.stateCodes,uf))
            OR dateCompare(arguments.eventStart,arguments.eventEnd,"d") GT 0
            OR dateDiff("d",arguments.eventStart,arguments.eventEnd) GT 14) return {status="insufficient",events=[]};

        var queryParams={
            expanded={value=arguments.expanded,cfsqltype="cf_sql_bit"},
            radius={value=arguments.expanded ? (len(location) AND len(uf) ? 7 : 0) : 1,cfsqltype="cf_sql_integer"},
            title={value=title,cfsqltype="cf_sql_varchar"},
            location={value=location,cfsqltype="cf_sql_varchar"},
            uf={value=uf,cfsqltype="cf_sql_varchar"},
            start_date={value=arguments.eventStart,cfsqltype="cf_sql_date"},
            end_date={value=arguments.eventEnd,cfsqltype="cf_sql_date"},
            common_words={value="\m(corridas?|caminhadas?|provas?|pedestre|street|race|run|running|[0-9]+(a|o|km|k)?|km|milhas?|de|da|das|do|dos|e)\M",cfsqltype="cf_sql_varchar"},
            edition={value=variables.editionPattern,cfsqltype="cf_sql_varchar"}
        };
        // Only after a failed narrow search: a nationwide lookup requires
        // overlapping dates; a date offset requires both city and UF.
        // Neither fallback is evidence for a preselected or automatic link.
        // Short names have too few trigrams for fuzzy matching: require the
        // exact normalized title, municipality and dates instead.
        var matches=queryExecute("WITH terms AS (
            SELECT lower(public.unaccent(CAST(:title AS text))) AS source_name,
                regexp_replace(lower(public.unaccent(CAST(:location AS text))), '[^a-z0-9]', '', 'g') AS source_city,
                CAST(:common_words AS text) AS generic_words, CAST(:edition AS text) AS edition_pattern
        ), source_terms AS (
            SELECT source_city,
                btrim(regexp_replace(regexp_replace(regexp_replace(source_name, '[^a-z0-9]+', ' ', 'g'), generic_words, '', 'g'), ' +', ' ', 'g')) AS source_title,
                substring(source_name FROM edition_pattern) AS source_edition,
                generic_words,edition_pattern
            FROM terms
        ), source AS (
            SELECT *, char_length(source_title)>=2 AND source_title ~ '[a-z]'
                AND (char_length(source_city)>=2 OR :expanded) AS metadata_ready
            FROM source_terms
        ), candidates AS MATERIALIZED (
            SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.data_inicial,coalesce(e.data_final,e.data_inicial) AS data_final
            FROM public.tb_evento_corridas e
            WHERE e.ativo AND (:uf='' OR upper(btrim(e.estado))=:uf)
                AND coalesce(e.data_final,e.data_inicial)>=CAST(:start_date AS date)-:radius
                AND e.data_inicial<=CAST(:end_date AS date)+:radius
        ), normalized AS (
            SELECT c.*, s.source_title,s.source_edition,
                char_length(s.source_city)>=2 AND regexp_replace(lower(public.unaccent(coalesce(c.cidade,''))), '[^a-z0-9]', '', 'g')=s.source_city AS same_city,
                c.data_inicial<=CAST(:end_date AS date) AND c.data_final>=CAST(:start_date AS date) AS same_date,
                btrim(regexp_replace(regexp_replace(regexp_replace(lower(public.unaccent(c.nome_evento)), '[^a-z0-9]+', ' ', 'g'), s.generic_words, '', 'g'), ' +', ' ', 'g')) AS candidate_title,
                substring(lower(public.unaccent(c.nome_evento)) FROM s.edition_pattern) AS candidate_edition
            FROM candidates c CROSS JOIN source s
            WHERE s.metadata_ready
        ), scores AS MATERIALIZED (
            SELECT n.*, CASE WHEN char_length(n.source_title)<5 THEN CAST(1.0 AS real)
                            ELSE public.similarity(n.source_title,n.candidate_title) END AS score
            FROM normalized n
            WHERE (char_length(n.source_title)>=5 AND char_length(n.candidate_title)>=5)
               OR (char_length(n.source_title)<5 AND n.source_title=n.candidate_title AND n.same_city AND n.same_date)
        ), plausible AS MATERIALIZED (
            SELECT s.*, s.same_city AND s.same_date AND s.score>=0.80
                AND (s.source_edition IS NULL OR s.candidate_edition IS NULL OR s.source_edition=s.candidate_edition) AS strong
            FROM scores s WHERE s.score>=0.42
                AND (NOT :expanded OR (
                    (s.source_edition IS NULL OR s.candidate_edition IS NULL OR s.source_edition=s.candidate_edition)
                    AND char_length(s.source_title)>=5
                    AND ((s.same_date AND (s.same_city OR s.score>=0.70
                            OR s.candidate_title LIKE s.source_title || ' %' OR s.source_title LIKE s.candidate_title || ' %'))
                         OR (s.same_city AND s.score>=0.80))
                ))
        ), choices AS (
            SELECT p.*, EXISTS (SELECT 1 FROM plausible q
                WHERE q.id_evento<>p.id_evento AND q.same_city AND q.score>=p.score-0.12) AS has_challenger
            FROM plausible p
            ORDER BY strong DESC,same_city DESC,same_date DESC,score DESC,id_evento LIMIT 8
        ) SELECT s.metadata_ready,
                 c.id_evento,c.nome_evento,c.cidade,c.estado,c.data_inicial,c.strong,c.has_challenger
          FROM source s LEFT JOIN choices c ON TRUE
          ORDER BY c.strong DESC,c.same_city DESC,c.same_date DESC,c.score DESC,c.id_evento",queryParams,{timeout=5});

        if (NOT matches.metadata_ready[1]) return {status="insufficient",events=[]};
        var events=[];
        for (var item in matches) {
            if (val(item.id_evento ?: "") LTE 0) continue;
            var place=reReplace(trim((item.cidade ?: "") & "/" & (item.estado ?: "")),"^/|/$","","all");
            var label=dateFormat(item.data_inicial,"dd/mm/yyyy") & " · " & item.nome_evento;
            if (len(place)) label &= " · " & place;
            arrayAppend(events,{eventId=item.id_evento,label=label & " · ID " & item.id_evento});
        }
        if (NOT arrayLen(events)) return {status="no_match",events=[]};
        return {status=!arguments.expanded AND matches.strong[1] AND NOT matches.has_challenger[1] ? "probable" : "review",events=events};
    }

    // Only display provider references with a specific event path. Never
    // expose query strings, credentials or arbitrary fragments from the DB.
    public string function reviewUrl(required string raw, boolean technical=false) {
        var address=trim(arguments.raw);
        var pattern=arguments.technical ? "data/[A-Za-z0-9_-]{1,128}/event\.json" : "##/?[A-Za-z0-9._~-]+/?";
        if (len(address) GT 2048 OR !reFind("^https://(?:[a-z0-9-]+\.)+[a-z]+/(?:[A-Za-z0-9_-]+/)*" & pattern & "$",address)) return "";
        return address;
    }

    // Alias expansion is local to the comparison. It never changes the
    // submission identity, authorizes a host for fetches or selects a link.
    public array function addressVariants(required string address) {
        if (!len(arguments.address)) return [];
        var host=listGetAt(arguments.address,2,"/");
        var alternate=left(host,4) EQ "www." ? removeChars(host,1,4) : "www." & host;
        if (host EQ "result.racetag.com.br") alternate="resultados.racetag.com.br";
        if (host EQ "resultados.racetag.com.br") alternate="result.racetag.com.br";
        return [arguments.address,replace(arguments.address,"https://" & host & "/","https://" & alternate & "/")];
    }

    private string function comparison(required boolean comparable, required boolean matches) {
        if (!arguments.comparable) return "missing";
        return arguments.matches ? "match" : "different";
    }

    // Only a single production timer directory on RaceTag's own hosts can
    // participate in a MyCrono mirror. A code alone is never a global key.
    public string function officialTimer(required string eventUrl, required string eventId) {
        var address=reReplace(trim(arguments.eventUrl),"[/##]+$","");
        if (len(address) GT 2048 OR !reFind("^https://result(?:ados)?\.racetag\.com\.br/[A-Za-z0-9_-]+/data/[A-Za-z0-9_-]{1,128}/event\.json$",address)
            OR reFindNoCase("(^|[./_-])test(e)?([./_-]|$)",address)
            OR compare(listGetAt(address,5,"/"),arguments.eventId) NEQ 0) return "";
        return listGetAt(address,3,"/");
    }

    private struct function mirrorReference(required array technical, required array official) {
        var mirror={pattern="",publicPath=""};
        if (!arrayLen(arguments.technical)) return mirror;
        var code=listGetAt(arguments.technical[1],listLen(arguments.technical[1],"/")-1,"/");
        var timer=officialTimer(arguments.technical[1],code);
        if (!len(timer)) return mirror;
        var host="^https://result(?:ados)?\.racetag\.com\.br/";
        var target=compare(timer,"mycrono") EQ 0 ? "[A-Za-z0-9_-]+" : "mycrono";
        // Both timer and code are restricted above to literal path characters.
        mirror.pattern=host & "(" & target & ")/data/" & code & "/event\.json$";
        if (arrayLen(arguments.official) AND reFind(host & timer & "/##",arguments.official[1]))
            mirror.publicPath=mid(arguments.official[1],find("##",arguments.official[1]),len(arguments.official[1]));
        return mirror;
    }

    // Include every matching technical path (timer directory + exact RaceTag ID)
    // before name suggestions, so a missing slug or a duplicate ID stays visible.
    public array function comparisonEvents(required array ranked, required struct source, required struct location,
        numeric reviewTarget=0) {
        var ids=[];
        // A server-side simulation may identify a specific event for manual
        // review. Re-read the live, active event and keep competing URLs visible.
        // Adobe CF can serialize a numeric argument as 51067.0. Keep the
        // JSON list integral for PostgreSQL's text -> integer conversion.
        if (arguments.reviewTarget GT 0) arrayAppend(ids,javaCast("int",arguments.reviewTarget));
        for (var suggested in arguments.ranked) arrayAppend(ids,javaCast("int",suggested.eventId));
        var technical=addressVariants(reviewUrl(arguments.source.url,true));
        var official=addressVariants(reReplace(reviewUrl(arguments.source.publicUrl),"/$",""));
        if (!arrayLen(ids) AND !arrayLen(technical)) return [];
        var mirror=mirrorReference(technical,official);

        var rows=queryExecute("WITH input AS (
            SELECT ARRAY(SELECT CAST(value AS integer) FROM jsonb_array_elements_text(CAST(:ids AS jsonb))) ranked,
                ARRAY(SELECT value FROM jsonb_array_elements_text(CAST(:technical AS jsonb))) technical,
                ARRAY(SELECT value FROM jsonb_array_elements_text(CAST(:official AS jsonb))) official,
                CAST(:mirror_pattern AS text) mirror_pattern,CAST(:mirror_public AS text) mirror_public,
                substring(lower(public.unaccent(CAST(:title AS text))) FROM :edition) AS source_edition
        ), chosen AS MATERIALIZED (
            SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.data_inicial,coalesce(e.data_final,e.data_inicial) AS data_final,
                e.url_resultado,e.url_wiclax, i.source_edition,
                substring(lower(public.unaccent(e.nome_evento)) FROM :edition) AS candidate_edition,
                array_position(i.ranked,e.id_evento) AS position_in_list,
                urls.technical_match,urls.public_match,urls.technical_match AND urls.public_match AS pair_match
            FROM public.tb_evento_corridas e CROSS JOIN input i
            CROSS JOIN LATERAL (
                SELECT CASE WHEN i.mirror_pattern<>'' AND length(e.url_wiclax)<=2048
                    AND e.url_wiclax !~* '(^|[./_-])test(e)?([./_-]|$)'
                    THEN substring(rtrim(trim(e.url_wiclax),'/##') FROM i.mirror_pattern) END AS timer
            ) mirror
            CROSS JOIN LATERAL (
                SELECT coalesce(trim(e.url_wiclax)=ANY(i.technical),false) OR mirror.timer IS NOT NULL AS technical_match,
                    coalesce(rtrim(trim(e.url_resultado),'/')=ANY(i.official)
                        OR (i.mirror_public<>'' AND rtrim(trim(e.url_resultado),'/') IN (
                            'https://result.racetag.com.br/' || mirror.timer || '/' || i.mirror_public,
                            'https://resultados.racetag.com.br/' || mirror.timer || '/' || i.mirror_public)),false) AS public_match
            ) urls
            WHERE e.ativo AND (e.id_evento=ANY(i.ranked) OR urls.technical_match)
            ORDER BY (e.id_evento=:review_target) DESC,pair_match DESC,technical_match DESC,position_in_list,e.id_evento LIMIT 8
        )
        SELECT c.*, (SELECT 1 FROM public.tb_resultados r WHERE r.id_evento=c.id_evento LIMIT 1) IS NOT NULL AS has_results,
            coalesce(c.source_edition<>c.candidate_edition,false) AS edition_conflict,
            cities.catalog_city=cities.source_city AND upper(trim(c.estado))=:uf AS same_city,
            CASE WHEN length(cities.catalog_city)<2 OR length(cities.source_city)<2 THEN 'missing'
                 WHEN cities.catalog_city=cities.source_city THEN 'match' ELSE 'different' END AS city_comparison,
            -- Keep a zero marker for unknown units or nonpositive distances.
            coalesce((SELECT CAST(jsonb_agg(DISTINCT greatest(meters,0) ORDER BY greatest(meters,0)) AS text) FROM (
                SELECT round(p.percurso_evento * CASE
                    WHEN lower(trim(p.unidade_de_medida)) IN ('m','metro','metros') THEN 1
                    WHEN lower(trim(p.unidade_de_medida)) IN ('km','quilometro','quilometros','quilômetro','quilômetros') THEN 1000
                    WHEN lower(trim(p.unidade_de_medida)) IN ('mi','milha','milhas') THEN 1609.344 END,3) meters
                FROM public.tb_evento_corridas_percursos p WHERE p.id_evento=c.id_evento
            ) lengths),'[]') AS profile
        FROM chosen c CROSS JOIN LATERAL (
            SELECT regexp_replace(lower(public.unaccent(coalesce(c.cidade,''))), '[^a-z0-9]', '', 'g') AS catalog_city,
                   regexp_replace(lower(public.unaccent(CAST(:city AS text))), '[^a-z0-9]', '', 'g') AS source_city
        ) cities ORDER BY (c.id_evento=:review_target) DESC,c.pair_match DESC,c.technical_match DESC,c.position_in_list,c.id_evento",{
            review_target={value=arguments.reviewTarget,cfsqltype="cf_sql_integer"},
            ids={value=serializeJSON(ids),cfsqltype="cf_sql_varchar"},
            technical={value=serializeJSON(technical),cfsqltype="cf_sql_varchar"},
            official={value=serializeJSON(official),cfsqltype="cf_sql_varchar"},
            mirror_pattern={value=mirror.pattern,cfsqltype="cf_sql_varchar"},
            mirror_public={value=mirror.publicPath,cfsqltype="cf_sql_varchar"},
            title={value=arguments.source.name,cfsqltype="cf_sql_varchar"},
            edition={value=variables.editionPattern,cfsqltype="cf_sql_varchar"},
            city={value=arguments.location.city,cfsqltype="cf_sql_varchar"},
            uf={value=arguments.location.state,cfsqltype="cf_sql_varchar"}
        },{timeout=5});
        var options=[];
        var sourceState=uCase(trim(arguments.location.state));
        for (var item in rows) {
            var place=reReplace(trim((item.cidade ?: "") & "/" & (item.estado ?: "")),"^/|/$","","all");
            var start=isDate(item.data_inicial ?: "") ? dateFormat(item.data_inicial,"yyyy-mm-dd") : "";
            var finish=isDate(item.data_final ?: "") ? dateFormat(item.data_final,"yyyy-mm-dd") : "";
            var label=(len(start) ? dateFormat(item.data_inicial,"dd/mm/yyyy") & " · " : "") & item.nome_evento;
            if (len(place)) label &= " · " & place;
            var profile=deserializeJSON(item.profile);
            var incomplete=!arrayLen(profile) OR profile[1] LTE 0;
            if (arrayLen(profile) AND incomplete) arrayDeleteAt(profile,1);
            var catalogState=uCase(trim(item.estado ?: ""));
            var technicalUrl=reviewUrl(reReplace(trim(item.url_wiclax ?: ""),"[/##]+$",""),true);
            var publicUrl=reviewUrl(item.url_resultado ?: "");
            arrayAppend(options,{eventId=item.id_evento,label=label & " · ID " & item.id_evento,name=item.nome_evento,
                startDate=start,endDate=finish,place=place,distances=profile,incomplete=incomplete,
                hasResults=item.has_results,url=technicalUrl,publicUrl=publicUrl,
                nameCandidate=val(item.position_in_list ?: "") GT 0,
                cityComparison=item.city_comparison,
                stateComparison=comparison(listFind(variables.stateCodes,sourceState) AND listFind(variables.stateCodes,catalogState),sourceState EQ catalogState),
                technicalComparison=comparison(arrayLen(technical) AND len(technicalUrl),item.technical_match),
                publicComparison=comparison(arrayLen(official) AND len(publicUrl),item.public_match),
                urlMatch=item.pair_match,hasUrls=len(trim(item.url_wiclax ?: "")) GT 0 OR len(trim(item.url_resultado ?: "")) GT 0,
                sameCity=len(arguments.location.state) GT 0 AND len(arguments.location.city) GT 0 AND (item.same_city ?: false),
                sameDate=len(start) GT 0 AND start EQ arguments.source.startDate AND finish EQ arguments.source.endDate,
                editionConflict=item.edition_conflict});
        }
        return options;
    }
}

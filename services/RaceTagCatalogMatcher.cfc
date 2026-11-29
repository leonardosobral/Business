component output="false" {
    // These are suggestions only. This component never updates the queue or
    // creates links; callers must still use the explicit confirmation flow.
    public struct function match(required string name, required string city, required string state,
        required date eventStart, required date eventEnd) {
        var title=left(trim(arguments.name),256);
        var location=left(trim(arguments.city),128);
        var uf=uCase(trim(arguments.state));
        if (NOT len(title) OR NOT len(location)
            OR NOT listFind("AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SP,SE,TO",uf)
            OR dateCompare(arguments.eventStart,arguments.eventEnd,"d") GT 0
            OR dateDiff("d",arguments.eventStart,arguments.eventEnd) GT 14) return {status="insufficient",events=[]};

        var queryParams={
            title={value=title,cfsqltype="cf_sql_varchar"},
            location={value=location,cfsqltype="cf_sql_varchar"},
            uf={value=uf,cfsqltype="cf_sql_varchar"},
            start_date={value=arguments.eventStart,cfsqltype="cf_sql_date"},
            end_date={value=arguments.eventEnd,cfsqltype="cf_sql_date"},
            common_words={value="\m(corridas?|caminhadas?|provas?|pedestre|street|race|run|running|[0-9]+(a|o|km|k)?|km|milhas?|de|da|das|do|dos|e)\M",cfsqltype="cf_sql_varchar"},
            edition={value="^[[:space:]]*([0-9]{1,3})[[:space:]]*(?:[ªº°]|[ao]\M|edicao\M)",cfsqltype="cf_sql_varchar"}
        };
        // Bound the catalogue by active dates and UF before normalization/similarity.
        // A near-day result can be reviewed, but not promoted to a probable link.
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
                AND char_length(source_city)>=2 AS metadata_ready
            FROM source_terms
        ), candidates AS MATERIALIZED (
            SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.data_inicial,e.data_final
            FROM public.tb_evento_corridas e
            WHERE e.ativo AND upper(btrim(e.estado))=:uf
                AND e.data_final>=CAST(:start_date AS date)-1 AND e.data_inicial<=CAST(:end_date AS date)+1
        ), normalized AS (
            SELECT c.*, s.source_title,s.source_edition,
                regexp_replace(lower(public.unaccent(coalesce(c.cidade,''))), '[^a-z0-9]', '', 'g')=s.source_city AS same_city,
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
        return {status=matches.strong[1] AND NOT matches.has_challenger[1] ? "probable" : "review",events=events};
    }
}

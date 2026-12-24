component output=false {
    // Only read notebook metadata and the grouped evidence of the last run.
    // Mandatory checks fail closed. Organizer diagnostics serve internal market analysis only.
    public struct function summary() {
        var result=queryExecute("
            WITH celulas AS MATERIALIZED (
             SELECT c.id,c.version,c.cell_order,c.source_key,c.origem->'regras' AS regras,c.content
             FROM estudo.notebooks n JOIN estudo.notebook_cells c USING(notebook_id)
             WHERE n.caderno_id=6 AND n.source_key='bqc-manutencao-2026' AND NOT n.archived
               AND c.source_key LIKE 'mnt-2026-%' AND NOT c.archived AND c.cell_type='code' AND c.lang='sql'
            ), controles AS MATERIALIZED (
             SELECT c.id AS cell_id,c.version,c.cell_order,c.source_key,c.regras,
               r.id,r.status,r.row_count,r.truncated,r.frozen,r.started_at,r.cell_version,
               r.sql_text=btrim(c.content,chr(32)||chr(9)||chr(10)||chr(13)) AS integra,
               CASE WHEN r.sql_text=btrim(c.content,chr(32)||chr(9)||chr(10)||chr(13))
                 AND r.cell_version=c.version AND r.status='ok' AND NOT r.truncated THEN r.result->'rows' END AS linhas,
               p.result->'rows' AS anteriores
             FROM celulas c
             LEFT JOIN LATERAL (SELECT * FROM estudo.notebook_runs t WHERE t.cell_id=c.id ORDER BY t.id DESC LIMIT 1) r ON true
             LEFT JOIN LATERAL (SELECT t.result FROM estudo.notebook_runs t WHERE t.cell_id=c.id AND t.id<r.id
                     AND t.cell_version=c.version AND t.frozen AND t.status='ok' AND NOT t.truncated
                     AND t.sql_text=btrim(c.content,chr(32)||chr(9)||chr(10)||chr(13)) ORDER BY t.id DESC LIMIT 1) p ON true
            ), linhas AS MATERIALIZED (
             SELECT c.cell_id, x->>'codigo' AS codigo,jsonb_build_object('codigo',x->'codigo','regra',x->'regra','nivel',x->'nivel',
                'unidade',x->'unidade','total',x->'total','impacto',x->'impacto','acao',x->'acao','corte',x->'corte','universo',x->'universo','atendidos',x->'atendidos') AS resumo,
               CASE WHEN x->>'lote' ~ '^[1-9][0-9]{0,3}$' THEN (x->>'lote')::integer END AS lote,
               CASE WHEN jsonb_typeof(x->'itens')='array' THEN
                CASE WHEN x->>'unidade'='provas' THEN jsonb_array_length(x->'itens')
                     WHEN x->>'unidade'='resultados' THEN
                       (SELECT CASE WHEN count(*)=0 THEN 0
                                WHEN bool_and(coalesce(i->>'afetados' ~ '^[1-9][0-9]{0,14}$',false)) THEN sum(CASE WHEN i->>'afetados' ~ '^[1-9][0-9]{0,14}$' THEN (i->>'afetados')::bigint END) END
                         FROM jsonb_array_elements(x->'itens') i)
                END
               END AS qtd
             FROM controles c CROSS JOIN jsonb_array_elements(CASE WHEN jsonb_typeof(c.linhas)='array' THEN c.linhas ELSE '[]'::jsonb END) x
            ), grupos AS (
             SELECT cell_id,codigo,resumo,count(*) AS num,
               (count(qtd)=count(*) AND count(distinct lote)=count(*) AND min(lote)=1 AND max(lote)=count(*)
                AND sum(qtd)::text=resumo->>'total' AND resumo->>'total' ~ '^[0-9]+$'
                AND resumo->>'nivel' IN ('BLOQUEIO','REVISÃO','COBERTURA')
                AND resumo->>'corte'=least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31')::text
                AND jsonb_typeof(resumo->'total')='number' AND length(resumo->>'regra')>0 AND length(resumo->>'acao')>0) AS valido
             FROM linhas GROUP BY cell_id,codigo,resumo
            ), resumo AS (
             SELECT cell_id,jsonb_agg(resumo ORDER BY codigo) AS linha, jsonb_object_agg(coalesce(codigo,''),resumo->>'nivel') AS niveis,
                 count(distinct codigo)=count(*) AND bool_and(valido IS TRUE) AS valido,sum(num) AS lotes,
                 count(*) FILTER (WHERE resumo->>'nivel'='BLOQUEIO' AND resumo->>'total'<>'0') AS bloqueios
             FROM grupos GROUP BY cell_id
            ), resumo_anterior AS (
             SELECT cell_id,jsonb_agg(jsonb_build_object('codigo',x->'codigo','unidade',x->'unidade','total',x->'total','corte',x->'corte') ORDER BY x->>'codigo') AS linhas
             FROM controles c CROSS JOIN jsonb_array_elements(CASE WHEN jsonb_typeof(c.anteriores)='array' THEN c.anteriores ELSE '[]'::jsonb END) x WHERE x->>'lote'='1' AND jsonb_typeof(x)='object' GROUP BY cell_id
            ), lista AS (
             SELECT c.cell_id,c.version,c.cell_order,c.source_key,c.source_key<>'mnt-2026-organizadores' AS obrigatoria,
                  coalesce(c.id,0) AS id,coalesce(c.frozen,false) AS frozen,c.started_at,
                  coalesce(c.status='ok' AND c.integra AND NOT c.truncated AND c.cell_version=c.version
                     AND c.row_count=s.lotes AND s.valido AND s.niveis @> c.regras AND jsonb_typeof(c.regras)='object' AND c.regras<>'{}'::jsonb
                     AND (c.started_at AT TIME ZONE 'America/Sao_Paulo')::date>=least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2027-01-01'),false) AS valid,
                  CASE WHEN s.valido OR s.niveis @> c.regras THEN s.linha ELSE '[]'::jsonb END AS rows,coalesce(a.linhas,'[]'::jsonb) AS previous,s.bloqueios
             FROM controles c LEFT JOIN resumo s USING(cell_id) LEFT JOIN resumo_anterior a USING(cell_id)
            ), pauta AS (
             -- Keep this set aligned with the maintenance manifest. New or missing checks require review.
             SELECT ARRAY[
                 'mnt-2026-cadastro','mnt-2026-geografia','mnt-2026-resultados','mnt-2026-idades',
                 'mnt-2026-categorias','mnt-2026-percursos','mnt-2026-coleta','mnt-2026-integridade'
             ]::text[] AS obrigatorias
            ), verificacao AS (
             SELECT array_agg(source_key::text) AS presentes,bool_and(valid AND frozen) AS completas,
                    coalesce(sum(bloqueios),0) AS bloqueadas
             FROM lista WHERE obrigatoria
            ), situacao AS (
             SELECT obrigatorias,bloqueadas,coalesce(completas AND obrigatorias <@ presentes
                  AND cardinality(obrigatorias)=cardinality(presentes),false) AS completa
             FROM pauta CROSS JOIN verificacao
            )
            SELECT jsonb_build_object(
              'checks',(SELECT coalesce(jsonb_agg(to_jsonb(l) ORDER BY cell_order),'[]'::jsonb) FROM lista l),
              'required_keys',obrigatorias,
              'ready',completa AND bloqueadas=0,
              'complete',completa,
              'blocked',bloqueadas,
              'final_cut',(now() AT TIME ZONE 'America/Sao_Paulo')::date>DATE '2026-12-31'
            )::text AS payload FROM situacao
        ",{},{datasource="runner_dba",timeout=12});
        return deserializeJSON(result.payload[1]);
    }
    public void function requireClear() {
        var audit=summary();
        if(!audit.complete)
            throw(type="StudyAccess.Validation",message="Rode e congele as consultas obrigatórias da seção Manutenção da base para o corte atual antes de validar esta etapa.");
        if(!audit.ready)
            throw(type="StudyAccess.Validation",message="A manutenção tem "&audit.blocked&" regras com bloqueios. Confira os detalhes no notebook e rode a verificação após corrigir a origem.");
        if(!audit.final_cut)
            throw(type="StudyAccess.Validation",message="O período de 2026 ainda está em andamento. Faça a verificação final após o encerramento de dezembro.");
    }
}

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
 FROM controles c CROSS JOIN jsonb_array_elements(c.linhas) x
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
 FROM controles c CROSS JOIN jsonb_array_elements(c.anteriores) x WHERE x->>'lote'='1' AND jsonb_typeof(x)='object' GROUP BY cell_id
), lista AS (
 SELECT c.cell_id,c.version,c.cell_order,coalesce(c.id,0) AS id,coalesce(c.frozen,false) AS frozen,c.started_at,
      coalesce(c.status='ok' AND c.integra AND NOT c.truncated AND c.cell_version=c.version
         AND c.row_count=s.lotes AND s.valido AND s.niveis @> c.regras AND jsonb_typeof(c.regras)='object' AND c.regras<>'{}'::jsonb
         AND (c.started_at AT TIME ZONE 'America/Sao_Paulo')::date>=least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2027-01-01'),false) AS valid,
      CASE WHEN s.valido OR s.niveis @> c.regras THEN s.linha ELSE '[]'::jsonb END AS rows,coalesce(a.linhas,'[]'::jsonb) AS previous,s.bloqueios
 FROM controles c LEFT JOIN resumo s USING(cell_id) LEFT JOIN resumo_anterior a USING(cell_id)
)
SELECT jsonb_build_object(
  'checks',coalesce(jsonb_agg(to_jsonb(l) ORDER BY cell_order),'[]'::jsonb),
  'ready',count(*)=9 AND bool_and(valid AND frozen AND bloqueios=0),
  'complete',count(*)=9 AND bool_and(valid AND frozen),
  'blocked',coalesce(sum(bloqueios),0),
  'final_cut',(now() AT TIME ZONE 'America/Sao_Paulo')::date>DATE '2026-12-31'
)::text AS payload FROM lista l

from ops import *
from comum import query
audit="""WITH usados AS MATERIALIZED (
 SELECT DISTINCT (i->>'id_evento')::int AS id_evento FROM estudo.notebook_runs r
 CROSS JOIN jsonb_array_elements(r.result->'rows')x CROSS JOIN jsonb_array_elements(x->'itens')i
 WHERE r.id IN(375,376) AND x->>'codigo' IN ('g03','g07','g06','o03')
), nao_encontrados AS (
 SELECT (i->>'id_evento')::int AS id_evento FROM estudo.notebook_runs r
 CROSS JOIN jsonb_array_elements(r.result->'rows')x CROSS JOIN jsonb_array_elements(x->'itens')i
 WHERE r.id=375 AND x->>'codigo'='g03'
 EXCEPT
 SELECT (i->>'id_evento')::int AS id_evento FROM estudo.notebook_runs r
 CROSS JOIN jsonb_array_elements(r.result->'rows')x CROSS JOIN jsonb_array_elements(x->'itens')i
 WHERE r.id=382 AND x->>'codigo'='g03'
), controles AS (
 SELECT e.id_evento, count(d.id_localidade) AS n, bool_and(c.id_localidade=e.id_localidade AND c.nome_cidade=e.cidade AND c.uf=e.estado AND d.id_localidade=e.id_localidade) AS ok
 FROM nao_encontrados x JOIN public.tb_evento_corridas e USING(id_evento)
 LEFT JOIN public.tbbi_dim_localidade d ON upper(d.nome_cidade)=upper(e.cidade) AND upper(d.estado)=upper(e.estado)
 LEFT JOIN public.tb_cidades c ON e.cod_cidade=c.cod_cidade
 GROUP BY 1
)
SELECT jsonb_build_object(
 'controles',(SELECT jsonb_build_array(count(*),count(*) FILTER(WHERE n=1 AND ok)) FROM controles),
 'sem_fonte',(SELECT count(*) FROM usados e JOIN public.tb_evento_corridas t USING(id_evento) WHERE e.id_evento IN(37766,49860) AND t.cod_cidade IS NULL),
 'nota',(SELECT jsonb_build_array(version,md5(content),length(content)) FROM estudo.notebook_cells WHERE id=478),
 'qtd',(SELECT count(*) FROM estudo.notebook_cells WHERE notebook_id=70 AND NOT archived),
 'amostra',(SELECT jsonb_agg(jsonb_build_array(id_evento, n,cond)) FROM (SELECT id_evento, count(*) n, count(*) FILTER (WHERE idade_range IS NOT NULL) AS cond FROM public.tb_resultados WHERE id_evento IN(40060,50125,50078) AND homologado AND concluinte AND status_final=0 GROUP BY 1)t))::text AS payload"""
result=query(audit)
print(result,flush=True)
print(cf('''m=new estudo.includes.StudyMaintenance();d=m.summary();failed=[];n=0;for(c in d.checks){n+=arraylen(c.rows);for(r in c.rows)if(r.nivel=="BLOQUEIO" && r.total>0)arrayAppend(failed,[r.codigo,r.total]);} report={"blocked":d.blocked,"ready":d.ready,"complete":d.complete,"rules":n,"failed":failed};'''))

from tbase import *
# Scope uses the frozen i06 items, then verifies simple ranges against the current source.
base="""WITH lote AS MATERIALIZED (
    SELECT (x->>'id_evento')::integer AS id_evento,x->>'categoria' AS categoria,
           (l->>'minimo')::integer AS minimo,(l->>'maximo')::integer AS maximo,
           (x->>'total')::integer AS total
    FROM estudo.notebook_runs n
    JOIN estudo.notebook_cells c ON c.id=n.cell_id AND c.version=n.cell_version
    CROSS JOIN LATERAL jsonb_array_elements(n.result->'rows') l
    CROSS JOIN LATERAL jsonb_array_elements(l->'itens') x
    WHERE n.id=477 AND n.cell_id=508 AND n.status='ok' AND n.frozen AND NOT n.truncated
      AND NOT c.archived AND c.notebook_id=70 AND n.sql_text=trim(c.content)
      AND md5(c.content)='92ba8a77881ae91f58fb3ca541065c0d'
), eventos AS MATERIALIZED (
    SELECT e.id_evento,e.data_final
    FROM public.tb_evento_corridas e
    WHERE e.id_evento IN (SELECT id_evento FROM lote)
      AND e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
), por_categoria AS MATERIALIZED (
    SELECT r.id_evento,r.percurso,r.sexo,trim(r.nome_categoria) AS categoria,r.idade_range AS anterior,
           count(*) AS n,
           array_agg(r.id_resultado ORDER BY r.id_resultado) AS ids
    FROM eventos e JOIN public.tb_resultados r USING(id_evento)
    WHERE r.status_final=0 AND r.homologado AND r.concluinte
    GROUP BY 1,2,3,4,5
), vizinhos AS MATERIALIZED (
    SELECT DISTINCT id_evento,percurso,sexo,lower(anterior) AS inicio
    FROM por_categoria WHERE NOT isempty(anterior)
), candidatos AS MATERIALIZED (
    SELECT p.*,l.minimo,l.maximo,public.extrair_faixa_etaria(p.categoria)::int4range AS nova,
        v.inicio IS NOT NULL AS colide,
        w.inicio IS NOT NULL AS proxima
    FROM por_categoria p JOIN lote l USING(id_evento,categoria)
    LEFT JOIN vizinhos v ON v.id_evento=p.id_evento AND v.sexo=p.sexo AND v.percurso=p.percurso AND v.inicio=l.maximo
    LEFT JOIN vizinhos w ON w.id_evento=p.id_evento AND w.sexo=p.sexo AND w.percurso=p.percurso AND w.inicio=l.maximo+1
    WHERE p.anterior=int4range(l.minimo,l.maximo,'[)')
), decisoes AS (
    SELECT *, CASE WHEN nova IS DISTINCT FROM int4range(minimo,maximo,'[]') THEN 'revisar_codigo'
                   WHEN colide THEN 'revisar_sobreposicao'
                   WHEN NOT proxima THEN 'revisar_vizinha'
                   ELSE 'corrigir' END AS destino
    FROM candidatos
)
"""
resumo="""SELECT jsonb_build_object('filas',(select jsonb_agg(to_jsonb(t)) from (SELECT destino,count(*) AS grupos,sum(n) AS n,count(distinct id_evento) provas FROM decisoes GROUP BY 1)t),
 'controle',(SELECT jsonb_build_array(count(*),sum(total),count(distinct id_evento))from lote),
 'md',(SELECT md5(string_agg(id::text||'/'||id_evento::text||'/'||categoria||'/'||anterior::text||'/'||nova::text,'|' ORDER BY id)) FROM decisoes CROSS JOIN LATERAL unnest(ids) AS u(id) WHERE destino='corrigir'),
 'casos',(select jsonb_agg(jsonb_build_array(id_evento,categoria,percurso,n,destino)) from decisoes where id_evento in (41096,39973,36711,41592) and categoria in ('M-36-41','F3140','M1617','F3640','M3640')))::text AS payload"""
if __name__=='__main__':print(go('idade_sim',base+resumo))

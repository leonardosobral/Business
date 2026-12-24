from verificar import *
s="""WITH orig AS MATERIALIZED (
 SELECT id_evento,percurso,modalidade,count(*) AS ins, count(*) filter(where homologado AND concluinte AND status_final=0) AS ok
 FROM public.tb_resultados
 GROUP BY 1,2,3
), pares AS (
 SELECT o.*, round(o.percurso) AS inteiro, s.id_resultado_resumo AS chave, s.concluintes AS q, s.inscritos AS n,
 count(*) OVER(PARTITION BY o.id_evento,round(o.percurso),o.modalidade) AS duplas,
 min(o.percurso) OVER(PARTITION BY o.id_evento,round(o.percurso))<>max(o.percurso) OVER(PARTITION BY o.id_evento,round(o.percurso)) AS mistura,
 e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS anual,
 e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2025-01-01' AND DATE '2025-12-31' AS passado,
 p.tipo_corrida IS DISTINCT FROM s.tipo_corrida AS tipo, p.id_evento IS NULL AS semper, p.tipo_corrida is null AS semtipo
 FROM orig o LEFT JOIN public.tb_resultados_resumo s ON s.id_evento=o.id_evento AND s.percurso=round(o.percurso) AND s.modalidade=o.modalidade
 LEFT JOIN public.tb_evento_corridas e ON e.id_evento=o.id_evento
 LEFT JOIN public.tb_evento_corridas_percursos p ON p.id_evento=o.id_evento AND p.percurso_evento=o.percurso
), dados AS MATERIALIZED (SELECT *,percurso<>inteiro AS frac,chave IS NOT NULL AND duplas=1 AND ok=q AND ins=n AS exato FROM pares)
SELECT jsonb_build_object(
 'todos',(select count(*) from dados),
 'sem_resumo',(select count(*) from dados where chave is null),
 'sem_origem',(select count(*) from public.tb_resultados_resumo r where not exists (select from dados d where d.chave=r.id_resultado_resumo)),
 'dif_total',(select count(*) from dados where chave is not null and not exato),
 'medidas',(select jsonb_agg(to_jsonb(t)) from (select periodo, count(*) as linhas,count(distinct id_evento) AS eventos,sum(ok) AS elegiveis,
 count(*) filter(where exato) as alinhados, sum(ok) filter(where exato) as classificaveis,
 count(*) filter(where duplas>1) AS colisao,count(*) filter(where chave is null) AS sem_resumo,
 count(distinct id_evento) filter(where mistura) AS mistura, count(*) filter(where tipo) AS tipo, count(*) filter(where semper) AS semper, count(*) filter(where semtipo) AS semtipo,
 sum(ok) filter(where inteiro=0) AS zerado,sum(ok) filter(where inteiro=21) AS meia,sum(ok) filter(where inteiro=42) AS maratona
 from dados cross join lateral (values ('geral',true),('2026',anual),('2025',passado)) v(periodo,ativa)
 where frac and ativa group by periodo) t),
 'dists',(select jsonb_agg(to_jsonb(t)) from (select percurso,inteiro,count(distinct id_evento) AS eventos,sum(ok) AS elegiveis from dados where frac and anual group by 1,2 order by sum(ok) desc limit 10)t),
 'excecoes',(select jsonb_agg(to_jsonb(t)) from (select id_evento,percurso,inteiro,ok,q,n,ins,duplas from dados where frac and not exato order by ok desc limit 15)t))::text AS payload"""
if __name__=='__main__':
 m=query(s);keep('impacto',m);print(m)

from filer477 import *
cell={x['id']:x['s'].strip().rstrip(';') for x in le('controles_r2')['c']}
def validar():
 sql="""WITH d AS MATERIALIZED ("""+cell[481]+"""),
 prev AS (select (x->>'evento_a')::int evento_a, (x->>'evento_b')::int evento_b,x AS dados FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x WHERE r.id=393 AND r.cell_id=481 AND r.frozen),
 comp AS MATERIALIZED (select id_resultado,count(*) AS n, count(*) filter (where id_evento=33084) AS sp,count(*) filter (where id_evento=37644) AS ba from estudo.vw_resultados_comparativo_2025_2026_20261216_r2 where id_resultado between 32568528 and 32570086 group by 1)
 SELECT jsonb_build_object('pares',(SELECT count(*) FROM d),
 'criticos',(SELECT count(*) from d FULL JOIN prev c USING(evento_a,evento_b) WHERE d.decisao IS NULL OR d.decisao IS DISTINCT FROM (c.dados->>'decisao') OR (d.decisao='contar_uma_vez' AND to_jsonb(d) IS DISTINCT FROM c.dados)),
 'reservas',(SELECT jsonb_build_array(count(*),sum(retirar),sum(retirar) FILTER(WHERE e.ativo)) FROM d JOIN public.tb_evento_corridas e ON e.id_evento=d.reserva WHERE d.decisao='contar_uma_vez'),
 'hoje',(SELECT jsonb_build_array(count(*),count(*) FILTER (WHERE id_evento=33084),count(*) FILTER (WHERE id_evento=37644)) FROM public.tb_resultados WHERE id_resultado between 32568528 and 32570086),
 'r2',(select jsonb_build_array(sum(n),sum(sp),sum(ba),count(*)filter(where n=2 and sp=1 and ba=1))from comp),
 'agenda',(select jsonb_agg(jsonb_build_array(id_evento,ano,concluintes)) FROM estudo.edicoes_2025_2026_20261216_r2 WHERE id_evento IN (33084,37644)),
 'data',now() at time zone 'America/Sao_Paulo')::text AS payload"""
 print(ler477('predecisao',sql),flush=True)
def triagem():
 s=cell[480].replace("least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31')","DATE '2026-12-16'")
 sql="""WITH d AS MATERIALIZED ("""+s+"""),
 prev AS (select (x->>'evento_a')::int evento_a, (x->>'evento_b')::int evento_b,x AS dados FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x WHERE r.id=386 AND r.cell_id=480 AND r.frozen)
 SELECT jsonb_build_object('pares',(SELECT count(*) FROM d),'antes',(SELECT count(*) FROM prev),
 'mudaram',(SELECT jsonb_agg(jsonb_build_array(evento_a,evento_b, c.dados is null, d.evento_a is null)) from d FULL JOIN prev c USING(evento_a,evento_b) WHERE to_jsonb(d) IS DISTINCT FROM c.dados))::text AS payload"""
 print(ler477('pretriagem',sql),flush=True)
if __name__=='__main__':
 validar()
 triagem()

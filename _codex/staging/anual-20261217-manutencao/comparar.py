from conferir import *
def diff():
 sql="""WITH r AS MATERIALIZED(SELECT (x->>'reserva')::int id_evento FROM estudo.notebook_runs nr CROSS JOIN jsonb_array_elements(nr.result->'rows')x WHERE nr.id=495 and x->>'decisao'='contar_uma_vez'),novas AS MATERIALIZED(
 SELECT e.id_evento,e.data_final,e.nome_evento,e.ativo,e.pais FROM public.tb_evento_corridas e where (pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo AND NOT EXISTS(SELECT 1 FROM r WHERE r.id_evento=e.id_evento))
 ),velhas AS MATERIALIZED(select id_evento,data_final,nome_evento,concluintes from estudo.edicoes_2025_2026_20261216_r2 where ano=2026 and na_janela),
 delta as (select id_evento,coalesce(v.nome_evento,n.nome_evento)nome,v.data_final anterior,n.data_final nova,v.concluintes,e.ativo,e.pais,e.data_final,e.estado
 from novas n full join velhas v using (id_evento) LEFT JOIN public.tb_evento_corridas e using(id_evento)
 where n.id_evento is null or v.id_evento is null OR n.data_final<>v.data_final),
 lotes as (select jsonb_agg(to_jsonb(d)) x from delta d)
 select jsonb_build_object('delta',(select x from lotes),'conferir',(select jsonb_agg(jsonb_build_array(r.id_evento,r.sexo,r.nome_categoria,count)) from (select id_evento,sexo,nome_categoria,count(*) from public.tb_resultados where id_evento=49526 group by 1,2,3)r),
 'caem',(select jsonb_build_array(count(*),count(distinct id_resultado),count(*) filter(where id_evento=33084)) from public.tb_resultados where id_resultado between 32568528 and 32570086),
 'versoes',(select jsonb_agg(jsonb_build_array(c.id,c.version,c.notebook_id,r.id,r.frozen,r.status,md5(r.result::text),md5(c.content),r.sql_text=trim(c.content))) from estudo.notebook_cells c join estudo.notebook_runs r on r.cell_id=c.id where r.id in (492,495,496,497)))::text AS payload"""
 r=query(sql);store('delta',r);print(r)
if __name__=='__main__':diff()

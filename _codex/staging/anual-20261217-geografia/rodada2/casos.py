from verificar import *
m=query("""with amostra as (
 select e.id_evento,e.nome_evento as prova,e.data_final,e.ativo,e.pais
 from tb_evento_corridas e where e.id_evento in (33016,47858,46568,41599,38628,45016,40551,38132,37982))
select jsonb_build_object('eventos',(SELECT jsonb_agg(jsonb_build_object('id',a.id_evento,'prova',a.prova,
 'origem',(select jsonb_agg(to_jsonb(t)) from (select percurso,modalidade,count(*) as i,count(*) filter(where homologado and concluinte and status_final=0) as c from tb_resultados r where r.id_evento=a.id_evento group by 1,2 order by 1,2)t),
 'resumo',(select jsonb_agg(jsonb_build_array(percurso,modalidade,inscritos,concluintes)) from tb_resultados_resumo r where r.id_evento=a.id_evento),
 'r25',(select jsonb_agg(jsonb_build_array(percurso,modalidade,inscritos,concluintes)) from tb_resultados_resumo_2025 r where r.id_evento=a.id_evento and sexo is null))) from amostra a),
 'situacao',(select count(distinct id_resultado_resumo) from public.tb_resultados_resumo),
 'view',(select pg_get_viewdef('public.vw_evento_corridas'::regclass,false)),
 'total',(select count(*) from public.tb_resultados_resumo))::text AS payload""")
keep('casos',m)
print(m['total'],m['situacao'])
for a in m['eventos']:
 print(a['id'],a['prova'][:50],[(r['percurso'],r['modalidade'],r['c']) for r in a['origem'] if r['percurso'] and r['percurso']%1][:6],(a['resumo'] or [])[:7])

from filer477 import *
r=ler477('referencias0015',"""WITH problemas AS (
 select (j->>'id_evento')::int AS id_evento, sum((j->>'afetados')::int) n, sum((j->>'sem_nascimento')::int) sem
 from estudo.notebook_runs r cross join lateral jsonb_array_elements(r.result->'rows') l cross join lateral jsonb_array_elements(l->'itens') j
 where r.id=483 and r.cell_id=509 and r.frozen and j->>'categoria' in ('M0015','F0015')
 group by 1
), cad as materialized (
 select e.id_evento,e.nome_evento,e.url_resultado,p.n,p.sem,x.concluintes,x.nasc
 from problemas p join public.tb_evento_corridas e using(id_evento)
 cross join lateral (select count(*) concluintes,count(data_nascimento) nasc from public.tb_resultados t where t.id_evento=e.id_evento and t.homologado and t.concluinte and t.status_final=0) x
)
select jsonb_build_object('fichas',(select jsonb_agg(jsonb_build_array(id_evento,url_resultado))from cad where id_evento in (46804,40541,41495,41064)), 'geral',(select jsonb_build_array(sum(n),sum(sem),count(*),count(*) filter(where n=concluintes and nasc=0),sum(n) filter(where n=concluintes and nasc=0)) from cad),'grupos',(select jsonb_agg(jsonb_build_array(id_evento,nome_evento,n,concluintes))from cad where n=concluintes and nasc=0))::text AS payload""")
print(r['fichas'],r['geral'],r['grupos'][:6])

from contexto import *
def dados():
 q="""WITH alvos AS MATERIALIZED (SELECT e.id_evento,e.xmin::text AS rev,e.data_final,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,md5((to_jsonb(e)-ARRAY['cidade','estado','id_localidade','cod_cidade','pais','nome_evento_full_text'])::text) other
 FROM public.tb_evento_corridas e WHERE e.ativo AND e.pais='BR' AND e.data_final BETWEEN '2026-01-01' AND '2026-12-17' AND e.cod_cidade IS NULL), base AS (
 SELECT a.*, t.cod_cidade AS ibge,t.uf AS uf_ibge,t.nome_cidade AS municipio,b.nome_cidade AS dim,b.estado AS uf_bi,
 (select count(*) from public.tb_evento_geocoding g where g.id_evento=a.id_evento AND (g.status='running' OR g.lease_until IS NOT NULL)) AS em_uso FROM alvos a LEFT JOIN public.tb_cidades t using(id_localidade) LEFT JOIN public.tbbi_dim_localidade b using(id_localidade))
 SELECT jsonb_build_object('fila',jsonb_agg(to_jsonb(p) order by p.id_evento),
 'detalhe',(select jsonb_agg(jsonb_build_array(column_name,data_type,character_maximum_length)) from information_schema.columns where table_schema='public' and table_name='tb_cidades'),
 'mt',(select jsonb_agg(to_jsonb(t)) from public.tb_cidades t WHERE t.nome_cidade='Sorriso'),
 'geo',(select jsonb_agg(jsonb_build_array(id_evento,src,estado)) from (select id_evento,count(*) src, max(status) estado from public.tb_evento_geocoding where id_evento in (select id_evento from alvos) group by 1) a))::text AS payload FROM base p"""
 x=query(q);save('antes',x)
 print(len(x['fila']),x['detalhe'],x['mt'],len(x['geo']))
 print('em uso',sum(t['em_uso'] for t in x['fila']),'linhas fora',[(t['id_evento'],t['cidade'],t['estado']) for t in x['fila'] if t['id_evento'] not in F and (not t['ibge'] or t['uf_ibge']!=t['uf_bi'] or t['estado']!=t['uf_ibge'] or t['municipio']!=t['dim'] or t['cidade'].upper()!=t['municipio'].upper())][:6])
if __name__=='__main__':dados()

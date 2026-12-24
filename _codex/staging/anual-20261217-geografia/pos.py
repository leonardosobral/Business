from aplicar import *
q="""WITH fichas AS MATERIALIZED (
 SELECT e.id_evento,e.cidade,e.estado,e.pais,e.cod_cidade,e.id_localidade,e.ativo,e.xmin::text AS rev,md5((to_jsonb(e)-ARRAY['cidade','estado','id_localidade','cod_cidade','pais','nome_evento_full_text'])::text) AS other,
 c.cod_cidade AS codref,c.nome_cidade AS nomeref,c.uf AS ufref,b.estado AS ufbi,b.nome_cidade AS nomebi
 FROM public.tb_evento_corridas e LEFT JOIN public.tb_cidades c ON c.id_localidade=e.id_localidade LEFT JOIN public.tbbi_dim_localidade b ON b.id_localidade=e.id_localidade AND b.nome_pais='Brasil'
 WHERE e.id_evento in ("""+','.join(map(str,B))+""")), abertos AS (
 SELECT e.id_evento,e.ativo,e.resultado_completo,e.url_inscricao,e.url_hotsite,e.url_regulamento,e.urls_inscricao_adicionais,
 (select count(*) from public.tb_resultados r where e.id_evento=r.id_evento) AS brutos,
 (select count(*) from public.tb_resultados r where e.id_evento=r.id_evento AND r.concluinte IS TRUE AND r.status_final=0 AND r.homologado IS TRUE) AS aptos,
 (select count(*) from public.tb_resultados r where e.id_evento=r.id_evento and (tempo_bruto>TIME '00:00:00' or tempo_total>TIME '00:00:00')) AS tempos,
 (select array_agg(distinct r.status_final) from public.tb_resultados r where e.id_evento=r.id_evento) AS status FROM public.tb_evento_corridas e WHERE id_evento IN (59878,59220,46854,49634))
SELECT jsonb_build_object('fichas',(SELECT jsonb_agg(to_jsonb(f)) from fichas f),'abertos',(SELECT jsonb_agg(to_jsonb(a)) from abertos a),'tipo4',(select descricao_status_final from public.tb_tipos_status_final where id_tipo_status_final=4))::text as payload"""
x=query(q)
post={r['id_evento']:r for r in x.pop('fichas')}
print(x)
assert set(post)==set(B)
errors=[]
for k,t in post.items():
 src=B[k]
 target=correcoes.get(k,dict(city=src['cidade'],uf=src['estado'],pais=src['pais'],mid=src['id_localidade'],cod=src['ibge']))
 exp=(target['city'],target['uf'],target['pais'],target['mid'] if k!=47565 else read('municipios-aplicado')['mt'],target['cod'])
 obt=tuple(t[n] for n in ('cidade','estado','pais','id_localidade','cod_cidade'))
 if not (exp==obt and t['ativo'] and t['other']==src['other']):errors.append((k,'ficha'))
 if k in pend:
  if src['rev']!=t['rev']:errors.append((k,'rev'))
 elif k!=47128:
  if not (t['cod_cidade']==t['codref'] and t['nomebi']==t['nomeref'] and t['cidade'].upper()==t['nomebi'].upper() and t['estado']==t['ufbi']==t['ufref']):errors.append((k,'bi'))
print('Verificação independente',len(post),'divergências',len(errors),errors[:15])
assert not errors
save('validado',dict(x,revisados=len(post),divergencias=errors))

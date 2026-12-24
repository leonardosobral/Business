from contexto import *
q="""SELECT jsonb_build_object('eventos',(SELECT jsonb_agg(jsonb_build_object('id',id_evento,'rev',xmin::text,'end',endereco,'det',left(regexp_replace(descricao,'<[^>]+>',' ','g'),410),'lat',latitude,'lon',longitude,'loc',left(localizacoes::text,350),'pista',left(resumo,180),'reg',split_part(url_regulamento,'?',1),'hash',md5((to_jsonb(e)-ARRAY['cidade','estado','id_localidade','cod_cidade','pais','nome_evento_full_text'])::text),'url',case when id_evento in (43488,59220,46854) then url_resultado end)) from public.tb_evento_corridas e WHERE e.id_evento in ("""+ids+""")),
 'mun',(select jsonb_agg(jsonb_build_array(t.id_localidade,t.nome_cidade,t.uf,t.cod_cidade,b.nome_cidade, b.estado)) from public.tb_cidades t left join public.tbbi_dim_localidade b on b.id_localidade=t.id_localidade and b.nome_pais='Brasil'),
 'trigs',(SELECT jsonb_agg(pg_get_functiondef(tgfoid)) FROM pg_trigger WHERE tgrelid='public.tb_evento_corridas'::regclass AND NOT tgisinternal AND tgname not in ('circuito_fora_do_vinculo_edicao','trg_tb_evento_corridas_full_text')),
 'sequencia',(SELECT jsonb_build_array(max(id_localidade),(select last_value from public.tbbi_dim_localidade_id_localidade_seq)) from public.tbbi_dim_localidade),
 'pais',(SELECT jsonb_agg(distinct jsonb_build_array(pais,estado,cidade)) FROM public.tb_evento_corridas WHERE pais like 'VE%' or cidade ilike '%uairén%'),
 'geo',(select jsonb_agg(jsonb_build_array(id_evento,id,xmin::text)) from public.tb_evento_geocoding where id_evento in ("""+ids+""")))::text AS payload"""
a=query(q)
save('fatos',a)
print('Paises',str(a['pais'])[:300],a['sequencia'], len(a['mun']))
for i in sorted(a['eventos'],key=lambda x:x['id']):
 if F[i['id']]['local'] is None:print(i['id'],str([v for k,v in i.items() if k not in ('id','rev','hash') and v])[:180])

from revisar33 import *
def build33():
 c=read33('info')['casos']
 assert len(c)==len(D) and set(D)=={x['id'] for x in c}
 for x in c:
  r=D[x['id']]
  assert x['cod']==None and x['idd']==x['local']==r['localidade'] and x['ibge']==r['ibge_por_id']
  assert (x['cid'],x['uf'],x['nome'],x['no'],x['ufref'])==(r['cidade'],r['uf'],r['prova'],r['sugestao'],r['uf'])
  assert x['ativo'] and x['pais']=='BR' and not (x['coord'] or x['lease'] or x['fields'])
  assert x['status']=='city_suggestion' and not any(z[0]=='needs_review' for z in x['targets'] or [])
 vals=',\n'.join("("+','.join([str(r['id']),lit(r['xmin']),str(r['gid']),str(r['rev'])])+')' for r in c)
 raw=(M/'locais-01.sql').read_text()
 dim=raw[raw.index('mun AS MATERIALIZED ('):raw.index('vivos AS MATERIALIZED (')]
 sql="""WITH pedidos(chave,rev,gid,ver) AS (VALUES
 """+vals+"""
 ), fila AS MATERIALIZED (
 SELECT (i->>'id_evento')::int AS id_evento, i->>'cidade' AS orig, i->>'sugestao' AS nova, i->>'uf' AS uf,
 (i->>'id_candidato')::int AS id_l, (i->>'conclusoes')::int AS n, (i->>'ibge_por_id')::int AS ibge,
 i->>'prova' AS titulo, (i->>'data')::date AS dia
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') w CROSS JOIN jsonb_array_elements(w->'itens') i
 WHERE r.id=462 AND r.cell_id=470 AND c.version=r.cell_version AND c.version=3 AND r.frozen AND r.status='ok'
 AND NOT c.archived AND NOT r.truncated AND r.sql_text=trim(c.content)
 AND md5(c.content)='dd56a33b3fbbda3640b9bbbfee6d62cc' AND w->>'codigo'='g03'
 AND i->>'localidade'=i->>'id_candidato' AND i->>'cidade_por_id'=i->>'sugestao' AND i->>'uf_por_id'=i->>'uf'
 AND r.id=(SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=470)
 ), """+dim+"""
 lote AS MATERIALIZED (
 SELECT e.id_evento,e.xmin::text AS rev,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,e.nome_evento,e.data_final,
 d.nome_cidade AS nova_cidade,d.cod_cidade AS codigo,e.id_localidade AS local_novo,e.pais AS novo_pais,e.estado AS nova_uf,
 a.n AS conclusoes,g.id AS geoid,g.proposal_revision AS geo_rev,md5(coalesce(e.localizacoes::text,'')) AS hloc,
 md5((to_jsonb(e)-ARRAY['cidade','cod_cidade','nome_evento_full_text'])::text) AS restante
 FROM fila a JOIN pedidos p ON p.chave=a.id_evento JOIN public.tb_evento_corridas e ON e.id_evento=p.chave AND e.xmin::text=p.rev
 JOIN depara d ON d.id_localidade=e.id_localidade AND d.uf=e.estado AND d.unico AND d.nome_cidade=a.nova AND d.cod_cidade=a.ibge
 JOIN public.tb_evento_geocoding g ON g.id_evento=e.id_evento AND g.id=p.gid AND g.proposal_revision=p.ver
 WHERE e.ativo AND e.pais='BR' AND e.estado=a.uf AND e.cidade=a.orig AND e.cod_cidade IS NULL AND e.id_localidade=a.id_l
 AND e.nome_evento=a.titulo AND e.data_final=a.dia AND d.nome_cidade<>e.cidade
 AND regexp_replace(upper(unaccent(e.cidade)),'[^A-Z0-9]','','g')=regexp_replace(upper(unaccent(d.nome_cidade)),'[^A-Z0-9]','','g')
 AND e.latitude IS NULL AND e.longitude IS NULL AND nullif(trim(e.coordenadas),'') IS NULL
 AND g.status='city_suggestion' AND g.lease_until IS NULL AND g.lease_token IS NULL
 AND NOT EXISTS(SELECT FROM public.tb_evento_geocoding gg WHERE gg.id_evento=e.id_evento AND (gg.id>g.id OR gg.lease_until IS NOT NULL OR gg.status='running'))
 AND NOT EXISTS(SELECT FROM jsonb_array_elements(g.decision->'targets') f WHERE f->>'status'='needs_review')
 AND NOT EXISTS(SELECT FROM jsonb_array_elements(g.decision->'enrichment'->'fields') f WHERE f->>'status'='needs_review')
 AND EXISTS (SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)
 )"""
 assert not (out/'antes.json').exists()
 (out/'lote.sql').write_text(sql)
 v=query(sql+""" SELECT jsonb_build_object('n',count(*),'sum',sum(conclusoes),'ids',jsonb_agg(id_evento ORDER BY id_evento),'sha',encode(sha256(convert_to(string_agg(to_jsonb(l)::text,'|' ORDER BY id_evento),'UTF8')),'hex'))::text AS payload FROM lote l""")
 print(v['n'],v['sum'],set(D)-set(v['ids'] or []),v['sha'])
 assert v['n']==33 and set(v['ids'])==set(D) and v['sum']==23258
 save33('antes',v)
if __name__=='__main__':build33()

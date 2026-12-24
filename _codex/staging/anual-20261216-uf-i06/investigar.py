from obter import *
age=next(x['s'] for x in ler('origem')['consultas'] if x['id']==473)
assert "upper(faixa)=maximo" in age
base=age[age.index('WITH janela'):age.index('), medidas AS')]+"""), alvo AS MATERIALIZED (
 SELECT (x->>'id_evento')::int AS id_evento FROM estudo.notebook_runs r CROSS JOIN LATERAL jsonb_array_elements(r.result->'rows')t CROSS JOIN LATERAL jsonb_array_elements(t->'itens')x WHERE r.id=399 AND r.cell_id=473 AND r.frozen AND t->>'codigo'='i06'
), med AS MATERIALIZED (
 SELECT r.id_evento,trim(r.nome_categoria) AS cat,lower(r.idade_range) AS lo,upper(r.idade_range) AS hi,
  CASE WHEN r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120 THEN 2026-extract(year FROM r.data_nascimento)::int END AS idade,
  r.idade_range AS faixa,coalesce(v.na_janela,false) AS anual
 FROM public.tb_resultados r JOIN eventos e USING(id_evento) JOIN alvo USING(id_evento)
 LEFT JOIN estudo.edicoes_2025_2026_20261216_r2 v ON r.id_evento=v.id_evento AND v.ano=2026
 WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.idade_range IS NOT NULL
), dados AS MATERIALIZED (
 SELECT id_evento,cat,lo,hi,anual,count(*) AS n,count(idade) AS nascimento,
 count(*) FILTER(WHERE idade=hi) AS ultimo,
 count(*) FILTER(WHERE idade<lo OR idade>hi) AS fora,
 count(*) FILTER(WHERE idade=hi-1) AS penultimo
 FROM med GROUP BY 1,2,3,4,5
), grupos AS MATERIALIZED (
 SELECT d.*,regexp_match(upper(cat),'^(?:[MF][ -]?)?([0-9]{2})[ /-]?([0-9]{2})$') AS lim FROM dados d
), erros AS MATERIALIZED (
 SELECT * FROM grupos WHERE lo=lim[1]::int AND hi=lim[2]::int AND hi-lo BETWEEN 1 AND 90
), func AS MATERIALIZED (SELECT cat,public.extrair_faixa_etaria(cat)::int4range AS previsto FROM (SELECT DISTINCT cat FROM erros) c)
"""
stats=base+""" SELECT jsonb_build_object(
 'faixas',(SELECT jsonb_agg(jsonb_build_array(id_evento,cat,lo,hi,anual,n,nascimento,ultimo,fora,penultimo) ORDER BY id_evento,lo,cat) FROM erros),
 'funcao',(SELECT jsonb_object_agg(cat,previsto::text) FROM func),
 'viz',(SELECT jsonb_agg(jsonb_build_array(id_evento,lo,hi,left(upper(cat),1),n)) FROM grupos WHERE lim is not null AND hi IS NOT NULL AND hi>lo),
 'controle',(SELECT jsonb_agg(jsonb_build_array(lo,hi,sum_n,ev)) FROM (SELECT lo,hi,sum(n) sum_n,count(distinct id_evento) ev FROM grupos WHERE lo=lim[1]::int AND hi=lim[2]::int+1 GROUP BY 1,2)z)
 )::text AS payload"""
context=f"""SELECT jsonb_agg(jsonb_build_object('id',e.id_evento,'endereco',left(e.endereco,140),'local',left(e.localizacoes::text,120),'lat',e.latitude,'lon',e.longitude,'geo',EXISTS(SELECT 1 FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento),'local_txt',left(regexp_replace(coalesce(nullif(e.descricao_original,''),e.descricao),'<[^>]+>','','g'),220),'reg',e.url_regulamento,'link',e.url_wiclax,'outros',(SELECT jsonb_agg(distinct (z.cidade||'/'||z.estado)) FROM public.tb_evento_corridas z WHERE z.id_agrega_evento=e.id_agrega_evento AND z.id_evento<>e.id_evento AND z.ativo)) order by e.id_evento)::text AS payload FROM public.tb_evento_corridas e JOIN {geo} x USING(id_evento)"""
if __name__=='__main__':
 if 'geo' in sys.argv:
  v=get('detalhes',context)
  print('detalhes',len(v),flush=True)
 if 'idade' in sys.argv:
  v=get('i06',stats)
  print('grupos',len(v['faixas']),sum(x[5] for x in v['faixas']),flush=True)

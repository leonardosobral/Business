from calendario import *
def juntar(pre,q):
 if not pre:return q
 if re.search('^WITH ',q,flags=re.M):
  return pre+',\n'+re.sub('^WITH ','',q,1,flags=re.M)
 return pre+'\n'+q
def fato(i):
 idade=i in (357,479)
 local=i in (465,467)
 pref='' if not idade else ', sem_idade AS MATERIALIZED ('+src(521).split(', sem_idade AS MATERIALIZED (')[1].split('\n, confirmacao_pr AS MATERIALIZED')[0]
 if local:pref+=""", locais17 AS (
 SELECT upper(estado) AS uf,upper(nome_cidade) AS cidade,min(id_localidade) AS chave17
 FROM public.tbbi_dim_localidade GROUP BY upper(estado),upper(nome_cidade)
)"""
 pref+=""", fato_pr AS NOT MATERIALIZED (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,r.pcd,r.homologado AS resultado_homologado,
 r.modalidade,r.data_nascimento,e.data_final AS data_evento"""
 if idade:pref+=""", CASE WHEN s.id_evento IS NOT NULL AND r.data_nascimento IS NULL AND r.nome_categoria=r.sexo||'0015'
       THEN NULL::int4range ELSE coalesce(a.idade_range,r.idade_range) END AS idade_range"""
 if local:pref+=', coalesce(l.chave17,0) AS id_localidade'
 pref+="""
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)"""
 if idade:pref+="""
 LEFT JOIN sem_idade s ON s.id_evento=e.id_evento LEFT JOIN faixas a ON a.id_resultado=r.id_resultado"""
 if local:pref+="""
 LEFT JOIN locais17 l ON l.uf=upper(e.estado) AND l.cidade=upper(e.cidade)"""
 pref+="""
 WHERE r.status_final=0 AND r.concluinte IS TRUE AND r.homologado IS TRUE
 AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo IS TRUE AND e.pais='BR'
 AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23
 AND NOT EXISTS (SELECT 1 FROM exclusoes17 d WHERE d.reserva=e.id_evento)"""
 if idade:pref+="""
 AND (SELECT count(*) FROM sem_idade)=5 AND (SELECT sum(qtd) FROM sem_idade)=2108
 AND (SELECT count(*)=221 AND count(distinct id_resultado)=221 FROM faixas)"""
 return pref+'\n)'
def gerar17(i):
 q=src(i).replace('-- R2 ·','-- 17/12 ·').replace('-- As duas edições e os totais por prova foram congelados na mesma transação da fato.','-- Calendários 505 e 506. Conferir com 503 antes de usar.').replace('estudo.edicoes_2025_2026_20261216_r2','calendario_pr').replace('estudo.fat_perfil_br_2026_20261216_r2','fato_pr')
 pref=cal17() if 'calendario_pr' in q else ''
 if i==361:
  q=q[:q.index('AND NOT EXISTS (')]+"""AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23
 AND NOT EXISTS (SELECT 1 FROM exclusoes17 d WHERE d.reserva=e.id_evento)
"""+q[q.index('), cortes AS'):]
  pref=excl
 if 'fato_pr' in q:
  pref=juntar(pref,excl)+fato(i)
  q=q.replace(' LEFT JOIN public.tb_resultados x ON x.id_resultado=r.id_resultado AND x.id_evento=r.id_evento','').replace('x.modalidade','r.modalidade').replace('x.data_nascimento','r.data_nascimento')
  if i==479:q=q.replace(' LEFT JOIN public.tb_resultados r USING(id_resultado)','').replace('r.data_nascimento','f.data_nascimento')
 if i==380:q=q.replace('(416,',f'({ref(354)[1]},').replace('(417,',f'({ref(357)[1]},')
 if i==405:
  c,r=ref(364)
  q=re.sub(r'\b496\b',str(c),re.sub(r'\b426\b',str(r),q)).replace("cell_version=1",f"cell_version={run(364)['version']}").replace("'verificado_em','2026-12-16'","'verificado_em','2026-12-17'").replace('Triagem em 16/12/2026','Triagem em 17/12/2026')
 assert '_r2' not in q and q!=src(i),i
 return f"""-- Conciliação 17/12 · {lib.titles[i]} · derivada da célula {source(i)['id']}, revisão {source(i)['v']}.
-- Corte em 16/12. Calendário 505/506 e deduções 495 + 502. Complementos operacionais observados na execução.
"""+juntar(pref,q)
def batch(ids):
 for i in ids:
  try:launch(i,gerar17(i))
  except Exception as ex:print('FALHA',i,str(ex)[-450:],flush=True)
if __name__=='__main__':batch(list(map(int,sys.argv[1:])))

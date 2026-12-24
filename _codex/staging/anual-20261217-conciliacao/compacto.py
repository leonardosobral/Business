from derivar import *
def compact(i):
 q=gerar17(i)
 if i in [357,343,351,353]:
  q=q.replace(juntar(cal17(),excl),excl)
  q=q.replace('e.data_final AS data_evento','e.data_final,2026 AS ano,true AS na_janela,e.tipo_corrida,e.cidade,e.estado,e.nome_evento,e.ranking')
  h,k=q.split('FROM fato_pr r JOIN calendario_pr e USING(id_evento)',1)
  head,body=h.rsplit('\n-- 17/12 · somente',1)
  body=body+'FROM fato_pr r'+k
  before,after=body.split('\n), dimensoes AS (' if i==343 else '\n),',1)
  if i==343:after=' dimensoes AS ('+after
  q=head+'\n-- 17/12 · somente'+re.sub(r'\be\.','r.',before)+'\n),'+after
  if i==343:
   part1,part2=q.split('), dimensoes AS (')
   part1=part1.replace('r.estado,r.cidade,r.data_final','r.estado,r.data_final,count(*) AS peso17')+' GROUP BY 1,2,3,4,5\n'
   q=part1+'), dimensoes AS ('+part2.replace('count(*)','sum(peso17)::bigint')
  if i==357:q=q.replace('agrupados AS (','agrupados AS MATERIALIZED (').replace('classificados AS (','classificados AS MATERIALIZED (')
  return q
 raise ValueError(i)
if __name__=='__main__':
 for i in map(int,sys.argv[1:]):
  if path(i).exists() and run(i)['status']=='error':
   try:launch(i,compact(i),retry=True)
   except Exception as ex:print(i,str(ex)[-350:])

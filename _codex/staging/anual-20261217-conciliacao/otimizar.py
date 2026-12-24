from derivar import *
def otimizar(i):
 q=gerar17(i)
 if i in [357,343,351,353]:
  q=q.replace('FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)','FROM public.tb_resultados r JOIN calendario_pr e USING(id_evento)').replace('e.ativo IS TRUE AND e.pais=\'BR\'','e.ativo IS TRUE AND e.ano=2026 AND e.na_janela')
  q=q.replace('e.data_final AS data_evento','e.data_final,e.ano,e.na_janela,e.tipo_corrida,e.cidade,e.estado,e.nome_evento,e.ranking')
  h,k=q.split('FROM fato_pr r JOIN calendario_pr e USING(id_evento)',1)
  head,body=h.rsplit('\n-- 17/12 · somente',1)
  body=body+'FROM fato_pr r'+k
  before,after=body.split('\n),',1)
  q=head+'\n-- 17/12 · somente'+re.sub(r'\be\.','r.',before)+'\n),'+after
  return q
 raise ValueError(i)
if __name__=='__main__':
 for i in map(int,sys.argv[1:]):
  if path(i).exists() and run(i)['status']=='error':launch(i,otimizar(i),retry=True)

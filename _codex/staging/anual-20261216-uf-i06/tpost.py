from transf4 import status
from tbase import *
def conferir():
 r=go('juncao2',status())
 for t in ('tb_resultados','tb_resultados_temp','tb_resultados_resumo','tb_resultados_resumo_2025','tb_resultados_processa','vw_resultados','vw_resultados_historico'):
  assert int(r[t][0][0])==33084 and len(r[t])==1 and r[t][0][1]==loadt('juncao')[t][0][1]
  print(t,r[t])
 assert r['vinc']==0 and r['desvinc']==3
 print('vista materializada',r['vw_resultados_resumo_2025'])
 s=go('publica',"""select jsonb_build_object('comparativo',(select count(*) from estudo.vw_resultados_comparativo_2025_2026_20261216_r2 WHERE id_evento IN ('33084','37644')), 'movido',(SELECT jsonb_agg(jsonb_build_array(t.id_evento,t.percurso,sexo,n,t.f,t.v)) FROM (select id_evento,percurso,sexo,count(*) n,count(*) filter(where homologado AND concluinte AND status_final=0) f,count(distinct id_resultado) v from public.tb_resultados where id_evento IN (33084,37644) group by 1,2,3)t),
 'resumo',(select jsonb_agg(jsonb_build_array(id_evento,percurso,n)) from (select id_evento,percurso,sum(concluintes) n from public.tb_resultados_resumo_2025 where id_evento in (33084,37644) and sexo is null group by 1,2)d),
 'func',md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')), 'provas',(select jsonb_agg(jsonb_build_array(id_evento,ativo,estado,data_final,coalesce(url_resultado,'')='',resultado_completo,obs_resultado)) FROM public.tb_evento_corridas WHERE id_evento IN (37644,33084)))::text as payload""")
 print(s)
if __name__=='__main__':conferir()

from tbase import *
from contagemt import sec
def check_state():
 s2=sec[2].replace("AND NOT EXISTS (SELECT 1 FROM reservas d","AND (ano,mes) IN ((2025,11),(2026,2)) AND NOT EXISTS (SELECT 1 FROM reservas d")
 assert s2!=sec[2]
 s="""SELECT jsonb_build_object('meses',(SELECT jsonb_agg(to_jsonb(t)) FROM ("""+s2+""")t), 'comp',(SELECT jsonb_agg(jsonb_build_array(id_evento,n,nr)) FROM (SELECT id_evento,count(*)n,count(distinct id_resultado) nr FROM estudo.vw_resultados_comparativo_2025_2026_20261216_r2 WHERE id_evento in ('33084','37644') group by 1) t),
 'aud',(SELECT jsonb_agg(jsonb_build_array(id_evento, source, status, total_resultados_gravados, id_evento_corrida_audit)) from public.tb_evento_corridas_audits WHERE id_evento IN(37644,33084)),
 'geo',(WITH a AS (SELECT r.id, (t->>'id_evento')::int id_evento FROM estudo.notebook_runs r CROSS JOIN LATERAL jsonb_array_elements(r.result->'rows')v CROSS JOIN LATERAL jsonb_array_elements(v->'itens') t where r.id IN (466,471) AND v->>'codigo'='g02') SELECT jsonb_agg(jsonb_build_array(e.id_evento,e.pais,e.estado,e.ativo,e.data_final)) FROM public.tb_evento_corridas e JOIN a ON a.id_evento=e.id_evento AND a.id=466 WHERE NOT EXISTS(SELECT FROM a b WHERE b.id=471 and b.id_evento=a.id_evento)),
 'ano',(select jsonb_agg(jsonb_build_array(id_evento,n,tot,dist,mn,mx)) FROM (select id_evento,count(*)n,count(*)filter(where homologado and concluinte and status_final=0)tot,count(distinct id_resultado) dist,min(id_resultado)mn,max(id_resultado)mx from public.tb_resultados where id_evento IN (37644,33084) GROUP BY 1)q)
 )::text AS payload"""
 b=loadt('contagem_1')['meses']
 r=go('depoisMes',s);print(r,flush=True)
 for row in r['meses']:
  ant=next(x for x in b if (x['ano'],x['mes'])==(row['ano'],row['mes']))
  print(row['ano'],row['mes'],{k:row[k]-ant[k]for k in row if isinstance(row[k],int) and row[k]!=ant[k]})
if __name__=='__main__':check_state()

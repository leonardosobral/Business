from transf import *
sec=loadt('juncao')['sec']
assert md(sec[2])==sec[1] and sec[0]==2 and '393' in sec[2]
def antes():
 s="SELECT jsonb_build_object('meses',(SELECT jsonb_agg(to_jsonb(t)) FROM ("+sec[2].strip()+""")t),'chave',(SELECT count(*) FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') v WHERE r.id=393 AND (v->>'reserva' in ('33084','37644') OR v->>'principal' in ('33084','37644'))),'totais',(SELECT jsonb_agg(jsonb_build_array(id_evento,count)) FROM (select id_evento,count(*) from public.tb_resultados where id_evento IN (33084,37644) group by 1)d))::text as payload"""
 r=go('contagem_1',s)
 assert r['chave']==0 and len(r['meses'])==24 and r['totais']==[[37644,1559]]
 print([t for t in r['meses'] if (t['ano'],t['mes']) in [(2025,11),(2026,2)]])
if __name__=='__main__':antes()

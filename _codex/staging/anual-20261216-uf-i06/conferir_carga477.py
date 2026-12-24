from b477 import *
def readcells():
 return ler477('controles_r2',"""SELECT jsonb_build_object('c',(SELECT jsonb_agg(jsonb_build_object('id',c.id,'md',md5(c.content),'v',c.version,'run',r.id,'frozen',r.frozen,'n',r.row_count,'s',c.content) ORDER BY c.id)
 FROM estudo.notebook_cells c LEFT JOIN LATERAL (SELECT r.id,r.frozen,r.row_count FROM estudo.notebook_runs r WHERE r.cell_id=c.id ORDER BY id DESC LIMIT 1) r ON true WHERE NOT c.archived AND c.id IN(458,460,480,481,484,418)),
 'func',md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')),
 'check',(SELECT jsonb_agg(jsonb_build_array(id_evento,cat,atual,proposta,n)) FROM (SELECT id_evento,nome_categoria cat,idade_range::text atual,public.extrair_faixa_etaria(nome_categoria)::int4range::text proposta,count(*) n FROM public.tb_resultados WHERE id_evento IN (41096,39973,36711,41592) AND nome_categoria IN ('M-36-41','F3140','M1617','F3640','M3640') AND status_final=0 AND homologado AND concluinte GROUP BY 1,2,3,4)t),
 'dba',(SELECT has_function_privilege('estudo_reader','public.extrair_faixa_etaria(text)','EXECUTE')),
 'fila',(SELECT jsonb_agg(jsonb_build_array(c.id,c.source_key,left(c.content,80))) FROM estudo.notebook_cells c WHERE NOT c.archived AND c.notebook_id=70)
 )::text AS payload""")
if __name__=='__main__':
 r=readcells()
 print([(t['id'],t['v'],t['run'],t['n'])for t in r['c']],r['dba'],r['check'])
 print([f[0] for f in r['fila']])

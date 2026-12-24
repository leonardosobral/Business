from tgerar import *
from tnota import tt
a477=z/'apos477'
a477.mkdir(exist_ok=True)
def salv(n,r):
 with (a477/(n+'.json')).open('x') as f:json.dump(r,f,ensure_ascii=False,indent=2)
def le(n):return json.loads((a477/(n+'.json')).read_text())
def ler477(n,sql):
 if (a477/(n+'.json')).is_file():return le(n)
 r=query(sql);salv(n,r);return r
sql="""SELECT jsonb_build_object(
 'bak',to_regclass('estudo.bkp_idade_range_20261216_477')::text,
 'p',md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')),
 'hoje',now() AT TIME ZONE 'America/Sao_Paulo', 'ativo',(SELECT count(*) from pg_stat_activity where datname=current_database() and pid<>pg_backend_pid() and (state='active' or state='idle in transaction') and (query ilike '%idade_range%' or query ilike '%extrair_faixa_etaria%')),
 'amostra',(SELECT jsonb_agg(jsonb_build_array(id_evento,cat,anterior,atual,n)) FROM (SELECT id_evento,nome_categoria cat,idade_range::text anterior,public.extrair_faixa_etaria(nome_categoria)::int4range::text atual,count(*) n FROM public.tb_resultados WHERE id_evento IN (41096,39973,36711,41592) AND nome_categoria IN ('M-36-41','F3140','M1617','F3640','M3640') AND status_final=0 AND homologado AND concluinte GROUP BY 1,2,3,4)t),
 'cells',(SELECT jsonb_agg(jsonb_build_object('id',c.id,'v',c.version,'md',md5(c.content),'key',c.source_key,'s',c.content,'run',r.id,'frozen',r.frozen) order by c.id) FROM estudo.notebook_cells c LEFT JOIN LATERAL(SELECT id,frozen FROM estudo.notebook_runs r WHERE r.cell_id=c.id ORDER BY id DESC LIMIT 1) r ON true WHERE NOT c.archived AND (c.id BETWEEN 469 AND 478 OR c.id in (508,484))),
 'trg',(SELECT jsonb_agg(jsonb_build_array(t.tgenabled,pg_get_triggerdef(t.oid),md5(pg_get_functiondef(t.tgfoid)))) FROM pg_trigger t WHERE t.tgrelid='public.tb_resultados'::regclass AND NOT t.tgisinternal))::text AS payload"""
if __name__=='__main__':
 v=ler477("estado",sql)
 print({k:x for k,x in v.items()if k!='cells'});print([(c['id'],c['v'],c['run'])for c in v['cells']])

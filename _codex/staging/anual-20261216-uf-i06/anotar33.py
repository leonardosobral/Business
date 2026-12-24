from revisar33 import *
note=next(x for x in read33('info')['cells'] if x['id']==478)
old=note['s']
doc=Q/'registro.md'
txt=(W1/'registro33.md').read_text().strip()
intro='## Registro de decisões e fontes\n\n'
assert old.startswith(intro)
text=intro+txt+'\n\n'+old[len(intro):]
md=lambda s:hashlib.md5(s.encode()).hexdigest()
assert md(old)==note['md'] and note['v']==6 and old not in txt
tt=read33('valid')['ultima']
tt=tt+[[508,next(x['v']for x in read33('info')['cells'] if x['id']==508),461,True,next(x['md']for x in read33('info')['cells'] if x['id']==508)]]
val=','.join(f"({k},{v},{run},'{m}')" for k,v,run,flag,m in tt if flag)
assert len(tt)==10
check=f"""SELECT count(*) FROM (VALUES {val}) t(id,v,run,h) JOIN estudo.notebook_cells c ON c.id=t.id AND c.version=t.v AND NOT c.archived AND c.notebook_id=70 AND md5(c.content)=t.h JOIN estudo.notebook_runs r ON r.cell_id=c.id AND r.id=t.run AND c.version=r.cell_version AND r.frozen AND NOT r.truncated AND r.sql_text=c.content WHERE t.run=(SELECT max(s.id) FROM estudo.notebook_runs s WHERE s.cell_id=t.id)"""
def info():
 r=query(f"""SELECT jsonb_build_object('md',(SELECT md5(content) FROM estudo.notebook_cells WHERE id=478 AND NOT archived),'v',(SELECT version FROM estudo.notebook_cells WHERE id=478),'congelados',({check}),'prod',md5(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure)),'origem',(SELECT count(*) FROM public.tb_resultados WHERE id_evento=37644),'destino',(SELECT count(*) FROM public.tb_resultados WHERE id_evento=33084),'caderno',(SELECT caderno_id FROM estudo.notebooks WHERE notebook_id=70))::text AS payload""")
 print(r,flush=True);assert r['congelados']==10 and r['prod']==read33('livefunc')['hash'] and r['origem']==1559 and r['destino']==0
 return r
def reg():
 assert old==doc.read_text().strip()
 a=info()
 assert a['md']==md(old) and a['v']==6
 body=cfg(dict(s=text,md=note['md'],v=note['v']))+"""
 opts={datasource='runner_dba'};
 svc=new estudo.includes.StudyNotebook().init();
 d=new estudo.includes.StudyMaintenance().summary();
 if(!d.complete)throw(message='Rever painel de controle.');
 transaction{
  q=queryExecute("SELECT c.id FROM estudo.notebook_cells c WHERE c.id=478 AND c.cell_type='markdown' AND c.notebook_id=70 AND c.version=CAST(:v AS int) AND NOT c.archived AND md5(c.content)=:md AND ("""+check+""")=10 AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{v=cfg.v,md=cfg.md},opts);
  if(q.recordcount!=1)throw(message='Versão concorrente ou consulta desatualizada.');
  nova=svc.saveCell(478,cfg.v,'markdown','markdown',cfg.s,139);
  if(compare(nova.content,cfg.s)!=0||nova.version!=cfg.v+1)throw(message='Rever o texto salvo.');
  report={"version":nova.version,"complete":d.complete,"blocked":d.blocked,"ready":d.ready};
 }"""
 o=cf(body);print(o,flush=True);save33('nota478',o)
def verify():
 r=info()
 assert r['md']==md(text) and r['v']==7
 assert doc.read_text().strip() in (text,old)
 if doc.read_text().strip()==old:doc.write_text(text+'\n')
 save33('final478',r)
if __name__=='__main__':
 if 'registrar' in sys.argv: reg()
 if 'verificar' in sys.argv:verify()
 if 'consultar' in sys.argv:info()

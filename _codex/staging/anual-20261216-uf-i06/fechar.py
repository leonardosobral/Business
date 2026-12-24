from saida import *
from diagnostico import construir
note=next(x for x in ler('contexto')['cells'] if x['id']==478)
old=note['s'];doc=(Q/'registro.md')
report=(W1/'relatorio.md').read_text().strip()
text=old.replace('## Registro de decisões e fontes\n\n','## Registro de decisões e fontes\n\n'+report+'\n\n',1)
assert text!=old
def save_note():
 assert old==doc.read_text().strip()
 assert len(f['runs'])==9 and ler('frozen')['id']=='461'
 body=cfg(dict(s=text,md=note['md'],v=note['v'],h=hashlib.md5(construir().encode()).hexdigest()))+"""
 opts={datasource='runner_dba'};
 svc=new estudo.includes.StudyNotebook().init();
 d=new estudo.includes.StudyMaintenance().summary();
 if(!d.complete)throw(message='Rever painel de controle.');
 transaction{
  q=queryExecute("SELECT c.id FROM estudo.notebook_cells c WHERE c.id=478 AND c.cell_type='markdown' AND c.notebook_id=70 AND c.version=CAST(:v AS int) AND NOT c.archived AND md5(c.content)=:md AND EXISTS(SELECT FROM estudo.notebook_cells a JOIN estudo.notebook_runs r ON r.cell_id=a.id AND r.cell_version=a.version WHERE a.id=508 AND md5(a.content)=:h AND NOT a.archived AND r.id=461 AND r.frozen AND NOT r.truncated AND r.sql_text=a.content) AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{v=cfg.v,md=cfg.md,h=cfg.h},opts);
  if(q.recordcount!=1)throw(message='Versão concorrente ou consulta desatualizada.');
  nova=svc.saveCell(478,cfg.v,'markdown','markdown',cfg.s,139);
  if(compare(nova.content,cfg.s)!=0||nova.version!=cfg.v+1)throw(message='Rever o texto salvo.');
  report={"version":nova.version,"complete":d.complete,"blocked":d.blocked,"ready":d.ready};
 }"""
 o=cf(body);print(o,flush=True);salvar('gravado',o)
 doc.write_text(text+'\n')
def check():
 assert text==doc.read_text().strip()
 r=query("""SELECT jsonb_build_object('md',(SELECT md5(content) FROM estudo.notebook_cells WHERE id=478 AND NOT archived),'aux',(SELECT md5(content) FROM estudo.notebook_cells WHERE id=508 AND NOT archived),'congelamentos',(SELECT count(*) FROM estudo.notebook_runs WHERE id IN(442,461,462,454) AND frozen AND NOT truncated),'ressalva',(SELECT count(*) FROM public.tb_evento_corridas WHERE id_evento=37644 AND cidade='' AND estado='BA' AND id_localidade IS NULL AND cod_cidade IS NULL))::text AS payload""")
 assert r['md']==hashlib.md5(text.encode()).hexdigest() and r['aux']==hashlib.md5(construir().encode()).hexdigest() and r['congelamentos']==4 and r['ressalva']==1
 print('texto e consulta conferidos',r)
if __name__=='__main__':
 if 'salvar' in sys.argv:save_note()
 check()

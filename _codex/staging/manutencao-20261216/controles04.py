from install import *
from comum import query
from pathlib import Path
ids=json.loads((W/'section.json').read_text())['ids']
old={468:(1,0),469:(2,392),470:(2,389),471:(2,390),472:(1,368),473:(3,383),474:(1,384),475:(1,371),476:(1,391),477:(1,373)}
def update():
 items=[]
 for k in ['guia',*manifest]:
  ident=int(ids[k])
  ver,last=old[ident]
  file=k+('.md' if k=='guia' else '.sql')
  items.append(dict(ident=ident,ver=ver,last=last,sha=digest((W/'antes04'/file).read_text().strip().encode()),txt=(Q/file).read_text().strip(),key=('nota-mnt-2026-' if k=='guia' else 'mnt-2026-')+k))
 state=W/'atualizados04.json'
 assert not state.exists()
 data=cf(cfg(dict(items=items))+'''
 svc=new estudo.includes.StudyNotebook().init();
 g=new estudo.includes.SqlReadGuard();
 for(i in cfg.items)if(i.ident!=468)g.validate(i.txt);
 opts={datasource="runner_dba",timeout=12};
 versoes={};
 transaction {
   for(i in cfg.items){
    prev=queryExecute("SELECT c.id FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) WHERE c.id=CAST(:id AS bigint) AND c.version=CAST(:v AS integer) AND c.source_key=:key AND NOT c.archived AND encode(sha256(convert_to(c.content,'UTF8')),'hex')=:sha AND n.notebook_id=70 AND n.caderno_id=6 AND NOT n.archived AND n.source_key='bqc-manutencao-2026' AND (SELECT coalesce(max(id),0) FROM estudo.notebook_runs WHERE cell_id=c.id)=CAST(:last AS bigint) AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE OF c",{id=i.ident,v=i.ver,key=i.key,sha=i.sha,last=i.last},opts);
    if(prev.recordCount!=1)throw(message="Revisão alterada em "&i.ident);
   }
   for(i in cfg.items){
    rec=svc.saveCell(i.ident,i.ver,i.ident==468?'markdown':'code',i.ident==468?'markdown':'sql',i.txt,139);
    if(rec.version!=i.ver+1 || compare(rec.content,i.txt)!=0)throw(message="Versão divergente");
    versoes[toString(i.ident)]=rec.version;
   }
   report={"versions":versoes};
 }''')
 print(data,flush=True)
 state.write_text(json.dumps(data))
src=(W/'recheck03.py').read_text()
src=src[src.index('def recheck'):src.index('if __name__')]
src=src[:src.index(' cell,ref=')]+""" cell=int(ids[key])
 ref=old[cell][1]
"""+src[src.index(' before=dict'):]
src=src.replace('depois03-', 'ativos04-').replace('Municípios · 02','Apenas ativos').replace('Conferência interna após manutenção. Histórico preservado. Não altera os dados congelados da edição anual.', 'Somente eventos ativos na origem. As duplicidades confirmadas são tratadas separadamente na carga anual.')
exec(src)
if __name__=='__main__':
 if not (W/'atualizados04.json').exists():update()
 failures=[]
 for k in sys.argv[1:] or manifest:
  try:recheck(k)
  except Exception as e:print(k,str(e)[-510:],flush=True);failures.append(k)
 if failures:raise ValueError(failures)

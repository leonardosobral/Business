from install import *
content=(Q/'registro.md').read_text().strip()
res=cf(cfg(dict(text=content))+'''
 opts={datasource="runner_dba"};
 svc=new estudo.includes.StudyNotebook().init();
 transaction {
   prev=queryExecute("SELECT version FROM estudo.notebook_cells WHERE id=478 AND notebook_id=70 AND version=1 AND NOT archived AND source_key='nota-mnt-2026-registro' AND md5(content)='4b62798450d71a570e920f4000bcc55f' AND EXISTS(SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{},opts);
   if(prev.recordCount!=1)throw(message="Registro alterado pela equipe.");
   rec=svc.saveCell(478,1,"markdown","markdown",cfg.text,139);
   if(rec.version!=2 || compare(rec.content,cfg.text)!=0)throw(message="Rever registro.");
   report={"id":rec.id,"version":rec.version,"size":len(rec.content)};
 }
''')
print(res);(W/'record.json').write_text(json.dumps(res))

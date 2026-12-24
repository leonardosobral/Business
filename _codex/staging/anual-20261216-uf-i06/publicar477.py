from filer477 import *
def add():
 assert le('teste_revisao') and not namefile.exists() and not (a477/'cadastro.json').exists()
 body=cfg(dict(sql=q))+"""
 svc=new estudo.includes.StudyNotebook().init();
 transaction {
  c=queryExecute("SELECT c.id FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) JOIN estudo.notebook_runs r ON r.cell_id=c.id AND r.cell_version=c.version AND r.id=481 WHERE c.id=508 AND c.notebook_id=70 AND n.caderno_id=6 AND NOT c.archived AND NOT n.archived AND r.sql_text=c.content AND r.frozen AND NOT r.truncated AND (SELECT max(id) from estudo.notebook_runs WHERE cell_id=c.id)=481 AND EXISTS (SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND NOT EXISTS (SELECT FROM estudo.notebook_cells a WHERE a.notebook_id=70 AND a.content LIKE '-- Complemento · i06 · Pendências de revisão%' AND NOT a.archived) FOR UPDATE OF c,n",{},{datasource='runner_dba'});
  if(c.recordcount!=1)throw(message='Revisar versão, congelamento ou duplicidade');
  nova=svc.createCell(70,'code','sql',cfg.sql,139);
  if(compare(nova.content,cfg.sql)!=0)throw(message='Rever SQL novo');
  report={"id":nova.id,"v":nova.version};
 }"""
 r=cf(body);print(r,flush=True);salv('cadastro',r);namefile.write_text(q+'\n')
def run():
 assert namefile.read_text().strip()==q and not (a477/'revisao.json').exists()
 c=le('cadastro')
 body=cfg(dict(sql=q,id=c['id'],v=c['v']))+"""
 svc=new estudo.includes.StudyNotebook().init();
 r=svc.execute(cfg.id,cfg.v,cfg.sql,139);
 if(r.status!='ok' || r.truncated || !r.row_count)throw(message='Conferir resultado. '&r.error_message);
 d=deserializeJSON(r.result_json);
 n=0;sn=0;topo=0;ev={};gr=0;
 for(row in d.rows){
   for(t in row.itens){
    n+=t.afetados;sn+=t.sem_nascimento;topo+=t.no_teto;ev[toString(t.id_evento)]=true;gr++;
   }
 }
 if(n!=7669 || sn!=6088 || topo!=198 || structCount(ev)!=557 || gr!=1016)throw(message='Rever total de pendências.');
 frozen=svc.freeze(r.id,'Manutenção 2026 · Pendências após o reprocessamento das faixas','Detalhes da execução 481, por prova, distância, sexo e categoria. A conferência das fontes precede qualquer nova correção.',139);
 report={"id":r.id,"cell":r.cell_id,"frozen":frozen.frozen,"total":n,"sem":sn,"no_teto":topo,"grupos":gr,"provas":structCount(ev)};
 """
 v=cf(body);print(v);salv('revisao',v)
if __name__=='__main__':
 if 'add' in sys.argv:add()
 if 'run' in sys.argv:run()

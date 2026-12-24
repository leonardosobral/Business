from apoio import *
from pathlib import Path
preamble="""
opts={datasource='runner_dba'};
svc=new estudo.includes.StudyNotebook().init();
if(!queryExecute("SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE",{},opts).recordCount)throw(message='Conferir o administrador.');
"""
def write(k,t):
 p=P/k
 if p.exists():assert p.read_text()==t.strip()+'\n'
 else:p.write_text(t.strip()+'\n')
def cell(k,ref,txt,novo=False,markdown=False,ddl=False,sec=70):
 if (P/(k+'.json')).exists():return read(k)
 src=cells()[ref]
 kind='markdown' if markdown else 'code'
 lang='markdown' if markdown else 'sql'
 data=dict(n=sec,id=ref,base=src['n'],v=src['v'],md=src['md'],sql=txt,novo=novo,validar=not markdown and not ddl,kind=kind,lang=lang)
 cmd=cfg(data)+preamble+"""
 if(cfg.validar)new estudo.includes.SqlReadGuard().validate(cfg.sql);
 transaction{
  q=queryExecute("SELECT c.id FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) WHERE c.id=CAST(:id AS int) AND c.version=CAST(:v AS int) AND c.notebook_id=CAST(:base AS int) AND md5(c.content)=:md AND n.caderno_id=6 AND NOT n.archived AND NOT c.archived FOR UPDATE OF c,n",{id=cfg.id,v=cfg.v,base=cfg.base,md=cfg.md},opts);
  if(q.recordCount!=1)throw(message='Rever versão antes da gravação.');
  if(cfg.novo){
   dest=queryExecute("SELECT notebook_id FROM estudo.notebooks WHERE notebook_id=CAST(:n AS int) AND caderno_id=6 AND NOT archived FOR UPDATE",{n=cfg.n},opts);
   dup=queryExecute("SELECT id FROM estudo.notebook_cells WHERE notebook_id=CAST(:n AS int) AND NOT archived AND (content=:s OR split_part(content,chr(10),1)=:h)",{n=cfg.n,s={value=cfg.sql,cfsqltype='cf_sql_longvarchar'},h=listFirst(cfg.sql,chr(10))},opts);
   if(dup.recordcount||dest.recordcount!=1)throw(message='Seção ou duplicidade.');
   nova=svc.createCell(cfg.n,cfg.kind,cfg.lang,cfg.sql,139);
  }else{
   nova=svc.saveCell(cfg.id,cfg.v,cfg.kind,cfg.lang,cfg.sql,139);
  }
  if(compare(nova.content,cfg.sql)!=0 || nova.version!=(cfg.novo?1:cfg.v+1))throw(message='Divergência na revisão.');
  report={"id":nova.id,"v":nova.version};
 }"""
 out=cf(cmd);out['md']=md(txt);store(k,out);print(k,out,flush=True);return out
def rodar(k,c,s,title,detail,checks,previous=0):
 if (P/(k+'.json')).exists():return read(k)
 assert md(s)==c['md']
 body=cfg(dict(s=s,v=c['v'],id=int(c['id']),md=c['md'],previous=previous,title=title,detail=detail))+preamble+"""
 q=queryExecute("SELECT c.id FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) WHERE c.id=CAST(:id AS int) AND c.version=CAST(:v AS int) AND md5(c.content)=:md AND NOT c.archived AND NOT n.archived AND n.caderno_id=6 AND coalesce((SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=c.id),0)=CAST(:ref AS int)",{id=cfg.id,v=cfg.v,md=cfg.md,ref=cfg.previous},opts);
 if(q.recordCount!=1)throw(message='Reveja a fonte ou a execução anterior.');
 r=svc.execute(cfg.id,cfg.v,cfg.s,139);
 if(r.status!='ok' || r.truncated || r.row_count<1)throw(message='Execução incompleta. '&r.error_message);
 rows=deserializeJSON(r.result_json).rows;
 metrics={};
 """+checks+"""
 transaction {
  q=queryExecute("SELECT c.id FROM estudo.notebook_cells c WHERE c.id=CAST(:id AS int) AND c.version=CAST(:v AS int) AND md5(c.content)=:md AND NOT c.archived AND (SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=c.id)=CAST(:ref AS int) FOR SHARE",{id=cfg.id,v=cfg.v,md=cfg.md,ref=r.id},opts);
  if(q.recordCount!=1)throw(message='Revisão concorrente.');
  fr=svc.freeze(r.id,cfg.title,cfg.detail,139);
  if(!fr.frozen)throw(message='Falha ao congelar.');
  dig=queryExecute("SELECT md5(result::text) AS h FROM estudo.notebook_runs WHERE id=CAST(:id AS int) AND frozen AND NOT truncated",{id=r.id},opts);
  report={"id":r.id,"v":cfg.v,"cell":cfg.id,"n":r.row_count,"md":dig.h[1],"metrics":metrics};
 }"""
 out=cf(body);store(k,out);print(k,out,flush=True);return out
def triagem():
 t=cells()[480]
 assert t['s']==(Q/'coincidencias-provas.sql').read_text().strip()
 return rodar('triagem',t,t['s'],'Manutenção · 17/12 · Triagem até 16/12','Triagem de fichas coincidentes. Exige decisão por par e nova conferência ao carregar.',"""
 n=0;
 for(row in rows){
  if(row.data_final>'2026-12-16')throw(message='Dados posteriores ao corte.');
  if(row.evento_a==45955 && row.evento_b==47353 && row.coincidencias==534)n++;
  if(row.evento_a==49526 && row.evento_b==59171 && row.coincidencias==221)n++;
 }
 if(n!=2||arrayLen(rows)!=51)throw(message='Revisar novas coincidências.');
 metrics['novos']=n;
 """,386)
if __name__=='__main__':triagem()

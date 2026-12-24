from common import *
titles={405:"Revisão de percursos de maratona",334:"Referência externa da NYRR",464:'Calendário da carga',465:'Conferência por prova',466:'Mesmas provas em 2025 e 2026',467:'Localidades e tempos para revisão',479:'Idades em décadas',343:'Perfil das conclusões, calendário e distâncias',347:'Base de comparação 2025',354:'Gerações 2025',357:'Gerações 2026',380:'Alfa e Z em períodos equivalentes',351:'Ritmo e faixas Corrida no Ar',353:'Desempenho nas maratonas',355:'Cobertura da coleta',359:'Cidades',378:'Capitais e interior',361:'Perfil de contas',362:'Atividades por esporte',363:'Resultados mapeados',364:'Cadastro de maratonas',366:'Preço resumido',367:'Inscrições na categoria geral',368:'Porte das provas',384:'Provas de rua com 5 km',414:'Consolidação de indicadores',251:'Conferência de Floripa',418:'Rascunho anual em revisão',3621:'Atividades de janeiro a abril',3622:'Atividades de maio a agosto',3623:'Atividades de setembro a 16 de dezembro'}
base=read('before.json')
if (W/'refs.json').exists():
 for i,v,n,h,s,last in read('refs.json')['refs']:
  base['cells_meta'][str(i)]=dict(id=i,version=v,n=n,hash=h,run=last)
def inputs(i):
 sql=(W/f'{i}.sql').read_text().strip()
 return dict(ident=i,sql=sql,title=titles.get(i,''),sec=65 if i in [418,417] else 69,existing=i in [464,465,466,467,479,418,417,459,463],before=base['cells_meta'][str(i if i<1000 else 362)],actor=139)
def file(i):return f'run-{i}.json'
def run(i):return read(file(i))
def execution(i):return run(i)['id']
def verify(c):
 return c['rows']>0 and c['rows']<=1000 and c['hash']==digest((W/f"{c['key']}.sql").read_text().strip().encode())
preamble="""
svc=new estudo.includes.StudyNotebook().init();
opts={datasource='runner_dba'};
if(!queryExecute("SELECT id FROM public.tb_usuarios WHERE id=CAST(:admin AS bigint) AND is_admin IS TRUE",{admin=cfg.actor},opts).recordCount)throw(message="Conferir a conta administrativa.");
if(!queryExecute("SELECT 1 FROM estudo.fat_perfil_br_2026_20261216_r2_audit WHERE singleton AND status='ready_for_review' AND cutoff=DATE '2026-12-16' AND snapshot_id='358290263:358290263:' AND quality->'duplicidades'->>'execucao'='393'",{},opts).recordCount)throw(message="Conferir os dados da revisão.");
"""
register="""
isNote=listFind("417,459,463",cfg.ident)>0;
if(!isNote)new estudo.includes.SqlReadGuard().validate(cfg.sql);
kind=isNote?"markdown":"code";
lang=isNote?"markdown":"sql";
transaction {
 n=queryExecute("SELECT notebook_id FROM estudo.notebooks WHERE caderno_id=6 AND notebook_id=CAST(:n AS bigint) AND NOT archived FOR UPDATE",{n=cfg.sec},opts);
 base=queryExecute("SELECT version FROM estudo.notebook_cells c WHERE id=CAST(:id AS bigint) AND notebook_id=CAST(:n AS bigint) AND NOT archived AND version=CAST(:v AS bigint) AND md5(content)=:md FOR UPDATE",{id=cfg.before.id,n=cfg.before.n,v=cfg.before.version,md=cfg.before.hash},opts);
 if(!base.recordCount || !n.recordCount)throw(message="A fonte mudou, releia a célula.");
 if(cfg.existing){
  prev=queryExecute("SELECT coalesce(max(id),0) AS last FROM estudo.notebook_runs WHERE cell_id=CAST(:id AS bigint)",{id=cfg.ident},opts);
  if(prev.last[1]!=(cfg.before.run ?: 0))throw(message="Nova execução concorrente.");
  cell=svc.saveCell(cfg.ident,cfg.before.version,kind,lang,cfg.sql,cfg.actor);
 }else{
  same=queryExecute("SELECT id FROM estudo.notebook_cells WHERE notebook_id=CAST(:n AS bigint) AND NOT archived AND content=:s",{n=cfg.sec,s={value=cfg.sql,cfsqltype="cf_sql_longvarchar"}},opts);
  if(same.recordCount)throw(message="Essa consulta já existe.");
  cell=svc.createCell(cfg.sec,kind,lang,cfg.sql,cfg.actor);
 }
 if(compare(cell.content,cfg.sql)!=0 || cell.version!=(cfg.existing?cfg.before.version+1:1))throw(message="Conferir texto.");
}
"""
execute="""
r=svc.execute(cell.id,cell.version,cfg.sql,cfg.actor);
report={"key":cfg.ident,"cell":cell.id,"version":cell.version,"id":r.id,"ms":r.duration_ms,"rows":r.row_count,"hash":r.sql_sha256,"err":r.error_message,"status":r.status,"trunc":r.truncated,"date":r.started_at};
if(r.status=='ok' && !r.truncated){
 if(cfg.ident!=467 && cfg.ident!=418 && cfg.ident!=414 && cfg.ident!=251)report['data']=deserializeJSON(r.result_json).rows;
}
"""
def launch(i):
 if (W/file(i)).exists():
  o=run(i)
  assert verify(o) and o['status']=='ok' and not o['trunc'],o['id']
  return
 x=inputs(i)
 o=cf(cfg(x)+preamble+register+execute)
 save(file(i),o)
 print(i,{k:v for k,v in o.items() if k!='data'},flush=True)
 assert o['status']=='ok' and not o['trunc'] and verify(o)
def freeze(ids):
 batch=[]
 for i in ids:
  c=run(i)
  assert verify(c) and c['status']=='ok' and not c['trunc']
  batch.append(dict(id=c['id'],cell=c['cell'],v=c['version'],sha=c['hash'],title='Anual 2026 · R2 · '+titles[i]+' · 16/12',actor=139,n=c['rows']))
 o=cf(cfg(dict(items=batch,actor=139))+preamble+"""
 report=[];
 transaction {
  for(item in cfg.items){
   found=queryExecute("SELECT r.id FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id WHERE n.caderno_id=6 AND n.notebook_id IN (65,69) AND NOT n.archived AND NOT c.archived AND c.id=CAST(:cell AS bigint) AND c.version=CAST(:v AS bigint) AND c.version=r.cell_version AND r.id=CAST(:id AS bigint) AND r.status='ok' AND NOT r.truncated AND r.row_count=CAST(:n AS bigint) AND jsonb_array_length(r.result->'rows')=r.row_count AND r.sql_text=trim(c.content) AND r.sql_sha256=:sha AND r.id=(SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=c.id) FOR UPDATE OF c,r",{id=item.id,v=item.v,n=item.n,cell=item.cell,sha=item.sha},opts);
   if(found.recordCount!=1)throw(message="Nova revisão ou execução divergente.");
   frozen=svc.freeze(item.id,item.title,"Rascunho interno de 01/01 a 16/12. Versão R2 com eventos ativos e sem as cópias confirmadas. Dezembro parcial. Os complementos da base operacional são observados na execução.",139);
   if(!frozen.frozen)throw(message="Sem congelamento.");
   arrayAppend(report,frozen.id);
  }
 }
 """)
 print(o,flush=True);save('frozen-'+str(ids[0])+'.json',o)
if __name__=='__main__':
 ids=list(map(int,sys.argv[2:]))
 if sys.argv[1]=='run':
  for i in ids:
   try:launch(i)
   except Exception as ex:print(i,'ERRO',str(ex)[-800:],flush=True)
 if sys.argv[1]=='freeze':freeze(ids)

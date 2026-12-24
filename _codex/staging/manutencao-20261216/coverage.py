from install import *
def update(key,oldmd5,version=1):
 item=manifest[key]
 cell=json.loads((W/'section.json').read_text())['ids'][key]
 oldrun=json.loads((W/('run-'+key+'.json')).read_text())['id']
 outfile=W/('revised-'+key+'.json')
 if outfile.exists():return
 sql=(Q/(key+'.sql')).read_text().strip()
 data=cfg(dict(name=key,old=oldmd5,before=oldrun,cell=cell,version=version,txt=sql,title='Manutenção 2026 · '+item['title'],rules=item["rules"],oldRules={k:v for k,v in item["rules"].items() if k not in ["i10","i11"]}))
 code=data+'''
 opts={datasource="runner_dba"};
 svc=new estudo.includes.StudyNotebook().init();
 g=new estudo.includes.SqlReadGuard();
 g.validate(cfg.txt);
 transaction {
   check=queryExecute("SELECT c.id, c.version FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) WHERE c.id=CAST(:cell AS bigint) AND c.source_key=:key AND NOT c.archived AND c.version=CAST(:v AS integer) AND md5(c.content)=:old AND n.notebook_id=70 AND n.caderno_id=6 AND n.source_key='bqc-manutencao-2026' AND (SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=c.id)=CAST(:before AS bigint) AND EXISTS(SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE OF c",{cell=cfg.cell,key='mnt-2026-'&cfg.name,v=cfg.version,old=cfg.old,before=cfg.before},opts);
   if(check.recordCount!=1)throw(message='A revisão foi modificada. Confira o notebook.');
   if(cfg.name=='idades'){
    pin=queryExecute("UPDATE estudo.notebook_cells SET origem=jsonb_set(origem,'{regras}',CAST(:regras AS jsonb)) WHERE id=473 AND version=1 AND origem->'regras'=CAST(:prev AS jsonb) RETURNING version",{regras=serializeJSON(cfg.rules),prev=serializeJSON(cfg.oldRules)},opts);
    if(pin.recordCount!=1)throw(message="Conferir metadados.");
    cfg.version=pin.version[1];
   }
   saved=svc.saveCell(cfg.cell,cfg.version,"code","sql",cfg.txt,139);
   if(saved.version!=cfg.version+1 || compare(saved.content,cfg.txt)!=0)throw(message='Versão inesperada');
 }
 r=svc.execute(cfg.cell,saved.version,saved.content,139);
 if(r.status!='ok' || r.truncated || r.row_count<1)throw(message='Rodada incompleta. '&r.error_message);
 d=deserializeJSON(r.result_json);
 results={};metrics={};sums={};
 for(rec in d.rows){
   k=rec.codigo;
   if(rec.corte!='2026-12-16' || !structKeyExists(cfg.rules,k) || rec.nivel!=cfg.rules[k])throw(message='Conferir regra ou corte.');
   if(rec.lote==1){
     results[k]=rec.total;sums[k]=0;
     if(!isNull(rec.atendidos))metrics[k]=[rec.atendidos,rec.universo];
   }
   if(rec.unidade=='provas')sums[k]+=arrayLen(rec.itens);
   else for(line in rec.itens)sums[k]+=line.afetados;
 }
 if(structCount(cfg.rules)!=structCount(results) || !structCount(metrics))throw(message='Regras incompletas');
 for(k in results)if(results[k]!=sums[k])throw(message='Detalhes incompletos');
 for(k in metrics)if(metrics[k][1]>metrics[k][2] || (k!='o03' && metrics[k][1]+results[k]!=metrics[k][2]))throw(message='Verificar cobertura.');
 frozen=svc.freeze(r.id,cfg.title,'Diagnóstico interno. A cobertura e os detalhes foram computados no mesmo SQL. Manter as revisões anteriores para auditoria.',139);
 report={"id":r.id,"cell":r.cell_id,"version":saved.version,"total":results,"metrics":metrics,"frozen":frozen.frozen,"ms":r.duration_ms};'''
 res=cf(code);print(key,res,flush=True);outfile.write_text(json.dumps(res,indent=2))
md5s={'cadastro':'49ee6e1e76760e42cca885d11edc20ef','geografia':'627796fe9f883ba360668e6a00fe6382','organizadores':'d46b193e97ef52db85543852a49e766c','idades':'0c4fbeb759871f1bdf2ee34c5bb6df93'}
if __name__=='__main__':
 for k in sys.argv[1:]:update(k,md5s[k])

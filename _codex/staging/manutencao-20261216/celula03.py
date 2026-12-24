from install import *
from comum import query
def save(name):
 decisions=name=='decisoes-duplicidades'
 assert decisions or name=='impacto-duplicidades'
 f=W/('congelado03-'+name+'.json')
 assert not f.exists()
 sql=(Q/(name+'.sql')).read_text().strip()
 pre=json.loads((W/('ensaio03-'+name+'.json')).read_text())['rows']
 n=49 if decisions else 13
 assert len(pre)==n
 if decisions:
  kept=[(x['principal'],x['reserva'],x['retirar']) for x in pre if x['retirar']]
  assert len(kept)==18 and sum(x[2] for x in kept)==14144 and len(set(z for x in kept for z in x[:2]))==36
  expected={str(x['evento_a']):[x['evento_b'],x['retirar'],x.get('principal') or 0,x.get('reserva') or 0,x['motivo']] for x in pre}
  title='Manutenção · Contagem única por par de provas'
  note='Corte de 16/12. Conferência de 49 pares da triagem 386. Critérios na célula de decisões. Preservar as duas fichas no portal.'
 else:
  assert pre[0]['retiradas']==14144 and pre[0]['conclusoes_revisadas']==6862819
  expected={str(x['mes']):[x['conclusoes'],x['conclusoes_revisadas'],x['retiradas'],x['fichas_repetidas']] for x in pre}
  title='Manutenção · Impacto mensal da contagem única'
  note='Simulação para conferência até 16/12. Mantém os pares inconclusivos. Não altera a carga nem a publicação.'
 count=12 if decisions else 13
 res=cf(cfg(dict(sql=sql,n=n,expected=expected,title=title,note=note,decisions=decisions,qty=count))+'''
 opts={datasource="runner_dba"};
 svc=new estudo.includes.StudyNotebook().init();
 guard=new estudo.includes.SqlReadGuard();guard.validate(cfg.sql);
 transaction {
  q=queryExecute("SELECT notebook_id FROM estudo.notebooks n WHERE n.caderno_id=6 AND n.notebook_id=70 AND NOT n.archived AND n.source_key='bqc-manutencao-2026' AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND (SELECT count(*) FROM estudo.notebook_cells WHERE notebook_id=70 AND NOT archived)=CAST(:qty AS int) AND NOT EXISTS (SELECT FROM estudo.notebook_cells WHERE notebook_id=70 AND md5(content)=:md) AND EXISTS(SELECT FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id WHERE r.id=386 AND r.frozen AND r.cell_id=480 AND r.cell_version=c.version AND md5(r.result::text)='1baea0528ea733bf95eb6a231a901b91' AND md5(c.content)='6b6ab163712f11b22149dd52682cdf3b') FOR UPDATE",{qty=cfg.qty,md=lcase(hash(cfg.sql,'MD5','UTF-8'))},opts);
  if(q.recordCount!=1)throw(message="Conferir seção.");
  newcell=svc.createCell(70,"code","sql",cfg.sql,139);
  if(compare(newcell.content,cfg.sql)!=0 || newcell.version!=1)throw(message="Não foi possível conferir o SQL.");
 }
 r=svc.execute(newcell.id,newcell.version,newcell.content,139);
 if(r.status!='ok' || r.truncated || r.row_count!=cfg.n)throw(message="Conferir consulta e lote. "&r.error_message);
 d=deserializeJSON(r.result_json);
 if(arrayLen(d.rows)!=cfg.n)throw(message="Divergência com o piloto.");
 for(row in d.rows){
  if(cfg.decisions){
   k=toString(row.evento_a);
   data=[row.evento_b,row.retirar,row.retirar>0?row.principal:0,row.retirar>0?row.reserva:0,row.motivo];
   if((row.retirar>0 && (row.decisao!='contar_uma_vez' || row.total_a!=row.total_b || row.iguais!=row.retirar || row.retirar!=row.total_b)) || (row.retirar==0 && row.decisao!='revisar'))throw(message="Divergência na classificação.");
  }else{
   k=toString(row.mes);
   data=[row.conclusoes,row.conclusoes_revisadas,row.retiradas,row.fichas_repetidas];
   if(row.conclusoes-row.retiradas!=row.conclusoes_revisadas)throw(message="Conferir volume mensal.");
  }
  if(!structKeyExists(cfg.expected,k))throw(message="Repetição.");
  for(i=1;i<=arrayLen(data);i++)if(data[i]!=cfg.expected[k][i])throw(message="Conferir resultados.");
  structDelete(cfg.expected,k);
 }
 if(structCount(cfg.expected))throw(message="Faltam linhas.");
 f=svc.freeze(r.id,cfg.title,cfg.note,139);
 meta=queryExecute("SELECT md5(r.result::text) AS dg FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id WHERE r.id=CAST(:r AS bigint) AND r.frozen AND r.cell_version=c.version AND r.sql_text=trim(c.content)",{r=r.id},opts);
 report={"id":r.id,"cell":r.cell_id,"version":r.cell_version,"qtd":r.row_count,"frozen":f.frozen,"ms":r.duration_ms,"digest":meta.dg[1]};''')
 print(res,flush=True);f.write_text(json.dumps(res))
if __name__=='__main__':save(sys.argv[1])

from analises04 import *
from comum import query
jobs={'controle':(460,360,'b6d04e9c4de95b6715f7b8f688c2fa4f','controle da origem'), 'material':(464,361,'af21500b74493375ddeb0eeef4b7e438','calendário conferido'), 'auditoria':(465,362,'8134fdb5e7820266c5276e309e176a2f','conferência por prova'), 'pares':(466,363,'bc81cd01699f933940ae008bdd79029c','comparação entre edições'), 'pendencias':(467,364,'456d697c10f65d8cd8611da5877f5e72','localidade e tempos da primeira carga'), 'idades':(479,378,'22a32f89696f9ed8012275c13572adbe','faixas por década')}
def apura(k):
 ident,prev,md,title=jobs[k]
 file=W/('anual04-'+k+'.json')
 if file.exists():return
 sql=(W/(k+'04.sql')).read_text().strip()
 rows=json.loads((W/('resumo04-'+k+'.json')).read_text())['rows']
 n=rows if k=='pendencias' else len(rows)
 assert n==dict(controle=24,material=24,auditoria=1,pares=1,pendencias=430,idades=42)[k]
 if k in ('controle','material'):
  assert rows==json.loads((W/'resumo04-controle.json').read_text())['rows']==json.loads((W/'resumo04-material.json').read_text())['rows']
  assert [sum(r['participacoes'] for r in rows if r['ano']==year) for year in (2025,2026)]==[5211364,6861936]
 if k=='idades':
  for sex in ('geral','F','M'):
   a,b,c=[[r for r in rows if r['serie']==name+'_'+sex] for name in ('idades','qualidade_idades','cobertura_idades')]
   assert len(a)==7 and len(b)==5 and len(c)==2 and sum(x['contagem'] for x in a)==sum(x['contagem'] for x in b[:2])==c[1]['contagem']>=c[0]['contagem'] and sum(x['contagem'] for x in b)==c[0]['denominador']
   assert all(x['denominador']==c[0]['denominador'] and abs(x['percentual']-100*x['contagem']/x['denominador'])<.000051 for x in a+b+c)
   if sex=='geral':assert c[0]['denominador']==6861936
 data=cfg(dict(sql=sql,n=n,expected=rows,title='Anual 2026 · Ativos · '+title,ident=ident,prev=prev,md=md,k=k))
 body=data+'''
 svc=new estudo.includes.StudyNotebook().init();
 g=new estudo.includes.SqlReadGuard();g.validate(cfg.sql);
 opts={datasource="runner_dba",timeout=8};
 transaction {
  before=queryExecute("SELECT c.version,c.content FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) WHERE c.id=CAST(:id AS bigint) AND n.notebook_id=69 AND n.caderno_id=6 AND NOT n.archived AND NOT c.archived AND c.version=1 AND md5(c.content)=:old AND (SELECT max(r.id) FROM estudo.notebook_runs r WHERE r.cell_id=c.id)=CAST(:prev AS bigint) AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND EXISTS(SELECT FROM estudo.notebook_runs m JOIN estudo.notebook_cells k ON k.id=m.cell_id WHERE m.id=393 AND m.cell_id=481 AND m.cell_version=k.version AND m.frozen AND NOT m.truncated AND NOT k.archived AND md5(m.result::text)='f92be1b5229ec7c357455bdedbf3bd34') FOR UPDATE OF c",{id=cfg.ident,old=cfg.md,prev=cfg.prev},opts);
  if(before.recordCount!=1)throw(message="Alteração concorrente em "&cfg.ident);
  saved=svc.saveCell(cfg.ident,1,"code","sql",cfg.sql,139);
  if(saved.version!=2 || compare(saved.content,cfg.sql)!=0)throw(message="Rever salvamento.");
 }
 r=svc.execute(cfg.ident,2,cfg.sql,139);
 if(r.status!='ok' || r.truncated || r.row_count!=cfg.n)throw(message="Revisar execução "&r.id&" "&r.error_message);
 rows=deserializeJSON(r.result_json).rows;
 if(arrayLen(rows)!=cfg.n)throw(message="Sem detalhes.");
 if(cfg.k=='pares'){
  pair=rows[1].payload;
  if(pair.totais['2025']!=5211364 || pair.totais['2026']!=6861936 || pair.coorte_pareada.pares!=980 || pair.coorte_pareada.concluintes_2025!=1761545 || pair.coorte_pareada.concluintes_2026!=1785361)throw(message="Pares divergentes.");
 }else if(cfg.k=='pendencias'){
  ids={};
  for(row in rows){
   if(structKeyExists(ids,toString(row.id_evento)) || row.sem_localidade+row.tempo_zero<1)throw(message="Rever pendências.");
   ids[toString(row.id_evento)]=1;
  }
 }else{
  for(j=1;j<=cfg.n;j++)for(field in cfg.expected[j])if(rows[j][field]!=cfg.expected[j][field])throw(message="Divergência em "&field);
 }
 fr=svc.freeze(r.id,cfg.title,'Apenas eventos ativos até 16/12. Desconto das cópias de 2026 conforme a execução 393. Conferência interna. A nova carga física é separada.',139);
 report={"id":r.id,"cell":r.cell_id,"frozen":fr.frozen,"ms":r.duration_ms,"n":r.row_count,"version":r.cell_version};
 '''
 res=cf(body)
 print(k,res,flush=True);file.write_text(json.dumps(res))
if __name__=='__main__':
 for k in sys.argv[1:] or jobs:apura(k)

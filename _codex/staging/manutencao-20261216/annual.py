from install import *
sql=(B/'_codex/sql/2026-12-16_anual_idades.sql').read_text().strip()
file=W/'age-cell.json'
if not file.exists():
 res=cf(cfg(dict(sql=sql))+'''
 svc=new estudo.includes.StudyNotebook().init();
 g=new estudo.includes.SqlReadGuard();g.validate(cfg.sql);
 transaction {
  opts={datasource="runner_dba"};
  base=queryExecute("SELECT n.notebook_id FROM estudo.notebooks n WHERE n.caderno_id=6 AND n.notebook_id=69 AND NOT n.archived AND EXISTS(SELECT 1 FROM estudo.notebook_cells WHERE id=467 AND notebook_id=69 AND NOT archived) AND NOT EXISTS(SELECT 1 FROM estudo.notebook_cells WHERE notebook_id=69 AND content=:txt) AND EXISTS(SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{txt=cfg.sql},opts);
  if(!base.recordCount)throw(message='Conferir a seção.');
  cell=svc.createCell(69,'code','sql',cfg.sql,139);
  if(compare(cell.content,cfg.sql)!=0)throw(message='Conteúdo divergente.');
  report={"id":cell.id,"version":cell.version};
 }''')
 print(res,flush=True);file.write_text(json.dumps(res))
cell=json.loads(file.read_text())
if not (W/'age-run.json').exists():
 result=cf(cfg(cell|dict(sql=sql))+'''
 svc=new estudo.includes.StudyNotebook().init();
 run=svc.execute(cfg.id,cfg.version,cfg.sql,139);
 if(run.status!='ok' || run.truncated || run.row_count!=42)throw(message='Revisar '&run.id&' '&run.error_message);
 report={"id":run.id,"ms":run.duration_ms,"data":deserializeJSON(run.result_json).rows};''')
 (W/'age-run.json').write_text(json.dumps(result,ensure_ascii=False,indent=2))
result=json.loads((W/'age-run.json').read_text())
print(result['id'],result['ms'])
for sex in ('geral','F','M'):
 rows={name:[r for r in result['data'] if r['serie']==name+'_'+sex] for name in ('idades','qualidade_idades','cobertura_idades')}
 a,b,c=rows.values();base=c[0]['denominador']
 assert len(a)==7 and len(b)==5 and len(c)==2 and sum(i['contagem'] for i in a)==sum(i['contagem'] for i in b[:2])==c[1]['contagem']>=c[0]['contagem'] and sum(i['contagem'] for i in b)==base
 assert all(r['denominador']==base and abs(r['percentual']-100*r['contagem']/base)<0.000051 and r['corte']=='2026-12-16' for r in a+b+c)
 if sex=='geral':assert [v['contagem'] for v in c]==[5011289,5832167] and base==6876963
 print(sex,base,[(v['rotulo'],v['contagem']) for v in (a+b+c if sex=='geral' else c)])
if not (W/'age-frozen.json').exists():
 res=cf(cfg(dict(id=result['id']))+'''
 svc=new estudo.includes.StudyNotebook().init();
 run=svc.freeze(cfg.id,"Anual 2026 · Idades em faixas de dez anos · 16/12","Mesma população nas faixas de cinco e dez anos. Denominador completo por gênero. Nascimento em 31/12 ou intervalo integral. Base anual de 16/12. Exclusivo para conferência.",139);
 report={"id":run.id,"frozen":run.frozen};''')
 assert res['frozen'];(W/'age-frozen.json').write_text(json.dumps(res));print(res)

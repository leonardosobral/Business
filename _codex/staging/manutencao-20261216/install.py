from ops import *
manifest=json.loads((Q/'manifest.json').read_text())
def cfg(data):
 # Evita exceder o limite de uma única constante UTF-8 na compilação Java.
 raw=base64.b64encode(json.dumps(data,ensure_ascii=False).encode()).decode()
 return 'parts=[];'+''.join('arrayAppend(parts,"'+raw[i:i+12000]+'");' for i in range(0,len(raw),12000))+'cfg=deserializeJSON(toString(binaryDecode(arrayToList(parts,""),"base64"),"UTF-8"));'
def install():
 cells=[dict(slug='guia',lang='markdown',content=(Q/'guia.md').read_text().strip())]
 for name,item in manifest.items():
  report=json.loads((W/('test-'+name+'.json')).read_text())
  assert report['size']<4900000 and report['lotes']<=1000 and report['max']<800000 and set(item['rules'])==set(x['codigo'] for x in report['totais'])
  cells.append(dict(slug=name,lang='sql',content=(Q/(name+'.sql')).read_text().strip(),rules=item['rules']))
 cells.append(dict(slug='registro',lang='markdown',content=(Q/'registro.md').read_text().strip()))
 title='2026 — Manutenção da base · antes de publicar'
 body=cfg(dict(cells=cells,actor=139,title=title))+'''
 opts={datasource="runner_dba"};
 transaction {
  gate=queryExecute("SELECT id FROM estudo.cadernos WHERE id=6 AND merged_into IS NULL FOR UPDATE",{},opts);
  old=queryExecute("SELECT id FROM estudo.notebook_cells WHERE NOT archived AND version=1 AND ((id=458 AND md5(content)='5f291c05131e805c1706d7d12b9cf11e') OR (id=462 AND md5(content)='a7b2d39d2e356a4b1823e3f5d661ce29')) FOR SHARE",{},opts);
  prev=queryExecute("SELECT notebook_id FROM estudo.notebooks WHERE caderno_id=6 AND (source_key='bqc-manutencao-2026' OR notebook_title=:title)",{title=cfg.title},opts);
  who=queryExecute("SELECT id FROM public.tb_usuarios WHERE id=CAST(:actor AS bigint) AND is_admin IS TRUE",{actor=cfg.actor},opts);
  if(!gate.recordCount || !who.recordCount || old.recordCount!=2 || prev.recordCount)throw(message="Conferir caderno, versão do DBA ou seção já criada.");
  svc=new estudo.includes.StudyNotebook().init();
  guard=new estudo.includes.SqlReadGuard();
  for(item in cfg.cells)if(item.lang=='sql')guard.validate(item.content);
  sec=svc.createNotebook(6,cfg.title,cfg.actor);
  queryExecute("UPDATE estudo.notebooks SET source_key='bqc-manutencao-2026',call_order=(SELECT min(call_order)-1 FROM estudo.notebooks WHERE caderno_id=6) WHERE notebook_id=CAST(:id AS integer) AND caderno_id=6 AND source_key IS NULL",{id=sec.id},opts);
  ids={};pos=0;
  for(item in cfg.cells){
   pos++;
   origin={"tipo":"business","fonte":"RH_MNT.sql e contrato anual de 2026"};
   if(item.lang=='sql')origin["regras"]=item.rules;
   cell=queryExecute("INSERT INTO estudo.notebook_cells(notebook_id,cell_order,cell_type,lang,content,updated_by,origem,source_key) VALUES(CAST(:n AS integer),CAST(:pos AS integer),:kind,:lang,:txt,CAST(:actor AS bigint),CAST(:origin AS jsonb),:key) RETURNING id,version,content",
    {n=sec.id,pos=pos,kind=(item.lang=='sql'?'code':'markdown'),lang=item.lang,txt={value=item.content,cfsqltype="cf_sql_longvarchar"},actor=cfg.actor,origin=serializeJSON(origin),key=(item.lang=='sql'?'mnt-2026-':'nota-mnt-2026-')&item.slug},opts);
   if(cell.version[1]!=1 || compare(cell.content[1],item.content)!=0)throw(message="Revisar conteúdo.");
   ids[item.slug]=toString(cell.id[1]);
  }
  report={"section":sec.id,"ids":ids};
 }'''
 assert not (W/'section.json').exists()
 out=cf(body);print(out,flush=True);(W/'section.json').write_text(json.dumps(out,indent=2))
def run(name):
 ids=json.loads((W/'section.json').read_text())
 item=manifest[name]
 data=dict(id=ids['ids'][name],slug=name,actor=139,section=ids['section'],sha=digest((Q/(name+'.sql')).read_text().strip().encode()),title='Manutenção 2026 · '+item['title'],rules=item['rules'])
 file=W/('run-'+name+'.json')
 if file.exists():return
 body=cfg(data)+'''
 opts={datasource="runner_dba"};
 svc=new estudo.includes.StudyNotebook().init();
 cell=queryExecute("SELECT content,version FROM estudo.notebook_cells WHERE id=CAST(:id AS bigint) AND source_key=:key AND notebook_id=CAST(:sec AS integer) AND NOT archived AND version=1 AND encode(sha256(convert_to(content,'UTF8')),'hex')=:sha",{id=cfg.id,key='mnt-2026-'&cfg.slug,sec=cfg.section,sha=cfg.sha},opts);
 if(!cell.recordCount)throw(message="Revisão alterada.");
 prior=queryExecute("SELECT id FROM estudo.notebook_runs WHERE cell_id=CAST(:id AS bigint) AND (frozen OR status='running' OR status='ok')",{id=cfg.id},opts);
 if(prior.recordCount)throw(message="Revisar execução já realizada.");
 run=svc.execute(cfg.id,1,cell.content[1],cfg.actor);
 if(run.status!='ok' || run.truncated || run.row_count<1)throw(message="Revisar rodada. "&run.error_message);
 control=queryExecute("WITH raw AS (SELECT x->>'codigo' AS k,x->>'nivel' AS nivel,x->>'corte' AS corte,(x->>'total')::bigint AS total,(x->>'impacto')::bigint AS impacto, (x->>'lote')::int AS lote,
 CASE WHEN x->>'unidade'='provas' THEN jsonb_array_length(x->'itens') ELSE coalesce((SELECT sum((i->>'afetados')::bigint) FROM jsonb_array_elements(x->'itens') i),0) END AS qtd FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x WHERE r.id=CAST(:id AS bigint))
 SELECT k,nivel,corte,min(total) AS total,min(impacto) AS impacto FROM raw GROUP BY k,nivel,corte HAVING min(total)=sum(qtd) AND max(total)=min(total) AND min(lote)=1 AND max(lote)=count(*) AND count(distinct lote)=count(*)",{id=run.id},opts);
 if(control.recordCount!=structCount(cfg.rules))throw(message='Indicadores incompletos.');
 totals={};
 for(row in control){
  if(!structKeyExists(cfg.rules,row.k) || compare(cfg.rules[row.k],row.nivel)!=0 || row.corte!='2026-12-16')throw(message="Conferir regra ou corte.");
  totals[row.k]=row.total;
 }
 if(structCount(totals)!=control.recordCount)throw(message="Checar duplicação.");
 frozen=svc.freeze(run.id,cfg.title,"Diagnóstico inicial de 16/12/2026. Base operacional, uso administrativo. Conferência por regra e lote. Não soma pessoas distintas.",cfg.actor);
 report={"id":run.id,"cell":run.cell_id,"total":totals,"ms":run.duration_ms,"frozen":frozen.frozen,"lotes":run.row_count,"chars":len(run.result_json)};'''
 out=cf(body);assert out['frozen'];file.write_text(json.dumps(out,indent=2));print(name,out,flush=True)
if __name__=='__main__':
 if sys.argv[1]=='install':install()
 if sys.argv[1]=='run':
  for name in manifest:run(name)

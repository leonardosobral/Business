from contexto import *
import re,subprocess
cells={x['id']:x for x in read('estado')['cells']}
orig=cells[471]
backup=P/'inicial'
gerado=P/'validar'
def preparacao():
 backup.mkdir(exist_ok=True);gerado.mkdir(exist_ok=True)
 for k in ['build.py','manifest.json','organizadores.sql','guia.md','registro.md']:
  if not (backup/k).exists():(backup/k).write_bytes((Q/k).read_bytes())
 for k,i in [('organizadores.sql',471),('guia.md',468),('registro.md',478)]:
  assert (backup/k).read_text().strip()==cells[i]['s'].strip()
 build=(backup/'build.py').read_text()
 build,n=re.subn(r"(\('o0([1-4])','[^']+',)B,",lambda m:m.group(1)+('R,' if m.group(2)=='4' else 'C,'),build)
 assert n==4
 build=build.replace("intro='Match exato em nome_original da dimensão 2026. Fornecedor tipo 1 é evidência auxiliar e não substitui o nome automaticamente.'","intro='Inteligência de mercado interna. Sem uso editorial ou bloqueio de publicação. Vínculo por nome_original. Fornecedor tipo 1 é evidência auxiliar.'")
 (gerado/'build.py').write_text(build)
 subprocess.run([sys.executable,'-B',str(gerado/'build.py')],check=True)
 for k in ['organizadores','manifest']:
  if k=='organizadores':
   sql=(gerado/'organizadores.sql').read_text().strip()
   a=orig['s'].splitlines();b=sql.splitlines()
   assert len(a)==len(b) and len([i for i,j in zip(a,b) if i!=j])==5
   assert all(i==j or i.startswith('-- ') or i.replace("'BLOQUEIO'","'COBERTURA'")==j or (i.startswith("    ('o04'") and i.replace("'BLOQUEIO'","'REVISÃO'")==j) for i,j in zip(a,b))
  else:
   man=json.loads((backup/'manifest.json').read_text())
   novo=json.loads((gerado/'manifest.json').read_text())
   assert man['organizadores']['rules']==orig['origem']['regras']
   man['organizadores']=novo['organizadores']
   assert man==novo and 'BLOQUEIO' not in novo['organizadores']['rules'].values()
 guia=cells[468]['s'].replace('### De onde vêm os números','### Organizadores · uso interno\nA identificação de organizadores serve à análise de mercado da equipe. Os indicadores de cobertura e as revisões de nomes ficam no caderno. Não impedem a publicação e ficam fora dos gráficos, textos e exportações do estudo.\n\n### De onde vêm os números')
 assert guia!=cells[468]['s']
 (gerado/'guia.md').write_text(guia+'\n')
 return sql,novo,guia
def update(sim):
 sql,man,guide=preparacao()
 c=cells[468]
 cmd=cfg(dict(actor=139,sql=sql,guide=guide,md=orig['md'],mdg=c['md'],v=orig['v'],vg=c['v'],prev=json.dumps(orig['origem']['regras'],ensure_ascii=False),after=json.dumps(man['organizadores']['rules'],ensure_ascii=False),sim=sim))+preamble+"""
 new estudo.includes.SqlReadGuard().validate(cfg.sql);
 transaction {
  queryExecute("SET LOCAL lock_timeout='2s'",{},opts);
  ck=queryExecute("SELECT c.id FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) WHERE n.notebook_id=70 AND n.caderno_id=6 AND n.source_key='bqc-manutencao-2026' AND NOT n.archived AND NOT c.archived AND ((c.id=471 AND c.version=CAST(:v AS int) AND c.source_key='mnt-2026-organizadores' AND md5(content)=:md AND (select max(id) from estudo.notebook_runs where cell_id=471)=487) OR (c.id=468 AND c.version=CAST(:vg AS int) AND md5(content)=:mdg)) ORDER BY c.id FOR UPDATE OF c,n",{v=cfg.v,md=cfg.md,vg=cfg.vg,mdg=cfg.mdg},opts);
  if(ck.recordCount!=2)throw(message='Conferir alterações da equipe.');
  pin=queryExecute("UPDATE estudo.notebook_cells SET origem=jsonb_set(origem,'{regras}',CAST(:rules AS jsonb)) WHERE id=471 AND origem->'regras'=CAST(:old AS jsonb) RETURNING version",{rules=cfg.after,old=cfg.prev},opts);
  if(pin.recordCount!=1)throw(message='Metadados divergentes.');
  r=svc.saveCell(471,pin.version[1],'code','sql',cfg.sql,139);
  g=svc.saveCell(468,cfg.vg,'markdown','markdown',cfg.guide,139);
  if(compare(g.content,cfg.guide)!=0 || compare(r.content,cfg.sql)!=0 || g.version!=cfg.vg+1 || r.version!=pin.version[1]+1)throw(message='Revisar conteúdo gravado.');
  report={"v":r.version,"guia":g.version,"sim":cfg.sim};
  if(cfg.sim)transactionRollback();
 }
 """
 if not sim:assert read('organizadores-teste')['sim']
 o=cf(cmd);print(o)
 save('organizadores-'+('teste' if sim else 'edicao'),o)
 if not sim:
  for k in ['build.py','manifest.json','organizadores.sql','guia.md']:
   assert (Q/k).read_bytes()==(backup/k).read_bytes()
   (Q/k).write_bytes((gerado/k).read_bytes())
if __name__=='__main__':
 update(True)
 update(False)

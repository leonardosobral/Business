from suspeitas477 import *
from tgerar import applyfile,ap,undo,rollbackfile
assert applyfile.read_text()==ap and rollbackfile.read_text()==undo
note=next(x for x in v477['cells'] if x['id']==478)
old=note['s']
doc=Q/'registro.md'
intro='## Registro de decisões e fontes\n\n'
text=intro+(a477/'registro.md').read_text().strip()+'\n\n'+old[len(intro):]
assert old.startswith(intro) and md(old)==note['md'] and note['v']==8
assert le('check')['n']==le('apply')['n']==179611
assert le('predecisao')['criticos']==0 and le('pretriagem')['pares']==51
assert le('revisao')['frozen'] and le('suspeitas')['frozen']
assert le('esporte_total')==[[2715,'MASCULINO',802,[['0','M0015',802]]],[2715,'FEMININO',260,[['0','F0015',260]]],[2391,'MASCULINO',69,[['0','M0015',69]]],[2391,'FEMININO',379,[['0','F0015',379]]]]
tt=[(i,v,{473:480,474:482,508:481}.get(i,run),h) for i,v,run,h in tt]+[(509,1,483,md(q)),(510,1,484,md(sqlsus))]
assert len(tt)==12
val=','.join(f"({k},{v},{run},'{m}')"for k,v,run,m in tt)
check=f"""SELECT count(*) FROM (VALUES {val}) t(id,v,run,h) JOIN estudo.notebook_cells c ON c.id=t.id AND c.version=t.v AND NOT c.archived AND c.notebook_id=70 AND md5(c.content)=t.h JOIN estudo.notebook_runs r ON r.cell_id=c.id AND r.id=t.run AND c.version=r.cell_version AND r.frozen AND NOT r.truncated AND r.sql_text=c.content WHERE t.run=(SELECT max(s.id) FROM estudo.notebook_runs s WHERE s.cell_id=t.id)"""
def verify():
 r=query(f"""SELECT jsonb_build_object('md',(SELECT md5(content) FROM estudo.notebook_cells WHERE id=478 AND NOT archived),'v',(SELECT version FROM estudo.notebook_cells WHERE id=478),'congelados',({check}),'prod',md5(replace(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure),chr(13),'')),'origem',(SELECT count(*) FROM public.tb_resultados WHERE id_evento=37644),'destino',(SELECT count(*) FROM public.tb_resultados WHERE id_evento=33084 and homologado and concluinte and status_final=0),'fila',(SELECT count(*) FROM estudo.notebook_runs r CROSS JOIN LATERAL jsonb_array_elements(r.result->'rows') v CROSS JOIN LATERAL jsonb_array_elements(v->'itens')t WHERE r.id=473 AND v->>'codigo'='v08' AND t->>'id_evento'='37644'),'anual',(SELECT count(*) FROM estudo.notebook_runs WHERE id=442 AND frozen AND NOT truncated))::text AS payload""")
 print(r,flush=True)
 assert r['congelados']==12 and r['prod']==md(new) and r['origem']==0 and r['destino']==1559 and r['fila']==1 and r['anual']==1
 return r
def save():
 assert old==doc.read_text().strip()
 r=verify()
 assert r['v']==note['v'] and r['md']==note['md']
 body=cfg(dict(s=text,md=note['md'],v=note['v']))+"""
 opts={datasource="runner_dba"};
 svc=new estudo.includes.StudyNotebook().init();
 d=new estudo.includes.StudyMaintenance().summary();
 if(!d.complete)throw(message='Rever painel de controle.');
 transaction{
  q=queryExecute("SELECT c.id FROM estudo.notebook_cells c WHERE c.id=478 AND c.cell_type='markdown' AND c.notebook_id=70 AND c.version=CAST(:v AS int) AND NOT c.archived AND md5(c.content)=:md AND ("""+check+""")=12 AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{v=cfg.v,md=cfg.md},opts);
  if(q.recordcount!=1)throw(message='Versão concorrente ou consulta desatualizada.');
  nova=svc.saveCell(478,cfg.v,'markdown','markdown',cfg.s,139);
  if(compare(nova.content,cfg.s)!=0||nova.version!=cfg.v+1)throw(message='Rever o texto salvo.');
  report={"version":nova.version,"complete":d.complete,"blocked":d.blocked,"ready":d.ready};
 }"""
 o=cf(body);print(o,flush=True);salv('nota',o)
def finish():
 r=verify();assert r['md']==md(text)and r['v']==9
 assert doc.read_text().strip() in (text,old)
 if doc.read_text().strip()==old:doc.write_text(text+'\n')
 salv('fim',r)
if __name__=='__main__':
 if 'save' in sys.argv:save()
 if 'finish' in sys.argv:finish()

from verpares import *
from comum import query
import hashlib
data=json.loads((W/'pares01.json').read_text())
assert data['n']==49 and data['ms']<35000
assert not (W/'extra01.json').exists()
res=cf(cfg({'sql':sql,'n':data['n']})+'''
opts={datasource="runner_dba"};
svc=new estudo.includes.StudyNotebook().init();
g=new estudo.includes.SqlReadGuard(); g.validate(cfg.sql);
transaction {
  q=queryExecute("SELECT notebook_id FROM estudo.notebooks n WHERE n.caderno_id=6 AND n.notebook_id=70 AND NOT n.archived AND n.source_key='bqc-manutencao-2026' AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND (SELECT count(*) FROM estudo.notebook_cells WHERE notebook_id=70 AND NOT archived)=11 AND NOT EXISTS (SELECT FROM estudo.notebook_cells WHERE notebook_id=70 AND content LIKE '%Complemento · Resultados iguais%') FOR UPDATE",{},opts);
  if(q.recordCount!=1)throw(message="Conferir seção.");
  newcell=svc.createCell(70,"code","sql",cfg.sql,139);
  if(compare(newcell.content,cfg.sql)!=0)throw(message="Não foi possível conferir o SQL.");
}
r=svc.execute(newcell.id,newcell.version,newcell.content,139);
if(r.status!='ok' || r.truncated || r.row_count!=cfg.n)throw(message="Conferir consulta e lote. "&r.error_message);
d=deserializeJSON(r.result_json);
if(arrayLen(d.rows)!=cfg.n || d.rows[1].coincidencias!=6692)throw(message="Divergência com o piloto.");
for(row in d.rows){
 if(row.evento_a>=row.evento_b || row.coincidencias>min(row.total_a,row.total_b) || row.pct_da_menor<50 || row.pct_da_menor>100)throw(message="Verificar limites.");
}
f=svc.freeze(r.id,'Manutenção · Possível repetição entre provas','Conferir as fontes e os percursos antes de tratar cada caso. Sem exclusão automática ou desconto no total.',139);
report={"id":r.id,"cell":r.cell_id,"version":r.cell_version,"qtd":r.row_count,"frozen":f.frozen,"ms":r.duration_ms};''')
print(res,flush=True);(W/'extra01.json').write_text(json.dumps(res))

from install import *
from testprotect01 import proc
checks=cfg(dict(note=(Q/'registro.md').read_text().strip(),sql=(Q/'coincidencias-provas.sql').read_text().strip()))+proc+'''
svc=new estudo.includes.StudyNotebook().init();
s=svc.getNotebook(70);
if(arrayLen(s.cells)!=12 || compare(s.cells[11].content,cfg.note)!=0 || compare(s.cells[12].content,cfg.sql)!=0)throw(message="Rever notas.");
m=new estudo.includes.StudyMaintenance(); d=m.summary();
if(!d.complete || d.ready || d.blocked!=10 || arrayLen(d.checks)!=9)throw(message="Rever painel.");
refused=false;
try{m.requireClear();}catch(StudyAccess.Validation e){refused=true;}
if(!refused)throw(message="Bloqueio ausente.");
masked=[];clock=getTickCount();
for(n in [388,380,382,387,368,383,384,371,381,373,386,376,370,379]){
 item=svc.getRun(n);
 if(!item.frozen || item.truncated || structKeyExists(item,'maintenance'))throw(message="Conferir execução.");
 orig=queryExecute("SELECT CAST(result AS text) AS doc FROM estudo.notebook_runs WHERE id=CAST(:n AS bigint)",{n=n},{datasource="runner_dba"}).doc[1];
 expected=(n==379?orig:protectMaintenance(orig));
 if(compare(expected,item.result_json)!=0 || !isJSON(item.result_json) || arrayLen(deserializeJSON(item.result_json).rows)!=item.row_count)throw(message="Falha no retorno "&n);
 hits=createObject("java","java.util.regex.Pattern").compile("dado protegido").matcher(item.result_json);
 v=0;while(hits.find())v++;
 if(listFind("387,384,376,370",n) && v<1)throw(message="Proteção ausente.");
 arrayAppend(masked,[n,v]);
}
report={"ms":getTickCount()-clock,"valid":d.complete,"blocked":d.blocked,"masked":masked,"registro":s.cells[11].version,"pares":s.cells[12].id};'''
if __name__=='__main__':
 r=cf(checks);print(r,flush=True)
 (W/'conferencia-servico.json').write_text(json.dumps(r))

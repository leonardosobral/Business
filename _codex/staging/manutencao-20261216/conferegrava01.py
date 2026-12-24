from install import *
from comum import query
out=cf(cfg(dict(sql=(Q/'cadastro.sql').read_text().strip()))+'''
svc=new estudo.includes.StudyNotebook().init();
opts={datasource="runner_dba"};
c=queryExecute("SELECT id,content,version FROM estudo.notebook_cells c WHERE c.id=469 AND c.version=2 AND c.notebook_id=70 AND NOT c.archived AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND (SELECT max(id) FROM estudo.notebook_runs r WHERE r.cell_id=c.id)=380",{},opts);
if(!c.recordcount || compare(trim(c.content[1]),cfg.sql)!=0)throw(message='Rever versão.');
r=svc.execute(469,2,c.content[1],139);
if(r.status!='ok'|| r.truncated)throw(message="Rever gravação "&r.error_message);
s=queryExecute("SELECT (result::text LIKE '%[dado protegido]%') AS protegido,(result=(CAST(:prev AS jsonb))) AS mesmo FROM estudo.notebook_runs WHERE id=CAST(:rid AS bigint)",{prev={value=svc.getRun(380).result_json,cfsqltype="cf_sql_longvarchar"},rid=r.id},opts);
if(!s.mesmo[1] || !s.protegido[1])throw(message="Conferir diagnóstico protegido.");
f=svc.freeze(r.id,"Manutenção 2026 · País, datas e calendário · proteção de campos","Mesmos totais da verificação 380. Valores de contato e formatos de documentos protegidos antes de gravar.",139);
report={"id":r.id,"frozen":f.frozen,"same":s.mesmo[1],"protected":s.protegido[1],"rows":r.row_count};
''')
print(out,flush=True)
(W/'grava01.json').write_text(json.dumps(out))

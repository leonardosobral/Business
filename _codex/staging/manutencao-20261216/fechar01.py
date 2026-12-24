from install import *
from comum import query
f=Q/'registro.md'
prev=query("SELECT jsonb_build_object('content',content,'v',version,'md',md5(content))::text AS payload FROM estudo.notebook_cells WHERE id=478 AND notebook_id=70 AND NOT archived AND source_key='nota-mnt-2026-registro'")
assert prev['v']==2 and prev['md']=='a2cac802c2b19e4ba09a128cbaa3e6cc' and prev['content']==f.read_text().strip()
orig=prev['content']
needle='### Idades · primeira fila'
text=orig.replace(needle,(W/'nota01.md').read_text()+needle)+"""
| 16/12/2026 · manutenção assistida | a02, g01–g07, v01 | BI, municípios, ISO e fontes acima | 417 cidades, 7.985 códigos IBGE e um país. Listas sobrepostas | 380–382 |
| 16/12/2026 · manutenção assistida | i01 e i10 · 40060, 50078 e 50125 | Rótulos e intervalos explícitos | 960 faixas recuperadas, 137 a mais por década | 383 e 384 |
| 16/12/2026 · manutenção assistida | o03 | Nome original único e mesma grafia sem diferenciar maiúsculas | 167 acertos. Valor genérico da 44351 restaurado | 385 e 387 |
| 16/12/2026 · triagem complementar | SQL 480 | Conferência por pares de fichas | Revisar 49 pares, sem excluir linhas | 386 |"""
assert text.count('### Revisão de 16/12/2026')==1
res=cf(cfg(dict(txt=text,orig=orig,sql=(Q/'coincidencias-provas.sql').read_text().strip()))+'''
opts={datasource="runner_dba"};
svc=new estudo.includes.StudyNotebook().init();
mnt=new estudo.includes.StudyMaintenance();
d=mnt.summary();
if(!d.complete || d.ready || d.blocked!=10 || arrayLen(d.checks)!=9)throw(message="Conferir painel.");
transaction {
 prev=queryExecute("SELECT content FROM estudo.notebook_cells WHERE id=478 AND notebook_id=70 AND version=2 AND NOT archived AND source_key='nota-mnt-2026-registro' AND md5(content)='a2cac802c2b19e4ba09a128cbaa3e6cc' AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{},opts);
 if(prev.recordCount!=1 || compare(prev.content[1],cfg.orig)!=0)throw(message="Registro alterado.");
 extra=svc.getRun(386);
 if(!extra.frozen || extra.cell_id!=480 || extra.row_count!=49 || compare(extra.sql_text,cfg.sql)!=0)throw(message="Triagem alterada.");
 rec=svc.saveCell(478,2,"markdown","markdown",cfg.txt,139);
 if(rec.version!=3 || compare(rec.content,cfg.txt)!=0)throw(message="Rever registro.");
 report={"id":rec.id,"version":rec.version,"size":len(rec.content),"blocked":d.blocked};
}''')
print(res,flush=True)
f.write_text(text+'\n')
(W/'nota-final01.json').write_text(json.dumps(res))

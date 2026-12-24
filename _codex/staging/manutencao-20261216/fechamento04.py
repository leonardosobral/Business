from valida04 import *
from comum import query
from collections import Counter
import subprocess
checks=json.loads((W/'ativos2-baseline.json').read_text())['business']
print(remote("""root=Path('/var/www/business.roadrunners.run')
check_paths(root,list(payload['checks']))
for n,sha in payload['checks'].items():assert digest((root/n).read_bytes())==sha
print(json.dumps(dict(verificados=len(payload['checks']))))""",dict(checks={file:digest((B/file).read_bytes()) for file in checks})),flush=True)
test(logic)
report=cf('''
svc=new estudo.includes.StudyNotebook().init();
mn=new estudo.includes.StudyMaintenance();
d=mn.summary();
if(!d.complete || d.ready || arraylen(d.checks)!=9)throw(message="Conferir manutenção");
n=0;bad=[];
for(c in d.checks)for(row in c.rows){
 n++;
 if(row.nivel=='BLOQUEIO' && row.total>0)arrayAppend(bad,[row.codigo,row.total]);
}
ok=0;
for(i in [396,397,398,399,400,401,402,404,405,406,407,408,409,410,411,412,413]){
 r=svc.getRun(i);
 if(!r.frozen || r.truncated || r.status!='ok' || arrayLen(deserializeJSON(r.result_json).rows)!=r.row_count)throw(message="Revisar execução "&i);
 ok++;
}
reader=new estudo.includes.StudyEditions().annual();
if(reader.run_id!=412 || reader.cell_version!=5)throw(message="Revisar rascunho");
p=deserializeJSON(svc.getRun(412).result_json).rows[1].payload;
all=0;
for(rec in p.comparacoes)if(rec.serie=='cobertura_idades_geral'){
 if(rec.atual.denominador!=6861936)throw(message="Revisar denominador");
 all++;
}
if(all!=2 || p.meta.idades_anual.execucao!=411)throw(message="Rever idades.");
report={"blocked":d.blocked,"complete":d.complete,"rules":n,"failed":bad,"verified":ok,"ages":p.meta.idades_anual.execucao};
''')
print(report,flush=True)
r=query("""SELECT jsonb_build_object('ativos',(SELECT count(*) FROM estudo.notebook_cells WHERE notebook_id=70 AND source_key LIKE 'mnt-2026-%' AND content LIKE '%WHERE e.ativo IS TRUE%' AND NOT archived),
 'ddl',(SELECT encode(sha256(convert_to(content,'UTF8')),'hex') FROM estudo.notebook_cells WHERE id=484 AND version=1 AND NOT archived),
 'notas',(SELECT md5(content) FROM estudo.notebook_cells WHERE id=478 AND version=5 AND NOT archived),
 'r2',to_regclass('estudo.fat_perfil_br_2026_20261216_r2_audit') IS NOT NULL,
 'mapa',(SELECT jsonb_agg(jsonb_build_array(x->>'decisao',x->>'retirar')) FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows')x WHERE r.id=393 AND frozen),
 'catalogo',(SELECT count(*) FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id WHERE r.id IN(406,407,408,409,410,411) AND c.version=r.cell_version AND r.sql_text=trim(c.content) AND r.frozen),
 'versoes',(SELECT count(*) FROM estudo.notebook_cells WHERE (id=458 AND version=1 AND md5(content)='5f291c05131e805c1706d7d12b9cf11e') OR (id=462 AND version=1 AND md5(content)='a7b2d39d2e356a4b1823e3f5d661ce29')))::text AS payload""")
assert r['ddl']==digest((W.parent/'anual-20261216-carga/2026-12-16_preparar_estudo_anual_r2.sql').read_bytes()) and r['ativos']==9 and r['notas']==hashlib.md5((Q/'registro.md').read_text().strip().encode()).hexdigest() and r['catalogo']==6 and r['versoes']==2
assert sum(int(row[1]) for row in r['mapa'])==14144
r['mapa']=dict(Counter(row[0] for row in r['mapa']))
print(r)
(W/'verificado04.json').write_text(json.dumps([report,r]))

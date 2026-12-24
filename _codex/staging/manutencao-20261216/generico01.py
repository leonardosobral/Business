from lote01 import *
body="""
opts={datasource="runner_dba",timeout=15};
transaction {
 q=queryExecute("UPDATE public.tb_evento_corridas e SET organizador='Não informado' WHERE e.id_evento=44351 AND e.xmin::text='358260033' AND e.organizador='Não Informado' AND NOT EXISTS (SELECT FROM public.tb_evento_corridas_fornecedores f WHERE f.id_evento=e.id_evento AND f.id_fornecedor_tipo=1) AND NOT EXISTS (SELECT FROM public.tb_fornecedores fo WHERE to_tsvector(unaccent(fo.nome_fornecedor)) @@ plainto_tsquery('portuguese',unaccent('Não informado'))) AND EXISTS (SELECT FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x CROSS JOIN jsonb_array_elements(x->'itens') i WHERE r.id=376 AND x->>'codigo'='o03' AND i->>'id_evento'='44351' AND i->>'organizador'='Não informado') RETURNING e.xmin::text AS rev",{},opts);
 if(q.recordCount!=1)throw(message="Conferir valor original.");
 conf=queryExecute("SELECT count(*) AS n FROM public.tb_evento_corridas e WHERE e.id_evento=44351 AND e.organizador='Não informado' AND NOT EXISTS (SELECT FROM public.tb_evento_corridas_fornecedores f WHERE f.id_evento=e.id_evento AND f.id_fornecedor_tipo=1)",{},opts);
 if(conf.n[1]!=1)throw(message="Rever gatilho.");
 report={"rev":q.rev[1],"restaurado":44351};
}
"""
out=remote("""p=Path(payload['path'])
orig=json.loads((p/'org.json').read_text())
assert sum(1 for i in orig['items'] if i['id_evento']==44351 and i['organizador']=='Não informado')==1
f=p/'org-excecao-44351.json'
assert not f.exists()
res=bridge(ROOT,payload['body'])
with f.open('x') as w:os.fchmod(w.fileno(),0o600);json.dump(res,w)
print(json.dumps({'out':res,'outro_lote':any(i['id_evento']==44351 for n in ['geo','cod'] for i in json.loads((p/(n+'.json')).read_text())['items'])}))""",dict(path=path,body=body))
print(out,flush=True);(W/'excecao01.json').write_text(json.dumps(out))

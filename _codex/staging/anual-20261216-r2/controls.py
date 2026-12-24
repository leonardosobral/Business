from checks import *
for i in [465,466,467,464]:launch(i)
print(rows(465),run(467)['rows'])
assert rows(464)==read(M/'resumo04-material.json')['rows']
a=rows(465)[0]
assert a['provas']==7960 and not a['divergencias'] and a['sem_localidade']==70974 and a['participacoes']==6861936 and a['tempo_zero']==86
from decimal import Decimal
def norm(d):
 return {k:(norm(v) if isinstance(v,dict) else round(Decimal(v),20) if k.endswith('_pct') else v) for k,v in d.items()}
assert norm(p(466))==norm(read('pares.json'))
check=query("""SELECT jsonb_build_object('n',count(distinct x->>'id_evento'),'loc',sum((x->>'sem_localidade')::int),'zero',sum((x->>'tempo_zero')::int))::text AS payload FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x WHERE r.id="""+execution(467))
print(check)
assert check=={'n':run(467)['rows'],'loc':70974,'zero':86}
freeze([464,465,466,467])

from derivar import *
def rows(i):return run(i)['data']
def p(i):return rows(i)[0]['payload']
total={2025:5212923,2026:6858431}
def inicial():
 ids=[464,465,466,467,479]
 for i in ids:chk(run(i))
 assert load('pares-verificados')['id']==run(466)['id']
 x=query(f"""WITH f AS (SELECT id,result->'rows' AS linhas FROM estudo.notebook_runs WHERE id IN(503,504,{','.join(run(i)['id'] for i in ids)}) AND status='ok' AND NOT truncated),
 pend AS (SELECT jsonb_array_elements(linhas) AS z FROM f WHERE id={ref(467)[1]})
 SELECT jsonb_build_object('meses',(select a.linhas=b.linhas from f a join f b on b.id=503 where a.id={ref(464)[1]}),
 'idade',(select a.linhas=b.linhas from f a join f b on b.id=504 where a.id={ref(479)[1]}),
 'total',count(distinct z->>'id_evento'),'sem',sum((z->>'sem_localidade')::int),'zerado',sum((z->>'tempo_zero')::int),
 'local',count(*) filter(where coalesce(trim(z->>'cidade'),'')='' OR length(coalesce(z->>'estado',''))<>2),
 'recibo',to_regclass('estudo.fat_perfil_br_2026_20261217_audit')::text) ::text as payload FROM pend""")
 print(x,flush=True)
 assert x['idade'] and x['meses'] and not x['local']
 t=rows(465)[0]
 assert x['total']==run(467)['rows'] and x['sem']==t['sem_localidade'] and x['zerado']==t['tempo_zero']
 assert t['divergencias']==0 and t['provas']==7952 and t['participacoes']==total[2026]
 assert sum(r['contagem'] for r in rows(479) if r['serie']=='idades_geral')==5770473
 for yr,n in total.items():
  assert p(466)['totais'][str(yr)]==n==sum(x['participacoes'] for x in rows(464) if x['ano']==yr)
 if not (A/'frozen-464.json').exists():freeze(ids)
 import painel17
 s=painel17.gerar(*(ref(i) for i in ids[:4]))
 assert '99000' not in s
 c=s.split('<cfscript>')[1].split('</cfscript>')[0]
 out=cf(c+"""report={"controle":cargaControleOK,"estado":cargaEstado,"analise":cargaAnaliseOK,"divergencias":cargaDivergencias};""")
 print(out);assert out['controle'] and out['analise'] and out['estado'] in ['pending','matched'];save('painel-validado',out)
if __name__=='__main__':inicial()

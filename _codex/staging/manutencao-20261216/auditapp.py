from ops import *
from comum import query
result=query("""SELECT jsonb_build_object('output', (r.result->'rows'->0->'payload')::text,
  'match', ((r.result->'rows'->0->'payload') - 'series' - 'comparacoes' - 'meta')=((p.result->'rows'->0->'payload') - 'series' - 'comparacoes' - 'meta'),
  'series_ok',(SELECT jsonb_agg(y) FROM jsonb_array_elements(r.result->'rows'->0->'payload'->'series') y WHERE (y->>'id') !~ '^(qualidade_|cobertura_)?idades_(geral|F|M)$')=
  (SELECT jsonb_agg(y) FROM jsonb_array_elements(p.result->'rows'->0->'payload'->'series') y WHERE (y->>'id') !~ '^(qualidade_|cobertura_)?idades_(geral|F|M)$'),
  'comparacoes_ok',(SELECT jsonb_agg(y) FROM jsonb_array_elements(r.result->'rows'->0->'payload'->'comparacoes') y WHERE (y->>'serie') !~ '^(qualidade_|cobertura_)?idades_(geral|F|M)$')=
  (SELECT jsonb_agg(y) FROM jsonb_array_elements(p.result->'rows'->0->'payload'->'comparacoes') y WHERE (y->>'serie') !~ '^(qualidade_|cobertura_)?idades_(geral|F|M)$'))::text AS payload
FROM estudo.notebook_runs r JOIN estudo.notebook_runs p ON p.id=353 WHERE r.id=379 AND r.cell_id=418 AND r.frozen""")
doc=result.pop('output')
print(result,flush=True)
record=json.loads(doc)
assert all(result.values()) and record['meta']['idades_anual']['execucao']==378
(W/'output/playwright/annual-379.json').write_text(doc)
print(remote(r"""out=[]
for path in ['/estudo/?caderno=6&secao=70','/estudo/api.cfm','/estudo/anual/?ano=2026','/estudo/anual/dados.cfm?ano=2026','/estudos/lancamento/','/estudo/assets/maintenance.js','/estudo/anual/idades.js']:
 cmd=['curl','-sS','--max-time','20','--resolve','business.roadrunners.run:443:127.0.0.1','-w','\n%{http_code}']
 if 'api.cfm' in path:cmd.extend(['-d','action=maintenance'])
 raw=subprocess.run(cmd+['https://business.roadrunners.run'+path],capture_output=True,check=True).stdout
 body,status=raw.rsplit(b'\n',1)
 out.append([path,int(status),len(body),b'6876963' in body or b'mnt-2026-organizadores' in body])
print(json.dumps(out))""",{}))

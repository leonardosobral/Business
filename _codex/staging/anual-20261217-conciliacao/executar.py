from origem import *
import inspect,hashlib
sys.path.insert(0,str(R))
import notebook as lib
assert lib.W==R,lib.W
preamble=lib.preamble.split('if(!queryExecute("SELECT 1 FROM estudo.fat')[0]
def digest17(sql):return hashlib.sha256(sql.encode()).hexdigest()
def path(i):return A/f'run-{i}.json'
def run(i):return load(f'run-{i}') if path(i).exists() else prior(i)
def ref(i):return int(run(i)['cell']),int(run(i)['id'])
def chk(o):
 assert o['status']=='ok' and not o['trunc'] and 0<o['rows']<=1000 and o['hash'].lower()==digest17((A/f"{o['key']}.sql").read_text().strip()),[o.get(k) for k in ('key','id','err','rows','hash')]
def before(i):
 a=source(i)
 return dict(id=a['id'],hash=a['md'],version=a['v'],n=a['n'],run=a['run'])
def launch(i,sql,base=None,retry=False):
 sql=sql.strip().rstrip(';')
 fn=A/f'{i}.sql'
 if path(i).exists() and not retry:
  o=run(i);chk(o);assert fn.read_text().strip()==sql,i
  return o
 b=before(base or i)
 if retry:
  prev=run(i);assert prev['status']!='ok' or prev['trunc']
  b=dict(id=int(prev['cell']),version=prev['version'],hash=md(fn.read_text().strip()),n=69,run=int(prev['id']))
  suffix='-old-'+str(prev['id'])
  path(i).rename(A/f'run-{i}{suffix}.json');fn.rename(A/f'{i}{suffix}.sql')
 fn.write_text(sql+'\n')
 arg=dict(ident=b['id'] if retry else i,sql=sql,sec=65 if i==418 else 69,existing=i==418 or retry,before=b,actor=139)
 cmd=lib.execute.split("if(r.status==")[0].replace('"key":cfg.ident','"key":'+str(i))
 if i not in [418,467,2025,2026]:cmd+='if(r.status=="ok" && !r.truncated)report["data"]=deserializeJSON(r.result_json).rows;'
 o=cf(cfg(arg)+preamble+lib.register+cmd)
 save(f'run-{i}',o);print(i,{k:v for k,v in o.items() if k not in ['hash','data']},flush=True);chk(o);return o
lib.W=A
lib.read=lambda f:load(f[:-5])
lib.save=lambda f,x:save(f[:-5],x)
lib.titles.update({2025:'Calendário 2025 por evento',2026:'Calendário 2026 por evento'})
lib.preamble=preamble
exec(inspect.getsource(lib.freeze).replace('R2 ·','Conciliação ·').replace(' · 16/12',' · 17/12').replace('Versão R2','Controles 495, 502, 503 e 504'),lib.__dict__)
def freeze(ids):
 for i in ids:chk(run(i))
 assert not (A/f'frozen-{ids[0]}.json').exists()
 lib.freeze(ids)
excl="""WITH exclusoes17 AS MATERIALIZED (
 SELECT (v->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') v
 WHERE c.version=r.cell_version AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND NOT c.archived AND r.status='ok'
 AND ((r.id=495 AND c.id=511 AND v->>'decisao'='contar_uma_vez') OR (r.id=502 AND c.id=519 AND v->>'confere'='true'))
)"""
fields='id_evento nome_evento data_final ano cidade estado tipo_corrida id_agrega_evento tipo_agregacao resultado_completo ativo ranking cod_cidade na_janela registros_coletados concluintes feminino origem_oficial percursos processamentos_com_erro'.split()
def rawcal(yr):
 q=src(515).split('CREATE TABLE estudo.edicoes_2025_2026_20261217 AS\n')[1].split(';\nCREATE UNIQUE INDEX')[0]
 q=q.replace('AND NOT EXISTS (SELECT 1 FROM _bqc_reservas_r2 d WHERE d.reserva=e.id_evento\n                     AND e.data_final=d.data_final)',f"""AND e.data_final BETWEEN DATE '{yr}-01-01' AND DATE '{yr}-12-31'
   AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23 AND NOT EXISTS(SELECT FROM exclusoes17 d WHERE d.reserva=e.id_evento)""")
 assert 'reservas_r2' not in q
 return f"""-- Conciliação em 17/12 · calendário de {yr} por evento. Mesmas regras da carga 515, com a dedução adicional 502.
-- Campos de cada item, na ordem: {', '.join(fields)}. Lotes de 100 provas, sem dados de atletas.
{excl}, fonte17 AS (
{q}
), t17 AS(SELECT *,row_number() OVER(ORDER BY id_evento) AS pos FROM fonte17)
SELECT (pos-1)/100 AS lote,jsonb_agg(jsonb_build_array({','.join(fields)}) ORDER BY pos) AS itens FROM t17 GROUP BY 1 ORDER BY 1"""
if __name__=='__main__':
 for yr in (2025,2026):launch(yr,rawcal(yr),515)

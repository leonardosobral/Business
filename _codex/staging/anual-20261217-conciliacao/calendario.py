from executar import *
types='int text date int text text text int text boolean boolean text text boolean bigint bigint bigint bigint jsonb bigint'.split()
def cal17(verified=True):
 joins=' OR '.join(f'(r.id={ref(i)[1]} AND r.cell_id={ref(i)[0]} AND r.row_count={run(i)["rows"]})' for i in [2025,2026])
 cols=',\n '.join((f"(z->>{i})::{t}" if t!='jsonb' else f"nullif(z->{i},'null'::jsonb)")+' AS '+n for i,(n,t) in enumerate(zip(fields,types,strict=True)))
 return f"""WITH calendario_pr AS MATERIALIZED (
 SELECT {cols}
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') b CROSS JOIN jsonb_array_elements(b->'itens') z
 WHERE ({joins}) AND c.version=r.cell_version AND r.sql_text=trim(c.content)
 AND NOT c.archived AND r.status='ok' AND NOT r.truncated {'AND r.frozen' if verified else ''}
)"""
def checkcal():
 q=cal17(False)+""", apurado AS (
"""+src(464).replace('estudo.edicoes_2025_2026_20261216_r2','calendario_pr')+"""
), esperado AS (SELECT jsonb_array_elements(result->'rows') AS v FROM estudo.notebook_runs WHERE id=503 AND frozen AND NOT truncated),
dif AS ((SELECT to_jsonb(a) FROM apurado a EXCEPT ALL SELECT v FROM esperado) UNION ALL (SELECT v FROM esperado EXCEPT ALL SELECT to_jsonb(a) FROM apurado a))
SELECT jsonb_build_object('linhas',(SELECT count(*) FROM apurado),'dif',(SELECT count(*) FROM dif),'total',count(*),'ids',count(distinct id_evento),'ativos',bool_and(ativo),'recibo',to_regclass('estudo.fat_perfil_br_2026_20261217_audit')::text,'amostra',(select jsonb_path_query_first(result,'$.rows[0].itens[0]') from estudo.notebook_runs where id=505))::text AS payload FROM calendario_pr"""
 x=query(q);print(x,flush=True);assert x['linhas']==24 and x['dif']==0 and x['ids']==x['total'] and x['ativos']
 save('validar-calendario',x)
 if not (A/'frozen-2025.json').exists():freeze([2025,2026])
if __name__=='__main__':checkcal()

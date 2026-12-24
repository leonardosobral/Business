from base import *
import collections
def compare(ids):
 for i in ids:ver(new(i))
 spec=','.join(f"({i},{new(i)['id']},{run(i)['id']})"for i in ids)
 result=query(f"""WITH fonte(k,atual,antiga) AS (VALUES {spec}), combinado AS (
 SELECT k,a.id AS av,b.id AS bv,a.result->'rows' AS x,b.result->'rows' AS y
 FROM fonte f JOIN estudo.notebook_runs a ON a.id=f.atual
 JOIN estudo.notebook_runs b ON b.id=f.antiga JOIN estudo.notebook_cells c ON c.id=a.cell_id
 WHERE a.status='ok' AND b.status='ok' AND b.frozen AND NOT a.truncated AND NOT b.truncated
 AND a.cell_version=c.version AND a.sql_text=trim(c.content) AND NOT c.archived AND a.row_count=b.row_count
 ), conjunto AS (
 SELECT k,true AS novo,jsonb_array_elements(x) AS v FROM combinado
 UNION ALL SELECT k,false,jsonb_array_elements(y) AS v FROM combinado
 ), norm AS (
 SELECT k,novo,CASE WHEN k=466 THEN v#-'{'{payload,fonte}'}'#-'{'{payload,metodologia}'}'
 WHEN k=467 THEN (v-'cod_cidade')||jsonb_build_object('cod_cidade', (v->>'cod_cidade')::integer)
 WHEN k=405 THEN v#-'{'{payload,regra}'}'#-'{'{payload,fonte_auditoria}'}'#-'{'{payload,celula_auditoria}'}'
 ELSE (v-'coletado_em')#-'{'{payload,coletado_em}'}' END AS z FROM conjunto
 ), dif AS (
 SELECT k,z,sum(CASE WHEN novo THEN 1 ELSE -1 END) AS d FROM norm GROUP BY k,z
 ) SELECT jsonb_build_object('ok',jsonb_agg(DISTINCT k),'dif',jsonb_agg(DISTINCT k) FILTER(WHERE d<>0))::text AS payload FROM dif""")
 print('Resultado por fonte',result,flush=True)
 assert set(result['ok'])==set(ids) and not result['dif']
def deps():
 ids=[354,357,364]
 compare(ids)
 lock17(ids)
 q=old(380)['s'].strip().replace('(416,',f"({new(354)['id']},").replace('(417,',f"({new(357)['id']},")
 apply17(380,'-- Anual 2026 · Alfa e Z · carga de 17/12, janela de 16/12 nos dois anos\n'+q)
 apply17(405,template(405))
def main():
 assert read17('pares')['coorte_pareada']['pares']==985
 deps()
 compare(allids)
 ids=[k for k in allids if k not in (354,357,364)]
 lock17(ids)
if __name__=='__main__':main()

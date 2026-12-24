"""Fallback da célula de atividades. Somente geração local, sem executar SQL.

python3 -B atividades.py                      # grava só 3621.sql ... 3623.sql
python3 -B atividades.py '[ID1, ID2, ID3]'    # após congelar os blocos, grava 362.sql
"""
import json
import sys
from common import src, write
from extras import build

BOUNDS = ('2026-01-01', '2026-05-01', '2026-09-01', '2026-12-17')
PERIODS = list(zip(BOUNDS, BOUNDS[1:]))


def blocks():
    original = src(365)
    assert "WHERE aspect='delete'" in original
    assert "com_indicacion_delete" in original
    base = original[original.index("WITH b AS"):original.index("SELECT type,count(*) AS total")]
    for i, (start, end) in enumerate(PERIODS, 3621):
        select = base.replace('2026-01-01', start).replace('2026-02-01', end)
        assert f"activity_date>=DATE '{start}' AND activity_date<DATE '{end}'" in select
        yield i, f"""-- Anual 2026. Atividades usadas na projeção da célula 362. Fim exclusivo.
{select.strip()}
SELECT '{start}' AS inicio,'{end}' AS fim_exclusivo,type,
 count(*) AS brutos,count(*) FILTER(WHERE aspect='delete') AS com_indicacao_delete
FROM b GROUP BY type ORDER BY type"""


def aggregate(ids):
    if not isinstance(ids,(list,tuple)) or len(ids)!=3 or any(
        type(x) is not int or x<=0 for x in ids
    ) or len(set(ids))!=3:
        raise ValueError('Informe três IDs de execução distintos em ordem de período')
    refs=',\n '.join(f"({i}::bigint,'{start}','{end}')" for i,(start,end) in zip(ids,PERIODS))
    # Impede somar blocos trocados, parciais, truncados ou descongelados.
    summary=build(362)
    tail=summary[summary.index("), b AS ("):]
    return f"""-- Anual 2026. Atividades de 01/01 a 16/12. Somar volumes antes de descontar exclusões e obter percentuais.
WITH fontes AS (
 SELECT column1 AS id,column2 AS inicio,column3 AS fim_exclusivo FROM (VALUES
 {refs}) t
), blocos AS MATERIALIZED (
 SELECT r.id,r.result->'rows' AS linhas FROM fontes f JOIN estudo.notebook_runs r USING(id)
 WHERE r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count>0
   AND jsonb_array_length(r.result->'rows')=r.row_count
   AND NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(r.result->'rows') x
    WHERE x->>'inicio' IS DISTINCT FROM f.inicio OR x->>'fim_exclusivo' IS DISTINCT FROM f.fim_exclusivo
      OR x->>'brutos' IS NULL OR x->>'com_indicacao_delete' IS NULL
      OR (x->>'com_indicacao_delete')::bigint NOT BETWEEN 0 AND (x->>'brutos')::bigint
   )
), a AS (
 SELECT x->>'type' AS type,sum((x->>'brutos')::bigint)::bigint AS brutos,
        sum((x->>'com_indicacao_delete')::bigint)::bigint AS com_indicacao_delete
 FROM blocos CROSS JOIN jsonb_array_elements(linhas) x
 WHERE (SELECT count(*) FROM blocos)=3 GROUP BY 1
{tail}"""


if __name__ == '__main__':
    if len(sys.argv)==1:
        for i,sql in blocks():
            write(i,sql)
    else:
        ids=json.loads(sys.argv[1]) if len(sys.argv)==2 else [int(x) for x in sys.argv[1:]]
        write(362,aggregate(ids))

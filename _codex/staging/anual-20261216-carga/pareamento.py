"""Refresh the annual matched-edition summary using only frozen aggregate event data.

Run from Business after the versioned load is committed. Never changes any database
object, notebook cell, grant or publication. Output is private aggregate JSON and
a notebook SELECT with a compact map of event IDs, no names or participant data.
"""
import argparse
from datetime import date
from decimal import Decimal
from hashlib import sha256
import importlib.util
import json
from pathlib import Path
import sys

W = Path(__file__).resolve().parent
MATCHER = W.parents[3] / 'RoadRunners/_codex/scripts/brasil_que_corre_edicoes.py'
SHA = '8fbb97997c443f76099491c1f2cc43e9f45bf304da62c80dae8efd1a34880fcf'
if sha256(MATCHER.read_bytes()).hexdigest() != SHA:
    raise ValueError('Método alterado desde a célula 387 / execução 329. Revisar antes de rodar.')
spec = importlib.util.spec_from_file_location('bqc_edicoes', MATCHER)
engine = importlib.util.module_from_spec(spec)
spec.loader.exec_module(engine)
FIELDS = ('ano','id_evento','data_final','na_janela','tipo_corrida','cidade','estado',
          'nome_evento','id_agrega_evento','tipo_agregacao','registros_coletados',
          'concluintes','feminino','origem_oficial','resultado_completo','processamentos_com_erro','percursos')
YEARS = (2025, 2026)


def check(cond, reason):
    if not cond:
        raise ValueError(reason)


def read_source(query, table):
    available = query(f"SELECT jsonb_build_object('existe',to_regclass('{table}') IS NOT NULL)::text AS payload")
    check(available['existe'] == True, 'Aguardando a carga materializada.')
    # Single statement. Preserve PostgreSQL JSON numeric types for exact distances.
    sql = f"""SELECT jsonb_build_object('dados',jsonb_agg(jsonb_build_array({','.join(FIELDS)})
      ORDER BY ano,id_evento)::text)::text AS payload FROM {table}"""
    data = json.loads(query(sql)['dados'])
    return [dict(zip(FIELDS, row, strict=True)) for row in data]


def rate(a,b):
    return str((Decimal(b)/Decimal(a)-1)*100) if a else None


def summarize(rows):
    out=engine.summarize(rows)
    out['variacao_pct']=rate(out['concluintes_2025'],out['concluintes_2026'])
    return out


def calculate(events, cutoff, table):
    seen=set()
    for row in events:
        year=row['ano']
        final=date.fromisoformat(row['data_final'])
        check(year in YEARS and final.year==year and
              row['na_janela']==(final<=cutoff.replace(year=year)), 'Janela ou ano divergente.')
        eid=row['id_evento']
        check(type(eid) is int and eid>0 and eid not in seen, 'ID inválido ou repetido no calendário.')
        seen.add(eid)
        count=row['concluintes'] or 0
        check(count==sum(engine.distance_counts(row).values()),'Percursos não conservam o volume.')
        check(count>=0 and (row['registros_coletados'] or 0)>=count,'Coleta menor que as conclusões.')
        if year==2026 and not row['na_janela']:
            check(not count,'Há resultados de 2026 além do corte.')
    calendar={}
    for year in YEARS:
        group=[e for e in events if e['ano']==year and e['na_janela']]
        check(group and any(r['concluintes'] for r in group), 'Período sem resultados.')
        calendar[str(year)]=dict(cadastradas=len(group),
            com_coleta=sum(bool(r['registros_coletados']) for r in group),
            com_concluintes=sum(bool(r['concluintes']) for r in group),
            participacoes=sum(r['concluintes'] or 0 for r in group),
            ultima_prova=max(r['data_final'] for r in group if r['concluintes']))
    # Enforce uniqueness over the full annual calendar, before filtering for results.
    matched,_,_=engine.match_calendar(events)
    only25=only26=outside=0
    pairs=[]
    for a,b,method in matched:
        if not a['na_janela'] or not b['na_janela']:
            outside+=1
        elif a['concluintes'] and b['concluintes']:
            pairs.append(engine.pair_record(a,b,method))
        elif a['concluintes']:
            only25+=1
        elif b['concluintes']:
            only26+=1
    check(pairs,'Nenhum par com resultados nas duas edições.')
    for year in YEARS:
        check(len({p['id_'+str(year)] for p in pairs})==len(pairs),'Duplicação de evento entre pares.')
    same=lambda p: not {'percursos_diferentes','percurso_desconhecido'}.intersection(p['alertas'])
    groups={'coorte_pareada':pairs,
            'somente_vinculo_cadastrado':[p for p in pairs if p['metodo']=='vinculo_cadastrado'],
            'somente_nome_normalizado':[p for p in pairs if p['metodo']=='nome_normalizado'],
            'coorte_mesmos_percursos':[p for p in pairs if same(p)]}
    scopes={name:summarize(rows) for name,rows in groups.items()}
    total={str(y):calendar[str(y)]['participacoes'] for y in YEARS}
    c=scopes['coorte_pareada']
    for year in YEARS:
        ratio=100*Decimal(c[f'concluintes_{year}'])/Decimal(total[str(year)])
        check(0<ratio<=100,'Cobertura de pares inválida.')
        c[f'cobertura_{year}_pct']=str(ratio)
    info=dict(fonte=table, matcher_sha256=SHA,
        corte=cutoff.isoformat(), referencia=cutoff.replace(year=2025).isoformat(),
        metodologia='Unicidade no calendário anual por cidade, UF e tipo. Prioridade para o vínculo cadastrado, exceto circuitos. Segunda passagem pelo nome normalizado. Até 90 dias de diferença sazonal e ordinais consecutivos quando ambos disponíveis. Variação das somas das conclusões nos pares. A cobertura da coleta pode variar.',
        pares_fora_da_janela=outside,pares_so_2025_com_resultados=only25,pares_so_2026_com_resultados=only26)
    summary=dict(info,calendario=calendar,totais=total,**scopes)
    mapping=sorted((p['id_2025'],p['id_2026'],int(p['metodo']=='vinculo_cadastrado'),int(same(p))) for p in pairs)
    return summary,mapping


def literal(obj):
    return "'"+json.dumps(obj,ensure_ascii=False,separators=(',',':')).replace("'","''")+"'"


def build_sql(summary,mapping,table):
    # Only the archived matcher computes identities. The notebook recomputes
    # both volumes, all deltas and coverage from those IDs within this snapshot.
    info = {k:v for k,v in summary.items() if k not in ('calendario','totais') and not isinstance(v,dict)}
    sql=f"""-- Brasil que Corre Provas. Comparativo interno entre 01/01 e {summary['corte'][8:10]}/12 dos dois anos.
-- Mapa de pares gerado por _codex/staging/anual-20261216-carga/pareamento.py.
-- Mesmo método da célula 387, execução 329. Calendário completo antes do filtro.
-- Cada linha do mapa contém ID 2025, ID 2026, vínculo (1) ou nome (0), percursos iguais (1).
-- Os denominadores de cobertura são as conclusões elegíveis de todas as provas na janela.
-- A comparação é observacional. As variações não isolam o efeito de uma captura mais ampla.
WITH mapa AS (
 SELECT (m->>0)::int AS a,(m->>1)::int AS b,(m->>2)::int AS vinculo,(m->>3)::int AS mesmos
 FROM jsonb_array_elements({literal(mapping)}::jsonb) m
), janela AS MATERIALIZED (
 SELECT id_evento,ano,data_final,concluintes,registros_coletados
 FROM {table} WHERE na_janela
), pares AS (
 SELECT x.concluintes AS n25,y.concluintes AS n26,m.vinculo,m.mesmos
 FROM mapa m JOIN janela x ON x.id_evento=m.a AND x.ano=2025
 JOIN janela y ON y.id_evento=m.b AND y.ano=2026
 WHERE x.concluintes>0 AND y.concluintes>0
), calendario AS (
 SELECT ano,count(*) AS cadastradas,count(*) FILTER (WHERE registros_coletados>0) AS com_coleta,
   count(*) FILTER (WHERE concluintes>0) AS com_concluintes,
   sum(concluintes) AS participacoes,max(data_final) FILTER (WHERE concluintes>0) AS ultima_prova
 FROM janela GROUP BY ano
), totais AS (
 SELECT sum(participacoes) FILTER(WHERE ano=2025) AS t25,
        sum(participacoes) FILTER(WHERE ano=2026) AS t26,
        jsonb_object_agg(ano::text,to_jsonb(c)-'ano') AS calendario
 FROM calendario c
), grupos AS (
 SELECT unnest(ARRAY['coorte_pareada','somente_vinculo_cadastrado','somente_nome_normalizado','coorte_mesmos_percursos']) AS grupo
), somas AS (
 SELECT g.grupo,count(n25) AS pares,coalesce(sum(n25),0) AS a,coalesce(sum(n26),0) AS b,
  count(*) FILTER (WHERE n26>n25) AS cresceram,count(*) FILTER (WHERE n26<n25) AS cairam,
  count(*) FILTER (WHERE n26=n25) AS iguais
 FROM grupos g LEFT JOIN pares p ON g.grupo='coorte_pareada'
  OR (g.grupo='somente_vinculo_cadastrado' AND p.vinculo=1)
  OR (g.grupo='somente_nome_normalizado' AND p.vinculo=0)
  OR (g.grupo='coorte_mesmos_percursos' AND p.mesmos=1)
 GROUP BY g.grupo
), resumos AS (
 SELECT grupo,jsonb_build_object('pares',pares,'concluintes_2025',a,'concluintes_2026',b,
  'delta',b-a,'variacao_pct',((b::numeric(48,28)/nullif(a,0)-1)*100)::text,
  'cresceram',cresceram,'cairam',cairam,'iguais',iguais)
  || CASE WHEN grupo='coorte_pareada' THEN jsonb_build_object(
    'cobertura_2025_pct',(100*a::numeric(48,28)/nullif(t25,0))::text,
    'cobertura_2026_pct',(100*b::numeric(48,28)/nullif(t26,0))::text)
    ELSE '{{}}'::jsonb END AS dados
 FROM somas CROSS JOIN totais
)
SELECT {literal(info)}::jsonb
 || jsonb_build_object('calendario',calendario,'totais',jsonb_build_object('2025',t25,'2026',t26))
 || (SELECT jsonb_object_agg(grupo,dados) FROM resumos) AS payload
FROM totais WHERE (SELECT count(*) FROM pares)={len(mapping)}
 AND t25={summary['totais']['2025']} AND t26={summary['totais']['2026']}"""
    check(len(sql)<200000,'Consulta maior que o limite do notebook.')
    return sql


def equivalent(expected,actual):
    if isinstance(expected,dict):
        check(expected.keys()==actual.keys(),'Campos do SQL divergentes.')
        for key,val in expected.items():
            if key.endswith('_pct') and val is not None:
                check(abs(Decimal(val)-Decimal(str(actual[key]))) < Decimal('1e-19'), 'Taxa divergente.')
            else:
                equivalent(val,actual[key])
    else:
        check(expected==actual,'Conferência independente do SQL falhou.')


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--version',type=date.fromisoformat,default=date(2026,12,16))
    parser.add_argument('--cutoff',type=date.fromisoformat,default=date(2026,12,16))
    args=parser.parse_args()
    check(args.cutoff.year==2026 and args.cutoff.month==12 and args.version>=args.cutoff,'Datas inválidas.')
    suffix=args.version.strftime('%Y%m%d')
    table='estudo.edicoes_2025_2026_'+suffix
    sys.path.insert(0,str(W.parent/'anual-20261216-equipe'))
    from comum import query
    events=read_source(query,table)
    result,mapping=calculate(events,args.cutoff,table)
    sql=build_sql(result,mapping,table)
    checked=query("SELECT jsonb_build_object('resumo',p.payload)::text AS payload FROM ("+sql+") p")
    equivalent(result,checked['resumo'])
    for ext,text in [('sql',sql+'\n'),('json',json.dumps(result,ensure_ascii=False,indent=2)+'\n')]:
        target=W/f'pareamento-{suffix}.{ext}'
        if target.exists():
            check(target.read_text()==text,'Arquivo divergente existente. Verificar antes de substituir.')
        else:
            with target.open('x') as out:out.write(text)
    print(json.dumps(result,ensure_ascii=False,indent=2))


if __name__=='__main__':
    main()

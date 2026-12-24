"""No database access. Test annual synthetic boundaries and run 329 parity."""
from datetime import date
import json
from pathlib import Path
import re
import pareamento as p


def historical():
    root=p.W.parent/'refresh-completo-20261109/postload/runs'
    runs={n:json.loads((root/f'{n}.json').read_text())['data'] for n in [383,384,387]}
    assert runs[387]['id']==329
    payloads={k:r['result']['rows'][0]['payload'] for k,r in runs.items()}
    events=payloads[383]['eventos']+payloads[384]['eventos']
    for row in events:row['registros_coletados']=row['concluintes']
    summary,mapping=p.calculate(events,date(2026,9,30),'teste')
    for key in ('coorte_pareada','somente_vinculo_cadastrado','somente_nome_normalizado','coorte_mesmos_percursos'):
        for name,value in summary[key].items():
            original=payloads[387][key][name]
            assert str(value)==str(original) or abs(float(value)-float(original))<1e-12,(key,name)
    assert len(mapping)==615
    assert {(a,b) for a,b,_,_ in mapping}=={(item['id_2025'],item['id_2026']) for item in payloads[387]['pares']}
    print('Original 615 pairs, rates, coverage and groups match run 329.')


def synthetic():
    def row(eid,year,agg,name,day,volume,kind='corrida',km=5):
        return dict(ano=year,id_evento=eid,data_final=f'{year}-12-{day:02d}',na_janela=day<=16,
                    estado='PR',cidade='C',tipo_corrida='rua',nome_evento=name,id_agrega_evento=agg,
                    tipo_agregacao=kind,registros_coletados=(volume or 0) + 1 if day<=16 or year==2025 else None,
                    concluintes=volume,feminino=0,origem_oficial=volume,resultado_completo=True,
                    processamentos_com_erro=0,percursos=[dict(percurso=km,concluintes=volume)] if volume else None)
    events=[
        row(1,2025,1,'Prova A',16,100),row(2,2026,1,'Prova A',16,150),
        row(3,2025,None,'4ª Corrida Para Testes 2025',1,80),row(4,2026,None,'5ª Corrida Para Testes 2026',2,30,km=10),
        row(5,2025,2,'X',2,200),row(6,2026,2,'X',1,500),row(7,2026,2,'X',17,None),
        row(8,2025,3,'Y',17,10000),row(9,2026,3,'Y',16,5),
        row(10,2025,4,'Z',1,22,'circuito'),row(11,2026,4,'ZZ',1,40,'circuito'),
        row(12,2025,5,'U',14,20),row(13,2026,5,'U',14,None),
    ]
    table='estudo.edicoes_2025_2026_20261216'
    responses=iter([{'existe':True},{'dados':json.dumps([[e[k] for k in p.FIELDS] for e in events])}])
    new=p.read_source(lambda sql:next(responses),table)
    assert new==events
    summary,mapping=p.calculate(new,date(2026,12,16),table)
    assert mapping==[(1,2,1,1),(3,4,0,0)]
    assert summary['coorte_pareada']['variacao_pct']=='0' and summary['coorte_pareada']['pares']==2
    assert summary['pares_fora_da_janela']==1 and summary['pares_so_2025_com_resultados']==1
    assert summary['calendario']['2025']['participacoes']==422
    assert summary['calendario']['2026']['com_coleta']==6 and summary['calendario']['2026']['com_concluintes']==5
    generated=p.build_sql(summary,mapping,table)
    assert table in generated and 'Corrida Para Testes' not in generated
    assert json.loads(json.dumps(summary))==summary
    assert not any(k in summary for k in ('pares','eventos','nome_evento','id_evento'))
    rules=(p.W.parents[2]/'estudo/includes/SqlReadGuard.cfc').read_text()
    allowed=set(re.search(r'var allowed="([^"]+)',rules)[1].split(','))
    forbidden=set(re.search(r'var forbidden="([^"]+)',rules)[1].split(','))
    tokens=re.sub(r"--[^\n]*|'(?:''|[^'])*'",'',generated.lower())
    assert not forbidden.intersection(re.findall(r'\w+',tokens))
    assert set(re.findall(r'\b([a-z_]\w*)\s*\(',tokens))-allowed=={'materialized'}
    p.equivalent(summary,summary)
    try:
        p.calculate(new+[new[-1]],date(2026,12,16),table)
    except ValueError:pass
    else:raise AssertionError('Duplicate calendar entry should have failed')
    print('Smoke test passed, including calendar uniqueness, ambiguity, cutoff, name, link, circuit, same courses, zero growth and SQL guard.')


if __name__=='__main__':
    synthetic()
    historical()

"""Reproduz o complemento do Panorama. Somente arquivos e uma consulta de leitura impressa sob demanda."""
from bisect import bisect_right
from collections import Counter
from hashlib import sha256
import argparse
import importlib.util
import json
from pathlib import Path
import re

BUSINESS = Path(__file__).resolve().parents[2]
MATCHER = BUSINESS.parent / 'RoadRunners/_codex/scripts/brasil_que_corre_edicoes.py'
FIELDS = ('ano,id_evento,data_final,na_janela,tipo_corrida,cidade,estado,nome_evento,'
          'id_agrega_evento,tipo_agregacao,registros_coletados,concluintes,feminino,'
          'origem_oficial,resultado_completo,processamentos_com_erro,percursos').split(',')


def check(ok, message):
    if not ok:
        raise ValueError(message)


def source(path):
    raw = path.read_bytes()
    check(sha256(raw).hexdigest() == '9861c6eed6cd774aebe42e6cbaf5f6490526db7ca7496479bec06b92cd3b5db1',
          'Conferir o SQL da execução 729, célula 590.')
    return raw.decode('utf8')


def query(sql):
    # A unicidade é verificada no calendário inteiro, antes da janela e dos resultados.
    prefix = sql.split('), -- Brasil que Corre Provas. Comparativo interno', 1)[0]
    return prefix + ") SELECT jsonb_build_object('dados',jsonb_agg(jsonb_build_array(" + ','.join(FIELDS) + \
        ") ORDER BY ano,id_evento)::text)::text AS payload FROM calendario_pr"


def build(events, sql):
    check(sha256(MATCHER.read_bytes()).hexdigest() == '8fbb97997c443f76099491c1f2cc43e9f45bf304da62c80dae8efd1a34880fcf',
          'Método diferente do utilizado no anual.')
    spec = importlib.util.spec_from_file_location('edicoes', MATCHER)
    engine = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(engine)
    original = json.loads(re.search(r"mapa AS \(.*?jsonb_array_elements\('(\[\[.*?\]\])'", sql, re.S)[1])
    matches = engine.match_calendar(events)[0]
    check(len(matches) == 1591 and len({r['id_evento'] for r in events}) == len(events), 'Calendário divergente.')
    links = {}
    pairs = []
    signatures = []
    for x, y, method in matches:
        links[x['id_evento']] = y
        links[y['id_evento']] = x
        if not all(r['na_janela'] and r['concluintes'] for r in (x,y)):
            continue
        r = engine.pair_record(x,y,method)
        a,b = r['percursos_2025'],r['percursos_2026']
        same = set(a)==set(b)
        registered = method == 'vinculo_cadastrado'
        check('percurso_desconhecido' not in r['alertas'] and x['tipo_corrida']==y['tipo_corrida'], 'Percurso ou tipo inválido.')
        signatures.append([x['id_evento'],y['id_evento'],int(registered),int(same)])
        km = [[k,a.get(k,0),b.get(k,0)] for k in sorted(set(a)|set(b),key=float)]
        check(all(sum(d[i] for d in km)==row['concluintes'] for i,row in enumerate((x,y),1)), 'Volume por km.')
        pairs.append(dict(ids=[x['id_evento'],y['id_evento']], nomes=[x['nome_evento'],y['nome_evento']],
                          cidade=r['cidade'], uf=r['uf'], tipo=r['tipo'], vinculo=registered,
                          completas='sinalizado_incompleto' not in r['alertas'], km=km))
    check(sorted(signatures)==sorted(original) and len(signatures)==991, 'Mapa de pares divergente.')
    groups = {k:[Counter(),Counter()] for k in ('ambos','unico','fora','sem')}
    # Mesmos limites do Calendário. Aqui entram todos os tipos do Panorama.
    limits = (1, 100, 500, 1000, 5000)
    sizes = [dict(minimo=lo,anos=[Counter(),Counter()]) for lo in limits]
    for r in events:
        if not r['na_janela']:
            continue
        other = links.get(r['id_evento'])
        n = r['concluintes'] or 0
        if n > 0:
            bucket = sizes[bisect_right(limits,n)-1]
            bucket['anos'][r['ano']-2025].update(provas=1,chegadas=n)
        kind = ('sem' if not other else 'fora' if not other['na_janela'] else
                'ambos' if n and other['concluintes'] else 'unico')
        if kind=='unico' and not n and not other['concluintes']:
            continue
        g = groups[kind][r['ano']-2025]
        g.update(provas=int(n>0),chegadas=n)
        if kind=='unico' and n and other['registros_coletados']:
            g.update(outra_com_coleta=1,chegadas_outra_com_coleta=n)
    for i, totals in enumerate(((4985,5146648),(7922,6814468))):
        check(tuple(sum(g[i][k] for g in groups.values()) for k in ('provas','chegadas'))==totals, 'Conciliação anual.')
        check(tuple(sum(s['anos'][i][k] for s in sizes) for k in ('provas','chegadas'))==totals,
              'Conciliação nacional por porte.')
    return dict(edicao=733,pareamento=729,grupos=groups,portes=sizes,pares=pairs)


def template(doc):
    def encode(obj):
        return json.dumps(obj,ensure_ascii=False,separators=(',',':')).replace('<','\\u003c').replace('#','\\u0023')
    data = encode({k:v for k,v in doc.items() if k!='pares'})[:-1]+',"pares":[\n'
    data += ',\n'.join(encode(x) for x in doc['pares'])+'\n]}'
    return ('<!--- Gerado por _codex/scripts/panorama_crescimento_733.py. Somente dados agregados por edição. --->\n'
            '<cfif listLast(getBaseTemplatePath(),"/") NEQ "dados.cfm"><cfheader statuscode="404"/><cfabort/></cfif>\n'
            '<cfsavecontent variable="growthSupplement">'+data+'</cfsavecontent>\n')


if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('sql729',type=Path)
    cli.add_argument('calendario',nargs='?',type=Path)
    args=cli.parse_args()
    sql=source(args.sql729)
    if not args.calendario:
        print(query(sql))
    else:
        events=json.loads(args.calendario.read_text())
        if isinstance(events,dict):
            events=[dict(zip(FIELDS,row,strict=True)) for row in json.loads(events['dados'])]
        print(template(build(events,sql)),end='')

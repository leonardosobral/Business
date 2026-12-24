"""Gera uma consulta de leitura por ano com base nos SQLs congelados de 670 e 729."""
from pathlib import Path
from hashlib import sha256
import json
import sys
from collections import Counter, defaultdict
from bisect import bisect_right

def query_text(year,root):
    execution=670 if year==2026 else 729
    raw=(root/f'{execution}.sql').read_bytes()
    expected={670:'c0134149ae04ef5e971c805240f083195b2ddac826d3dac3eb6d6746f37b091a',
              729:'9861c6eed6cd774aebe42e6cbaf5f6490526db7ca7496479bec06b92cd3b5db1'}
    if sha256(raw).hexdigest()!=expected[execution]:
        raise ValueError('Conferir o código da execução antes de continuar.')
    sql=raw.decode('utf-8')
    if year==2026:
        ctes=sql.split(', -- Brasil que Corre Provas · capítulo de idades')[0]
        # Mesmos campos e complemento da célula 479, sem transferir resultados individuais.
        base=sql.split('\nbruto AS (\n')[1].split('), normal AS')[0]
        base=base.replace('SELECT f.sexo,','SELECT f.id_evento,f.percurso,f.sexo,').replace('count(*) AS n','1 AS peso').split(' GROUP BY 1,2,3')[0]
        # Os 26 lotes reprocessados em 18/12 com mudanças de geração ganharam
        # nascimentos após o congelamento. Preservar as faixas da fato de 17/12.
        later=[37781, 39363, 40896, 40923, 40925, 42026, 42190, 42340, 42374, 43167, 43743, 44545, 44546, 45146, 46282, 46324, 46490, 46668, 47247, 47266, 47581, 48646, 48934, 48936, 49097, 49371]
        base=base.replace('coalesce(r.data_nascimento,aux15.data_nascimento)',
            'coalesce(CASE WHEN f.id_evento NOT IN ('+','.join(map(str,later))+') THEN r.data_nascimento END,aux15.data_nascimento)')
    elif year==2025:
        ctes=sql.split('), -- Brasil que Corre Provas. Comparativo interno')[0]+')'
        base="""
 SELECT e.id_evento,coalesce(c.percurso,r.percurso) AS percurso,r.sexo,r.idade_range AS faixa,
   CASE WHEN r.data_nascimento<=e.data_final AND 2025-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2025-extract(year FROM r.data_nascimento)::integer END AS idade,1 AS peso
 FROM calendario_pr e JOIN public.tb_resultados r ON r.id_evento=e.id_evento
 -- Controle 715, posição 58. Preservar o perfil da ficha principal e corrigir apenas o percurso.
 LEFT JOIN public.tb_resultados c ON e.id_evento=33797 AND c.id_evento=36039
 AND c.num_peito=r.num_peito AND c.sexo=r.sexo AND c.tempo_total=r.tempo_total AND upper(trim(c.nome))=upper(trim(r.nome))
 AND c.homologado AND c.concluinte AND c.status_final=0 AND c.percurso<>r.percurso
 WHERE e.ano=2025 AND e.na_janela AND e.concluintes>0 AND e.id_evento<>31229 AND r.status_final=0 AND r.concluinte AND r.homologado
 AND (e.id_evento<>36141 OR r.percurso=21) AND (e.id_evento<>36569 OR r.percurso=5)
 UNION ALL
 -- O agregado de 31229 na 729 inclui 485 chegadas. Usar as mesmas 485 linhas da fato histórica.
 SELECT h.id_evento,h.percurso,h.sexo,h.idade_range,
   CASE WHEN r.data_nascimento<=h.data_evento AND 2025-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2025-extract(year FROM r.data_nascimento)::integer END,1
 FROM public.tbbi_fat_perfil_br_2025 h LEFT JOIN public.tb_resultados r USING(id_resultado)
 WHERE h.id_evento=31229
 UNION ALL
 -- Controle 703 conforme a execução 712. Apenas as duas chegadas que faltavam em Tubarão.
 SELECT 32478,r.percurso,r.sexo,r.idade_range,
   CASE WHEN r.data_nascimento<=e.data_final AND 2025-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2025-extract(year FROM r.data_nascimento)::integer END,1
 FROM public.tb_resultados r JOIN estudo.edicoes_2025_2026_20261217 e USING(id_evento)
 WHERE r.id_evento=32727 AND r.status_final=0 AND r.homologado AND r.concluinte
 AND NOT EXISTS(SELECT 1 FROM public.tb_resultados x WHERE x.id_evento=32478 AND x.homologado AND x.concluinte AND x.status_final=0 AND x.percurso=r.percurso AND x.sexo=r.sexo AND x.nome=r.nome AND x.tempo_total=r.tempo_total)
 UNION ALL
 -- A 715 inclui deltas assinados restritos aos percursos de 5 e 10 km.
 SELECT t.id_evento, CASE y->>4 WHEN 'Até 5 km' THEN 5 WHEN '6 a 10 km' THEN 10 END,
        y->>1,(y->>2)::int4range,(y->>3)::int,(y->>0)::int
 FROM conferencia15 t CROSS JOIN jsonb_array_elements(t.perfil) y
"""
    else:
        raise ValueError(year)
    levels=', '.join(f'coalesce(sum(n) FILTER(WHERE faixa={i}),0)::int' for i in range(8))
    return ctes+""", base_perfil AS (
"""+base+"""
), intervalos AS (
 SELECT id_evento,percurso,CASE WHEN sexo IN ('F','M') THEN sexo ELSE 'X' END AS sexo,peso,
    CASE WHEN idade IS NOT NULL THEN int4range(idade,idade+1,'[)')
         WHEN NOT isempty(faixa) AND lower(faixa) BETWEEN 0 AND 120 AND (upper(faixa) IS NULL OR upper(faixa)<=121) THEN faixa END AS ir
 FROM base_perfil
), decadas AS (
 SELECT id_evento,percurso,sexo,
     CASE WHEN ir <@ '[0,20)'::int4range THEN 0 WHEN ir <@ '[20,30)'::int4range THEN 1
          WHEN ir <@ '[30,40)'::int4range THEN 2 WHEN ir <@ '[40,50)'::int4range THEN 3
          WHEN ir <@ '[50,60)'::int4range THEN 4 WHEN ir <@ '[60,70)'::int4range THEN 5
          WHEN ir <@ '[70,)'::int4range THEN 6 ELSE 7 END AS faixa,sum(peso) AS n
 FROM intervalos GROUP BY 1,2,3,4
), linhas AS (
 SELECT id_evento,percurso,sexo, jsonb_build_array(id_evento,percurso,sexo,"""+levels+""") AS recorte
 FROM decadas GROUP BY id_evento,percurso,sexo HAVING sum(n)<>0 OR min(n)<0
)
SELECT jsonb_build_object('dados',jsonb_agg(recorte ORDER BY id_evento,percurso,sexo)::text)::text AS payload FROM linhas"""


def check(condition, message):
    if not condition:
        raise ValueError(message)


def load_data(year,root):
    # A fonte operacional dos nascimentos muda. Uma extração diferente exige revisão.
    raw=json.loads((root/f'ag{year}.json').read_text())
    if isinstance(raw,dict):
        raw=json.loads(raw['dados'])
    return raw


def build(root):
    calendar=json.loads((root/'eventos.json').read_text())
    if isinstance(calendar,dict):
        from panorama_crescimento_733 import FIELDS
        calendar=[dict(zip(FIELDS,row,strict=True)) for row in json.loads(calendar['dados'])]
    events={r['id_evento']:r for r in calendar if r['na_janela'] and r['concluintes']}
    per_km={(id,d['percurso']):d['concluintes'] for id,e in events.items() for d in e['percursos']}
    pairs_file=Path(__file__).resolve().parents[2]/'estudo/anual/crescimento-733.cfm'
    comparison=json.loads(pairs_file.read_text().split('variable="growthSupplement">')[1].split('</cfsavecontent>')[0])
    limits=[s['minimo'] for s in comparison['portes']]
    check(limits==[1,100,500,1000,5000] and len(comparison['pares'])==991,'Faixas ou pares incompatíveis.')
    def size(id):
        return bisect_right(limits,events[id]['concluintes'])-1
    counts, female, gaps=Counter(),Counter(),Counter()
    rows=[]
    for year in [2025,2026]:
        for id,km,sex,*ages in load_data(year,root):
            check(events[id]['ano']==year and sex in ('F','M','X') and len(ages)==8 and min(ages)>=0,'Grupo inválido.')
            counts[id,km]+=sum(ages)
            if sex=='F':
                female[id]+=sum(ages)
            gaps[id]+=ages[-1]
            # Subdivisões de rua permitem selecionar 5, 10, 21 e 42 km pelo km inteiro.
            band=bisect_right([5,6,10,11,21,22,30,42,43],km) if events[id]['tipo_corrida']=='rua' and km and km>0 else 10
            rows.append((id,year,band,sex,ages))
    check(counts==Counter(per_km),'Conferir os volumes por evento e percurso da 729.')
    check(all(female[id]==v['feminino'] for id,v in events.items()),'Conferir o total feminino de cada evento.')
    pairs={}
    for pair in comparison['pares']:
        a,b=pair['ids']
        for i,id in enumerate([a,b]):
            check(id not in pairs and events[id]['ano']==2025+i,'Par duplicado ou fora do corte.')
            check(sum(k[i+1] for k in pair['km'])==events[id]['concluintes'],'Volume do par.')
            pairs[id]=(size(a),gaps[a]+gaps[b]==0)
    groups=defaultdict(lambda:[0]*8)
    samples=Counter()
    for id,e in events.items():
        samples['brasil',e['ano'],size(id)]+=1
        if id in pairs:
            original,complete=pairs[id]
            samples['pares',e['ano'],original]+=1
            if complete:
                samples['controle',e['ano'],original]+=1
    for id,year,band,sex,ages in rows:
        keys=[('brasil',size(id))]
        if id in pairs:
            original,complete=pairs[id]
            keys.append(('pares',original))
            if complete:
                keys.append(('controle',original))
        for base,initial in keys:
            bucket=groups[base,year,initial,band,sex]
            for i,n in enumerate(ages):
                bucket[i]+=n
    data=dict(edicao=733,corte='2026-12-16',consulta='2026-12-18',
              provas={k:[[samples[k,y,p] for p in range(5)] for y in (2025,2026)] for k in ('brasil','pares','controle')},
              linhas=[[*key,*groups[key]] for key in sorted(groups)])
    for base in data['provas']:
        for j,year in enumerate([2025,2026]):
            for p in range(5):
                n=sum(sum(a) for (k,y,b,d,s),a in groups.items() if (k,y,b)==(base,year,p))
                if base=='brasil':
                    check(n==comparison['portes'][p]['anos'][j]['chegadas'],'Porte nacional.')
                elif base=='pares':
                    check(n==sum(events[id]['concluintes'] for id in pairs if events[id]['ano']==year and pairs[id][0]==p),'Porte inicial.')
    return data


def template(doc):
    raw=json.dumps(doc,ensure_ascii=False,separators=(',',':'))
    check(sha256(raw.encode()).hexdigest()=='84804861b66e908ae88f6fd526f7513446734e43ed8a99794435d57d37e944c0','A distribuição mudou. Conferir a edição, os complementos e a data da consulta.')
    return ('<!--- _codex/scripts/panorama_perfil_733.py · somas por grupo, sem dados de atletas. --->\n'
            '<cfif listLast(getBaseTemplatePath(),"/") NEQ "dados.cfm"><cfheader statuscode="404"/><cfabort/></cfif>\n'
            '<cfsavecontent variable="profileGrowth">'+raw+'</cfsavecontent>\n')


if __name__=='__main__':
    mode,root=sys.argv[1],Path(sys.argv[2])
    if mode in ('2025','2026'):
        print(query_text(int(mode),root))
    elif mode=='gerar':
        print(template(build(root)),end='')
    else:
        raise ValueError('Informe 2025, 2026 ou gerar e o diretório dos extratos.')


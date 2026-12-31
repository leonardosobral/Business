"""Reproduz o lote interno de 27/12/2026 usando exclusivamente controles congelados e verificados."""
import re, hashlib, json, sys
from pathlib import Path

D = Path(__file__).resolve().parent
ANT = Path('_codex/staging/anual-20261223')
MODELO = Path('_codex/sql/2026-12-23_preparar_estudo_anual.sql')
REFS = (480,511,512,513,514)
SECOES = (70,70,70,69,69)

def check(ok, msg):
    if not ok:
        raise ValueError(msg)

def md5(s):
    return hashlib.md5(s.encode()).hexdigest()

def sha(s):
    return hashlib.sha256(s.encode()).hexdigest()

def datas(s):
    return (s.replace('23/12','27/12').replace('22/12','26/12').replace('20261223','20261227')
             .replace('-12-22','-12-26').replace('-12-23','-12-27').replace('make_date(ano,12,22)','make_date(ano,12,26)'))

def migrar(s, refs):
    # Exceção importante. O controle da 46804 contém 802 homens, diferente da execução 802.
    return re.sub(r"(?<!evt=2715',)\b(?:60[1-5]|80[1-5]|57)\b", lambda m:str(refs[int(m[0])]), datas(s))

def rotacao(s):
    # O vínculo de 2027 não muda a classificação idêntica de 2026.
    return s.replace("(32659,38000,4331,'Preserva as contas vinculadas')", "(32659,38000,4331,'Mesmo resultado. Preservar a conta em 32659. A 38000 liga a edição de 2027 no portal')").replace('b.id_agrega_evento IS NOT NULL OR c.oficial_b', '''(b.id_agrega_evento IS NOT NULL AND NOT (
               e.manter=32659 AND e.separar=38000 AND b.id_agrega_evento=6131 AND a.id_agrega_evento IS NULL
               AND p.dia=DATE '2026-03-15' AND c.iguais=837 AND c.exclusiva_b=0
               AND NOT EXISTS (SELECT 1 FROM public.tb_evento_corridas o WHERE o.id_agrega_evento=6131
                   AND o.id_evento<>38000 AND o.ativo AND o.data_final BETWEEN DATE '2025-01-01' AND DATE '2026-12-31')
           )) OR c.oficial_b''')

def sem_titulo(s):
    return '\n'.join(x.rstrip() for x in s.splitlines() if x.strip() and not x.lstrip().startswith('--'))

def conferir(sql):
    check(sql.count("BEGIN ISOLATION LEVEL REPEATABLE READ;")==sql.count('\nCOMMIT;')==1,'Transação')
    rels=re.findall(r'^CREATE (?:TABLE|VIEW) estudo\.(\w+)', sql,re.M)
    check(len(rels)==6 and all(n.endswith(('_20261227','_20261227_audit')) for n in rels),'Relações')
    check(not re.search(r'^\s*(?:ALTER|UPDATE|TRUNCATE|DELETE|DROP|CREATE OR REPLACE|INSERT INTO public)\b',sql,re.M|re.I),'Escrita indevida')
    check(sql.count("REVOKE ALL ON")==1 and sql.count("TO estudo_reader;")==1,'Privilégios')
    check("evt=2715',802,260)" in sql and sql.count('14899')==3,'Mapa ou fontes de idade alteradas')
    check('make_date(ano,12,26)' in sql and '2025-12-26' in sql and '2026-12-26' in sql,'Janela')
    check(not re.search('20261223|202[56]-12-2[23]|22/12|make_date\\(ano,12,22\\)',sql),'Corte residual')

def emitir(p=D):
    modelo=MODELO.read_text()
    check(sha(modelo)=='dd43c65099bca0b78848444e043ebb3412626f124cb8d51a1a594fb7e38c8f9c','Modelo local inesperado')
    cel=(p/'606.sql').read_text() if (p/'606.sql').exists() else modelo
    check(cel.strip()==modelo.strip(),'A célula 606 divergiu do modelo revisado. Conferir o diff.')
    sql=cel.strip()+'\n'
    orig=json.loads((ANT/'validos.json').read_text())
    cond=json.loads((p/'validos.json').read_text())
    check(len(cond)==5,'Faltam controles')
    for a in cond:
        check(a['frozen'] is True and a['igual'] is True and a['truncated'] is False and a['status']=='ok','Controle inválido')
        for k in ['id','cell_id','version','row_count']: a[k]=int(a[k])
        check(a['version']==1 and a['id']>844 and a['cell_id']>607,'Esperados controles novos')
        check(re.fullmatch(r'[a-f0-9]{32}',a['md']), 'Resumo de dados inválido')
    runs=[x['id'] for x in cond]
    cells=[x['cell_id'] for x in cond]
    check(len(set(runs))==len(set(cells))==5 and runs[1]>runs[0],'Referências ambíguas')
    n=cond[0]['row_count']
    check(cond[1]['row_count']==n>=20 and cond[2]['row_count']>=1 and [c['row_count'] for c in cond[3:]]==[24,42],'Quantidades de controle')
    refs=dict(zip([601,602,603,604,605,801,802,803,804,805,57],cells+runs+[n]))
    sql=migrar(sql,refs)
    sql=sql.replace('SQL da célula 515','SQL da célula 606').replace('editorial da execução 800','editorial da execução 835')
    sql=sql.replace('Gerador: _codex/staging/anual-20261216-carga/build.py.', 'Gerador da rodada em carga27.py.')
    for a,b,k,sec in zip(orig,cond,REFS,SECOES,strict=True):
        anterior=(ANT/f'novo{k}.sql').read_text().strip()
        atual=(p/f'novo{k}.sql').read_text()
        check(sha(anterior)==a['sha'] and b['hash_celula']==md5(atual) and b['sha']==b['assinatura']==sha(atual.strip()),f'Hash divergente em {k}')
        esperado=migrar(anterior,refs)
        check(sem_titulo(rotacao(esperado) if k==511 else esperado)==sem_titulo(atual),f'SQL divergente em {k}. Conferir a mudança.')
        if k in (480,511):
            check(sql.count(esperado)==1,f'Bloco ausente {k}')
            sql=sql.replace(esperado,atual.strip())
        antigo=f"({b['cell_id']},{b['id']},{sec},{refs.get(a['row_count'], a['row_count'])},'{a['md']}','{a['sha']}')"
        novo=f"({b['cell_id']},{b['id']},{sec},{b['row_count']},'{b['md']}','{b['sha']}')"
        check(sql.count(antigo)==1,f'Bloco da assinatura {k}')
        sql=sql.replace(antigo,novo).replace(a['md'],b['md']).replace(a['sha'],b['sha'])
    guarda=f""" IF NOT EXISTS (SELECT 1 FROM estudo.notebook_cells WHERE id=606 AND version=1
      AND NOT archived AND md5(content)='{md5(cel)}') THEN
   RAISE EXCEPTION 'Revisar o modelo de 23 de dezembro na célula 606';
 END IF;
"""
    sql=sql.replace(' IF current_date<DATE ',guarda+' IF current_date<DATE ')
    check(sql.count(guarda)==1,'Guarda do modelo')
    conferir(sql)
    return sql

if __name__=='__main__':
    nova=emitir()
    f=Path('_codex/sql/2026-12-27_preparar_estudo_anual.sql')
    check(nova==f.read_text(),'Divergência do lote registrado')
    print('Carga verificada',len(nova.encode()),sha(nova),f)

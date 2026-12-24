"""Recalcula o mapa da célula 466 para a carga física R2.

Usar python3 -B gerar_pares.py. Lê o calendário agregado e o recibo.
Só grava o SELECT e seu resumo local depois de conferir o retorno SQL.
"""
from datetime import date
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

W = Path(__file__).resolve().parent
sys.path.insert(0, str(W.parent / 'anual-20261216-carga'))
import pareamento as p

TABLE = 'estudo.edicoes_2025_2026_20261216_r2'
AUDIT = 'estudo.fat_perfil_br_2026_20261216_r2_audit'
CUTOFF = date(2026, 12, 16)
HIST = W.parent / 'manutencao-20261216/pares04.sql'


def build(query):
    previous = HIST.read_text().strip()
    checksum = sha256(previous.encode()).hexdigest()
    audit = query(f"""SELECT jsonb_build_object(
      'snapshot', a.snapshot_id, 'date', a.cutoff, 'state', a.status,
      'active', (SELECT bool_and(ativo IS TRUE) FROM {TABLE}),
      'script', (SELECT encode(sha256(convert_to(sql_text,'UTF8')),'hex')
                 FROM estudo.notebook_runs WHERE id=409 AND cell_id=466 AND cell_version=2
                 AND status='ok' AND frozen AND NOT truncated AND row_count=1),
      'ranges', a.periodos, 'duplicates', a.quality->'duplicidades'->'execucao'
    )::text AS payload FROM {AUDIT} a""")
    p.check(audit['date']==CUTOFF.isoformat() and audit['state']=='ready_for_review'
            and audit['active'] and audit['duplicates']==393 and audit['script']==checksum,
            'Rever auditoria r2 ou versão congelada da consulta 466.')
    events = p.read_source(query, TABLE)
    summary, mapping = p.calculate(events,CUTOFF,TABLE)
    calendar = {str(x['ano']):{key:v for key,v in x.items() if key not in ('ano','fim')}
                for x in audit['ranges'] if x['fim'].endswith('-12-16')}
    p.check(calendar == summary['calendario'],'Calendário r2 diverge do recibo.')
    summary['metodologia'] = ('Eventos ativos na carga física r2. As reservas da execução 393 '
                               'já saíram do calendário de 2026. ' + summary['metodologia'])
    sql = p.build_sql(summary,mapping,TABLE).replace(
        '_codex/staging/anual-20261216-carga/pareamento.py', '_codex/staging/anual-20261216-r2/gerar_pares.py')
    snapshot = audit['snapshot']
    p.check(re.fullmatch(r'[0-9:,]+',snapshot), 'Formato do identificador da carga.')
    sql += f"""
 AND calendario={p.literal(calendar)}::jsonb
 AND (SELECT bool_and(ativo IS TRUE) FROM {TABLE})
 AND EXISTS (SELECT 1 FROM {AUDIT} a
             WHERE a.cutoff=DATE '{CUTOFF.isoformat()}' AND a.status='ready_for_review'
               AND a.snapshot_id='{snapshot}'
               AND a.quality->'duplicidades'->>'execucao'='393')"""
    p.check(len(sql)<200000,'Consulta maior que o limite do notebook.')
    checked = query("SELECT jsonb_build_object('resumo',p.payload)::text AS payload FROM (" + sql + ") p")
    p.check(checked and checked.get('resumo'),'Atualizar o mapa.')
    p.equivalent(summary,checked['resumo'])
    old = json.loads(re.search(r"jsonb_array_elements\('(\[\[\d+,[^']+\]\])'::jsonb\)", previous)[1])
    oldset = set(map(tuple,old))
    print('Alterações da execução 409:', len(oldset-set(mapping)), 'linhas retiradas,',
          len(set(mapping)-oldset), 'linhas novas.')
    return sql,summary


def main():
    sys.path.insert(0, str(W.parent / 'anual-20261216-equipe'))
    from comum import query
    sql,summary = build(query)
    outputs = {W/'pares.sql': sql+'\n',
               W/'pares.json': json.dumps(summary,ensure_ascii=False,indent=2)+'\n'}
    for path, data in outputs.items():
        p.check(not path.exists() or path.read_text()==data,'Conferir saída anterior antes de substituir.')
    for path, data in outputs.items():
        if not path.exists():
            with path.open('x') as f:
                f.write(data)
    print('Pares R2:',summary['coorte_pareada'],'SQL:',len(sql))


if __name__=='__main__':
    main()

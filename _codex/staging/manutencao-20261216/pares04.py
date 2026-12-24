"""Rascunho de 16/12. Execute com python3 -B pares04.py [total_2025 total_2026].

Lê os calendários agregados de provas. Grava somente a consulta de leitura e
o resumo, depois de conferir o retorno SQL. Não edita células nem publica.
"""
from datetime import date
from pathlib import Path
import argparse
import json
import sys

W = Path(__file__).resolve().parent
sys.path.insert(0, str(W.parent / 'anual-20261216-carga'))
import pareamento as p

TABLE = 'estudo.edicoes_2025_2026_20261216'
CUTOFF = date(2026, 12, 16)


def build(query, expected=None):
    scope = (W / 'escopo04.sql').read_text().strip()
    p.check(all(key in scope for key in (TABLE, 'r.id=393', 'e.ativo IS TRUE',
            'v.ativo IS TRUE', 'escopo AS MATERIALIZED')), 'Revisar escopo da comparação.')
    source = scope + f"""
SELECT jsonb_build_object(
 'dados',jsonb_agg(jsonb_build_array({','.join(p.FIELDS)}) ORDER BY ano,id_evento)::text,
 't25',sum(concluintes) FILTER (WHERE ano=2025 AND na_janela),
 't26',sum(concluintes) FILTER (WHERE ano=2026 AND na_janela)
)::text AS payload FROM escopo"""
    raw = query(source)
    p.check(raw.get('dados'), 'Escopo vazio ou controle das reservas inválido.')
    rows = [dict(zip(p.FIELDS, values, strict=True)) for values in json.loads(raw['dados'])]
    summary, mapping = p.calculate(rows, CUTOFF, TABLE)
    totals = [summary['totais'][str(year)] for year in p.YEARS]
    p.check(totals == [raw['t25'], raw['t26']], 'Totais da janela divergem do SQL de origem.')
    if expected is not None:
        p.check(totals == list(expected), 'Totais da janela divergem dos informados.')
    summary['metodologia'] = ('Somente provas ativas no calendário congelado e no cadastro '
        'brasileiro na execução, com a mesma data final. Reservas da execução 393 '
        'excluídas em 2026 antes do pareamento. ' + summary['metodologia'])
    sql = p.build_sql(summary, mapping, 'escopo')
    p.check(sql.count('WITH mapa AS (') == 1, 'Revisar gerador de pares.')
    sql = sql.replace('WITH mapa AS (', scope + ', mapa AS (')
    sql = sql.replace('_codex/staging/anual-20261216-carga/pareamento.py',
                      '_codex/staging/manutencao-20261216/pares04.py')
    # A alteração de uma ficha mesmo fora da janela pode mudar a unicidade.
    # Confere os IDs do ano inteiro contra a lista da geração, sem expor nomes.
    ids = ','.join(str(i) for i in sorted(row['id_evento'] for row in rows))
    sql += f"""
 AND calendario={p.literal(summary['calendario'])}::jsonb
 AND (SELECT string_agg(id_evento::text,',' ORDER BY id_evento) FROM escopo)='{ids}'"""
    p.check(len(sql) < 200000, 'Consulta maior que o limite do notebook.')
    checked = query("SELECT jsonb_build_object('resumo',p.payload)::text AS payload FROM (" + sql + ") p")
    p.check(checked and checked.get('resumo'), 'O escopo mudou. Recalcular os pares.')
    p.equivalent(summary, checked['resumo'])
    return sql, summary


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('totais', nargs='*', type=int)
    args = parser.parse_args()
    if len(args.totais) not in (0, 2):
        parser.error('Forneça os dois totais da janela (2025 e 2026), ou nenhum.')
    sys.path.insert(0, str(W.parent / 'anual-20261216-equipe'))
    from comum import query
    sql, summary = build(query, args.totais or None)
    outputs = {W / 'pares04.sql': sql + '\n',
               W / 'pares04.json': json.dumps(summary, ensure_ascii=False, indent=2) + '\n'}
    for path, data in outputs.items():
        p.check(not path.exists() or path.read_text() == data, 'Saída distinta já existe. Conferir antes de substituir.')
    for path, data in outputs.items():
        if not path.exists():
            with path.open('x') as fp:
                fp.write(data)
    print(json.dumps({'totais': summary['totais'], 'coorte_pareada': summary['coorte_pareada'],
                      'sql_chars': len(sql)}, ensure_ascii=False))


if __name__ == '__main__':
    main()

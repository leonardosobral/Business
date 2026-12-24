"""Prepara em arquivo novo a revisão opcional de 16/12. Só a execução separada no DataGrip cria a carga."""
import argparse
from datetime import date
from hashlib import sha256
import re

import build


DAY = date(2026, 12, 16)
BASE = build.SQL / '2026-12-16_preparar_estudo_anual.sql'
REVIEW = build.SQL / 'manutencao-2026' / 'decisoes-duplicidades.sql'
TRIAGE = REVIEW.with_name('coincidencias-provas.sql')
OUT = build.WORK / '2026-12-16_preparar_estudo_anual_r2.sql'
BASE_HASH = 'eec314a46466d462ccc6f6aaa9d98b71ecd99a94f98b27679b4de7ace3e88e40'
TRIAGE_HASH = 'e8a08753c59bf15a9cd996e5ce033a7f9870f757ea07d0e4ae1a17ed7f85da3a'
REVIEW_HASH = '44f6bd5cc43512d4a9f5cb3e62560d5552a2ae26ec0605c637460e26e6866ca1'
SUFFIX = '_20261216_r2'


def once(script, before, after):
    if script.count(before) != 1:
        raise ValueError(f'Âncora da carga alterada em {before!r}.')
    return script.replace(before, after)


def _sources():
    review = REVIEW.read_text().strip()
    if (sha256(review.encode()).hexdigest() != REVIEW_HASH or
            sha256(TRIAGE.read_text().strip().encode()).hexdigest() != TRIAGE_HASH):
        raise ValueError('Revisar a triagem e a consulta de decisões antes de gerar a revisão.')
    return review


def _validate(cell, run, digest, pairs, total, version, rows):
    if any(type(x) is not int or not 0 < x <= 2**63-1 for x in (cell, version, run, pairs, total)):
        raise ValueError('Use IDs, revisão, quantidade de pares e total inteiros positivos.')
    if pairs > rows or total < pairs or cell == 480 or run == 386:
        raise ValueError('Confira as quantidades e use a célula de decisões, distinta da triagem.')
    if not isinstance(digest, str) or not re.fullmatch('[0-9a-f]{32}', digest):
        raise ValueError('Informe o MD5 em minúsculas de r.result::text, calculado no PostgreSQL.')


def prepare_review(triage_run, rows):
    """Propõe uma nova referência. A lista de escolhas exige revisão humana para cada corte."""
    if type(triage_run) is not int or not 393 < triage_run <= 2**63-1 or type(rows) is not int or not 1 <= rows <= 1000:
        raise ValueError('Use a nova execução da célula 480 e uma triagem completa de 1 a 1.000 pares.')
    review = once(_sources(), 'triagem 386', f'triagem {triage_run}')
    review = once(review, 'WHERE r.id=386 ', f'WHERE r.id={triage_run} ')
    return once(review, 'r.row_count=49 ', f'r.row_count={rows} ')


def render_next(*, load_date, cutoff, triage_run, rows, revision, run, digest, pairs, total):
    if type(cutoff) is not date or type(load_date) is not date or not DAY < cutoff <= date(2026, 12, 31) or load_date <= cutoff:
        raise ValueError('Informe corte de 17 a 31/12/2026 e data de carga posterior ao corte.')
    review = prepare_review(triage_run, rows)
    _validate(481, run, digest, pairs, total, revision, rows)
    if revision <= 1 or run <= triage_run:
        raise ValueError('Reconfira a célula 481 em uma nova versão após a nova triagem 480.')
    sql = _render(load_date, cutoff, triage_run, rows, review, 481, run, digest, pairs, total, revision)
    sql = once(sql, 'REVISÃO OPCIONAL r2', 'CARGA DE ATIVOS COM REVISÃO DE DUPLICIDADES')
    sql = once(sql, "'revisao','r2'", f"'revisao','{load_date:%Y%m%d}'")
    sql = once(sql, 'Comparação r2:', 'Comparação de ativos:')
    sql = once(sql, 'no recibo r2', 'no recibo')
    sql = once(sql, 'DO $origem_r2$', f"""DO $datas$
BEGIN
 IF current_date<DATE '{load_date}' OR NOT EXISTS(
    SELECT 1 FROM estudo.notebook_runs t JOIN estudo.notebook_runs d ON d.id={run}
    WHERE t.id={triage_run} AND t.started_at::date>DATE '{cutoff}'
      AND t.frozen_at>=t.started_at AND d.started_at>=t.frozen_at
      AND d.frozen_at>=d.started_at AND d.frozen_at<=transaction_timestamp()
      AND NOT EXISTS (SELECT 1 FROM estudo.notebook_runs x WHERE x.cell_id=480 AND x.id>t.id)
 ) THEN RAISE EXCEPTION 'Conferir data da carga e novas execuções após o encerramento do corte'; END IF;
END;
$datas$;

DO $origem_r2$""")
    # A janela da triagem varia por data. Recalcular só até o corte da nova carga.
    triage = once(TRIAGE.read_text().strip(),
                  "least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31')",
                  f"DATE '{cutoff}'")
    return once(sql, '$origem_r2$;', f"""$origem_r2$;

-- Recalcula também a triagem para detectar pares adicionais, saídas e mudanças.
CREATE TEMP TABLE _bqc_triagem ON COMMIT DROP AS
{triage}
;
DO $triagem$
BEGIN
 IF EXISTS(
    WITH atual AS (SELECT to_jsonb(t) AS linha FROM _bqc_triagem t),
    congelada AS (SELECT jsonb_array_elements(r.result->'rows') AS linha
                 FROM estudo.notebook_runs r WHERE r.id={triage_run})
    (SELECT linha FROM atual EXCEPT ALL SELECT linha FROM congelada)
    UNION ALL
    (SELECT linha FROM congelada EXCEPT ALL SELECT linha FROM atual)
 ) THEN RAISE EXCEPTION 'A triagem mudou. Rever as células 480 e 481 para o corte atual'; END IF;
END;
$triagem$;""")


def render(*, cell, run, digest, pairs, total, version=1):
    _validate(cell, run, digest, pairs, total, version, 49)
    return _render(DAY, DAY, 386, 49, _sources(), cell, run, digest, pairs, total, version)


def _render(load_date, cutoff, triage_run, rows, review, cell, run, digest, pairs, total, version):
    sql = build.build(DAY, DAY)
    if sha256(sql.encode()).hexdigest() != BASE_HASH or BASE.read_text() != sql:
        raise ValueError('A carga original mudou. Revisar o gerador antes de prosseguir.')
    if load_date == DAY:
        sql = sql.replace('_20261216', SUFFIX)
        suffix = SUFFIX
    else:
        sql = build._template(load_date, cutoff)
        suffix = load_date.strftime('_%Y%m%d')
    review_hash = sha256(review.encode()).hexdigest()
    cal, fact = build.CAL + suffix, build.FACT + suffix
    sql = once(sql, '-- Brasil que Corre Provas 2026',
               f"""-- REVISÃO OPCIONAL r2 | versão interna independente. Não altera a primeira carga.
-- Gerada por revisao.py a partir de build.py. Manutenção, seção 70.
-- Célula {cell} rev. {version}, execução {run}. {pairs} pares e {total} conclusões nas reservas de 2026.
-- Apenas eventos ativos nos dois anos. Conferir as duas fichas de cada par antes do filtro.
-- Descontar dos ativos somente as reservas ainda ativas. O recibo detalha a sobreposição.
-- Brasil que Corre Provas 2026""")
    # O SELECT é o arquivo local revisado. Não executar texto lido das tabelas do notebook.
    check = f"""
DO $origem_r2$
DECLARE quantidade integer;
BEGIN
 PERFORM 1
 FROM estudo.notebooks n JOIN estudo.notebook_cells c USING(notebook_id)
 JOIN estudo.notebook_runs r ON r.cell_id=c.id
 WHERE n.notebook_id=70 AND n.caderno_id=6 AND n.source_key='bqc-manutencao-2026'
   AND NOT n.archived AND NOT c.archived AND c.cell_type='code' AND c.lang='sql'
   AND c.version=r.cell_version AND r.frozen AND r.status='ok' AND NOT r.truncated
   AND r.row_count={rows} AND jsonb_array_length(r.result->'rows')={rows}
   AND r.sql_text=btrim(c.content,E' \\t\\n\\r')
   AND lower(r.sql_sha256)=encode(sha256(convert_to(r.sql_text,'UTF8')),'hex')
   AND ((c.id=480 AND c.version=1 AND r.id={triage_run} AND lower(r.sql_sha256)='{TRIAGE_HASH}')
     OR (c.id={cell} AND c.version={version} AND r.id={run} AND lower(r.sql_sha256)='{review_hash}'
        AND md5(r.result::text)='{digest}'
        AND NOT EXISTS (SELECT 1 FROM estudo.notebook_runs x WHERE x.cell_id=c.id AND x.id>r.id)))
 FOR SHARE OF c,r;
 GET DIAGNOSTICS quantidade = ROW_COUNT;
 IF quantidade<>2 THEN
   RAISE EXCEPTION 'Conferir a triagem e a última execução congelada da célula de decisões. Verificar versões, hashes e {rows} pares';
 END IF;
END;
$origem_r2$;

CREATE TEMP TABLE _bqc_decisoes_r2 ON COMMIT DROP AS
{review}
;
CREATE TEMP TABLE _bqc_reservas_r2 ON COMMIT DROP AS
SELECT d.principal,d.reserva,d.data_final,d.retirar,e.ativo AS reserva_ativa,
       CASE WHEN e.ativo IS TRUE THEN d.retirar ELSE 0 END AS desconto_liquido
FROM _bqc_decisoes_r2 d LEFT JOIN public.tb_evento_corridas e ON e.id_evento=d.reserva
WHERE d.decisao='contar_uma_vez';
DO $conferir_r2$
BEGIN
 -- Compara a população de pares e toda a evidência de cada aprovação.
 IF (SELECT count(*) FROM _bqc_decisoes_r2)<>{rows} OR EXISTS (
   WITH congeladas AS (
    SELECT (x->>'evento_a')::int AS evento_a,(x->>'evento_b')::int AS evento_b,x AS dados
    FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x WHERE r.id={run}
   )
   SELECT 1 FROM _bqc_decisoes_r2 d FULL JOIN congeladas c USING(evento_a,evento_b)
   WHERE d.decisao IS NULL OR d.decisao NOT IN ('revisar','contar_uma_vez')
      OR d.decisao IS DISTINCT FROM (c.dados->>'decisao')
      OR (d.decisao='contar_uma_vez' AND to_jsonb(d) IS DISTINCT FROM c.dados)
 ) THEN RAISE EXCEPTION 'As decisões mudaram desde o congelamento. Revisar e congelar novamente'; END IF;
 IF (SELECT count(*) FROM _bqc_reservas_r2)<>{pairs}
    OR (SELECT sum(retirar) FROM _bqc_reservas_r2) IS DISTINCT FROM {total}
    OR EXISTS (SELECT 1 FROM _bqc_decisoes_r2 d
      WHERE (evento_a>0 AND evento_a<evento_b AND data_final BETWEEN DATE '2026-01-01' AND DATE '{cutoff}'
       AND CASE WHEN decisao='contar_uma_vez' THEN
            principal IS NOT NULL AND reserva IS NOT NULL
            AND least(principal,reserva)=evento_a AND greatest(principal,reserva)=evento_b
            AND retirar>0 AND retirar=total_a AND retirar=total_b AND retirar=iguais
           ELSE retirar=0 AND principal IS NULL AND reserva IS NULL END) IS NOT TRUE)
    OR EXISTS (SELECT id FROM _bqc_decisoes_r2 d
        CROSS JOIN LATERAL (VALUES(d.evento_a),(d.evento_b)) v(id)
        GROUP BY id HAVING count(*)>1 AND bool_or(d.decisao='contar_uma_vez'))
 THEN RAISE EXCEPTION 'Duplicidades fora do corte, sobrepostas ou com totais divergentes'; END IF;
 -- Reconta as chaves dos dois lados. Mesmo número de linhas em um JOIN não prova bijeção.
 IF EXISTS (
   WITH chaves AS (
    SELECT d.principal,d.retirar,
       count(*) FILTER (WHERE t.id_evento=d.principal) AS a,
       count(*) FILTER (WHERE t.id_evento=d.reserva) AS b
    FROM _bqc_reservas_r2 d CROSS JOIN LATERAL (VALUES(d.principal),(d.reserva)) v(id)
    JOIN public.tb_evento_corridas e ON e.id_evento=v.id AND e.pais='BR' AND e.data_final=d.data_final
    JOIN public.tb_resultados t ON t.id_evento=e.id_evento
    WHERE t.status_final=0 AND t.concluinte AND t.homologado
    GROUP BY d.principal,d.retirar,t.num_peito,t.percurso,t.sexo,t.tempo_total,upper(trim(t.nome))
   )
   SELECT 1 FROM _bqc_reservas_r2 d LEFT JOIN chaves c USING(principal)
   GROUP BY d.principal,d.retirar HAVING count(c.a)<>d.retirar OR bool_or(c.a<>1 OR c.b<>1)
 ) THEN RAISE EXCEPTION 'Uma ou mais conclusões não têm uma correspondência única'; END IF;
END;
$conferir_r2$;

-- Segunda contagem, independente da fato e do calendário. Inclui provas sem conclusões.
-- Ativo nulo ou falso fica fora do estudo. A sobreposição é apenas informativa.
CREATE TEMP TABLE _bqc_origem_r2 ON COMMIT DROP AS
SELECT e.id_evento,e.data_final,e.ativo,count(r.id_resultado) AS concluintes
FROM public.tb_evento_corridas e
LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento
 AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE
WHERE e.pais='BR' AND e.data_final BETWEEN DATE '2025-01-01' AND DATE '{cutoff}'
GROUP BY e.id_evento,e.data_final,e.ativo;
"""
    sql = once(sql, '$contract$;', '$contract$;\n' + check)
    for where in ("WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2027-01-01'",
                  f"WHERE e.pais='BR' AND e.data_final>=DATE '2026-01-01' AND e.data_final<=DATE '{cutoff}'"):
        sql = once(sql, where, where + """
   AND e.ativo IS TRUE
   AND NOT EXISTS (SELECT 1 FROM _bqc_reservas_r2 d WHERE d.reserva=e.id_evento
                     AND e.data_final=d.data_final)""")
    previous = "WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2026-01-01'"
    sql = once(sql, previous, previous + " AND e.ativo IS TRUE")
    sql = once(sql, "Contrato original da comparação: 2025 BR completo e operacional",
               "Comparação r2: 2025 BR operacional, ano inteiro, somente eventos ativos")
    sql = once(sql, "Os calendários completos dos dois anos", "Os calendários ativos dos dois anos")
    sql = once(sql, f"""     SELECT date_trunc('month',e.data_final)::date AS mes,count(*) AS total
     FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
     WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<=DATE '{cutoff}'
       AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE GROUP BY 1""",
               """     SELECT date_trunc('month',e.data_final)::date AS mes,sum(e.concluintes) AS total
     FROM _bqc_origem_r2 e WHERE e.ativo IS TRUE GROUP BY 1""")
    sql = once(sql, 'WHERE o.total IS NULL OR a.total IS DISTINCT FROM o.total',
               """WHERE coalesce(o.total,0)=0 OR a.total IS DISTINCT FROM (o.total -
     (SELECT coalesce(sum(d.retirar),0) FROM _bqc_reservas_r2 d
      WHERE d.reserva_ativa IS TRUE AND date_trunc('month',d.data_final)::date=g.mes::date))""")
    sql = once(sql, 'END;\n$validate$;', f""" IF EXISTS (SELECT 1 FROM {cal} WHERE ativo IS NOT TRUE) OR EXISTS (
   SELECT 1 FROM _bqc_origem_r2 o
   LEFT JOIN {cal} c USING(id_evento)
   LEFT JOIN _bqc_reservas_r2 d ON d.reserva=o.id_evento
   WHERE (o.ativo IS TRUE AND d.reserva IS NULL) IS DISTINCT FROM (c.id_evento IS NOT NULL)
      OR (c.id_evento IS NOT NULL AND coalesce(c.concluintes,0) IS DISTINCT FROM o.concluintes)
      OR (d.reserva IS NOT NULL AND (d.retirar IS DISTINCT FROM o.concluintes OR d.reserva_ativa IS DISTINCT FROM o.ativo))
 ) THEN RAISE EXCEPTION 'Falha na conciliação dos eventos ativos da revisão'; END IF;
 IF EXISTS (
   SELECT 1 FROM _bqc_reservas_r2 d
   LEFT JOIN {cal} e ON e.id_evento=d.principal AND e.data_final=d.data_final
   WHERE e.concluintes IS DISTINCT FROM d.retirar
      OR EXISTS (SELECT 1 FROM {cal} x WHERE x.id_evento=d.reserva)
      OR EXISTS (SELECT 1 FROM {fact} x WHERE x.id_evento=d.reserva)
 ) THEN RAISE EXCEPTION 'Edição principal ausente ou cópia de reserva ainda presente'; END IF;
END;
$validate$;""")
    sql = once(sql, " GROUP BY p.ano,p.fim\n)\nSELECT transaction_timestamp()", """
 GROUP BY p.ano,p.fim
), conciliacao AS (
 SELECT p.ano,p.fim,count(*) AS provas_brutas,sum(e.concluintes) AS conclusoes_brutas,
   count(*) FILTER (WHERE e.ativo IS FALSE) AS provas_inativas,
   coalesce(sum(e.concluintes) FILTER (WHERE e.ativo IS FALSE),0) AS conclusoes_inativas,
   count(*) FILTER (WHERE e.ativo IS NULL) AS provas_ativo_nulo,
   coalesce(sum(e.concluintes) FILTER (WHERE e.ativo IS NULL),0) AS conclusoes_ativo_nulo,
   count(*) FILTER (WHERE e.ativo IS TRUE) AS provas_ativas,
   sum(e.concluintes) FILTER (WHERE e.ativo IS TRUE) AS conclusoes_ativas,
   count(d.reserva) AS reservas,coalesce(sum(d.retirar),0) AS conclusoes_reservas,
   count(d.reserva) FILTER (WHERE e.ativo IS NOT TRUE) AS reservas_ja_excluidas,
   coalesce(sum(d.retirar) FILTER (WHERE e.ativo IS NOT TRUE),0) AS conclusoes_ja_excluidas,
   count(d.reserva) FILTER (WHERE e.ativo IS TRUE) AS reservas_ativas,
   coalesce(sum(d.desconto_liquido),0) AS desconto_liquido,
   p.cadastradas AS provas_finais,p.participacoes AS conclusoes_finais
 FROM periodos p JOIN _bqc_origem_r2 e ON e.data_final BETWEEN make_date(p.ano,1,1) AND p.fim
 LEFT JOIN _bqc_reservas_r2 d ON d.reserva=e.id_evento
 GROUP BY p.ano,p.fim,p.cadastradas,p.participacoes
)
SELECT transaction_timestamp()""")
    sql = once(sql, "to_jsonb(q)||jsonb_build_object('eligible',", f"""to_jsonb(q)||jsonb_build_object('duplicidades',jsonb_build_object(
     'revisao','r2','celula',{cell},'versao',{version},'execucao',{run},'triagem',{triage_run},
     'md5_resultado','{digest}','sha256_sql','{review_hash}',
     'pares',{pairs},'conclusoes_reservas',{total},'pendentes',{rows}-{pairs},
     'reservas_ja_excluidas',(SELECT count(*) FROM _bqc_reservas_r2 WHERE reserva_ativa IS NOT TRUE),
     'conclusoes_ja_excluidas',(SELECT coalesce(sum(retirar),0) FROM _bqc_reservas_r2 WHERE reserva_ativa IS NOT TRUE),
     'desconto_liquido',(SELECT sum(desconto_liquido) FROM _bqc_reservas_r2),
     'mapa',(SELECT jsonb_agg(to_jsonb(d) ORDER BY principal) FROM _bqc_reservas_r2 d)
  ),'conciliacao',(SELECT jsonb_agg(to_jsonb(c) ORDER BY c.ano,c.fim) FROM conciliacao c),'eligible',""")
    return once(sql, 'Calendário BR integral observado.', 'Calendário BR de eventos ativos nos dois anos, sem as reservas identificadas no recibo r2 em 2026.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ['cell', 'run', 'pairs', 'total']:
        parser.add_argument('--' + arg, required=True, type=int)
    parser.add_argument('--version', type=int, default=1)
    parser.add_argument('--digest', required=True, help='md5(r.result::text) da execução congelada')
    script = render(**vars(parser.parse_args()))
    with OUT.open('x') as f:
        f.write(script)
    print(OUT, sha256(script.encode()).hexdigest())

"""Gere uma carga de eventos ativos com a revisão de duplicidades do novo corte. Sem conexão ao banco."""
from datetime import date
import argparse
import hashlib
import json
from pathlib import Path
import re

WORK = Path(__file__).resolve().parent
SQL = WORK.parents[1] / 'sql'
BASE = SQL / '2026-11-09_renovar_estudo_q3.sql'
SOURCE_MD5 = '5f291c05131e805c1706d7d12b9cf11e'  # notebook cell 458 rev. 1
CURRENT_VIEWS = {
    'estudo.vwbi_perfil_br_2026': '5960d1f7eebb55b41f3211ea7e3d71c4',
    'estudo.vw_resultados_2026': '5524665b7c60ed7455fceb7d36b56aca',
    'estudo.vw_resultados_comparativo_2025_2026': '5d6c7b6d81cbbe774e0963e6e8ab65fb',
    'public.vwbi_fat_perfil_br_2026': 'fddd821daa89826c4284eb5a81b954d0',
}
BI, RESULT, COMPARISON, _ = CURRENT_VIEWS
FACT = 'estudo.fat_perfil_br_2026'
CAL = 'estudo.edicoes_2025_2026'


def build(version, cutoff, **review):
    """Apenas a versão histórica permanece reproduzível sem mapa."""
    if version == cutoff == date(2026, 12, 16) and not review:
        return _template(version, cutoff)
    if not review:
        raise ValueError('Para novo corte, conferir as células 480 e 481. A carga sem revisão está desativada.')
    import revisao
    return revisao.render_next(load_date=version, cutoff=cutoff, **review)


def _template(version, cutoff):
    """Base histórica do SQL. A camada de revisão aplica o filtro de ativos antes de gravar."""
    if cutoff.year != 2026 or cutoff.month != 12 or version < cutoff:
        raise ValueError('Carga anual 2026: informe o corte de dezembro e uma versão igual ou posterior.')
    old = BASE.read_text()
    if hashlib.md5(old.encode()).hexdigest() != SOURCE_MD5:
        raise ValueError('Célula 458 alterada. Conferir o SQL arquivado no notebook antes de adaptar.')
    suffix = version.strftime('_%Y%m%d')
    fact, bi, result, comp, cal = (name + suffix for name in [FACT, BI, RESULT, COMPARISON, CAL])
    audit = fact + '_audit'
    previous = cutoff.replace(year=2025)
    objects = [fact, audit, cal, bi, result, comp]
    regclasses = ',\n       '.join(f"('{name}')" for name in objects)
    functions = re.findall(r"\('(public\.get_id_[^']+)','([0-9a-f]{32})'\)", old.split('$guard$;')[0])
    if len(functions) != 4:
        raise ValueError('Verifique as assinaturas das funções da carga original.')
    contracts = ',\n    '.join(f"('{kind}', '{name}', '{digest}')" for kind, entries in [('function', functions), ('view', CURRENT_VIEWS.items())] for name, digest in entries)
    dims = old[old.index(" IF EXISTS(SELECT 1 FROM (SELECT 'tbbi_dim_data'"):old.index('\nEND;\n$guard$;')]
    dims = dims.replace(' UNION ALL SELECT ', '\n UNION ALL SELECT ')
    projection = old[old.index('lookup_data AS ('):old.index('CREATE UNIQUE INDEX _bqc_q3_normalized')].strip()
    fact_ddl = old[old.index('CREATE TABLE estudo.fat_perfil_br_'):old.index('CREATE TABLE estudo.fat_perfil_br_2026_20261109_audit')].strip()
    columns = re.findall(r'^ (\w+) ', fact_ddl, re.M)
    if len(columns) != 20:
        raise ValueError('Contrato da fato alterado.')
    names = ','.join(columns)
    fact_ddl = fact_ddl.replace('_20261109', suffix)
    adapters = old[old.index('CREATE VIEW estudo.vwbi_perfil_br_'):old.index('DO $validate$')].strip()
    # The output fact is already limited by the selected date. Keep an explicit boundary, too.
    adapters = adapters.replace('_20261109', suffix).replace("< '2026-10-01'::date", f"<= '{cutoff}'::date")
    projection25 = re.search(r'"estudo.vw_resultados_comparativo_2025_2026": " SELECT (.+?)\\n   FROM tb_resultados r', old)[1].replace('\\n', '\n')
    if len(projection25.split(',')) != 36:
        raise ValueError('Contrato dos resultados alterado.')
    baselines = ',\n   '.join(f"('{name}','{name + suffix}')" for name in [BI, RESULT, COMPARISON])
    protected = ',\n    '.join(objects)
    return f"""-- Brasil que Corre Provas 2026 | carga anual interna | versão {version.isoformat()}
-- Provas com data final de 01/01/2026 até {cutoff.strftime('%d/%m/%Y')} inclusive. Sem publicação.
-- EXECUTAR INTEIRO EM NOVA CONEXÃO DO DATAGRIP, sem transação pendente.
-- Uma aba nova pode compartilhar conexão. O teste de isolamento não detecta
-- transação anterior já em REPEATABLE READ. Se ocorrer erro, executar ROLLBACK.
-- O corte limita a data das provas. A base é observada no instante da execução.
-- A versão é nova, sem troca de views existentes. Reexecutar com este nome falha.
-- Origem: notebook, célula 458 rev. 1 (MD5 {SOURCE_MD5}).
-- Gerador: _codex/staging/anual-20261216-carga/build.py.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL search_path=pg_catalog,public;
SET LOCAL standard_conforming_strings=on;
SET LOCAL TIME ZONE 'America/Sao_Paulo';
SET LOCAL lock_timeout='3s';
SET LOCAL statement_timeout='30min';

DO $preflight$
BEGIN
 IF current_setting('transaction_isolation') IS DISTINCT FROM 'repeatable read' THEN
   RAISE EXCEPTION 'Use uma nova conexão com REPEATABLE READ';
 END IF;
 IF NOT pg_try_advisory_xact_lock(9282026,1216) THEN
   RAISE EXCEPTION 'Carga anual em curso';
 END IF;
 IF current_date < DATE '{cutoff}' THEN
   RAISE EXCEPTION 'Data de corte ainda não atingida';
 END IF;
 IF EXISTS (SELECT 1 FROM (VALUES
       {regclasses}
    ) t(nome) WHERE to_regclass(nome) IS NOT NULL) THEN
   RAISE EXCEPTION 'Versão já existente. Não sobrescrever dados anteriores';
 END IF;
 IF NOT EXISTS(SELECT 1 FROM estudo.notebook_cells WHERE id=458 AND version=1
     AND NOT archived AND md5(content)='{SOURCE_MD5}') THEN
   RAISE EXCEPTION 'A rotina de referência do notebook mudou. Revisar a célula 458';
 END IF;
{dims}
 IF EXISTS(SELECT data_referencia FROM public.tbbi_dim_data WHERE data_referencia IS NOT NULL
            GROUP BY data_referencia HAVING count(*)>1) THEN
   RAISE EXCEPTION 'Data de referência duplicada na dimensão';
 END IF;
END;
$preflight$;

-- Guardas dos classificadores e dos contratos reais dos leitores, relidos em 16/12.
CREATE TEMP TABLE _bqc_contract ON COMMIT DROP AS
SELECT * FROM (VALUES
    {contracts}
) AS c(kind,name,expected);
DO $contract$
DECLARE bad text;
BEGIN
 SELECT name INTO bad FROM _bqc_contract
 WHERE expected IS DISTINCT FROM CASE kind
   WHEN 'function' THEN md5(pg_get_functiondef(to_regprocedure(name)))
   WHEN 'view' THEN md5(pg_get_viewdef(to_regclass(name),true)) END LIMIT 1;
 IF FOUND THEN RAISE EXCEPTION 'Revisar objeto ausente ou alterado antes da carga: %',bad; END IF;
END;
$contract$;

-- Congela os dados de edição para refazer o pareamento das células 383 e 384.
-- Os calendários completos dos dois anos permitem detectar mais de uma prova
-- com a mesma chave no ano. Na comparação usar apenas na_janela nos dois lados.
-- Para inventário do ano anterior, usar ano=2025 sem o filtro de janela.
-- Nunca atribuir resultado a uma prova de 2026 posterior ao corte.
CREATE TABLE {cal} AS
WITH eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.data_final,extract(year FROM e.data_final)::int AS ano,
   e.cidade,e.estado,e.tipo_corrida,e.id_agrega_evento,a.tipo_agregacao,e.resultado_completo,
   e.ativo,e.ranking,e.cod_cidade,
   CASE WHEN e.data_final<DATE '2026-01-01' THEN e.data_final<=DATE '{previous}'
        ELSE e.data_final<=DATE '{cutoff}' END AS na_janela
 FROM public.tb_evento_corridas e LEFT JOIN public.tb_agrega_eventos a USING(id_agrega_evento)
 WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2027-01-01'
), distancias AS (
 SELECT r.id_evento,r.percurso,count(*) AS registros_coletados,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS concluintes,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.sexo='F') AS feminino,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.origem_resultado='oficial') AS origem_oficial
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE e.ano=2025 OR e.na_janela
 GROUP BY r.id_evento,r.percurso
), totais AS (
 SELECT id_evento,sum(registros_coletados)::bigint AS registros_coletados,
   sum(concluintes)::bigint AS concluintes,sum(feminino)::bigint AS feminino,
   sum(origem_oficial)::bigint AS origem_oficial,
   jsonb_agg(jsonb_build_object('percurso',percurso,'concluintes',concluintes) ORDER BY percurso)
     FILTER (WHERE concluintes>0) AS percursos
 FROM distancias GROUP BY id_evento
), processamento AS (
 SELECT p.id_evento,count(*) FILTER (WHERE p.erro_execucao IS TRUE) AS processamentos_com_erro
 FROM public.tb_resultados_processa p JOIN eventos e USING(id_evento)
 WHERE e.ano=2025 OR e.na_janela
 GROUP BY p.id_evento
)
SELECT e.*,
  CASE WHEN e.ano=2025 OR e.na_janela THEN coalesce(t.registros_coletados,0) END AS registros_coletados,
  nullif(t.concluintes,0) AS concluintes,
  CASE WHEN t.concluintes>0 THEN t.feminino END AS feminino,
  CASE WHEN t.concluintes>0 THEN t.origem_oficial END AS origem_oficial,
  t.percursos,p.processamentos_com_erro
FROM eventos e LEFT JOIN totais t USING(id_evento) LEFT JOIN processamento p USING(id_evento);
CREATE UNIQUE INDEX ON {cal}(id_evento);
ANALYZE {cal};

-- Projeção BI original. A dimensão usa data_inicial. O corte, os totais
-- mensais e a geração usam data_final. Sem veto global por idade, sexo,
-- homologação do evento, modalidade, deficiência, distância ou tempo.
CREATE TEMP TABLE _bqc_normalized ON COMMIT DROP AS
WITH fonte AS (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,
   r.idade_range,r.data_nascimento,r.id_usuario,r.pcd,r.homologado AS resultado_homologado,
   e.data_final,e.data_inicial,e.estado,e.cidade,e.organizador,e.homologado AS evento_homologado
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e ON e.id_evento=r.id_evento
 WHERE e.pais='BR' AND e.data_final>=DATE '2026-01-01' AND e.data_final<=DATE '{cutoff}'
   AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE
), {projection}
CREATE UNIQUE INDEX ON _bqc_normalized(id_resultado);
ANALYZE _bqc_normalized;
DO $source$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM _bqc_normalized) THEN RAISE EXCEPTION 'Fonte vazia'; END IF;
 IF EXISTS (SELECT 1 FROM _bqc_normalized WHERE id_resultado IS NULL OR length(sexo)>1) THEN
   RAISE EXCEPTION 'Resultado sem ID ou sexo incompatível com varchar(1)';
 END IF;
END;
$source$;

-- Uma única escrita, conferida por mês. Evita duplicar a fonte bruta em disco
-- e reler a projeção inteira a cada mês. Só há um COMMIT, ao fim da carga.
{fact_ddl}
INSERT INTO {fact} (
 {names}
)
SELECT {names}
FROM _bqc_normalized;
CREATE UNIQUE INDEX ON {fact}(id_resultado);
CREATE INDEX ON {fact}(id_evento);
CREATE INDEX ON {fact}(data_evento);
ANALYZE {fact};

-- Os IDs, medidas e chaves da fato ficam congelados. Rótulos de dimensões e
-- campos operacionais complementares de resultados seguem a fonte por ID.
{adapters}

-- Contrato original da comparação: 2025 BR completo e operacional, sem
-- filtro de elegibilidade, e a fato elegível de 2026 com complemento vivo.
-- Usar os agregados congelados de edições para comparar volumes com o mesmo
-- corte. Não dividir os totais crus desta view, que têm populações distintas.
CREATE VIEW {comp} AS
 SELECT {projection25}
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2026-01-01'
 UNION ALL
 SELECT * FROM {result};

DO $validate$
DECLARE fact_rows bigint;
BEGIN
 IF EXISTS (
   SELECT 1 FROM (VALUES
   {baselines}
   ) p(old_name,new_name)
   CROSS JOIN LATERAL (SELECT jsonb_agg(jsonb_build_array(attnum,attname,atttypid,atttypmod,attcollation) ORDER BY attnum) AS signature
     FROM pg_attribute WHERE attrelid=to_regclass(p.old_name) AND attnum>0 AND NOT attisdropped) o
   CROSS JOIN LATERAL (SELECT jsonb_agg(jsonb_build_array(attnum,attname,atttypid,atttypmod,attcollation) ORDER BY attnum) AS signature
     FROM pg_attribute WHERE attrelid=to_regclass(p.new_name) AND attnum>0 AND NOT attisdropped) v
   WHERE o.signature IS DISTINCT FROM v.signature
 ) THEN RAISE EXCEPTION 'Contrato de colunas das views divergente'; END IF;
 IF EXISTS (
   SELECT 1 FROM {fact} f FULL JOIN _bqc_normalized n USING(id_resultado)
   WHERE ROW(f.*) IS DISTINCT FROM ROW(n.*)
 ) THEN RAISE EXCEPTION 'Divergência de IDs, campos ou flags na carga'; END IF;
 SELECT count(*) INTO fact_rows FROM {fact};
 IF (SELECT count(*) FROM {bi})<>fact_rows OR
    (SELECT count(*) FROM {result})<>fact_rows THEN
   RAISE EXCEPTION 'Perda ou multiplicação de IDs nos adaptadores';
 END IF;
 IF EXISTS (
   WITH por_prova AS (
    SELECT id_evento,data_evento,count(*) AS total FROM {fact} GROUP BY id_evento,data_evento
   ), calendario AS (
    SELECT id_evento,data_final AS data_evento,concluintes FROM {cal}
    WHERE ano=2026 AND na_janela AND concluintes>0
   )
   SELECT 1 FROM por_prova f FULL JOIN calendario c USING(id_evento,data_evento)
   WHERE f.total IS DISTINCT FROM c.concluintes
 ) THEN RAISE EXCEPTION 'Concluintes por edição não conferem com a fato'; END IF;
 IF EXISTS (
   SELECT 1 FROM {cal} e WHERE e.concluintes IS DISTINCT FROM
     (SELECT sum((d->>'concluintes')::bigint) FROM jsonb_array_elements(e.percursos) d)
   OR e.concluintes>e.registros_coletados
   OR (e.ano=2026 AND NOT e.na_janela AND e.registros_coletados IS NOT NULL)
 ) THEN RAISE EXCEPTION 'Percursos ou coleta incompatíveis com os totais da edição'; END IF;
 -- Validação independente das populações dos 24 meses, incluindo dezembro parcial.
 IF EXISTS (
   WITH origem AS (
     SELECT date_trunc('month',e.data_final)::date AS mes,count(*) AS total
     FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
     WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<=DATE '{cutoff}'
       AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE GROUP BY 1
   ), gravado AS (
     SELECT date_trunc('month',e.data_final)::date AS mes,sum(e.concluintes) AS total
     FROM {cal} e WHERE e.ano=2025 OR e.na_janela GROUP BY 1
   )
   SELECT 1 FROM generate_series(DATE '2025-01-01',DATE '2026-12-01',INTERVAL '1 month') g(mes)
   LEFT JOIN origem o ON o.mes=g.mes::date LEFT JOIN gravado a ON a.mes=g.mes::date
   WHERE o.total IS NULL OR a.total IS DISTINCT FROM o.total
 ) THEN RAISE EXCEPTION 'Mês vazio ou divergência nos 24 meses'; END IF;
END;
$validate$;

CREATE TABLE {audit} (
 singleton boolean PRIMARY KEY DEFAULT true CHECK(singleton),
 loaded_at timestamptz NOT NULL,snapshot_id text NOT NULL,source_script_sha256 text NOT NULL,
 function_contract jsonb NOT NULL,views_before jsonb NOT NULL,
 monthly_rows jsonb NOT NULL,quality jsonb NOT NULL,status text NOT NULL,
 cutoff date NOT NULL,periodos jsonb NOT NULL,checked_at timestamptz NOT NULL
);
INSERT INTO {audit}
 (loaded_at,snapshot_id,source_script_sha256,function_contract,views_before,monthly_rows,quality,status,cutoff,periodos,checked_at)
WITH medidas AS (
 SELECT count(*) AS fact, count(DISTINCT id_evento) AS events, max(data_evento) AS last_event,
   count(*) FILTER(WHERE pcd IS NULL) AS null_pcd,
   count(*) FILTER(WHERE sexo IS NULL) AS null_sex,
   count(*) FILTER(WHERE percurso IS NULL) AS null_distance,
   count(*) FILTER(WHERE tempo_total IS NULL) AS null_time,
   count(*) FILTER(WHERE tempo_total=TIME '00:00:00') AS zero_time,
   count(*) FILTER(WHERE evento_homologado IS NULL) AS null_event_homologated,
   count(*) FILTER(WHERE id_localidade=0) AS unresolved_locality,
   count(*) FILTER(WHERE id_data IS NULL) AS missing_date_dimension,
   count(*) FILTER(WHERE id_organizador=0) AS unresolved_organizer,
   count(*) FILTER(WHERE id_cronometrador=0) AS unresolved_timer
 FROM {fact}
), meses AS (
 SELECT date_trunc('month',data_evento)::date AS month,count(*) AS rows
 FROM {fact} GROUP BY 1
), periodos AS (
 SELECT p.ano,p.fim,count(*) AS cadastradas,
   count(*) FILTER(WHERE registros_coletados>0) AS com_coleta,
   count(*) FILTER(WHERE concluintes>0) AS com_concluintes,
   sum(coalesce(concluintes,0)) AS participacoes, max(data_final) FILTER(WHERE concluintes>0) AS ultima_prova
 FROM (SELECT DISTINCT * FROM (VALUES (2025,DATE '{previous}'),(2025,DATE '2025-12-31'),
       (2026,DATE '{cutoff}')) v(ano,fim)) p
 JOIN {cal} e ON e.ano=p.ano AND e.data_final<=p.fim
 GROUP BY p.ano,p.fim
)
SELECT transaction_timestamp(),txid_current_snapshot()::text,
 'd9907382d2de1c9d396d4edb0d23c907c89aa0e74bca62cfa6783c99b34c6a08',
 (SELECT jsonb_object_agg(name,expected) FROM _bqc_contract WHERE kind='function'),
 (SELECT jsonb_object_agg(name,expected) FROM _bqc_contract WHERE kind='view'),
 (SELECT jsonb_agg(to_jsonb(m) ORDER BY m.month) FROM meses m),
 to_jsonb(q)||jsonb_build_object('eligible',(SELECT sum(concluintes) FROM {cal} WHERE ano=2026 AND na_janela)),
 'ready_for_review',DATE '{cutoff}',
 (SELECT jsonb_agg(to_jsonb(p) ORDER BY p.ano,p.fim) FROM periodos p),clock_timestamp()
FROM medidas q;

COMMENT ON TABLE {fact} IS 'Carga interna 2026, data_final até {cutoff} inclusive. IDs próprios da versão. Conciliar por id_resultado.';
COMMENT ON TABLE {cal} IS 'Calendário BR integral observado. Para comparar, filtrar na_janela em ambos os anos. Contagens e vínculos no mesmo snapshot da fato.';
COMMENT ON TABLE {audit} IS 'Recibo interno. source_script_sha256 identifica o original do DBA. Corte por data_final. Horário de execução registrado em loaded_at.';
REVOKE ALL ON {protected} FROM PUBLIC;
GRANT SELECT ON {protected} TO estudo_reader;
COMMIT;

-- Recibo agregado do lote confirmado. O status ready_for_review indica
-- controles aprovados no banco. A revisão editorial e a publicação são separadas.
SELECT loaded_at,checked_at,cutoff,status,periodos,monthly_rows,quality,snapshot_id
FROM {audit};
"""


def main():
    import revisao
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--prepare-review', action='store_true', help='Imprime a proposta de SELECT a revisar na célula 481.')
    ap.add_argument('--triage-run', required=True, type=int, help='Nova execução da triagem 480.')
    ap.add_argument('--rows', required=True, type=int, help='Linhas da nova triagem.')
    ap.add_argument('--version', type=date.fromisoformat, help='Data da versão da carga.')
    ap.add_argument('--cutoff', type=date.fromisoformat, help='Última data de prova.')
    ap.add_argument('--revision', type=int, help='Versão atualizada da célula 481.')
    ap.add_argument('--run', type=int, help='Nova execução da célula 481.')
    ap.add_argument('--digest', help='md5(r.result::text) da nova execução de decisões.')
    ap.add_argument('--pairs', type=int, help='Pares aprovados, incluindo as reservas inativas.')
    ap.add_argument('--total', type=int, help='Conclusões brutas nas reservas.')
    args = vars(ap.parse_args())
    preview = args.pop('prepare_review')
    try:
        if preview:
            if any(v is not None for k,v in args.items() if k not in ('triage_run','rows')):
                ap.error('Combine --prepare-review apenas com --triage-run e --rows.')
            print(revisao.prepare_review(args['triage_run'], args['rows']))
            return
        missing = ['--'+k for k,v in args.items() if v is None]
        if missing:
            ap.error('Faltam os dados do novo corte e da revisão da célula 481. Informe ' + ', '.join(missing))
        version = args.pop('version')
        script = build(version, **args)
    except ValueError as error:
        ap.error(str(error))
    path = SQL / f'{version}_preparar_estudo_anual.sql'
    with path.open('x') as out:
        out.write(script)
    print(path, hashlib.sha256(script.encode()).hexdigest())


if __name__ == '__main__':
    main()

"""Integração local. PostgreSQL single-user descartável, sem rede, sem conexão ao banco do Business."""
from pathlib import Path
from datetime import date
import re
import signal
import tempfile

import build
import revisao
import test_load as pg


def freeze(cell, run, sql):
    return f"""
INSERT INTO estudo.notebook_cells VALUES
 ({cell},1,false,convert_from(decode('{sql.encode().hex()}','hex'),'UTF8'),70,'code','sql');
WITH resultado AS ({sql}
)
INSERT INTO estudo.notebook_runs
SELECT {run},{cell},1,true,'ok',false,c.content,encode(sha256(convert_to(c.content,'UTF8')),'hex'),
 (SELECT count(*) FROM resultado),
 (SELECT jsonb_build_object('rows',jsonb_agg(row_to_json(x))) FROM resultado x)
FROM estudo.notebook_cells c WHERE c.id={cell};
"""


def fixtures():
    # Mesmas chaves de cadastro das escolhas. Todos os dados pessoais e resultados são fictícios.
    review = revisao.REVIEW.read_text().strip()
    chosen = re.findall(r"^ \((\d+),(\d+),(\d+),'", review, re.M)
    assert len(chosen) == 18
    rows = ','.join('(' + ','.join(x) + ')' for x in chosen)
    return f"""
ALTER TABLE estudo.notebook_cells ADD COLUMN notebook_id int, ADD COLUMN cell_type text, ADD COLUMN lang text;
CREATE TABLE estudo.notebook_runs(id bigint PRIMARY KEY, cell_id bigint,cell_version int,frozen bool,status text,
 truncated bool,sql_text text,sql_sha256 text,row_count int,result jsonb);
CREATE TABLE estudo.notebooks(notebook_id int,caderno_id int,source_key text,archived bool);
INSERT INTO estudo.notebooks VALUES(70,6,'bqc-manutencao-2026',false);
ALTER TABLE public.tb_evento_corridas ADD COLUMN id_localidade int, ADD COLUMN status_evento int, ADD COLUMN info_duplicado text;
CREATE TABLE public.tb_resultados_vinculo(id_resultado int);
CREATE TABLE public.tb_agregadores_eventos(id_evento int);
CREATE TABLE public.tb_cidades(id_localidade int,nome_cidade text,uf text,cod_cidade int);
CREATE TABLE public.tb_evento_duplicidade_descartes(id_evento_a int,id_evento_b int);
CREATE TABLE simula AS
WITH pares(a,b,localidade) AS (
 VALUES {rows}
 UNION ALL SELECT 100000+2*i,100001+2*i,10000+i FROM generate_series(1,31) g(i)
)
SELECT a,b,localidade,row_number() OVER (ORDER BY a) AS grupo FROM pares;
INSERT INTO public.tb_cidades SELECT localidade,'Teste','RS',localidade FROM simula;
INSERT INTO public.tb_evento_corridas
 (id_evento,nome_evento,data_inicial,data_final,pais,cidade,estado,tipo_corrida,ativo,resultado_completo,id_localidade)
SELECT id,'Prova '||id,DATE '2026-10-01'+grupo::int,DATE '2026-10-01'+grupo::int,'BR','Teste','RS','rua',true,true,localidade
 FROM simula CROSS JOIN LATERAL (VALUES(a),(b)) v(id);
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso,
 origem_resultado,num_peito,nome,tempo_total)
SELECT id*10000+i,id,true,true,0,'F',10,'oficial',19*i,'Nome '||i,time '01:00'+grupo*interval '1 second'
FROM simula CROSS JOIN LATERAL (VALUES(a),(b)) v(id)
 CROSS JOIN LATERAL generate_series(1,CASE WHEN a>=100000 THEN 10 WHEN b=48041 THEN 1138
                                     WHEN a=38904 THEN 766 ELSE 765 END) g(i);
-- Ativos, inativos e status ausente nos dois anos. A reserva 48041 já sai como inativa.
UPDATE public.tb_evento_corridas SET ativo=CASE WHEN id_evento IN (25,27,48041) THEN false
                                              WHEN id_evento IN (26,30) THEN NULL ELSE true END;
INSERT INTO public.tb_evento_corridas(id_evento,pais,data_inicial,data_final,ativo) VALUES
 (35,'BR','2026-12-12','2026-12-12',NULL);
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso)
 VALUES (35,35,true,true,0,'F',10);
ANALYZE public.tb_evento_corridas;
ANALYZE public.tb_resultados;
""" + freeze(480, 386, revisao.TRIAGE.read_text().strip()) + freeze(9001, 9002, review)


def adapt(sql):
    # Como em test_load.py, as definições dos classificadores e views só existem no banco sintético.
    for kind, definition in [('view', r'pg_get_viewdef(to_regclass(\1),true)'),
                             ('function', r'pg_get_functiondef(to_regprocedure(\1))')]:
        sql, n = re.subn(r"\('" + kind + r"', ('[^']+'), '[0-9a-f]+'\)",
                         "('" + kind + r"', \1, md5(" + definition + "))", sql)
        assert n == 4
    return sql.replace('IF current_date < DATE', "IF DATE '2027-01-02' < DATE")


VERIFY = """
DO $check$
DECLARE recibo jsonb; cortes jsonb;
BEGIN
 SELECT quality->'duplicidades',quality->'conciliacao' INTO STRICT recibo,cortes
 FROM estudo.fat_perfil_br_2026_20261216_r2_audit;
 IF jsonb_array_length(recibo->'mapa') IS DISTINCT FROM 18
   OR (recibo->>'conclusoes_reservas')::int IS DISTINCT FROM 14144 OR (recibo->>'pendentes')::int IS DISTINCT FROM 31
   OR (recibo->>'desconto_liquido')::int IS DISTINCT FROM 13006
   OR (recibo->>'reservas_ja_excluidas')::int IS DISTINCT FROM 1
   OR (recibo->>'conclusoes_ja_excluidas')::int IS DISTINCT FROM 1138
   OR (recibo->'mapa' @> '[{"reserva":48041,"reserva_ativa":false,"retirar":1138,"desconto_liquido":0}]') IS NOT TRUE
   OR jsonb_array_length(cortes) IS DISTINCT FROM 3
   OR ((cortes->0) @> '{"ano":2025,"fim":"2025-12-16","provas_brutas":13,"provas_finais":12,"conclusoes_finais":12}') IS NOT TRUE
   OR ((cortes->1) @> '{"ano":2025,"fim":"2025-12-31","provas_brutas":14,"provas_finais":12,"conclusoes_finais":12,
         "provas_inativas":1,"provas_ativo_nulo":1,"conclusoes_inativas":1,"conclusoes_ativo_nulo":1,"desconto_liquido":0}') IS NOT TRUE
   OR ((cortes->2) @> '{"ano":2026,"fim":"2026-12-16","provas_brutas":113,"provas_finais":92,"conclusoes_finais":14776,
         "conclusoes_brutas":28923,"conclusoes_ativas":27782,"provas_inativas":2,"provas_ativo_nulo":2,"conclusoes_inativas":1140,
         "conclusoes_ativo_nulo":1,"desconto_liquido":13006,"reservas":18,"reservas_ativas":17,
         "conclusoes_ja_excluidas":1138,"reservas_ja_excluidas":1}') IS NOT TRUE
   OR recibo->>'md5_resultado' IS DISTINCT FROM (SELECT md5(result::text) FROM estudo.notebook_runs WHERE id=9002)
   OR (SELECT count(*) FROM estudo.fat_perfil_br_2026_20261216)<>28923
   OR (SELECT count(*) FROM estudo.fat_perfil_br_2026_20261216_r2)<>14776
   OR (SELECT count(*) FROM estudo.vw_resultados_2026_20261216_r2)<>14776
   OR (SELECT count(*) FROM public.tb_resultados WHERE id_evento>=1000)<>28908
   OR EXISTS(SELECT 1 FROM estudo.fat_perfil_br_2026_20261216_r2 f JOIN simula s ON f.id_evento=s.b AND s.a<100000)
   OR EXISTS(SELECT 1 FROM estudo.edicoes_2025_2026_20261216_r2 e JOIN simula s ON e.id_evento=s.b AND s.a<100000)
   OR (SELECT count(*) FROM estudo.edicoes_2025_2026_20261216_r2 WHERE id_evento>=100000)<>62
   OR (SELECT count(*) FROM estudo.edicoes_2025_2026_20261216 WHERE id_evento>=1000)<>98
   OR EXISTS (SELECT * FROM estudo.edicoes_2025_2026_20261216 WHERE ano=2025 AND ativo IS TRUE EXCEPT ALL
              SELECT * FROM estudo.edicoes_2025_2026_20261216_r2 WHERE ano=2025)
   OR EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20261216_r2 WHERE ativo IS NOT TRUE)
   OR (SELECT count(*) FROM estudo.edicoes_2025_2026_20261216 WHERE ano=2025)<>14
   OR (SELECT count(*) FROM estudo.edicoes_2025_2026_20261216_r2 WHERE ano=2025)<>12
   OR (SELECT count(*) FROM estudo.vw_resultados_comparativo_2025_2026_20261216 WHERE id_evento IN (25,26))<>2
   OR EXISTS (SELECT * FROM estudo.vw_resultados_comparativo_2025_2026_20261216 WHERE id_evento<=12
              EXCEPT ALL SELECT * FROM estudo.vw_resultados_comparativo_2025_2026_20261216_r2)
   OR EXISTS (SELECT * FROM estudo.vw_resultados_comparativo_2025_2026_20261216_r2 WHERE id_evento IN (25,26,27,30,35,48041))
   OR EXISTS (SELECT 1 FROM estudo.vw_resultados_2026)
 THEN RAISE EXCEPTION 'Falhou a validação do r2'; END IF;
END;
$check$;
"""


def next_load(single):
    load, end = date(2027, 1, 2), date(2026, 12, 31)
    args = dict(triage_run=9200, rows=50, revision=2, run=9201, digest='a'*32, pairs=18, total=14144)
    for bad in [{}, args | dict(triage_run=386), args | dict(run=393), args | dict(revision=1)]:
        try:
            build.build(load, end, **bad)
        except ValueError:
            continue
        raise AssertionError('Aceitou mapa antigo')
    next_review = revisao.prepare_review(9200, 50)
    assert 'WHERE r.id=9200 ' in next_review and 'r.row_count=50 ' in next_review
    # Simular uma nova coincidência sem decisão no dia 31. A triagem original usa a data do servidor.
    triage = revisao.TRIAGE.read_text().strip()
    freeze_480 = freeze(480, 9200, triage).split('WITH resultado AS ')[1]
    freeze_480 = 'WITH resultado AS ' + freeze_480.replace(
        "least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31')", "DATE '2026-12-31'")
    freeze_481 = freeze(481, 9201, next_review).replace('(481,1,false,','(481,2,false,').replace('9201,481,1,true','9201,481,2,true')
    single("""
INSERT INTO public.tb_evento_corridas(id_evento,pais,data_inicial,data_final,ativo,nome_evento,estado)
 SELECT id,'BR','2026-12-31','2026-12-31',true,'Novo '||id,'RJ' FROM generate_series(500,501) g(id);
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso,num_peito,nome,tempo_total)
 SELECT id*100+i,id,true,true,0,'M',10,19*i,'Atleta '||i,'01:02'
 FROM generate_series(500,501) g(id) CROSS JOIN generate_series(1,10) n(i);
""" + freeze_480 + freeze_481 + """
ALTER TABLE estudo.notebook_runs ADD COLUMN started_at timestamptz, ADD COLUMN frozen_at timestamptz;
UPDATE estudo.notebook_runs SET started_at='2027-01-01 10:00-03',frozen_at='2027-01-01 10:02-03' WHERE id=9200;
UPDATE estudo.notebook_runs SET started_at='2027-01-01 10:03-03',frozen_at='2027-01-01 10:04-03' WHERE id=9201;
""")
    digest = single("SELECT md5(result::text) FROM estudo.notebook_runs WHERE id=9201;")
    args['digest'] = re.search(r'\b[0-9a-f]{32}\b', digest)[0]
    script = build.build(load, end, **args)
    assert 'r.id=386' not in script and '2026-12-16' not in script
    # Mudar só o relógio do teste, mantendo a verificação de datas da carga.
    typed = adapt(script).replace('current_date<DATE', "DATE '2027-01-02'<DATE").replace(
        'd.frozen_at<=transaction_timestamp()', "d.frozen_at<=TIMESTAMPTZ '2027-01-02 10:00-03'")
    single(typed.replace('DO $datas$', "UPDATE estudo.notebook_runs SET started_at='2026-12-31 10:00-03' WHERE id=9200;\nDO $datas$"),
           'Conferir data da carga')
    single(typed.replace('DO $datas$', "UPDATE public.tb_evento_corridas SET nome_evento='Alterado' WHERE id_evento=500;\nDO $datas$"),
           'A triagem mudou')
    single(typed)
    single("""
DO $ano$
DECLARE recibo record;
BEGIN
 SELECT * INTO STRICT recibo FROM estudo.fat_perfil_br_2026_20270102_audit;
 IF jsonb_array_length(recibo.periodos)<>2 OR recibo.cutoff<>DATE '2026-12-31'
    OR (recibo.quality->'duplicidades' @> '{"triagem":9200,"execucao":9201,"pendentes":32,"desconto_liquido":13006}') IS NOT TRUE
    OR ((recibo.quality->'conciliacao'->1) @> '{"ano":2026,"conclusoes_finais":14797}') IS NOT TRUE
    OR EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20270102 WHERE ativo IS NOT TRUE OR NOT na_janela)
    OR EXISTS (SELECT 1 FROM estudo.vw_resultados_comparativo_2025_2026_20270102 WHERE id_evento IN (25,26,27,30,35,48041))
    OR (SELECT count(*) FROM estudo.fat_perfil_br_2026_20270102 WHERE id_evento IN (500,501))<>20
 THEN RAISE EXCEPTION 'Falha no fechamento de 31/12'; END IF;
END;
$ano$;
""")
    print('OK. Corte de 31/12 validado. Mapas antigos, precoce ou divergente recusados.')



def test():
    pg.static()
    actual = revisao.render(cell=481, run=393, digest='f92be1b5229ec7c357455bdedbf3bd34', pairs=18, total=14144)
    assert revisao.sha256(actual.encode()).hexdigest() == 'a5733a6dc03f739615c21f94e182c79aa054e4d7c08213e003ea8b85d24be510'
    args = dict(cell=9001, run=9002, digest='a'*32, pairs=18, total=14144)
    for mismatch in [dict(cell=0), dict(run=386), dict(pairs=50), dict(digest='not-a-hash'), dict(total=-2)]:
        try:
            revisao.render(**(args | mismatch))
        except ValueError:
            continue
        raise AssertionError(mismatch)
    for sig in [signal.SIGTERM,signal.SIGINT,signal.SIGHUP]:
        signal.signal(sig,pg.handler)
    with tempfile.TemporaryDirectory(prefix='bqc-r2-single-',dir=build.WORK) as tmp:
        db = Path(tmp)/'db'
        env = dict(PATH='/opt/homebrew/bin:/usr/bin:/bin',LANG='C',LC_ALL='C',HOME=tmp,TZ='America/Sao_Paulo')
        pg.run([str(pg.BIN/'initdb'),'-D',str(db),'--no-sync','--encoding=UTF8','--locale=C','--auth-local=trust','--auth-host=reject'],env)
        def single(data, expected=None):
            data = re.sub(r'\n\n+', r'\n', data.strip()) + '\n\n'
            data = data.replace('\nCOMMIT;\n','\nCOMMIT;\n\n')
            log = pg.run([str(pg.BIN/'postgres'),'--single','-D',str(db),'-j','-c','listen_addresses=','-c','enable_nestloop=off','-c','jit=off',
                          '-c','log_min_error_statement=panic','postgres'],env,data)
            err = re.search('ERROR:|FATAL:',log)
            if expected:
                assert err and expected in log[err.start():err.start()+500],log[:1600]
            elif err:
                raise RuntimeError(log[err.start():err.start()+1200])
            return log
        single(pg.synthetic() + fixtures())
        digest = single("SELECT md5(result::text) FROM estudo.notebook_runs WHERE id=9002;")
        found = re.findall(r'\b[0-9a-f]{32}\b', digest)
        assert len(found)==1,digest[:700]
        args['digest'] = found[0]
        script = revisao.render(**args)
        assert script.count('\nCOMMIT;')==script.count('BEGIN ISOLATION LEVEL REPEATABLE READ;')==1
        created = re.findall(r'^CREATE (?:TABLE|VIEW) (\S+)',script,re.M)
        assert len(created)==6 and all(t.startswith('estudo.') and '_20261216_r2' in t for t in created)
        assert not re.search(r'^\s*(?:ALTER|UPDATE|TRUNCATE|DELETE|DROP|CREATE OR REPLACE|INSERT INTO public)\b',script,re.M|re.I)
        single(adapt(pg.SQL))
        typed = adapt(script)
        for mismatch in [dict(digest='b'*32),dict(version=2),dict(run=9003)]:
            single(adapt(revisao.render(**(args | mismatch))), 'Conferir a triagem')
        for mismatch in [dict(total=14145),dict(pairs=17)]:
            single(adapt(revisao.render(**(args | mismatch))), 'Duplicidades fora do corte')
        for mutation in ["UPDATE estudo.notebook_runs SET frozen=false WHERE id=9002;",
                         "UPDATE estudo.notebook_runs SET truncated=true WHERE id=386;",
                         "UPDATE estudo.notebook_cells SET content='SELECT 1' WHERE id=9001;"]:
            single(typed.replace('DO $origem_r2$',mutation+'\nDO $origem_r2$'), 'Conferir a triagem')
        for mutation in ["UPDATE public.tb_evento_corridas SET data_final='2025-11-22' WHERE id_evento=38904;",
                         "UPDATE public.tb_resultados SET nome='Outro' WHERE id_resultado=403390001;",
                         "UPDATE public.tb_resultados SET nome='Outro' WHERE id_resultado=480410001;",
                         "UPDATE public.tb_evento_corridas SET ativo=NULL WHERE id_evento=38983;",
                         "INSERT INTO public.tb_agregadores_eventos VALUES(40339);"]:
            single(typed.replace('DO $origem_r2$',mutation+'\nDO $origem_r2$'), 'As decisões mudaram')
        single(typed.replace('coalesce(sum(d.retirar),0)', 'coalesce(sum(d.retirar)+1,0)'), 'Mês vazio')
        single(typed.replace('d.reserva_ativa IS TRUE AND date_trunc', 'date_trunc'), 'Mês vazio')
        single(typed)
        single(VERIFY)
        single(typed, 'Versão já existente')
        single(VERIFY)
        next_load(single)
        single(VERIFY)
        assert not (db/'postmaster.pid').exists()
    assert not Path(tmp).exists()
    print('OK. Apenas ativos em 2025/26 no r2. 18 reservas, 14.144 brutas, 1.138 já inativas, 13.006 líquidas. Carga anterior preservada. Ambiente removido.')


if __name__ == '__main__':
    test()

"""Offline fixture in PostgreSQL single-user mode. No server, network or real data."""
from datetime import date, datetime
import json, re, signal, subprocess, tempfile, hashlib
from pathlib import Path
import build

K = build.WORK.parent/'refresh-completo-20261109'/'dba-load-review'/'current-metadata.json'
M = json.loads(K.read_text())
BIN = Path('/opt/homebrew/opt/postgresql@16/bin')
SQL = build.build(date(2026,12,16),date(2026,12,16))
OUT = build.SQL/'2026-12-16_preparar_estudo_anual.sql'


def schema(table, fieldnames=None):
    return ','.join(f"{item['name']} {item['type']}" for item in M['columns'] if item['table']==table and (fieldnames is None or item['name'] in fieldnames))


def synthetic():
    dims = {
        'data': 'id_data data_referencia ano mes mes_extenso dia dia_do_ano dia_da_semana semana_calendario data_formatada trimestre trimestre_ano mes_ano ano_semana_calendario tipo_dia_semana feriado_nacional calendario_inicio_semana calendario_final_semana',
        'localidade': 'id_localidade nome_pais regiao estado nome_estado nome_cidade capital id_paises_iso3166',
        'geracoes': 'id_geracao nome_geracao',
        'faixas': 'id_faixa nome_faixa',
        'cbat_categorias': 'id_cbat_categoria nome_cbat_categoria',
        'organizacao_2026': 'id_organizacao agrupamento nome_padrao nome_original',
        'cronometragem': 'id_cronometragem nome_cronometragem'
    }
    decl = ''.join(f"CREATE TABLE public.tbbi_dim_{name}({schema('vwbi_perfil_br_2026',cols.split())});\n" for name,cols in dims.items())
    return f"""
CREATE ROLE estudo_reader NOLOGIN;
CREATE SCHEMA estudo;
GRANT USAGE ON SCHEMA estudo TO estudo_reader;
CREATE TABLE estudo.notebook_cells(id bigint,version int,archived bool,content text);
INSERT INTO estudo.notebook_cells VALUES (458,1,false,convert_from(decode('{build.BASE.read_bytes().hex()}','hex'),'UTF8'));
CREATE TABLE public.tb_resultados({schema('vw_resultados_2026')},PRIMARY KEY(id_resultado));
CREATE TABLE public.tb_evento_corridas(id_evento int primary key,nome_evento text,data_inicial date,data_final date,pais text,cidade text,estado text,tipo_corrida text,id_agrega_evento int,resultado_completo bool,ativo bool,ranking text,cod_cidade int,organizador text,homologado boolean);
CREATE TABLE public.tb_resultados_processa(id_evento int,erro_execucao bool);
CREATE TABLE public.tb_agrega_eventos(id_agrega_evento int,tipo_agregacao text);
CREATE TABLE public.tb_evento_corridas_fornecedores(id_evento int,id_fornecedor int,id_fornecedor_tipo int);
CREATE TABLE public.tb_usuarios(id int,strava_id integer);
{decl}
CREATE FUNCTION public.get_id_categoria_cbat(int4range) RETURNS integer LANGUAGE sql AS 'SELECT 1';
CREATE FUNCTION public.get_id_dim_faixa(numeric,time) RETURNS integer LANGUAGE sql AS 'SELECT 2';
CREATE FUNCTION public.get_id_geracao(int4range,int) RETURNS integer LANGUAGE sql AS 'SELECT 3';
CREATE FUNCTION public.get_id_geracao(int4range,int,date,date) RETURNS integer LANGUAGE sql AS 'SELECT 4';
CREATE TABLE public.tbbi_fat_perfil_br_2026({schema('tbbi_fat_perfil_br_2026').replace('sexo varchar','sexo varchar(1)')});
CREATE VIEW public.vwbi_fat_perfil_br_2026 AS {M['views']['vwbi_fat_perfil_br_2026']}
CREATE VIEW estudo.vwbi_perfil_br_2026 AS {M['views']['estudo.vwbi_perfil_br_2026']}
CREATE VIEW estudo.vw_resultados_2026 AS {M['views']['estudo.vw_resultados_2026']}
CREATE VIEW estudo.vw_resultados_comparativo_2025_2026 AS {M['views']['estudo.vw_resultados_comparativo_2025_2026']}
INSERT INTO public.tb_agrega_eventos VALUES (9,'edicao');
INSERT INTO public.tb_evento_corridas(id_evento,data_inicial,data_final,pais,nome_evento,cidade,estado,tipo_corrida,id_agrega_evento)
SELECT row_number() over(order by d),d,d,'BR','Evento','C','SP','rua',9 FROM generate_series(date '2025-01-01',date '2026-12-01',interval '1 month') g(d);
INSERT INTO public.tb_evento_corridas(id_evento,data_inicial,data_final,pais) VALUES
 (25,'2025-12-16','2025-12-16','BR'),(26,'2025-12-31','2025-12-31','BR'),(27,'2026-12-16','2026-12-16','BR'),
 (28,'2026-12-16','2026-12-17','BR'),(29,'2026-12-01','2026-12-01','PT'),(30,'2026-12-01','2026-12-01','BR');
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso,origem_resultado)
SELECT id_evento,id_evento,true,true,0,'F',10,'oficial' FROM public.tb_evento_corridas WHERE id_evento<>30;
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,tempo_total)
VALUES (31,27,true,true,0,'00:00'),(32,27,true,false,0,NULL),(33,30,false,true,0,NULL),(34,27,true,true,1,NULL);
"""


def static():
    assert SQL==OUT.read_text()
    assert '2026-10-01' not in SQL and '2026-09-30' not in SQL
    assert SQL.count('BEGIN ISOLATION LEVEL REPEATABLE READ;')==SQL.count('\nCOMMIT;')==1
    assert len(re.findall('^CREATE (?:TABLE|VIEW) estudo\\.',SQL,re.M))==6
    assert len(re.findall('^GRANT ',SQL,re.M))==1 and 'TO estudo_reader;' in SQL
    assert not re.search('^\\s*(?:ALTER|UPDATE|TRUNCATE|DELETE|DROP|CREATE OR REPLACE|INSERT INTO public)\\b',SQL,re.M|re.I)
    assert len(re.findall('LEFT JOIN public.tbbi_dim_',SQL))==7
    assert 'get_id_geracao(r.idade_range,extract(year FROM r.data_final)::integer,\n                      r.data_nascimento,r.data_final)' in SQL
    for v in build.CURRENT_VIEWS.values(): assert v in SQL
    print('Static checks passed. sha256',hashlib.sha256(SQL.encode()).hexdigest())


def run(cmd,env,data=None):
    p = subprocess.Popen(cmd,env=env,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    print('started',cmd[0],p.pid,datetime.now().isoformat(),flush=True)
    try:
        out = p.communicate(input=data,timeout=25)[0]
        assert p.returncode==0,out[-2000:]
        return out
    finally:
        if p.poll() is None:
            p.terminate()
            p.wait(timeout=10)
        print('reaped',p.pid,p.returncode,flush=True)


def handler(*args):
    raise KeyboardInterrupt()


def test():
    static()
    for sig in [signal.SIGTERM,signal.SIGINT,signal.SIGHUP]: signal.signal(sig,handler)
    with tempfile.TemporaryDirectory(prefix='bqc-annual-single-',dir=build.WORK) as tmp:
        db=Path(tmp)/'db'
        env=dict(PATH='/opt/homebrew/bin:/usr/bin:/bin',LANG='C',LC_ALL='C',HOME=tmp,TZ='America/Sao_Paulo')
        run([str(BIN/'initdb'),'-D',str(db),'--no-sync','--encoding=UTF8','--locale=C','--auth-local=trust','--auth-host=reject'],env)
        def single(data,expected=None):
            data=re.sub(r'\n\n+',r'\n',data)+'\n\n'
            data=data.replace('\nCOMMIT;\n','\nCOMMIT;\n\n')
            log=run([str(BIN/'postgres'),'--single','-D',str(db),'-j','-c','listen_addresses=','-c','log_min_error_statement=panic','postgres'],env,data)
            if expected:
                assert expected in log,log[-1800:]
            elif 'ERROR:' in log or 'FATAL:' in log:
                idx=log.find('ERROR:')
                print(log[idx-100:idx+1050] if idx>100 else log[:2100])
                raise ValueError('single-user error')
            return log
        single(synthetic())
        def adapt(query):
            # Substitute expected hashes only on these local fixtures, whose objects differ.
            query=re.sub(r"\('function', '([^']+)', '[0-9a-f]+'\)", r"('function', '\1', md5(pg_get_functiondef(to_regprocedure('\1'))))", query)
            query=re.sub(r"\('view', '([^']+)', '[0-9a-f]+'\)", r"('view', '\1', md5(pg_get_viewdef(to_regclass('\1'),true)))", query)
            query=query.replace('IF current_date < DATE', "IF DATE '2027-01-02' < DATE")
            return query
        single(SQL, 'Revisar objeto ausente ou alterado')
        verify="""
DO $verify$
DECLARE a record;
BEGIN
 SELECT * INTO STRICT a FROM estudo.fat_perfil_br_2026_20261216_audit;
 IF a.status<>'ready_for_review' OR a.cutoff<>DATE '2026-12-16' OR (a.quality->>'fact')::integer<>14
 OR (a.quality->>'null_sex')::integer<>1 OR (a.quality->>'zero_time')::integer<>1
 OR jsonb_array_length(a.monthly_rows)<>12 OR jsonb_array_length(a.periodos)<>3
 OR (a.periodos#>>'{0,participacoes}')::integer<>13 OR (a.periodos#>>'{1,participacoes}')::integer<>14
 OR (a.periodos#>>'{2,participacoes}')::integer<>14 OR (a.periodos#>>'{2,com_coleta}')::integer<>14
 OR (a.periodos#>>'{2,com_concluintes}')::integer<>13
 OR NOT EXISTS(SELECT 1 FROM estudo.edicoes_2025_2026_20261216 WHERE id_evento=28 AND NOT na_janela AND registros_coletados IS NULL)
 OR NOT EXISTS(SELECT 1 FROM estudo.edicoes_2025_2026_20261216 WHERE id_evento=26 AND NOT na_janela AND concluintes=1)
 OR EXISTS(SELECT 1 FROM estudo.fat_perfil_br_2026_20261216 WHERE id_geracao<>4 OR id_localidade<>0)
 OR EXISTS(SELECT 1 FROM estudo.vw_resultados_2026)
 OR NOT has_table_privilege('estudo_reader','estudo.edicoes_2025_2026_20261216','SELECT')
 OR has_table_privilege('estudo_reader','estudo.edicoes_2025_2026_20261216','INSERT')
 THEN RAISE EXCEPTION 'Audit mismatch %',a; END IF;
END;
$verify$;
"""
        typed=adapt(SQL)
        single(typed.replace("WHERE e.pais='BR' AND e.data_final>=DATE '2026-01-01'","WHERE e.data_final<>DATE '2026-12-16' AND e.pais='BR' AND e.data_final>=DATE '2026-01-01'"),'Concluintes por edição não conferem')
        single(typed)
        single(verify)
        single(typed, 'Versão já existente')
        single(verify)
        # Test only the archived template. The active annual workflow is covered by test_revisao.py.
        annual=adapt(build._template(date(2027,1,2),date(2026,12,31)))
        single(annual)
        single("""DO $verify$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM estudo.fat_perfil_br_2026_20270102_audit WHERE
   jsonb_array_length(periodos)=2 AND (periodos#>>'{0,participacoes}')::int=14 AND (periodos#>>'{1,participacoes}')::int=15)
 THEN RAISE EXCEPTION 'Annual check failed'; END IF;
END;
$verify$;
""")
        assert not (db/'postmaster.pid').exists()
    assert not Path(tmp).exists()
    print('PG16 offline fixtures passed. Temporary directory removed; no running sessions.')


if __name__=='__main__':
    test()

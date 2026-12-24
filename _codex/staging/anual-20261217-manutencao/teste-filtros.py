from filtros import *
import testar,signal,tempfile
pg=testar.pg
for sig in [signal.SIGTERM,signal.SIGINT,signal.SIGHUP]:signal.signal(sig,pg.handler)
with tempfile.TemporaryDirectory(prefix='bqc-20261217-idade-',dir='/private/tmp') as tmp:
 db=Path(tmp)/'db'
 env=dict(PATH='/opt/homebrew/bin:/usr/bin:/bin',LANG='C',LC_ALL='C',HOME=tmp,TZ='America/Sao_Paulo')
 pg.run([str(pg.BIN/'initdb'),'-D',str(db),'--no-sync','--encoding=UTF8','--locale=C','--auth-local=trust','--auth-host=reject'],env)
 def single(data):
  log=pg.run([str(pg.BIN/'postgres'),'--single','-D',str(db),'-j','-c','listen_addresses=','-c','log_min_error_statement=panic','postgres'],env,data.strip()+'\n\n')
  err=re.search('ERROR:|FATAL:',log)
  if err:raise RuntimeError(log[err.start():err.start()+400])
 single("""
 CREATE SCHEMA estudo;
 CREATE TABLE estudo.notebook_cells(id int,version int,archived boolean,content text);
 CREATE TABLE estudo.notebook_runs(id int,cell_id int,cell_version int,result jsonb,sql_text text,frozen boolean,truncated boolean,status text,row_count int);
 CREATE TABLE estudo.edicoes_2025_2026_20261217(id_evento int,na_janela boolean,ano int,ativo boolean,data_final date,estado text,concluintes int,feminino int,registros_coletados int,nome_evento text,cidade text,cod_cidade int);
 CREATE TABLE estudo.fat_perfil_br_2026_20261217(id_evento int,id_resultado int,data_evento date,sexo text,id_localidade int,tempo_total time,idade_range int4range);
 CREATE TABLE public.tb_resultados(id_resultado int,data_nascimento date);
 CREATE TABLE estudo.fat_perfil_br_2026_20261217_audit(status text,cutoff date,quality jsonb);
 INSERT INTO estudo.fat_perfil_br_2026_20261217_audit VALUES('ready_for_review','2026-12-16','{"duplicidades":{"execucao":495},"eligible":6859404}');
 INSERT INTO estudo.notebook_cells VALUES(519,1,false,'fonte');
 INSERT INTO estudo.notebook_runs VALUES (502,519,1,'"""+json.dumps(dict(rows=read('checagem-pr')['pares']))+"""','fonte',true,false,'ok',3);
 INSERT INTO estudo.edicoes_2025_2026_20261217 SELECT id,true,2026,true,DATE '2026-08-01','PR',n,f,n FROM (VALUES
 (43452,438,242),(48389,438,242),(44174,300,179),(50140,300,179),(38726,235,126),(50138,235,126)) v(id,n,f);
 INSERT INTO estudo.fat_perfil_br_2026_20261217 SELECT id_evento,id_evento*10000+n,data_final,CASE WHEN n<=feminino THEN 'F' ELSE 'M' END,0,time '00:19',int4range(30,40) FROM estudo.edicoes_2025_2026_20261217 CROSS JOIN LATERAL generate_series(1,concluintes)g(n);
 """)
 for i,cond in [(464,'count(*)=1 AND sum(participacoes)=973 AND sum(femininas)=547'),(465,'count(*)=1 AND sum(provas)=3 AND sum(participacoes)=973 AND sum(divergencias)=0'),(467,'count(*)=3 AND sum(concluintes)=973'),(479,"count(*)=42 AND max(denominador)=973 AND sum(contagem) FILTER (WHERE serie='idades_geral')=973")]:
  sql=adaptar(orig[i]);assert sql==(P/f'pos-carga-{i}.sql').read_text().strip()
  single(f"DO $$ BEGIN IF (SELECT {cond} FROM ({sql}) t) IS NOT TRUE THEN RAISE EXCEPTION 'Falha em {i}'; END IF; END $$;")
 single('UPDATE estudo.edicoes_2025_2026_20261217 SET feminino=0 WHERE id_evento=50140;')
 single("DO $$ BEGIN IF EXISTS (SELECT 1 FROM ("+adaptar(orig[464])+") t) THEN RAISE EXCEPTION 'A revisão mudou'; END IF; END $$;")
assert not Path(tmp).exists()
print('4 leituras conferidas. A alteração de uma cópia invalida o mapa. Diretório temporário encerrado e removido.')

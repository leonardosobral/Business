from gerar import *
import re,signal,tempfile
import test_revisao as r2
pg=r2.pg
def fixtures():
 # O conjunto legado já simula as 49 duplas originais. A data fica limitada ao corte.
 s=pg.synthetic()+r2.fixtures()
 s=s[:s.index("INSERT INTO estudo.notebook_cells VALUES\n (480,")]
 s+="""
ALTER TABLE public.tb_evento_corridas ADD COLUMN url_resultado text;
CREATE OR REPLACE FUNCTION public.get_id_categoria_cbat(int4range) RETURNS integer LANGUAGE sql AS 'SELECT CASE WHEN $1 IS NULL THEN 0 ELSE 1 END';
CREATE OR REPLACE FUNCTION public.get_id_geracao(int4range,int,date,date) RETURNS integer LANGUAGE sql AS 'SELECT CASE WHEN $1 IS NULL THEN 0 ELSE 4 END';
CREATE FUNCTION public.extrair_faixa_etaria(text) RETURNS text LANGUAGE sql AS 'SELECT CASE WHEN $1 IN (''M0015'',''F0015'') THEN ''[0,16)'' ELSE ''[35,40)'' END';
INSERT INTO estudo.notebooks VALUES(69,6,'controles',false);
INSERT INTO estudo.notebook_cells VALUES (484,1,false,'r2',63,'code','sql');
INSERT INTO public.tb_cidades VALUES (3637,'Santos','SP',3548500),(3128,'Araraquara','SP',3503208);
INSERT INTO public.tb_evento_corridas(id_evento,nome_evento,pais,estado,cidade,id_localidade,data_final,data_inicial,ativo,resultado_completo,url_resultado)
SELECT i,'Prova '||i,'BR','SP',cidade,loc,d,d,true,true,site FROM (VALUES
(45955,'Santos',3637,DATE '2026-09-06','https://www.apuracaodetempos.com.br/Resultados/1corridadapadroeira/Resultados.html'),
(47353,'Santos',3637,DATE '2026-09-06','http://www.apuracaodetempos.com.br/Resultados/1corridadapadroeira/Resultados.html'),
(49526,'Araraquara',3128,DATE '2026-11-28',''),
(59171,'Araraquara',3128,DATE '2026-11-28','https://resultado.chiptiming.com.br/resultados/2026/desafiofit2026'),
(37644,'Caem',4,DATE '2026-02-08',''),(33084,'SP',1,DATE '2025-11-20',''))v(i,cidade,loc,d,site);
UPDATE public.tb_evento_corridas SET organizador='Preservar' WHERE id_evento IN(45955,49526);
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso,origem_resultado,num_peito,nome,tempo_total,nome_categoria,idade_range)
SELECT i*10000+j,i,true,true,0,'M',5,'oficial',19*j,'Teste '||j,'01:00',
CASE WHEN i=49526 THEN 'M099' WHEN i=59171 AND j=1 THEN 'M0015' ELSE 'M3539' END,
CASE WHEN i=49526 THEN NULL WHEN i=59171 AND j=1 THEN int4range(0,15) ELSE int4range(35,40) END
FROM (VALUES (45955,534),(47353,534),(49526,221),(59171,221))e(i,n) CROSS JOIN LATERAL generate_series(1,n) l(j);
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso,num_peito,nome,tempo_total)
SELECT j,33084,true,true,0,'F',5,j,'SP '||j,'00:33' FROM generate_series(32568528,32570086)j;
CREATE TEMP TABLE fontes_teste AS WITH """+cobrir(gerafaixa())+""" SELECT * FROM fontes;
INSERT INTO public.tb_evento_corridas(id_evento,nome_evento,pais,estado,cidade,data_final,data_inicial,ativo,resultado_completo,url_resultado)
SELECT evento,'Prova '||evento,'BR','RJ','Teste',dia,dia,true,true,site FROM fontes_teste;
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso,num_peito,nome,tempo_total,nome_categoria,idade_range)
SELECT evento*10000+j,evento,true,true,0,CASE WHEN j<=homens THEN 'M' ELSE 'F' END,5,j,'Teste '||j,time '00:25',
 CASE WHEN j<=homens THEN 'M0015' ELSE 'F0015' END,int4range(0,15)
 FROM fontes_teste CROSS JOIN LATERAL generate_series(1,homens+mulheres) s(j);
UPDATE public.tb_resultados SET nome_categoria='M0015',idade_range=int4range(0,16) WHERE id_resultado=16;
ANALYZE public.tb_evento_corridas;
ANALYZE public.tb_resultados;
"""
 for c,r,txt in [(480,492,cells()[480]['s']),(511,495,decisao(492,51)),(512,496,gerafaixa()),(513,497,monthly()),(514,498,analise())]:
  z=r2.freeze(c,r,txt).replace("least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31')","DATE '2026-12-16'")
  if c>=513:z=z.replace("70,'code','sql'","69,'code','sql'")
  s+=z
 return s+"""
ALTER TABLE estudo.notebook_runs ADD COLUMN started_at timestamptz, ADD COLUMN frozen_at timestamptz;
UPDATE estudo.notebook_runs SET started_at=timestamptz '2026-12-17 02:00-03'+interval '1 minute'*(id-492),frozen_at=timestamptz '2026-12-17 02:00:10-03'+interval '1 minute'*(id-492);
"""
def test():
 for sig in [signal.SIGTERM,signal.SIGINT,signal.SIGHUP]:signal.signal(sig,pg.handler)
 with tempfile.TemporaryDirectory(prefix='bqc-20261217-idade-',dir='/private/tmp') as tmp:
  db=Path(tmp)/'db'
  env=dict(PATH='/opt/homebrew/bin:/usr/bin:/bin',LANG='C',LC_ALL='C',HOME=tmp,TZ='America/Sao_Paulo')
  pg.run([str(pg.BIN/'initdb'),'-D',str(db),'--no-sync','--encoding=UTF8','--locale=C','--auth-local=trust','--auth-host=reject'],env)
  def single(data,expected=None):
   data=re.sub(r'\n\n+',r'\n',data.strip())+'\n\n'
   data=data.replace('\nCOMMIT;\n','\nCOMMIT;\n\n')
   log=pg.run([str(pg.BIN/'postgres'),'--single','-D',str(db),'-j','-c','listen_addresses=','-c','enable_nestloop=off','-c','jit=off','-c','log_min_error_statement=panic','postgres'],env,data)
   err=re.search('ERROR:|FATAL:',log)
   if expected:
    assert err and expected in log[err.start():err.start()+500],log[err.start():err.start()+630]if err else log[:800]
    print('Recusa esperada',expected,flush=True)
   elif err:raise RuntimeError(log[err.start():err.start()+700])
   return log
  single(fixtures())
  sql=emitir()
  assert sql==OUT.read_text()
  typed=r2.adapt(sql).replace("current_date<DATE","DATE '2026-12-17'<DATE").replace("AND transaction_timestamp()","AND TIMESTAMPTZ '2026-12-18 00:00-03'")
  # A amostra só tem as cinco provas sem idade e um controle juvenil, logo há menos lotes de 50.
  linhas=single('SELECT id::text||chr(58)||row_count::text FROM estudo.notebook_runs ORDER BY id;')
  print('Lotes sintéticos',re.findall(r'49[0-9]:[0-9]+',linhas))
  qtd=int(re.search(r'496:([0-9]+)',linhas)[1])
  typed=typed.replace('(512,496,70,18,',f'(512,496,70,{qtd},')
  typed=typed.replace(cells()[484]['md'],md('r2'))
  typed=typed.replace("'398b990eeb0e031cd9bd73abee2a1c0b'","md5(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure))")
  digests=re.findall(r'\b[0-9a-f]{32}\b',single("SELECT md5(result::text) FROM estudo.notebook_runs ORDER BY id;"))
  assert len(digests)==5
  for k,dig in zip(('triagem','dec-run','idade-run','mes-run','prev-run'),digests):
   assert read(k)['md'] in typed
   typed=typed.replace(read(k)['md'],dig)
  def falha(acao,msg):
   single(typed.replace('DO $origens$',acao+';\nDO $origens$'),msg)
   single("DO $$BEGIN IF to_regclass('estudo.fat_perfil_br_2026_20261217') IS NOT NULL THEN RAISE EXCEPTION 'rollback falhou';END IF;END;$$;")
  falha('UPDATE estudo.notebook_cells SET version=version+1 WHERE id=512','Rever as cinco')
  falha("UPDATE public.tb_resultados SET data_nascimento=DATE '1985-02-01' WHERE id_resultado=405410001",'Fontes de idade alteradas')
  falha("UPDATE public.tb_resultados SET nome_categoria='M099' WHERE id_resultado=591710002",'decisões mudaram')
  falha("UPDATE public.tb_resultados SET id_evento=37644 WHERE id_resultado=32568528",'Lote de São Paulo')
  single(typed)
  single("""DO $v$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM estudo.fat_perfil_br_2026_20261217 WHERE id_resultado=16 AND idade_range=int4range(0,16))
 OR (select count(*) from estudo.fat_perfil_br_2026_20261217 where id_evento in(45955,49526))<>755
 OR (select count(*) from estudo.fat_perfil_br_2026_20261217 where id_evento in(47353,59171))<>0
 OR (select count(*) from public.tb_resultados where id_evento in(47353,59171))<>755
 OR (select count(*) from public.tb_resultados where id_evento=49526 and idade_range is null)<>221
 OR (SELECT (quality->'duplicidades'->>'desconto_liquido')::int FROM estudo.fat_perfil_br_2026_20261217_audit)<>13761
 THEN RAISE EXCEPTION 'Teste de isolamento e preservação';END IF;END;$v$;""")
  single(typed,'Versão já existente')
  print('OK',sha(sql))
 assert not Path(tmp).exists()
if __name__=='__main__':test()

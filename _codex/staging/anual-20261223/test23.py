from pathlib import Path
import os,sys,re,signal,tempfile,hashlib,json
tmp23=Path(__file__).resolve().parent
M=Path('_codex/staging/anual-20261217-manutencao').resolve()
sys.path.insert(0,str(M))
import testar as prior
from testar import pg,r2
def leitura(p):return json.loads((tmp23/(str(p)+'.json')).read_text())
def txt(p):return (tmp23/(str(p)+'.sql')).read_text()
def fixtures():
 s=prior.fixtures().split("INSERT INTO estudo.notebook_cells VALUES\n (480,")[0].replace("generate_series(1,31)","generate_series(1,37)")
 s+="""
INSERT INTO public.tb_evento_corridas (id_evento,pais,ativo,data_final,data_inicial)
VALUES (71000,'BR',true,'2026-12-22','2026-12-22'), (71001,'BR',true,'2026-12-23','2026-12-23'),
       (71002,'BR',true,'2025-12-22','2025-12-22'),(71003,'BR',true,'2025-12-23','2025-12-23');
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso,origem_resultado)
SELECT id_evento,id_evento,true,true,0,'F',10,'oficial' FROM public.tb_evento_corridas WHERE id_evento BETWEEN 71000 AND 71003;
"""
 for i,ref in enumerate((480,511,512,513,514)):
  z=r2.freeze(601+i,801+i,txt('novo'+str(ref)))
  if i>=3:z=z.replace("70,'code','sql'","69,'code','sql'")
  s+=z
 return s+"""
ALTER TABLE estudo.notebook_runs ADD COLUMN started_at timestamptz, ADD COLUMN frozen_at timestamptz;
UPDATE estudo.notebook_runs SET started_at=timestamptz '2026-12-23 02:00-03'+interval '1 minute'*(id-801),frozen_at=timestamptz '2026-12-23 02:00:10-03'+interval '1 minute'*(id-801);
"""
def test():
 for sig in [signal.SIGTERM,signal.SIGINT,signal.SIGHUP]:signal.signal(sig,pg.handler)
 with tempfile.TemporaryDirectory(prefix='pg-teste23-',dir=tmp23) as tmp:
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
  sql=(tmp23.parents[1]/'sql'/'2026-12-23_preparar_estudo_anual.sql').read_text()
  typed=r2.adapt(sql).replace("current_date<DATE","DATE '2026-12-23'<DATE").replace("AND transaction_timestamp()","AND TIMESTAMPTZ '2026-12-24 00:00-03'")
  linhas=single('SELECT id::text||chr(58)||row_count::text FROM estudo.notebook_runs ORDER BY id;')
  print('Lotes sintéticos',re.findall(r'80[0-9]:[0-9]+',linhas))
  qtd=int(re.search(r'803:([0-9]+)',linhas)[1])
  typed=typed.replace('(603,803,70,19,',f'(603,803,70,{qtd},')
  typed=typed.replace(prior.cells()[484]['md'],prior.md('r2'))
  typed=typed.replace("'398b990eeb0e031cd9bd73abee2a1c0b'","md5(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure))")
  digests=re.findall(r'\b[0-9a-f]{32}\b',single("SELECT md5(result::text) FROM estudo.notebook_runs ORDER BY id;"))
  assert len(digests)==5
  for x,dig in zip(leitura('validos'),digests):
   assert x['md'] in typed
   typed=typed.replace(x['md'],dig)
  def falha(acao,msg):
   single(typed.replace('DO $origens$',acao+';\nDO $origens$'),msg)
   single("DO $$BEGIN IF to_regclass('estudo.fat_perfil_br_2026_20261223') IS NOT NULL THEN RAISE EXCEPTION 'rollback falhou';END IF;END;$$;")
  falha('UPDATE estudo.notebook_cells SET version=version+1 WHERE id=603','Rever as cinco')
  falha("UPDATE public.tb_resultados SET data_nascimento=DATE '1985-02-01' WHERE id_resultado=405410001",'Fontes de idade alteradas')
  falha("UPDATE public.tb_resultados SET nome_categoria='M099' WHERE id_resultado=591710002",'decisões mudaram')
  falha("UPDATE public.tb_resultados SET id_evento=37644 WHERE id_resultado=32568528",'Lote de São Paulo')
  falha("UPDATE public.tb_resultados SET sexo='M' WHERE id_evento=71000",'Divergência nos 24 meses')
  single(typed)
  single("""DO $v$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM estudo.fat_perfil_br_2026_20261223 WHERE id_resultado=16 AND idade_range=int4range(0,16))
 OR (select count(*) from estudo.fat_perfil_br_2026_20261223 where id_evento in(45955,49526))<>755
 OR (select count(*) from estudo.fat_perfil_br_2026_20261223 where id_evento in(47353,59171,71001,71002,71003))<>0
 OR (select count(*) from estudo.fat_perfil_br_2026_20261223 where id_evento=71000)<>1
 OR (select count(*) from estudo.edicoes_2025_2026_20261223 where id_evento between 71000 and 71003 and na_janela and id_evento in(71000,71002))<>2
 OR (select count(*) from estudo.edicoes_2025_2026_20261223 where id_evento in(71001,71003) and not na_janela)<>2
 OR (select count(*) from public.tb_resultados where id_evento in(47353,59171))<>755
 OR (select count(*) from public.tb_resultados where id_evento=49526 and idade_range is null)<>221
 OR (SELECT (quality->'duplicidades'->>'desconto_liquido')::int FROM estudo.fat_perfil_br_2026_20261223_audit)<>13761
 THEN RAISE EXCEPTION 'Teste de isolamento e preservação';END IF;END;$v$;""")
  single(typed,'Versão já existente')
  print('OK',hashlib.sha256(sql.encode()).hexdigest())
 assert not Path(tmp).exists()
if __name__=='__main__':test()

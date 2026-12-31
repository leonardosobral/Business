from pathlib import Path
import os,sys,re,signal,tempfile,hashlib,json
tmp27=Path(__file__).resolve().parent
M=Path('_codex/staging/anual-20261217-manutencao').resolve()
sys.path.insert(0,str(M))
import testar as prior
from testar import pg,r2
def leitura(p):return json.loads((tmp27/(str(p)+'.json')).read_text())
def txt(p):return (tmp27/(str(p)+'.sql')).read_text()
def fixtures():
 controles=leitura('validos')
 n=int(controles[0]['row_count'])
 s=prior.fixtures().split("INSERT INTO estudo.notebook_cells VALUES\n (480,")[0].replace("generate_series(1,31)",f"generate_series(1,{n-20})")
 s=s.replace("WHEN a=38904 THEN 766 ELSE 765", "WHEN a=38904 THEN 694 WHEN a=32659 THEN 837 ELSE 765")
 s+="""
UPDATE public.tb_evento_corridas SET data_inicial=DATE '2026-03-15', data_final=DATE '2026-03-15' WHERE id_evento IN (32659,38000);
UPDATE public.tb_evento_corridas SET id_agrega_evento=6131 WHERE id_evento=38000;
INSERT INTO public.tb_agrega_eventos VALUES (6131,'edicao');
INSERT INTO public.tb_evento_corridas(id_evento,pais,ativo,data_inicial,data_final,id_agrega_evento)
VALUES (71004,'BR',true,'2027-03-14','2027-03-14',6131);
INSERT INTO public.tb_evento_corridas (id_evento,pais,ativo,data_final,data_inicial)
VALUES (71000,'BR',true,'2026-12-26','2026-12-26'), (71001,'BR',true,'2026-12-27','2026-12-27'),
       (71002,'BR',true,'2025-12-26','2025-12-26'),(71003,'BR',true,'2025-12-27','2025-12-27');
INSERT INTO public.tb_resultados(id_resultado,id_evento,homologado,concluinte,status_final,sexo,percurso,origem_resultado)
SELECT id_evento,id_evento,true,true,0,'F',10,'oficial' FROM public.tb_evento_corridas WHERE id_evento BETWEEN 71000 AND 71003;
"""
 base=Path('_codex/sql/2026-12-23_preparar_estudo_anual.sql').read_bytes()
 s+=f"INSERT INTO estudo.notebook_cells VALUES (606,1,false,convert_from(decode('{base.hex()}','hex'),'UTF8'),63,'code','sql');\n"
 for i,ref in enumerate((480,511,512,513,514)):
  z=r2.freeze(int(controles[i]['cell_id']),int(controles[i]['id']),txt('novo'+str(ref)).strip())
  if i>=3:z=z.replace("70,'code','sql'","69,'code','sql'")
  s+=z
 return s+f"""
ALTER TABLE estudo.notebook_runs ADD COLUMN started_at timestamptz, ADD COLUMN frozen_at timestamptz;
UPDATE estudo.notebook_runs SET started_at=timestamptz '2026-12-27 02:00-03'+interval '1 minute'*(id-{int(controles[0]['id'])}),frozen_at=timestamptz '2026-12-27 02:00:10-03'+interval '1 minute'*(id-{int(controles[0]['id'])});
"""
def test():
 for sig in [signal.SIGTERM,signal.SIGINT,signal.SIGHUP]:signal.signal(sig,pg.handler)
 with tempfile.TemporaryDirectory(prefix='pg-teste27-',dir=tmp27) as tmp:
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
  sql=(tmp27/'novaCarga.sql').read_text() if (tmp27/'novaCarga.sql').exists() else Path('_codex/sql/2026-12-27_preparar_estudo_anual.sql').read_text()
  typed=r2.adapt(sql).replace("current_date<DATE","DATE '2026-12-27'<DATE").replace("AND transaction_timestamp()","AND TIMESTAMPTZ '2026-12-28 00:00-03'")
  linhas=single('SELECT id::text||chr(58)||row_count::text FROM estudo.notebook_runs ORDER BY id;')
  print('Lotes sintéticos',re.findall(r'[0-9]+:[0-9]+',linhas))
  ctl=leitura('validos')
  age=ctl[2]
  qtd=int(re.search(str(age['id'])+r':([0-9]+)',linhas)[1])
  chave=f"({age['cell_id']},{age['id']},70,"
  typed=typed.replace(chave+str(age['row_count'])+',',chave+str(qtd)+',')
  typed=typed.replace(prior.cells()[484]['md'],prior.md('r2'))
  typed=typed.replace("'398b990eeb0e031cd9bd73abee2a1c0b'","md5(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure))")
  digests=re.findall(r'\b[0-9a-f]{32}\b',single("SELECT md5(result::text) FROM estudo.notebook_runs ORDER BY cell_id;"))
  assert len(digests)==5
  for x,dig in zip(sorted(ctl,key=lambda x:int(x['cell_id'])),digests):
   assert x['md'] in typed
   typed=typed.replace(x['md'],dig)
  def falha(acao,msg):
   single(typed.replace('DO $origens$',acao+';\nDO $origens$'),msg)
   single("DO $$BEGIN IF to_regclass('estudo.fat_perfil_br_2026_20261227') IS NOT NULL THEN RAISE EXCEPTION 'rollback falhou';END IF;END;$$;")
  falha('UPDATE estudo.notebook_cells SET version=version+1 WHERE id=606','Revisar o modelo')
  falha('UPDATE estudo.notebook_cells SET version=version+1 WHERE id='+str(age['cell_id']),'Rever as cinco')
  falha('UPDATE estudo.notebook_runs SET result=NULL WHERE id='+str(ctl[4]['id']),'Rever as cinco')
  falha("UPDATE public.tb_evento_corridas SET id_agrega_evento=6131 WHERE id_evento=71000",'decisões mudaram')
  falha("UPDATE public.tb_evento_corridas SET id_agrega_evento=6132 WHERE id_evento=38000",'decisões mudaram')
  falha("UPDATE public.tb_resultados SET id_usuario=913 WHERE id_evento=38000 AND num_peito=19",'decisões mudaram')
  falha("UPDATE public.tb_resultados SET data_nascimento=DATE '1985-02-01' WHERE id_resultado=405410001",'Fontes de idade alteradas')
  falha("UPDATE public.tb_resultados SET nome_categoria='M099' WHERE id_resultado=591710002",'decisões mudaram')
  falha("UPDATE public.tb_resultados SET id_evento=37644 WHERE id_resultado=32568528",'Lote de São Paulo')
  falha("UPDATE public.tb_resultados SET sexo='M' WHERE id_evento=71000",'Divergência nos 24 meses')
  single(typed)
  single("DO $$BEGIN IF EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20261227 WHERE ativo IS NOT TRUE OR id_evento IN(25,27,30,35,48041)) THEN RAISE EXCEPTION 'Inativo incluído'; END IF; END;$$;")
  single("""DO $v$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM estudo.fat_perfil_br_2026_20261227 WHERE id_resultado=16 AND idade_range=int4range(0,16))
 OR (SELECT count(*) FROM estudo.fat_perfil_br_2026_20261227 WHERE id_evento=32659)<>837
 OR EXISTS(SELECT 1 FROM estudo.edicoes_2025_2026_20261227 WHERE id_evento IN(38000,71004))
 OR (SELECT count(*) FROM public.tb_resultados WHERE id_evento=38000)<>837
 OR (SELECT id_agrega_evento FROM public.tb_evento_corridas WHERE id_evento=38000) IS DISTINCT FROM 6131
 OR (select count(*) from estudo.fat_perfil_br_2026_20261227 where id_evento in(45955,49526))<>755
 OR (select count(*) from estudo.fat_perfil_br_2026_20261227 where id_evento in(47353,59171,71001,71002,71003))<>0
 OR (select count(*) from estudo.fat_perfil_br_2026_20261227 where id_evento=71000)<>1
 OR (select count(*) from estudo.edicoes_2025_2026_20261227 where id_evento between 71000 and 71003 and na_janela and id_evento in(71000,71002))<>2
 OR (select count(*) from estudo.edicoes_2025_2026_20261227 where id_evento in(71001,71003) and not na_janela)<>2
 OR (select count(*) from public.tb_resultados where id_evento in(47353,59171))<>755
 OR (select count(*) from public.tb_resultados where id_evento=49526 and idade_range is null)<>221
 OR (SELECT (quality->'duplicidades'->>'desconto_liquido')::int FROM estudo.fat_perfil_br_2026_20261227_audit)<>13761
 THEN RAISE EXCEPTION 'Teste de isolamento e preservação';END IF;END;$v$;""")
  single(typed,'Versão já existente')
  print('OK',hashlib.sha256(sql.encode()).hexdigest())
 assert not Path(tmp).exists()
if __name__=='__main__':test()

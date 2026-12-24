"""Executa somente em uma instância PostgreSQL local nova, sem abertura de porta TCP."""
from pathlib import Path
import tempfile,subprocess as sp,signal,os,sys,json,secrets,hashlib,shutil,time
D=Path(__file__).resolve().parent
if not __debug__:raise SystemExit('execute sem -O')
exe=Path(os.environ.get('PG_BIN','/opt/homebrew/opt/postgresql@16/bin'))
suf=secrets.token_hex(5)
tmp=Path(tempfile.mkdtemp(prefix='rz'+suf,dir='/private/tmp'))
port=50000+secrets.randbelow(14001)
data=tmp/'data'
launched=False
try:
 def stop_now(sig,frame):raise InterruptedError(f'sinal {sig}')
 for sig in (signal.SIGTERM,signal.SIGINT,signal.SIGHUP):signal.signal(sig,stop_now)
 env={k:v for k,v in os.environ.items() if not k.startswith('PG')}
 env['LC_ALL']='C'
 def run(name,*cmd,check=True,text=None):
  r=sp.run([exe/name,*cmd],env=env,input=text,capture_output=True,text=True,timeout=45)
  if check and r.returncode:raise RuntimeError(r.stderr[-1700:]+'\n'+r.stdout[-340:])
  return r
 def sql(t,bad=None):
  r=run('psql','-X','-q','-A','-t','-v','ON_ERROR_STOP=1','-h',tmp,'-p',str(port),'-U','equipe_teste','-d','postgres',check=bad is None,text=t)
  if bad:assert r.returncode and bad in r.stderr,r.stderr[-520:]
  return r.stdout.strip()
 paths=[D/f'2026-12-17_{x}_importacao_tempo_zero.sql' for x in ('corrigir','reverter')]
 corrigir,reverter=[x.read_text() for x in paths]
 proc=lambda s: s[s.index('CREATE OR REPLACE PROCEDURE'):s.index('\nDO $verificar$')].strip()
 # O backup datado contém a definição exata que a migração deve substituir.
 original=proc(reverter)
 valid=(D/'funcoes-fixture.sql').read_text() if (D/'funcoes-fixture.sql').exists() else None
 if not valid:
  routines=json.loads((D.parent/'survey.json').read_text())['routines']
  valid=';\n'.join(routines[k].strip() for k in ('tempo_valido','atualiza_resultados_resumo_2025'))+';\n'
  assert routines['gera_resultados'].replace('\r','').strip()+';'==original
  (D/'funcoes-fixture.sql').write_text(valid.replace('\r',''))
 run('initdb','-D',data,'--no-sync','--encoding=UTF8','--no-locale','-U','equipe_teste','--auth-host=reject','--auth-local=trust')
 with (data/'postgresql.conf').open('a') as f:f.write("\nlisten_addresses=''\nunix_socket_directories='"+str(tmp)+"'\nport="+str(port)+"\nunix_socket_permissions=0700\nfsync=off\njit=off\n")
 launched=True
 run('pg_ctl','-D',data,'-l',tmp/'pg.log','-w','-t','20','start')
 meta=(data/'postmaster.pid').read_text().splitlines()
 assert meta[1]==str(data) and int(meta[3])==port
 print('Servidor isolado',meta[:5],sql('SHOW server_version'),flush=True)
 sql((D/'fixture.sql').read_text()+'\n'+valid+'\n'+original)
 sql("""REVOKE ALL ON PROCEDURE public.gera_resultados(varchar) FROM PUBLIC;
 CREATE TABLE ident_antes AS SELECT oid,proowner,proacl FROM pg_proc WHERE oid='public.gera_resultados(varchar)'::regprocedure;
 INSERT INTO tb_resultados_temp(id_evento,num_peito,nome,tempo_total,tempo_bruto) VALUES('22','9','HISTORICO','00:00:00','00:02:00');
 CALL gera_resultados('22');
 SELECT conferir((SELECT status_final=0 AND concluinte AND tempo_total=TIME '00:00:00' FROM tb_resultados WHERE id_evento=22),'reproduzir o defeito anterior');
 """)
 print('Reproduzido o zero como conclusão na versão anterior',flush=True)
 sql(reverter,'versão de gera_resultados diverge')
 sql("UPDATE tb_tipos_status_final SET descricao_status_final='OUTRO' WHERE id_tipo_status_final=4;")
 sql(corrigir,'Confirmar o significado')
 sql("UPDATE tb_tipos_status_final SET descricao_status_final='Sem registro de tempo total' WHERE id_tipo_status_final=4;")
 sql(corrigir)
 sql(corrigir,'versão de gera_resultados diverge')
 print('Instalação, bloqueios e validações de versão conferidos',flush=True)
 scenarios=(D/'cenarios.sql').read_text()
 sql(scenarios)
 print('Validações de integração concluídas',scenarios.count('SELECT conferir('),flush=True)
 before=sql("SELECT md5(jsonb_agg(to_jsonb(r) ORDER BY id_resultado)::text) FROM tb_resultados r")
 sql(reverter)
 sql(reverter,'versão de gera_resultados diverge')
 assert before==sql("SELECT md5(jsonb_agg(to_jsonb(r) ORDER BY id_resultado)::text) FROM tb_resultados r")
 assert sql("SELECT md5(replace(pg_get_functiondef('public.gera_resultados(varchar)'::regprocedure),chr(13),''))")=='ddcf6d160dedfb90815dba4f3bc7363b'
 sql(corrigir)
 assert before==sql("SELECT md5(jsonb_agg(to_jsonb(r) ORDER BY id_resultado)::text) FROM tb_resultados r")
 print('Reversão verificada, reinstalação sem reprocessamento',flush=True)
finally:
 for sig in (signal.SIGTERM,signal.SIGINT,signal.SIGHUP):signal.signal(sig,signal.SIG_IGN)
 if launched:
  if (data/'postmaster.pid').exists():
   identity=(data/'postmaster.pid').read_text().splitlines()
   assert identity[1]==str(data) and int(identity[3])==port
   stop=run('pg_ctl','-D',data,'-w','-t','20','-m','fast','stop',check=False)
   if stop.returncode:print('Encerramento pg_ctl',stop.stderr,file=sys.stderr)
  assert run('pg_ctl','-D',data,'status',check=False).returncode==3 and not (data/'postmaster.pid').exists() and not (tmp/('.s.PGSQL.'+str(port))).exists()
 shutil.rmtree(tmp)
 assert not tmp.exists()
 print('Servidor encerrado, área temporária removida',flush=True)

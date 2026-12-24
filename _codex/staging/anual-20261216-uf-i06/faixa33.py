from revisar33 import *
import base64,subprocess,signal,tempfile,os,time,random,shutil
doc=read33('livefunc')
orig=doc['funcao']
assert hashlib.md5(orig.encode()).hexdigest()==doc['hash']==read33('rotulos2026')['md']
old=orig.replace('\r','')
def md(s):return hashlib.md5(s.encode()).hexdigest()
def change():
 s=old
 for num in [1,4,5,6]:
  start=s.index('    -- '+str(num)+')')
  a=s.index('        IF substring(v_max,',start)
  if num in [1,4]: a=s.index('        -- Mantém a regra anterior',start)
  b=s.index('\n    END IF;',s.index('        RETURN',a))
  if num==1:
   s=s[:a]+"""        -- ATÉ inclui a idade escrita, qualquer que seja o último algarismo.
        RETURN int4range(0, v_max::integer, '[]')::text;
"""+s[b:]
  else:
   s=s[:a]+"""        -- Os dois extremos são inclusivos. Exemplo: de 36 a 41 equivale a [36,42).
        RETURN int4range(v_min::integer, v_max::integer, '[]')::text;
"""+s[b:]
 assert 'IF substring(v_max' not in s
 s=s.replace('    --   ATÉ 99     -> [0,99]','    --   ATÉ 99     -> [0,99]\n    --   de 30 até 39 anos -> [30,40)')
 a=s.index('    v_max := NULL;')
 b=s.index('    IF v_max IS NOT NULL THEN',a)
 s=s[:a]+r"""    -- Evitar que marcadores genéricos de importação virem idades 0 ou 1.
    IF upper(btrim(texto)) ~ '^(?:[0-9]{0,2}[MFX]{1,2}[- ]?)?(?:0000|0?1[-/]0?1|0?0[-/]0?0)$' THEN
        RETURN NULL;
    END IF;

    -- Priorizar a idade explícita em "3 - 6 a 9 anos" e "de 30 até 39 anos".
    -- O limite inicial deve começar uma palavra. O 5 de F5 ATE 29 não é idade.
    IF upper(texto) ~ 'AT[EÉé]|ANOS?' THEN
        SELECT m[1], m[2] INTO v_min, v_max
        FROM regexp_matches(
            upper(texto),
            '\m(\d{1,2})\s+(?:AT[EÉé]|A)\s+(\d{1,2})\s+ANOS?\M'
        ) AS m LIMIT 1;
        IF v_min IS NULL THEN
            SELECT m[1], m[2] INTO v_min, v_max
            FROM regexp_matches(
                upper(texto),
                '\m(\d{1,2})\s+AT[EÉé]\s+(\d{1,2})(?!\d)(?!\s*KM?\M)'
            ) AS m LIMIT 1;
        END IF;
        IF v_min IS NOT NULL THEN
            IF v_min::integer > v_max::integer THEN
                RETURN NULL;
            END IF;
            IF v_max::integer = 99 THEN
                RETURN '[' || v_min || ',99]';
            END IF;
            RETURN int4range(v_min::integer, v_max::integer, '[]')::text;
        END IF;
        SELECT m[1] INTO v_max
        FROM regexp_matches(
            upper(texto),
            'AT[EÉé]\s*[-–—]?\s*(\d{1,2})(?!\d)(?!\s*KM?\M)'
        ) AS m LIMIT 1;
    END IF;

"""+s[b:]
 a=s.index('    v_min := NULL;',s.index('    -- 5)'))
 s=s[:a]+r"""    -- F5 60+ / M10 60+: a distância antecede uma faixa aberta.
    -- Sem "+" nos códigos ambíguos de distância observados, exigir revisão.
    IF upper(btrim(texto)) ~ '^[MF]V?\d{1,2}\s+\d{2}\s*\+$' THEN
        v_min := substring(btrim(texto) FROM '(\d{2})\s*\+$');
        RETURN '[' || v_min || ',99]';
    END IF;
    IF upper(btrim(texto)) ~ '^[MF]V?(?:[4-8]|10|14|21|42)\s+(?:50|60|70)$' THEN
        RETURN NULL;
    END IF;

"""+s[a:]
 # Sob forma de ano em uma frase, não inferir faixa a partir de uma edição.
 # Códigos numéricos puros como 2024 e 2029 existem na base.
 a=s.index('        IF v_min::integer > 99',s.index('    -- 6)'))
 s=s[:a]+r"""        -- Preservar 2024 / 2029 como códigos de faixa e M2025 / F2025 com prefixo.
        -- Um ano solto no título de uma corrida não fornece a idade.
        IF v_min IN ('19','20') AND upper(texto) ~ '\m(?:ANO|EDI[CÇ][AÃ]O|CORRIDA|PROVA)\s+(?:DE\s+)?(?:19|20)\d{2}\M' THEN
            RETURN NULL;
        END IF;

"""+s[a:]
 return s
new=change()
tests=[
 ('30 até 39','[30,40)'),('M51 60','[51,61)'),('F5 65+','[65,99]'),('F5 60+','[60,99]'),('M10 60+', '[60,99]'),('M21 70',None),('M42 70',None),('M10 60',None),('F10 60',None),('M5 60',None),('M14 70',None),('M0000',None),('5F0000',None),('F-1-1',None),('3 - 6 a 9 anos','[6,10)'),('F5 30-39','[30,40)'),('M-36-41','[36,42)'),('M1617','[16,18)'),('M3640','[36,41)'),('F3140','[31,41)'),('F30/34','[30,35)'),('F35-39','[35,40)'),('F 31 40','[31,41)'),('10K F-30/39','[30,40)'),('10F1629','[16,30)'),('5F2030','[20,31)'),('M2025','[20,26)'),('2024','[20,25)'),('2029','[20,30)'),('CORRIDA 2026',None),('F-ATÉ-19','[0,20)'),('ATE 20','[0,21)'),('ATÉ 0','[0,1)'),('F5 ATE 29','[0,30)'),('M10 ATE 19','[0,20)'),('5 km até 29 anos','[0,30)'),('Feminino de 30 até 39 anos','[30,40)'),('Masculino de 31 ATE 40 ANOS','[31,41)'),('Fem 40 até 49 anos','[40,50)'),('DE 50 ATE 99 ANOS','[50,99]'),('DE 46 ATÉ 31 ANOS',None),('M-31-31','[31,32)'),('M-31-30',None),('30–40','[30,41)'),('31—40','[31,41)'),('F 31 A 40','[31,41)'),('F-1-100','[1,99]'),('F-70-99','[70,99]'),('F70OU+','[70,99]'),('60+','[60,99]'),('+60','[60,99]'),('60 ACIMA F','[60,99]'),('SUB 20','[0,21)'),('SUB29M','[0,30)'),('ATÉ 99','[0,99]'),('GERAL F SOCIO',None),('PCD',None),('10KM',None),('',None),(None,None)]
def testcases():
 vals=',\n            '.join('('+lit(k)+'::text, '+lit(v)+'::text)'for k,v in tests)
 return """DO $validar$
DECLARE
    caso record;
    obtido text;
BEGIN
    FOR caso IN
        SELECT * FROM (VALUES
            """+vals+"""
        ) AS casos(rotulo, esperado)
    LOOP
        obtido := public.extrair_faixa_etaria(caso.rotulo);
        IF obtido::int4range IS DISTINCT FROM caso.esperado::int4range THEN
            RAISE EXCEPTION 'Categoria %, esperado %, obtido %', caso.rotulo, caso.esperado, obtido;
        END IF;
    END LOOP;
END;
$validar$;
"""
def guard(source,after=False):
 return """DO $conferir$
BEGIN
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '"""+md(source)+"""' THEN
        RAISE EXCEPTION '"""+('Definição aplicada divergente. Cancelar a transação.' if after else 'A função diverge da versão esperada. Revisar com o DBA antes de prosseguir.')+"""';
    END IF;
END;
$conferir$;
"""
def patch(reverse=False):
 a,b=(new,old) if reverse else (old,new)
 return """-- Road Runners · 16/12/2026 · """+('Reversão para a definição anterior' if reverse else 'Proposta para revisão do DBA · incluir a última idade da faixa')+"""
-- Rodar o arquivo inteiro em sessão nova, com interrupção no primeiro erro.
-- Qualquer erro exige ROLLBACK antes de continuar. A verificação ignora CR de fim de linha.
-- Preserva a assinatura, o dono e as permissões. Não altera registros nem congelamentos.
-- Novas coletas e reimportações passam a usar a definição instalada.
-- As duas rotinas de importação podem gravar idade_range também no ON CONFLICT.
-- A reversão do código não restaura faixas de importações já realizadas.
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '20s';
SET LOCAL standard_conforming_strings = on;

"""+guard(a)+'\n'+b.rstrip()+';\n\n'+guard(b)+('\n'+testcases()if not reverse else '')+'\nCOMMIT;\n'
pforward=Q.parent/'2026-12-16_corrigir_extrair_faixa_etaria.sql'
preverse=Q.parent/'2026-12-16_reverter_extrair_faixa_etaria.sql'
def regress(db):
 seed="DO $s$ BEGIN EXECUTE convert_from(decode('"+base64.b64encode(orig.encode()).decode()+"','base64'),'UTF8'); END; $s$;"
 db(seed)
 assert db("select md5(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure));").strip()==doc['hash']
 faixas=[x for x in ler('i06')['faixas'] if x[0]!=42139]
 bycat={}
 for k,c,l,h,anual,n,*_ in faixas:
  a=bycat.setdefault(c,[l,h,0])
  assert a[:2]==[l,h]
  a[2]+=n
 assert len(bycat)==1025 and sum(a[2] for a in bycat.values())==187280
 ate=read33('expressoes')['ate']
 it=[]
 for c,n,antes in ate:
  lo,hi=map(int,re.search(r'\b(\d+)\s+AT[EÉ]\s+(\d+)\s+ANOS?\b',c,re.I).groups())
  it.append('('+','.join([lit(c),str(n),str(lo),str(hi),lit(antes)])+')')
 # tabela de comparação apenas na instância local e efêmera
 vals=','.join('('+lit(c)+','+','.join(map(str,a))+')' for c,a in bycat.items())
 cases=','.join('('+lit(c)+','+str(n)+')'for c,n in read33('rotulos2026')['categorias'])
 db("""CREATE TABLE amostra AS SELECT c,l,h,n,public.extrair_faixa_etaria(c)::int4range AS antes FROM (VALUES """+vals+""") x(c,l,h,n);
 CREATE TABLE outras AS SELECT c,n,public.extrair_faixa_etaria(c)::int4range AS antes FROM (VALUES """+cases+""") x(c,n);""")
 db(patch())
 t=db("WITH casos(c,n,lo,hi,antes) AS (VALUES "+','.join(it)+") SELECT count(*),sum(n),sum(n) FILTER(WHERE lo>0 AND lower(antes::int4range)=0),count(*) FILTER(WHERE public.extrair_faixa_etaria(c)::int4range IS DISTINCT FROM int4range(lo,hi,'[]')) FROM casos;")
 assert t.strip()=='94|19072|18908|0',t
 print('ATÉ',t)
 s=db("""WITH teste AS MATERIALIZED (SELECT *,public.extrair_faixa_etaria(c)::int4range AS depois FROM amostra)
 SELECT count(*),sum(n),count(*) FILTER(WHERE antes IS DISTINCT FROM int4range(l,h,'[)')), count(*) FILTER(WHERE depois IS DISTINCT FROM CASE WHEN c IN ('M21 70','M42 70','M10 60','F10 60','M14 70') THEN NULL ELSE int4range(l,h,'[]') END),count(depois),sum(n) filter(where depois is null) FROM teste;""")
 print('Categorias, volume e erros antes/depois contra a regra esperada',s,flush=True)
 assert s.strip()=='1025|187280|0|0|1020|13'
 s=db("""WITH teste AS MATERIALIZED (SELECT *,public.extrair_faixa_etaria(c)::int4range AS depois FROM outras)
 SELECT json_agg(json_build_array(c,n,antes,depois) ORDER BY n DESC,c) FROM teste WHERE antes IS DISTINCT FROM depois;""")
 changes=json.loads(s)
 save33('diferencas',changes)
 print('Outras diferenças (inclui a amostra) ',len(changes),sum(x[1] for x in changes),len(tests),'testes OK',flush=True)
 err=db(patch(),fail=True)
 assert 'A função diverge' in err
 db(patch(True))
 assert db("select md5(replace(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure),chr(13),''));").strip()==md(old)
 assert db("select count(*) from outras where antes IS DISTINCT FROM public.extrair_faixa_etaria(c)::int4range;").strip()=='0'
 db(patch().replace("('M1617'::text, '[16,18)'::text)","('M1617'::text, '[16,17)'::text)"),fail=True)
 assert db("select md5(replace(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure),chr(13),''));").strip()==md(old)
 print('Trava de revisão, reversão e erro simulado com rollback OK',flush=True)
def local():
 port=str(random.randint(50001,59000))
 env={k:v for k,v in os.environ.items() if not k.startswith('PG')}
 env.update(LC_ALL='C',LANG='C')
 def stop(*a):raise InterruptedError()
 handlers={sig:signal.signal(sig,stop) for sig in [signal.SIGINT,signal.SIGTERM,signal.SIGHUP]}
 with tempfile.TemporaryDirectory(dir='/private/tmp',prefix='rruf33-') as temp:
  print('Instância local em soquete exclusivo',temp,port,time.ctime(),flush=True)
  data=temp+'/data'
  subprocess.run(['initdb','-D',data,'-A','trust','-U','rrtest','--no-sync','-E','UTF8','--locale=pt_BR.UTF-8'],env=env,check=True,stdout=subprocess.DEVNULL)
  opts=['-h',temp,'-p',port,'-U','rrtest','-d','postgres']
  def db(sql,fail=False):
   r=subprocess.run(['psql','-X','-qAt','-v','ON_ERROR_STOP=1']+opts,input=sql,env=env,capture_output=True,text=True,timeout=35)
   if fail:
    assert r.returncode!=0
    return r.stderr
   if r.returncode:raise RuntimeError(r.stderr[-1300:])
   return r.stdout
  p=None
  with open(temp+'/log','w+') as log:
   try:
    p=subprocess.Popen(['postgres','-D',data,'-h','','-k',temp,'-p',port,'-F'],env=env,stdout=log,stderr=log)
    print('PID',p.pid,flush=True)
    for _ in range(100):
     if p.poll() is not None:
      log.seek(0);raise Exception(log.read()[-600:])
     if (Path(temp)/('.s.PGSQL.'+port)).exists() and subprocess.run(['pg_isready']+opts,capture_output=True,env=env).returncode==0:break
     time.sleep(0.08)
    else:raise RuntimeError('Inicialização falhou')
    regress(db)
   finally:
    for sig in handlers:signal.signal(sig,signal.SIG_IGN)
    if p is not None:
     if p.poll() is None:p.send_signal(signal.SIGINT)
     try:p.wait(timeout=20)
     except subprocess.TimeoutExpired:
      if p.poll() is None:p.send_signal(signal.SIGQUIT)
      p.wait(timeout=10)
     print('PID encerrado',p.pid,p.returncode,flush=True)
     assert not (Path(data)/'postmaster.pid').exists()
    for sig,handler in handlers.items():signal.signal(sig,handler)
 assert not Path(temp).exists()
 print('Diretório, PID e soquete removidos.')
if __name__=='__main__':
 local()
 if 'gerar' in sys.argv:
  for p,t in [(pforward,patch()),(preverse,patch(True))]:
   assert not p.exists() or t==p.read_text()
   p.write_text(t)
   print(p,md(t))

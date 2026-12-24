from b477 import *
bak=le('backup')
assert bak['meta']['hash']==res['md']
sigcheck=base+""", grupos AS MATERIALIZED (
 SELECT row_number() OVER(ORDER BY id_evento,percurso,sexo,categoria) AS seq,
 jsonb_build_array(id_evento,percurso::text,sexo,categoria,anterior::text,nova::text,ids) AS g
 FROM decisoes WHERE destino='corrigir'
)
 SELECT count(*) AS n FROM (SELECT encode(sha256(convert_to(string_agg(g::text,'|' ORDER BY seq),'UTF8')),'hex') sig FROM grupos)t WHERE sig='"""+bak['meta']['signature']+"""' AND (SELECT sum(n) FROM decisoes)=187280"""
material="""WITH grupos AS MATERIALIZED (
 SELECT (a->>0)::int AS id_evento,(a->>1)::numeric AS km,a->>2 AS sexo,a->>3 AS categoria,
 (a->>4)::int4range AS anterior,(a->>5)::int4range AS nova,a->6 AS ids
 FROM jsonb_array_elements(CAST(:doc AS jsonb)) a
), linhas AS MATERIALIZED (
 SELECT g.id_evento,g.km,g.sexo,g.categoria,g.anterior,g.nova,k::int AS id
 FROM grupos g CROSS JOIN LATERAL jsonb_array_elements_text(g.ids) k
)
"""
cond="""r.id_resultado=d.id AND r.id_evento::bigint=d.id_evento AND r.percurso=d.km AND r.sexo=d.sexo
 AND trim(r.nome_categoria)=d.categoria AND r.homologado AND r.concluinte AND r.status_final=0"""
def updateq(undo=False):
 first,final=('anterior','nova')if not undo else('nova','anterior')
 return material+f""", gravada AS (
 UPDATE public.tb_resultados r SET idade_range=d.{final}
 FROM linhas d WHERE {cond} AND r.idade_range::text=d.{first}::text
 RETURNING r.id_resultado,r.idade_range
 )
 SELECT count(*) AS n, count(*) FILTER (WHERE a.idade_range=d.{final}) AS ok
 FROM gravada a JOIN linhas d ON d.id=a.id_resultado"""
def verifyq(undo=False):
 v='anterior' if undo else 'nova'
 return material+f"""SELECT count(*) AS n,count(*) FILTER (WHERE r.idade_range=d.{v}) AS ok
 FROM linhas d CROSS JOIN LATERAL (SELECT r.idade_range FROM public.tb_resultados r WHERE {cond} OFFSET 0) r"""
evt="""SELECT e.id_evento FROM public.tb_evento_corridas e WHERE e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.id_evento IN (SELECT value::int FROM jsonb_array_elements_text(CAST(:ids AS jsonb))) ORDER BY 1 FOR SHARE NOWAIT"""
common=helpers+"""
assert hashlib.sha256(b.read_bytes()).hexdigest()==payload['sha'] and b.stat().st_mode&0o777==0o600
groups=verificar(json.loads(gzip.decompress(b.read_bytes())))
assert len(groups)==10659
def groupchunks(groups,limit):
 chunk=[];n=0
 for g in groups:
  if chunk and n+len(g[-1])>limit:
   yield chunk,n
   n=0;chunk=[]
  chunk.append(g);n+=len(g[-1])
 if chunk:yield chunk,n
def doc(groups):return json.dumps(groups,ensure_ascii=False,separators=(',',':'))
def chunks(groups,limit):return [dict(doc=doc(ch),n=n) for ch,n in groupchunks(groups,limit)]
"""
def revscript():
 return """-- Reversão manual do lote i06-477 aplicado pelo Business com backup externo.
-- Executar inteiro no PostgreSQL. Por padrão conclui em ROLLBACK.
-- Revisar antes de substituir a última linha por COMMIT. Preservar o backup.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL lock_timeout='3s';
SET LOCAL statement_timeout='8min';
CREATE TEMP TABLE i06_477_antes ON COMMIT DROP AS
"""+material.replace(':doc','@@JSON@@')+""" SELECT * FROM linhas;
ALTER TABLE pg_temp.i06_477_antes ADD PRIMARY KEY(id);
ANALYZE pg_temp.i06_477_antes;
DO $voltar$
DECLARE n bigint; h text;
BEGIN
 SELECT count(*),md5(string_agg(id::text||'/'||id_evento::text||'/'||categoria||'/'||anterior::text||'/'||nova::text,'|' ORDER BY id))
 INTO n,h FROM pg_temp.i06_477_antes;
 IF n<>179611 OR h IS DISTINCT FROM 'de4a4c10962c2a0ff1dc3ba6ed163a3e' THEN RAISE EXCEPTION 'Backup divergente'; END IF;
 UPDATE public.tb_resultados r SET idade_range=d.anterior FROM pg_temp.i06_477_antes d WHERE """+cond+""" AND r.idade_range=d.nova;
 GET DIAGNOSTICS n=ROW_COUNT;
 IF n<>179611 OR EXISTS(SELECT 1 FROM pg_temp.i06_477_antes d LEFT JOIN public.tb_resultados r ON r.id_resultado=d.id WHERE r.idade_range IS DISTINCT FROM d.anterior)
 THEN RAISE EXCEPTION 'Uma ou mais linhas sofreram outras correções. Rever antes de reverter'; END IF;
END;
$voltar$;
ROLLBACK;
"""
def prepare():
 program=common+"""
s=payload['rev'].replace('@@JSON@@',"'"+doc(groups).replace("'","''")+"'").encode()
f=p/'reverter-com-revisao.sql'
if not f.exists():write(f,s)
assert f.read_bytes()==s and f.stat().st_mode&0o777==0o600
print(json.dumps(dict(md=hashlib.sha256(s).hexdigest(),bytes=len(s),chunks=len(chunks(groups,6000)))))"""
 r=remote(program,dict(p=location,sha=bak['sha'],rev=revscript()));print('Reversão conferida',r);salv('rev',r)
cfop="""
opts={datasource="runner_dba",timeout=50};
batchData=deserializeJSON(toString(binaryDecode(arrayToList(stream,''),"base64"),"UTF-8"));
transaction isolation="repeatable_read" {
 if(cfg.action=="check")queryExecute("SET TRANSACTION READ ONLY",{},opts);
 queryExecute("SET LOCAL lock_timeout='2s'",{},opts);
 queryExecute("SET LOCAL statement_timeout='45s'",{},opts);
 cfquery(name="check1",datasource="runner_dba",timeout=10){writeOutput(preserveSingleQuotes(cfg.gate));}
 if(check1.recordcount!=1)throw(message='Conferir versão, tabela ou perfil de execução.');
 if(cfg.action!="check"){
    ctl=queryExecute(cfg.evt,{ids={value=batchData.ids,cfsqltype="cf_sql_longvarchar"}},opts);
    if(ctl.recordcount!=batchData.events)throw(message='Uma ficha mudou.');
 }
 start=getTickCount(); total=0; i=0;
 for (chunk in batchData.packs){
   i++;
   docParams={doc={value=chunk.doc,cfsqltype="cf_sql_longvarchar"}};
   if(cfg.action!="check"){
     out0=queryExecute(cfg.press,docParams,opts);
     if(out0.n[1]!=chunk.n || out0.ok[1]!=chunk.n)throw(message="Divergência prévia no lote "&i);
     out1=queryExecute(cfg.mov,docParams,opts);
     if(out1.n[1]!=chunk.n || out1.ok[1]!=chunk.n)throw(message="Divergência durante a gravação no lote "&i);
   }
   out2=queryExecute(cfg.post,docParams,opts);
   if(out2.n[1]!=chunk.n || out2.ok[1]!=chunk.n)throw(message="Divergência na validação no lote "&i);
   if(cfg.action=="test"){
    out3=queryExecute(cfg.undo,docParams,opts);
    if(out3.n[1]!=chunk.n || out3.ok[1]!=chunk.n)throw(message='Falha de reversão.');
    out4=queryExecute(cfg.press,docParams,opts);
    if(out4.n[1]!=chunk.n || out4.ok[1]!=chunk.n)throw(message='Falha ao conferir reversão.');
   }
   total+=chunk.n;
 }
 if(total!=batchData.n)throw(message="Divergência total");
 report={"action":cfg.action,"n":total,"ms":getTickCount()-start,"chunks":i,"events":batchData.events};
 if(cfg.action=="test")transactionRollback();
}
"""
def run(op):
 assert op in ('check','test','apply')
 if op=='apply':
  assert le('test')['action']=='test' and le('teste_fila')['n']==1
 body=cfg(dict(action=op,gate=gate,evt=evt,press=verifyq(True),mov=updateq(),post=verifyq(),undo=updateq(True)))+'stream=[];'
 program=common+"""
assert hashlib.sha256((p/'reverter-com-revisao.sql').read_bytes()).hexdigest()==payload['rev']['md']
confirm=p/'confirmado.json'
if payload['op']=='check':assert confirm.exists()
else:assert not confirm.exists()
if payload['op']=='test':
 groups=[g for g in groups if g[0] in (36711,39973,41096,41592)]
assert len(groups)>0
ids=sorted(set(g[0]for g in groups))
data=dict(ids=doc(ids),events=len(ids),n=sum(len(g[-1])for g in groups),packs=chunks(groups,6000))
if payload['op']!='test':assert data['events']==2042 and data['n']==179611
stream=base64.b64encode(doc(data).encode()).decode()
script=payload['init']+''.join('arrayAppend(stream,"'+stream[i:i+48000]+'");' for i in range(0,len(stream),48000))+payload['end']
r=bridge(ROOT,script)
if payload['op']=='apply':write(confirm,json.dumps(r).encode())
print(json.dumps(r))
"""
 d=remote(program,dict(p=location,sha=bak['sha'],rev=le('rev'),init=body,end=cfop,op=op))
 print(d,flush=True);salv(op,d)
def precheck():
 r=ler477("teste_fila","SELECT jsonb_build_object('n',n)::text AS payload FROM ("+sigcheck+") t")
 print(r)
if __name__=='__main__':
 for op in sys.argv[1:]:
  if op=='prepare':prepare()
  elif op=='precheck':precheck()
  else:run(op)

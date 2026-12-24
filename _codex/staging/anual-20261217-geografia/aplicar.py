from municipios import *
import base64
folder='/var/backups/business-estudo-mnt-20261217-geografia-cidades'
def hashfile(v):return hashlib.sha256(json.dumps(v,sort_keys=True,ensure_ascii=False).encode()).hexdigest()
def lotes():
 p=B.keys()-F.keys()
 return {'municipios':sorted(correcoes),'codigos':sorted(p)}
def dados(k):
 w=[]
 for i in lotes()[k]:
  t=B[i]
  m=correcoes.get(i,dict(city=t['cidade'],uf=t['estado'],pais='BR',mid=t['id_localidade'],cod=t['ibge']))
  w.append(dict(evento=i,v=t['rev'],hash=t['other'],dia=t['data_final'],antes=t['cidade'],uf_antes=t['estado'],id_antes=t['id_localidade'],pais_antes=t['pais'],nova=m['city'],uf=m['uf'],pais=m['pais'],novo_id=m['mid'],ibge=m['cod']))
 return w
def literal(v):
 if v is None:return 'NULL'
 if type(v)==int:return str(v)
 return "'"+str(v).replace("'","''")+"'"
def sqls(k,sim):
 w=dados(k)
 src="""WITH esperado AS MATERIALIZED (
 SELECT evento::int,v,hash,dia::date,antes,uf_antes,id_antes::int,pais_antes,nova,uf,pais,
 CASE WHEN evento=47565 THEN (SELECT id_localidade FROM public.tb_cidades WHERE cod_cidade=5101837) ELSE novo_id::int END AS novo_id,ibge::int
 FROM (VALUES """+',\n'.join('('+','.join(literal(c) for c in r.values())+')' for r in w)+""") AS t(evento,v,hash,dia,antes,uf_antes,id_antes,pais_antes,nova,uf,pais,novo_id,ibge)
 ) """
 resto="md5((to_jsonb(e)-ARRAY['cidade','estado','id_localidade','cod_cidade','pais','nome_evento_full_text'])::text)=d.hash"
 inicial="""e.ativo IS TRUE AND e.pais=d.pais_antes AND e.estado=d.uf_antes AND e.cidade=d.antes
 AND e.id_localidade IS NOT DISTINCT FROM d.id_antes AND e.cod_cidade IS NULL AND e.data_final=d.dia AND """+resto
 final="""e.ativo IS TRUE AND e.pais=d.pais AND e.estado=d.uf AND e.cidade=d.nova
 AND e.id_localidade IS NOT DISTINCT FROM d.novo_id AND e.cod_cidade IS NOT DISTINCT FROM d.ibge AND e.data_final=d.dia AND """+resto
 restr=""" AND NOT EXISTS (SELECT 1 FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento AND (g.lease_until IS NOT NULL OR g.status='running'))"""
 lst=','.join(str(x['evento']) for x in w)
 base=src+""", depara AS MATERIALIZED (
  SELECT c.cod_cidade,c.id_localidade,c.uf,c.nome_cidade,
       count(*) OVER(PARTITION BY c.id_localidade) ids,
       count(*) OVER(PARTITION BY c.uf,upper(c.nome_cidade)) nomes
  FROM public.tb_cidades c JOIN public.tbbi_dim_localidade b ON b.id_localidade=c.id_localidade AND b.estado=c.uf AND b.nome_cidade=c.nome_cidade AND b.nome_pais='Brasil'
 ), seguros AS MATERIALIZED (
  SELECT d.* FROM esperado d JOIN depara a ON a.cod_cidade=d.ibge AND a.id_localidade=d.novo_id AND a.uf=d.uf AND upper(a.nome_cidade)=upper(d.nova)
  WHERE a.ids=1 AND a.nomes=1 AND d.pais='BR'
  UNION ALL SELECT d.* FROM esperado d WHERE d.evento=47128 AND d.pais='VE' AND d.uf='XX' AND d.novo_id IS NULL AND d.ibge IS NULL
  AND exists(SELECT 1 FROM public.tb_paises_iso3166 WHERE cod_alpha2='VE')
 ) """
 update=base+"UPDATE public.tb_evento_corridas e SET "+('cod_cidade=d.ibge' if k=='codigos' else 'cidade=d.nova,estado=d.uf,pais=d.pais,id_localidade=d.novo_id,cod_cidade=d.ibge')+""" FROM seguros d WHERE e.id_evento=d.evento AND e.xmin::text=d.v AND """+inicial+restr+" RETURNING e.id_evento, e.xmin::text AS rev, CASE WHEN "+final+" THEN 1 ELSE 0 END AS ok"
 verify=src+"SELECT count(*) AS n FROM public.tb_evento_corridas e JOIN esperado d ON e.id_evento=d.evento WHERE "+final+restr
 reverse=src+'UPDATE public.tb_evento_corridas e SET '+('cod_cidade=NULL' if k=='codigos' else 'cidade=d.antes,estado=d.uf_antes,pais=d.pais_antes,id_localidade=d.id_antes,cod_cidade=NULL')+' FROM esperado d WHERE e.id_evento=d.evento AND '+final+restr+' RETURNING e.id_evento'
 original=src+"SELECT count(*) AS n FROM public.tb_evento_corridas e JOIN esperado d ON e.id_evento=d.evento WHERE "+inicial
 xs={
  'locked':"SELECT id_evento FROM public.tb_evento_corridas WHERE id_evento IN ("+lst+") ORDER BY 1 FOR UPDATE NOWAIT",
  'lockgeo':"SELECT id FROM public.tb_evento_geocoding WHERE id_evento IN ("+lst+") ORDER BY 1 FOR UPDATE NOWAIT",
  'aplicar':update,'verificar':verify
 }
 if sim:xs.update(reverter=reverse,original=original)
 return xs,reverse,original
def do(k,sim):
 w=dados(k)
 assert len(w)==(2748 if k=='codigos' else 73)
 xs,rev,original=sqls(k,sim)
 opt=dict(actor=139,n=len(w),sim=sim,mt=k=='municipios')
 cmd=cfg(opt)+preamble+'''
 transaction {
  queryExecute("SET LOCAL lock_timeout='1400ms'",{},opts);
  queryExecute("SET LOCAL statement_timeout='20s'",{},opts);
  if(cfg.mt){
   qmt=queryExecute("SELECT pg_try_advisory_xact_lock(9282026,5101837) AS ok",{},opts);
   if(!qmt.ok[1])throw(message='Município em atualização.');
   queryExecute("LOCK TABLE public.tbbi_dim_localidade, public.tb_cidades IN SHARE ROW EXCLUSIVE MODE NOWAIT",{},opts);
   qv=queryExecute("SELECT 1 WHERE NOT EXISTS (SELECT FROM public.tbbi_dim_localidade WHERE estado='MT' AND upper(nome_cidade)='BOA ESPERANÇA DO NORTE') AND NOT EXISTS (SELECT FROM public.tb_cidades WHERE cod_cidade=5101837 OR (uf='MT' AND (tag_cidade='boa-esperanca-do-norte' OR upper(nome_cidade)='BOA ESPERANÇA DO NORTE'))) AND EXISTS(SELECT FROM public.tb_evento_corridas WHERE id_evento=47565 AND cidade='Boa Esperança do Norte' AND estado='MT' AND ativo IS TRUE)",{},opts);
   if(qv.recordCount!=1)throw(message='Verificar município de MT e referências.');
   qd=queryExecute("INSERT INTO public.tbbi_dim_localidade ("""+''' + '" & (cfg.sim?"id_localidade,":"") & "nome_pais,regiao,estado,nome_estado,nome_cidade,capital,id_paises_iso3166) SELECT " & (cfg.sim?"(SELECT max(id_localidade)+1 FROM public.tbbi_dim_localidade),":"") & "'+'''nome_pais,regiao,estado,nome_estado,'Boa Esperança do Norte',false,id_paises_iso3166 FROM public.tbbi_dim_localidade WHERE id_localidade=5139 AND nome_cidade='Sorriso' AND estado='MT' AND nome_pais='Brasil' AND regiao='Centro-Oeste' AND id_paises_iso3166=31 RETURNING id_localidade",{},opts);
   if(qd.recordCount!=1)throw(message='Confirmar cadastro do MT.');
   qc=queryExecute("INSERT INTO public.tb_cidades(cod_uf,uf,nome_uf,cod_cidade,nome_cidade,tag_cidade,id_localidade) SELECT 51,'MT','Mato Grosso',5101837,'Boa Esperança do Norte','boa-esperanca-do-norte',CAST(:mid AS int) WHERE NOT EXISTS(SELECT FROM public.tb_cidades WHERE id_localidade=CAST(:mid AS int)) RETURNING cod_cidade",{mid=qd.id_localidade[1]},opts);
   if(qc.recordCount!=1)throw(message='Revisar código.');
  }
 '''
 cmd=cmd.replace('localidade ("""+"','localidade ("')
 cmd+='''
  function executeGeo(required string sql) {
   var qr='';
   cfquery(name="qr",datasource="runner_dba",timeout=22){writeOutput(preserveSingleQuotes(arguments.sql));}
   return qr;
  }
  locked=executeGeo(ops.locked);
  if(locked.recordCount!=cfg.n)throw(message='Fichas divergentes.');
  lockgeo=executeGeo(ops.lockgeo);
  m=executeGeo(ops.aplicar);
  if(m.recordCount!=cfg.n)throw(message="Quantidade mudou. Rever fichas. "&m.recordCount);
  for(line in m)if(line.ok!=1||compare(line.rev,m.rev[1])!=0)throw(message="Gatilho divergiu em "&line.id_evento);
  check=executeGeo(ops.verificar);
  if(check.n[1]!=cfg.n)throw(message='Erro na validação.');
  report={"n":cfg.n,"sim":cfg.sim,"rev":m.rev[1],"geocoding":lockgeo.recordCount};
  if(cfg.mt)report["mt"]=qd.id_localidade[1];
  if(cfg.sim){
   b=executeGeo(ops.reverter);
   r=executeGeo(ops.original);
   if(b.recordCount!=cfg.n||r.n[1]!=cfg.n)throw(message="Reversão não confere. "&b.recordCount&"/"&r.n[1]);
   report["reversao"]=true;
   transactionRollback();
  }
 }
 '''
 filename=k+('-sim' if sim else '-aplicado')
 if not sim:assert read(k+'-sim')['reversao'] and read(k+'-sim')['dados']==hashfile(w)
 if (P/(filename+'.json')).exists():print('Rodada preservada',filename);return
 rem="""import hashlib
p=Path(payload['dir'])
p.mkdir(exist_ok=True,mode=0o700)
assert (p.stat().st_mode & 0o777)==0o700
def backup(name,buf):
 f=p/name
 if not f.exists():
  with f.open('xb') as w:
   os.fchmod(w.fileno(),0o600);w.write(buf);w.flush();os.fsync(w.fileno())
 assert f.read_bytes()==buf
k=payload['k']
done=p/(k+'-aplicado.json')
assert not done.exists()
raw=json.dumps(payload['dados'],ensure_ascii=False,sort_keys=True).encode()
assert hashlib.sha256(raw).hexdigest()==payload['sha']
backup(k+'-antes.json',raw)
with tempfile.TemporaryDirectory(dir=p) as tmp:
 d=Path(tmp)
 os.chmod(d,0o755)
 # Read-only SQL fragments are passed in small constants. Larger payloads use a compressed data stream.
 import gzip
 text=json.dumps(payload['xs'],ensure_ascii=False).encode()
 s=base64.b64encode(gzip.compress(text)).decode()
 init='chunks=[];'+''.join('arrayAppend(chunks,"'+s[i:i+10000]+'");' for i in range(0,len(s),10000))
 init+='bin=binaryDecode(arrayToList(chunks,""),"base64");inp=createObject("java","java.io.ByteArrayInputStream").init(bin);gzin=createObject("java","java.util.zip.GZIPInputStream").init(inp);try{ops=deserializeJSON(charsetEncode(gzin.readAllBytes(),"utf-8"));}finally{gzin.close();}'
 out=bridge(ROOT,init+payload['cmd'])
assert out['n']==len(payload['dados'])
out['dados']=payload['sha']
if not payload['sim']:
 backup(k+'-aplicado.json',json.dumps(out,sort_keys=True).encode())
 back=payload['reverse'].replace('WHERE e.id_evento=d.evento AND e.ativo IS TRUE', "WHERE e.id_evento=d.evento AND e.xmin::text='"+str(out['rev'])+"' AND e.ativo IS TRUE")
 assert 'e.xmin::text=' in back
 backup(k+'-retorno.sql',('-- Para revisão do DBA. Abortar em qualquer divergência. Confirme '+str(out['n'])+' fichas. Preservar tabelas de referência.\\nBEGIN;\\n'+back+';\\n'+payload['original']+';\\nROLLBACK;\\n').encode())
print(json.dumps(out))"""
 cmd=cmd.replace('localidade ("" &','localidade (" &')
 out=remote(rem,dict(dir=folder,cmd=cmd,k=k,sim=sim,dados=w,reverse=rev,original=original,xs=xs,sha=hashfile(w)))
 print(k,out,flush=True);save(filename,out)
if __name__=='__main__':
 for k in sys.argv[2:]:do(k,sys.argv[1]=='teste')

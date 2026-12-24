from lote import *
from verifica01 import remoteScript
W=W1
path="/var/backups/business-estudo-mnt-20261216-uf-i06-v2"
def lote(name):
 assert name=='geo'
 return (W/'lote2.sql').read_text()
def pre(name):
 ref=json.loads((W/'antes2.json').read_text())
 sql=lote(name)+""" , ordered AS MATERIALIZED (
 SELECT l.*,row_number() OVER(ORDER BY id_evento) AS num FROM lote l
 ), gate AS MATERIALIZED (SELECT encode(sha256(convert_to(string_agg(to_jsonb(l)::text,'|' ORDER BY id_evento),'UTF8')),'hex') AS sha FROM lote l)
 SELECT jsonb_agg(to_jsonb(o)-'num' ORDER BY num)::text AS doc,(SELECT sha FROM gate) AS sha FROM ordered o GROUP BY (num-1)/100 ORDER BY (num-1)/100"""
 code="""import hashlib
p=Path(payload['path'])
p.mkdir(mode=0o700,parents=False,exist_ok=True)
assert not p.is_symlink() and (p.stat().st_mode & 0o777)==0o700
f=p/(payload['name']+'.json')
bb=bridge(ROOT,raw_query(payload['sql'])+'''parts=[]; for(i=1;i<=q.recordcount;i++)arrayAppend(parts,q.doc[i]);report={"parts":parts,"sha":q.sha[1]};''')
assert bb['sha']==payload['ref']['sha']
items=[a for part in bb['parts'] for a in json.loads(part)]
assert len(items)==payload['ref']['n']==len(set(x['id_evento'] for x in items))
assert all(i['cod_cidade'] is None and i['id_localidade'] in (None,i['local_novo']) and i['pais']=='BR' and (i['novo_pais']=='BR' or (i['id_evento']==49630 and i['novo_pais']=='GY')) and ((i['codigo'] and i['local_novo']) or i['id_evento']==49630) for i in items)
raw=json.dumps({'sha':bb['sha'],'items':items},ensure_ascii=False,sort_keys=True).encode()
if not f.exists():
 with f.open('xb') as w:
  os.fchmod(w.fileno(),0o600);w.write(raw);w.flush();os.fsync(w.fileno())
assert f.read_bytes()==raw
print(json.dumps(dict(n=len(items),hash=hashlib.sha256(raw).hexdigest())))"""
 v=remote(code,dict(path=path,name=name,ref=ref,sql=sql))
 print(name,v,flush=True)
 (W/('backup04-'+name+'.json')).write_text(json.dumps(v))
def apply(name,sim):
 meta=json.loads((W/'antes2.json').read_text())
 bak=json.loads((W/('backup04-'+name+'.json')).read_text())
 assert (W/'fontes2.json').exists() and len(ler('fontes2'))==94
 assert name=='geo' and meta['n']==bak['n']==94 and meta['sha']=='982b95e7e3001fb97cda901eba005c2e9c94b8a8af0f5107e5b9ea4e0186a9e1'
 if not sim:
  pilot=json.loads((W/'sim04-geo.json').read_text())
  assert pilot['n']==94 and pilot['sim']
 assign='cidade=p.nova_cidade,estado=p.nova_uf,pais=p.novo_pais,cod_cidade=p.codigo'
 select=lote(name)+""", gate AS MATERIALIZED (SELECT encode(sha256(convert_to(string_agg(to_jsonb(l)::text,'|' ORDER BY id_evento),'UTF8')),'hex') AS sha FROM lote l)
 SELECT l.* FROM lote l WHERE (SELECT sha FROM gate)='"""+meta['sha']+"""' AND EXISTS (SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)
 ORDER BY l.id_evento"""
 sql="""UPDATE public.tb_evento_corridas AS e SET """+assign+""" FROM ("""+select+""") AS p
 WHERE e.id_evento=p.id_evento AND e.xmin::text=p.rev AND e.cidade IS NOT DISTINCT FROM p.cidade AND e.estado IS NOT DISTINCT FROM p.estado
 AND e.pais=p.pais AND e.id_localidade IS NOT DISTINCT FROM p.id_localidade AND e.cod_cidade IS NOT DISTINCT FROM p.cod_cidade
 RETURNING e.id_evento,e.xmin::text AS versao, CASE WHEN e.cidade IS NOT DISTINCT FROM p.nova_cidade AND e.estado=p.nova_uf AND e.pais=p.novo_pais AND e.id_localidade IS NOT DISTINCT FROM p.local_novo AND e.cod_cidade IS NOT DISTINCT FROM p.codigo THEN 1 ELSE 0 END AS certo"""
 body=cfg({'sql':sql,'n':meta['n'],'sim':sim})+'''
 transaction {
  opts={datasource="runner_dba",timeout=50};
  queryExecute("SET LOCAL lock_timeout='1600ms'",{},opts);
  cfquery(name="mud",datasource="runner_dba",timeout=60){writeOutput(preserveSingleQuotes(cfg.sql));}
  if(mud.recordCount!=cfg.n)throw(message="Rever total gravado: "&mud.recordCount);
  rev=mud.versao[1];ids=[];
  for(row in mud){
    if(row.certo!=1 || compare(row.versao,rev)!=0)throw(message="Divergência após gatilho: "&row.id_evento);
    arrayAppend(ids,toString(row.id_evento));
  }
  conf=queryExecute("SELECT count(*) AS n FROM public.tb_evento_corridas e WHERE e.id_evento=any(string_to_array(:ids,',')::int[]) AND e.xmin::text=:rev AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento AND (g.status IS DISTINCT FROM 'insufficient_data' OR g.lease_until IS NOT NULL))",{ids={value=arrayToList(ids),cfsqltype="cf_sql_longvarchar"},rev=rev},opts);
  if(conf.n[1]!=cfg.n)throw(message="Revisar controle final.");
  report={"n":mud.recordCount,"rev":rev,"sim":cfg.sim};
  if(cfg.sim)transactionRollback();
 }
 '''
 code="""import hashlib
p=Path(payload['path'])
f=p/(payload['name']+'.json')
assert hashlib.sha256(f.read_bytes()).hexdigest()==payload['bak']['hash']
done=p/(payload['name']+'-executado.json')
assert not done.exists()
res=bridge(ROOT,payload['body'])
if not payload['sim']:
 with done.open('x') as w:
  os.fchmod(w.fileno(),0o600);json.dump(res,w);w.flush();os.fsync(w.fileno())
print(json.dumps(res))"""
 res=remote(code,dict(path=path,name=name,bak=bak,body=body,sim=sim))
 print(name,res,flush=True)
 assert int(res['n'])==meta['n']
 (W/(('sim04-' if sim else 'exec04-')+name+'.json')).write_text(json.dumps(res))

if __name__=='__main__':
 cmd=sys.argv[1]
 if cmd=='simular':
  pre('geo')
  apply('geo',True)
 elif cmd=='aplicar':
  apply('geo',False)
 elif cmd=='verificar':
  code=remoteScript.replace("('cod','geo','org')","('geo',)").replace("'pais':('novo_pais','varchar'),","'pais':('novo_pais','varchar'),'estado':('nova_uf','varchar'),")
  print(remote(code,dict(path=path,hashes=dict(geo=json.loads((W/'backup04-geo.json').read_text())['hash']))))

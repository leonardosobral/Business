from confere01 import *
from install import cfg
import hashlib
# Cópia e reversão por linha ficam no host de banco da aplicação, fora do diretório servido.
path='/var/backups/business-estudo-mnt-20261216-geo1'
def quoted(s):
 if s is None:return 'NULL'
 return "'"+str(s).replace("'","''")+"'"
def lote(name):
 assert name in ('geo','cod')
 return base+(audit if name=='geo' else audit.replace("'grafia','fonte','pais'","'codigo'"))
def pre(name):
 ref=json.loads((W/('antes01-'+name+'.json')).read_text())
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
assert all(i['tipo']!='codigo' or (i['cod_cidade'] is None and i['codigo'] and i['id_localidade']==i['local_novo'] and i['cidade']==i['nova_cidade']) for i in items)
raw=json.dumps({'sha':bb['sha'],'items':items},ensure_ascii=False,sort_keys=True).encode()
if not f.exists():
 with f.open('xb') as w:
  os.fchmod(w.fileno(),0o600);w.write(raw);w.flush();os.fsync(w.fileno())
assert f.read_bytes()==raw
print(json.dumps(dict(n=len(items),hash=hashlib.sha256(raw).hexdigest())))"""
 v=remote(code,dict(path=path,name=name,ref=ref,sql=sql))
 print(name,v,flush=True)
 (W/('backup01-'+name+'.json')).write_text(json.dumps(v))
def apply(name,sim):
 meta=json.loads((W/('antes01-'+name+'.json')).read_text())
 bak=json.loads((W/('backup01-'+name+'.json')).read_text())
 assert meta['n']==bak['n']=={'geo':418,'cod':7579}[name] and meta['sha']=={'geo':'3aee47b870025b6e5727f25aa85b74332635ebda3d9f72f12589a4b9ca906868','cod':'a8c33e53fd827f7c8a81264d9d511672842048322668e491c7a2d8af757e2b67'}[name]
 assign='cod_cidade=p.codigo' if name=='cod' else 'cidade=p.nova_cidade,cod_cidade=p.codigo,pais=p.novo_pais'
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
  conf=queryExecute("SELECT count(*) AS n FROM public.tb_evento_corridas e WHERE e.id_evento=any(string_to_array(:ids,',')::int[]) AND e.xmin::text=:rev AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento)",{ids={value=arrayToList(ids),cfsqltype="cf_sql_longvarchar"},rev=rev},opts);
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
 (W/(('sim01-' if sim else 'exec01-')+name+'.json')).write_text(json.dumps(res))
if __name__=='__main__':
 cmd=sys.argv[1]
 assert cmd in ('copiar','conferir','aplicar')
 for n in sys.argv[2:]:
  if cmd=='copiar':pre(n)
  else:apply(n,cmd=='conferir')

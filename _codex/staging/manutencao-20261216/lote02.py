from lote01 import *
def run(group,mode):
 assert group in ('faixas','org') and mode in ('simular','aplicar')
 age=group=='faixas'
 ref=json.loads((W/('antes02-'+group+'.json')).read_text())
 assert ref['n']==ref['unicos']==(960 if age else 168)
 assert ref['sha']==('27b9aecbbd1b41b43f394810ca34e0474b7885f98d6315609d34fbbf4fc27a63' if age else 'fd6506614cfd919fb5ea144180d223e9f4fa8f23c9a7611d902ab76493852ace')
 part=(W/(group+'-01.sql')).read_text()
 key='id_resultado' if age else 'id_evento'
 tbl='public.tb_resultados' if age else 'public.tb_evento_corridas'
 head=part+""", gate AS MATERIALIZED (SELECT encode(sha256(convert_to(string_agg(to_jsonb(l)::text,'|' ORDER BY """+key+"""),'UTF8')),'hex') AS sha FROM lote l)
 """
 backup=head+""", ordered AS MATERIALIZED (SELECT l.*,row_number() OVER(ORDER BY """+key+""") AS num FROM lote l)
 SELECT jsonb_agg(to_jsonb(o)-'num' ORDER BY num)::text AS doc,(SELECT sha FROM gate) AS sha FROM ordered o GROUP BY (num-1)/100 ORDER BY (num-1)/100"""
 select=head+"""SELECT l.* FROM lote l WHERE (SELECT sha FROM gate)='"""+ref['sha']+"""' AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) ORDER BY """+key
 if age:
  changes='idade_range=CAST(p.nova AS int4range)'
  restrict='e.id_resultado=p.id_resultado AND e.idade_range IS NULL AND e.data_nascimento IS NULL'
  check="e.idade_range::text=p.nova AND e.data_nascimento IS NULL AND e.sexo=left(e.nome_categoria,1)"
  after=" AND e.idade_range IS NOT NULL AND e.data_nascimento IS NULL"
 else:
  changes='organizador=p.novo'
  restrict='e.organizador=p.organizador AND p.fornecedor IS NULL'
  check="e.organizador=p.novo AND upper(trim(e.organizador))=upper(trim(p.organizador))"
  after=""" AND NOT EXISTS(SELECT FROM public.tb_evento_corridas_fornecedores f WHERE f.id_evento=e.id_evento AND f.id_fornecedor_tipo=1)
  AND (SELECT count(*) FROM public.tbbi_dim_organizacao_2026 d WHERE d.nome_original=e.organizador)=1"""
 sql="UPDATE "+tbl+" AS e SET "+changes+" FROM ("+select+") AS p WHERE e.id_evento=p.id_evento AND e.xmin::text=p.rev AND "+restrict+" RETURNING e."+key+" AS chave,e.xmin::text AS versao,CASE WHEN "+check+" THEN 1 ELSE 0 END AS certo"
 checkSQL="SELECT count(*) AS n FROM "+tbl+" e WHERE e."+key+" IN (SELECT unnest(string_to_array(:ids,',')::int[])) AND e.xmin::text=:rev"+after
 sim=mode=='simular'
 body=cfg(dict(sql=sql,check=checkSQL,n=ref['n'],sim=sim))+'''
 transaction {
  opts={datasource="runner_dba",timeout=55};
  queryExecute("SET LOCAL lock_timeout='1500ms'",{},opts);
  cfquery(name="mud",datasource="runner_dba",timeout=55){writeOutput(preserveSingleQuotes(cfg.sql));}
  if(mud.recordCount!=cfg.n)throw(message="Lote divergente: "&mud.recordCount);
  rev=mud.versao[1];ids=[];
  for(row in mud){
    if(row.certo!=1 || compare(row.versao,rev)!=0)throw(message="Divergência após gatilho.");
    arrayAppend(ids,toString(row.chave));
  }
  conf=queryExecute(cfg.check,{ids={value=arrayToList(ids),cfsqltype="cf_sql_longvarchar"},rev=rev},opts);
  if(conf.n[1]!=cfg.n)throw(message="Conflito após gravação.");
  report={"n":mud.recordCount,"rev":rev,"sim":cfg.sim};
  if(cfg.sim)transactionRollback();
 }
 '''
 code="""import hashlib
p=Path(payload['path'])
assert not p.is_symlink() and (p.stat().st_mode & 0o777)==0o700
f=p/(payload['group']+'.json')
done=p/(payload['group']+'-executado.json')
assert not done.exists()
bb=bridge(ROOT,raw_query(payload['sql'])+'''parts=[]; for(i=1;i<=q.recordcount;i++)arrayAppend(parts,q.doc[i]);report={"parts":parts,"sha":q.sha[1]};''')
assert bb['sha']==payload['ref']['sha']
items=[a for part in bb['parts'] for a in json.loads(part)]
assert len(items)==payload['ref']['n']==len(set(x[payload['key']] for x in items))
if payload['group']=='org':
 assert all(i['fornecedor'] is None and i['organizador'].strip().upper()==i['novo'].strip().upper() for i in items)
else:
 for i in items:i['idade_range']=None
raw=json.dumps({'sha':bb['sha'],'items':items},ensure_ascii=False,sort_keys=True).encode()
if not f.exists():
 assert payload['sim']
 with f.open('xb') as w:
  os.fchmod(w.fileno(),0o600);w.write(raw);w.flush();os.fsync(w.fileno())
assert f.read_bytes()==raw
res=bridge(ROOT,payload['body'])
res['backup']=hashlib.sha256(raw).hexdigest()
if not payload['sim']:
 with done.open('x') as w:
  os.fchmod(w.fileno(),0o600);json.dump(res,w);w.flush();os.fsync(w.fileno())
print(json.dumps(res))"""
 if not sim: assert json.loads((W/('sim02-'+group+'.json')).read_text())['n']==ref['n']
 res=remote(code,dict(path=path,group=group,key=key,ref=ref,sql=backup,body=body,sim=sim))
 print(group,res,flush=True)
 (W/(('sim02-' if sim else 'exec02-')+group+'.json')).write_text(json.dumps(res))
if __name__=='__main__':
 for group in sys.argv[2:]:run(group,sys.argv[1])

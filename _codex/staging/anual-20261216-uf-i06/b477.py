from apos477 import *
from tbase import *
v477=le('estado')
assert v477['bak'] is None and not v477['ativo'] and v477['p']==md(new)
assert md(v477['cells'][-1]['s'])=='92ba8a77881ae91f58fb3ca541065c0d'
assert all((x['id'],x['v'],x['run'],x['md'])in tt for x in v477['cells']if x['id'] not in(478,484))
assert ap==applyfile.read_text() and base in ap
location='/var/backups/business-estudo-mnt-20261216-i06-477'
gate="""SELECT 1 AS ok WHERE to_regclass('estudo.bkp_idade_range_20261216_477') IS NULL
 AND md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),''))='398b990eeb0e031cd9bd73abee2a1c0b'
 AND EXISTS(SELECT 1 FROM estudo.notebook_cells c JOIN estudo.notebook_runs r ON r.cell_id=c.id AND r.cell_version=c.version WHERE c.id=508 AND c.notebook_id=70 AND NOT c.archived AND r.id=477 AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.sql_text=trim(c.content) AND md5(c.content)='92ba8a77881ae91f58fb3ca541065c0d')
 AND EXISTS(SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin)
 AND (SELECT count(*)=2 AND bool_and(md5(pg_get_functiondef(t.tgfoid))in('8e8af1dba5567f6f9097fe3e4c7201dc','e89fdacfd5e28bd0910df8f2bd6fad6f')) FROM pg_trigger t WHERE t.tgrelid='public.tb_resultados'::regclass AND NOT t.tgisinternal)"""
sqlbackup=base+""", grupos AS MATERIALIZED (
 SELECT row_number() OVER(ORDER BY id_evento,percurso,sexo,categoria) AS seq,
 jsonb_build_array(id_evento,percurso::text,sexo,categoria,anterior::text,nova::text,ids) AS g
 FROM decisoes WHERE destino='corrigir'
), resumo AS MATERIALIZED (
 SELECT jsonb_build_object('lotes',(SELECT jsonb_object_agg(destino,n) FROM (SELECT destino,sum(n)n FROM decisoes GROUP BY destino)o),
 'hash',(SELECT md5(string_agg(id::text||'/'||id_evento::text||'/'||categoria||'/'||anterior::text||'/'||nova::text,'|' ORDER BY id)) FROM decisoes CROSS JOIN LATERAL unnest(ids) AS u(id) WHERE destino='corrigir'),
 'signature',encode(sha256(convert_to(string_agg(g::text,'|' ORDER BY seq),'UTF8')),'hex'))::text AS meta FROM grupos
)
SELECT jsonb_agg(g::text ORDER BY seq)::text AS doc,(SELECT meta FROM resumo) AS meta
FROM grupos WHERE EXISTS ("""+gate+""") GROUP BY (seq-1)/10 ORDER BY (seq-1)/10"""
helpers="""import gzip,collections,re,decimal
p=Path(payload['p'])
p.mkdir(mode=0o700,exist_ok=True)
assert not p.is_symlink() and (p.stat().st_mode&0o777)==0o700
b=p/'antes.json.gz'
def write(f,data):
 with f.open('xb') as w:
  os.fchmod(w.fileno(),0o600);w.write(data);w.flush();os.fsync(w.fileno())
 assert f.read_bytes()==data and (f.stat().st_mode&0o777)==0o600
def verificar(data):
 groups=data['grupos']
 ids={};events=set()
 for i,km,sexo,cat,a,n,seq in groups:
  assert re.fullmatch(r'[0-9]+(?:[.][0-9]+)?',km) and sexo in ('M','F')
  assert re.fullmatch(r'(?:[MFmf][ -]?)?[0-9]{2}[ /-]?[0-9]{2}',cat)
  lo,hi=map(int,re.findall('[0-9]+',a))
  assert a=='[%d,%d)'%(lo,hi) and n=='[%d,%d)'%(lo,hi+1) and lo<hi<=99
  events.add(i)
  for k in seq:
   assert type(k)==int and k>0 and k not in ids
   ids[k]=str(k)+'/'+str(i)+'/'+cat+'/'+a+'/'+n
 assert len(events)==2042 and len(ids)==179611
 assert hashlib.md5('|'.join(ids[k]for k in sorted(ids)).encode()).hexdigest()==data['meta']['hash']=='de4a4c10962c2a0ff1dc3ba6ed163a3e'
 assert data['meta']['lotes']=={'corrigir':179611,'revisar_codigo':13,'revisar_sobreposicao':468,'revisar_vizinha':7188}
 return groups
"""
def pre():
 script=helpers+"""
if not b.exists():
 got=bridge(ROOT,raw_query(payload['sql'])+'''if(q.recordCount<1)throw(message='Verificar escopo.');docs=[];for(i=1;i<=q.recordCount;i++)arrayAppend(docs,q.doc[i]);report={"rows":docs,"meta":q.meta[1]};''')
 txt=[r for part in got['rows'] for r in json.loads(part)]
 meta=json.loads(got['meta'])
 assert hashlib.sha256('|'.join(txt).encode()).hexdigest()==meta['signature']
 data=dict(meta=meta,grupos=[json.loads(r) for r in txt])
 verificar(data)
 write(b,gzip.compress(json.dumps(data,separators=(',',':')).encode()))
data=json.loads(gzip.decompress(b.read_bytes()))
groups=verificar(data)
print(json.dumps(dict(meta=data['meta'],grupos=len(groups),size=b.stat().st_size,sha=hashlib.sha256(b.read_bytes()).hexdigest())))"""
 r=remote(script,dict(p=location,sql=sqlbackup));salv('backup',r);print(r)
if __name__=='__main__':pre()

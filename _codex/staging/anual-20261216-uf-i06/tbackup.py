from tbase import *
rs="""import gzip,hashlib
p=Path(payload['p']);p.mkdir(mode=0o700,exist_ok=True)
assert (p.stat().st_mode&0o777)==0o700 and not p.is_symlink()
b=p/'antes.json.gz'
if not b.exists():
 data=bridge(ROOT,raw_query(payload['sql'])+'''parts=[]; for(i=1;i<=q.recordcount;i++)arrayAppend(parts,q.doc[i]);report={"parts":parts};''')
 d={}
 for part in data['parts']:
  for a in json.loads(part):
   table,l=a
   d.setdefault(table,[]).append(l)
 assert set(d)==set(payload['pre']['hashes'])
 for t,items in d.items():
  n,h,*_=payload['pre']['hashes'][t]
  assert len(items)==n and hashlib.sha256('|'.join(items).encode()).hexdigest()==h
  d[t]=list(map(json.loads,items))
 assert len(set(x['id_resultado'] for x in d['tb_resultados']))==1559
 assert len(set(x['id_resultado'] for x in d['tb_resultados_temp']))==1559
 assert all(i['id_evento']==37644 and i['tipo_corrida'] is None for t in ('tb_resultados_resumo','tb_resultados_resumo_2025')for i in d[t])
 assert all(e['obs_resultado']=='Crawler' and e['resultado_completo'] for e in d['tb_evento_corridas'])
 raw=json.dumps(dict(before=payload['pre'],rows=d),ensure_ascii=False).encode()
 with b.open('xb') as f:
  os.fchmod(f.fileno(),0o600);f.write(gzip.compress(raw));f.flush();os.fsync(f.fileno())
 assert gzip.decompress(b.read_bytes())==raw
assert json.loads(gzip.decompress(b.read_bytes()))['before']==payload['pre']
assert b.stat().st_mode&0o777==0o600
print(json.dumps(dict(sha=hashlib.sha256(b.read_bytes()).hexdigest(),size=b.stat().st_size)))"""
if __name__=='__main__':
 v=loadt('pre')
 validate(v)
 sql="WITH d AS MATERIALIZED ("+sqlData()+") SELECT jsonb_agg(jsonb_build_array(tabela,r::text) order by n)::text as doc FROM d GROUP BY tabela,(n-1)/12 ORDER BY tabela,(n-1)/12"
 r=remote(rs,dict(p=p,pre=v,sql=sql));savet('backup',r);print('Backup verificado',r['size'])

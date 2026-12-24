from tmove import *
safe_sig=sigsql().replace("FROM public.tb_evento_corridas_audits a WHERE id_evento in ('33084','37644')","FROM public.tb_evento_corridas_audits a WHERE id_evento in ('33084','37644') AND id_evento_corrida_audit=54462213").replace("FROM public.tb_evento_corridas_audits WHERE id_evento IN (37644,33084)","FROM public.tb_evento_corridas_audits WHERE id_evento IN (37644,33084) and id_evento_corrida_audit=54462213")
def backup2():
 r=go('integral',safe_sig)
 if r!=loadt('conferido'):
  print([k for k in r if r[k]!=loadt('conferido')[k]], [k for k in r['hashes']if r['hashes'][k]!=loadt('conferido')['hashes'][k]])
 assert r==loadt('conferido')
 # The new independent empty audit must remain at Caém. The old audit is now at SP.
 # Avoid conflicting (id_evento,source) and deleting audits when reverting.
 post=loadt('conferido')
 s=recovery(post).replace(sigsql(),safe_sig)
 a=s.index('UPDATE public.tb_evento_corridas_audits')
 b=s.index('UPDATE public.tb_evento_corridas SET',a)
 s=s[:a]+"""-- Le service d'audit""".replace("-- Le service d'audit","-- Preservar ambas as auditorias independentes. A de Caém foi gerada novamente, sem resultados.")+"\n"+s[b:]
 rev={**pre,'aud':post['aud'],'hashes':{**pre['hashes'],'tb_evento_corridas_audits':post['hashes']['tb_evento_corridas_audits']}}
 s=s.replace(lit(json.dumps(pre,ensure_ascii=False)),lit(json.dumps(rev,ensure_ascii=False)))
 assert s.count('id_evento_corrida_audit=54462213')==4 and 'UPDATE public.tb_evento_corridas_audits' not in s and 'ROLLBACK;' in s
 assert lit(json.dumps(rev,ensure_ascii=False))in s
 program="""import gzip
p=Path(payload['p'])
b=p/'antes.json.gz'
assert hashlib.sha256(b.read_bytes()).hexdigest()==payload['sha']
assert (p/'confirmada.json').exists()
url=next(e['url_resultado']for e in json.loads(gzip.decompress(b.read_bytes()))['rows']['tb_evento_corridas'] if e['id_evento']==37644)
assert '$est$' not in url
s=payload['sql'].replace('@@ANTERIOR@@',"'"+url.replace("'","''")+"'")
f=p/'reverter-com-revisao-auditorias.sql'
with f.open('x') as w:
 os.fchmod(w.fileno(),0o600);w.write(s);w.flush();os.fsync(w.fileno())
assert f.read_text()==s
print(json.dumps(dict(integro=True,anterior=True)))"""
 print(remote(program,dict(p=p,sha=loadt('backup')['sha'],sql=s)))
if __name__=='__main__':backup2()

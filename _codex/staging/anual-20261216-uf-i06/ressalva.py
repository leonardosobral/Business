from verificar import *
from aplicar2 import path
def restaurar(sim):
 assert a2[37644]['local']=='' and a2[37644]['estado']=='BA' and a2[37644]['idloc']==a2[37644]['cod']==None
 assert ler('exec04-geo')['rev']=='358341546'
 if not sim:assert ler('teste37644')['sim']
 sql="""UPDATE public.tb_evento_corridas e SET cidade='',id_localidade=NULL,cod_cidade=NULL
 WHERE id_evento=37644 AND xmin::text='358341546' AND cidade='Caém' AND estado='BA' AND pais='BR' AND ativo AND data_final=DATE '2026-02-08'
 AND id_localidade=1721 AND cod_cidade=2905107 AND e.nome_evento='2ª CORRIDA E CAMINHADA ZUMBI DOS PALMARES'
 AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento AND g.lease_until IS NOT NULL)
 AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)
 RETURNING id_evento,CASE WHEN cidade='' AND id_localidade IS NULL AND cod_cidade IS NULL AND estado='BA' THEN 1 ELSE 0 END as certo,xmin::text AS rev"""
 body=cfg(dict(s=sql,sim=sim))+"""
 transaction{
  opts={datasource="runner_dba",timeout=15};
  queryExecute("SET LOCAL lock_timeout='1500ms'",{},opts);
  cfquery(name='r',datasource="runner_dba",timeout=12){writeOutput(preserveSingleQuotes(cfg.s));}
  if(r.recordcount!=1||r.certo[1]!=1)throw(message='Rever alteração interveniente ou trigger.');
  report={"id":r.id_evento[1],"sim":cfg.sim,"rev":r.rev[1]};
  if(cfg.sim)transactionRollback();
 }"""
 code="""import hashlib
p=Path(payload['path'])
f=p/'geo.json'
assert hashlib.sha256(f.read_bytes()).hexdigest()==payload['hash']
done=json.loads((p/'geo-executado.json').read_text())
assert not done['sim'] and done['rev']=='358341546'
item=next(i for i in json.loads(f.read_text())['items'] if i['id_evento']==37644)
assert item['cidade']=='' and item['estado']=='BA' and item['cod_cidade'] is None and item['id_localidade'] is None and item['pais']=='BR'
z=p/'reversao-37644.json'
assert not z.exists()
r=bridge(ROOT,payload['body'])
if not r['sim']:
 with z.open('x') as w:
  os.fchmod(w.fileno(),0o600);json.dump(r,w);w.flush();os.fsync(w.fileno())
print(json.dumps(r))"""
 r=remote(code,dict(body=body,hash=ler('backup04-geo')['hash'],path=path))
 print(r,flush=True)
 salvar('teste37644' if sim else 'reversao37644',r)
if __name__=='__main__':
 restaurar(True)
 restaurar(False)

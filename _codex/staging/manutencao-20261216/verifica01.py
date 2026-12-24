from lote01 import *
remoteScript="""import hashlib
p=Path(payload['path'])
assert not p.is_symlink() and p.stat().st_mode&0o777==0o700
def literal(v):
 if v is None:return 'NULL'
 if type(v)==int:return str(v)
 return "'"+str(v).replace("'","''")+"'"
restore=['-- Reversão assistida. Conferir eventuais linhas excluídas por concorrência antes de confirmar.','BEGIN;', "SET LOCAL lock_timeout='2s';", 'SET LOCAL standard_conforming_strings=on;']
report={}
all_events=set()
for g,h in payload['hashes'].items():
 f=p/(g+'.json')
 assert hashlib.sha256(f.read_bytes()).hexdigest()==h and f.stat().st_mode&0o777==0o600
 done=json.loads((p/(g+'-executado.json')).read_text())
 assert not done['sim'] and done['rev'].isdigit()
 items=json.loads(f.read_text())['items']
 assert len(items)==done['n']
 key='id_resultado' if g=='faixas' else 'id_evento'
 table='public.tb_resultados' if g=='faixas' else 'public.tb_evento_corridas'
 # Um mesmo evento pode aparecer no lote de grafia, depois no de organizador.
 if g!='faixas':all_events.update(x[key] for x in items)
 if g=='faixas':
  pairs={'idade_range':('nova','int4range')}
 elif g=='org':
  pairs={'organizador':('novo','varchar')}
 elif g=='geo':
  pairs={'pais':('novo_pais','varchar'),'cidade':('nova_cidade','varchar'),'cod_cidade':('codigo','int'),'id_localidade':('local_novo','int')}
 else:pairs={'cod_cidade':('codigo','int')}
 oldcols=['original_'+k for k in pairs]
 newcols=['esperado_'+k for k in pairs]
 names=[key]+oldcols+newcols
 # Reversão confere os próprios campos, nunca regrava o registro inteiro.
 vals=[]
 for i in items:
  cols=[str(i[key])]+[literal(i[k])+'::'+v[1] for k,v in pairs.items()]+[literal(i[v[0]])+'::'+v[1] for k,v in pairs.items()]
  vals.append('('+','.join(cols)+')')
 if g=='org':assert all(i['fornecedor'] is None for i in items)
 where='AND '.join(['e.'+k+' IS NOT DISTINCT FROM p.esperado_'+k+' ' for k in pairs])
 if g=='org':
  where+=" AND NOT EXISTS (SELECT FROM public.tb_fornecedores f WHERE to_tsvector(unaccent(f.nome_fornecedor)) @@ plainto_tsquery('portuguese',unaccent(trim(p.original_organizador))))"
 assign=','.join(k+'=p.original_'+k for k in pairs)
 restore.append('-- '+g+' | '+str(len(items))+' linhas. Conferir gatilhos de cidade e fornecedor e novas revisões de cada ID.')
 # Versões da escrita posterior autorizada também podem coincidir durante a operação.
 restore.append('WITH p('+','.join(names)+') AS (VALUES '+',\\n'.join(vals)+') UPDATE '+table+' e SET '+assign+' FROM p WHERE e.'+key+'=p.'+key+' AND '+where+' RETURNING e.'+key+';')
 report[g]=len(items)
restore.append('ROLLBACK; -- Somente depois da revisão, o DBA decide se deve efetivar.')
z=p/'reverter-com-revisao.sql'
raw='\\n'.join(restore).encode()
if not z.exists():
 with z.open('xb') as w:os.fchmod(w.fileno(),0o600);w.write(raw);w.flush();os.fsync(w.fileno())
assert z.read_bytes()==raw
report['events']=len(all_events)
report['overlap']=sum(report[k] for k in ('cod','geo','org'))-len(all_events)
print(json.dumps(report))
"""
if __name__=='__main__':
 res=remote(remoteScript,dict(path=path,hashes={**{n:json.loads((W/('backup01-'+n+'.json')).read_text())['hash'] for n in ['cod','geo']},**{n:json.loads((W/('exec02-'+n+'.json')).read_text())['backup'] for n in ['org','faixas']}}))
 print(res,flush=True)
 (W/'audit01.json').write_text(json.dumps(res))

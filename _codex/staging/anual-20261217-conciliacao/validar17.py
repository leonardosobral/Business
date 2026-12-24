from fontes17 import *
from montar import montar
cut='2026-12-16'
def check():gerar_check()
def assembly():return montar(run)
def write(i,q):
 f=A/(str(i)+'.sql')
 if f.exists():assert f.read_text().strip()==q.strip()
 else:f.write_text(q+'\n')
code='def candidate():'+ (R/'assemble.py').read_text().split('def candidate():')[1].split("if __name__")[0]
exec(code.replace("save('candidate.json',a)","save('candidate',a)").replace(",a['conciliacao']",''),globals())
code="def qa(a):"+(R/'validate.py').read_text().split('def qa(a):')[1].split('def verify_current')[0]
for old,new in [('==139','==137'),('==843','==835'),('12495','12487'),('6861936','6858431'),('5818682','5770473'),('5211364','5212923'),('==982','==985'),('==710','==713'),('==22557','==22714')]:code=code.replace(old,new)
exec(code,globals())
oldqa=qa
def qa(doc):
 oldqa(doc)
 old={s['id']:s for s in json.loads((R/'candidate.json').read_text())['series']}
 new={s['id']:s for s in doc['series']}
 assert old.keys()-new.keys()=={'sexo_por_regiao_Não informada','capital_interior_Não classificada'}
 assert not new.keys()-old.keys()
 def vals(serie):return [x['atual'] for x in doc['comparacoes'] if x['serie']==serie]
 assert len(vals('ufs'))==27 and sum(int(v['contagem']) for v in vals('ufs'))==6858431
 assert len(vals('regioes_2026'))==5
 assert sum(int(v['contagem']) for v in vals('capital_interior_Brasil'))==6792429
 assert not doc['conciliacao']['pendente']
 assert doc['meta']['anual_r2']['pares_execucao']==ref(466)[1]
def verify_current(stage='test'):
 last=current()
 prev=load('antes')
 print('Recibo, execução em curso, versão lida:',last['recibo'],last['executando'],last['leitor'])
 assert last['produtos']==prev['produtos']
 assert not last['executando']
 orig=[i for i,x in prev['fontes'].items() if i!='418' and x!=last['fontes'].get(i)]
 assert not orig,orig
 for i in list(keymap)+[2025,2026]:
  if i==418 and stage=='test':
   assert prev['fontes']['418']==last['fontes']['418'];continue
  r=run(i);live=last['fontes'][r['cell']]
  assert live['v']==int(r['version']) and live['run']==int(r['id']) and digest17(live['s'].strip())==r['hash'] and (live['ok'] or (i==418 and stage=='launch')),i
 assert last['leitor']==(ref(418)[1] if stage=='live' else 442)
 print('Fontes e destinos conferidos',flush=True)
def conferir_live(final):
 if final:code="""reader=new estudo.includes.StudyEditions().annual(); report={"id":reader.run_id,"v":reader.cell_version,"doc":reader.payload_json};"""
 else:code="""q=queryExecute("SELECT id,cell_version,(result->'rows'->0->'payload')::text AS doc FROM estudo.notebook_runs WHERE cell_id=418 AND id="""+run(418)['id']+""" AND status='ok' AND NOT truncated AND row_count=1",{},{datasource='runner_dba'});report={"id":q.id[1],"v":q.cell_version[1],"doc":q.doc[1]};"""
 r=cf(code);doc=json.loads(r.pop('doc'))
 print('Conferindo',r);assert int(r['id'])==ref(418)[1] and r['v']==run(418)['version']
 assert doc==load('candidate')
 qa(doc);save('live' if final else 'conferido',r)
if __name__=='__main__':
 for mode in sys.argv[1:]:
  if mode=='test':
   verify_current();candidate();qa(load('candidate'))
  if mode=='launch':
   qa(load('candidate'));verify_current();launch(418,assembly());conferir_live(False)
  if mode=='publish':
   assert load('release-publish')['verified_hashes']==1
   verify_current('launch');conferir_live(False);freeze([418])
  if mode=='live':conferir_live(True);verify_current('live')

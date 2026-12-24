import sys, csv
from pathlib import Path
from datetime import datetime
D=Path(__file__).resolve().parent
sys.path.insert(0,str(D.parent))
import executar as orig
from calendario import *
prev=load('fisica-antes')
def read17(k):return json.loads((D/(k+'.json')).read_text())
def store17(k,v):
 f=D/(k+'.json')
 if f.exists():assert read17(k)==v,k
 else:
  with f.open('x') as out:json.dump(v,out,indent=1,ensure_ascii=False)
def match():
 attachment=Path('/Users/leonardosobral/.codex/attachments/c73c69f8-ebed-41ea-9e9b-9acf1b567995/Texto colado.txt')
 with attachment.open(encoding='utf-8-sig')as f: row,=csv.reader(f,delimiter='\t')
 assert len(row)==8
 obj=query(f"""SELECT jsonb_build_object('r',to_jsonb(a)::text)::text AS payload FROM {fact}_audit a WHERE singleton""")
 audit=json.loads(obj['r'])
 for i,k in enumerate(['loaded_at','checked_at']):
  assert datetime.datetime.fromisoformat(audit[k])==datetime.datetime.fromisoformat(row[i].replace(' +','+'))
 for k,r in zip(['cutoff','status','periodos','monthly_rows','quality','snapshot_id'],row[2:]):
  assert audit[k]==(json.loads(r) if k in ['periodos','monthly_rows','quality'] else r),k
 assert audit['status']=='ready_for_review' and audit['cutoff']=='2026-12-16' and audit['quality']['fact']==6859404
 print('Recibo integral OK',audit['snapshot_id'],audit['checked_at'],flush=True)
 store17('audit',audit)
 control=cal17().replace('calendario_pr','orig17')
 s=filtro()+', '+control[5:]+"""
 SELECT jsonb_build_object('liquido',count(*),'divergencias',count(*) filter(where
  jsonb_build_array("""+','.join('a.'+k for k in fields)+""") IS DISTINCT FROM jsonb_build_array("""+','.join('b.'+k for k in fields)+""")),'distintos',count(distinct a.id_evento),
  'faltando',count(*) FILTER(WHERE a.id_evento IS NULL OR b.id_evento IS NULL))::text AS payload
 FROM calendario_pr a FULL JOIN orig17 b USING(id_evento)"""
 result=query(s);print('Calendário',result,flush=True)
 store17('dif',result)
 txt=(A.parents[2]/'estudo/anual/carga.cfm').read_text().split('<cfscript>')[1].split('</cfscript>')[0]
 p=cf(txt+"""report={"controle":cargaControleOK,"estado":cargaEstado,"analise":cargaAnaliseOK,"pares":cargaMesmas.pares,"fila":cargaAnalise.row_count[3],"divergencias":cargaDivergencias};""")
 print('Painel',p,flush=True);assert p['estado']=='matched' and p['controle'] and p['analise']
 store17('painel',p)
if __name__=='__main__':match()

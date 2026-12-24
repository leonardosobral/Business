from ops import *
from comum import query
sys.path.pop(0)
from html import escape
base=W/'output/playwright'
base.mkdir(exist_ok=True,parents=True)
rows=query((W/'status.sql').read_text())
assert rows['complete'] and rows['blocked']==11
data=json.loads((W/'section.json').read_text());ids=data['ids']
cells=[dict(id=v,version=next((c["version"] for c in rows["checks"] if str(c["cell_id"])==str(v)),1),cell_order=int(v)-467,lang='markdown' if k in ('guia','registro') else 'sql',content=(Q/(k+('.md' if k in ('guia','registro') else '.sql'))).read_text().strip(),source_key='mnt-2026-'+k if k not in ('guia','registro') else 'nota-mnt-2026-'+k) for k,v in sorted(ids.items(),key=lambda x:int(x[1]))]
files={'list':[dict(id=6,titulo='Brasil que Corre Provas — Estudo e publicação')],'sections':[dict(id=70,title='2026 — Manutenção da base · antes de publicar')],'notebook':dict(id=70,title='2026 — Manutenção da base · antes de publicar',source_key='bqc-manutencao-2026',cells=cells),'maintenance':rows}
files['getRun']=dict(id=366,result_json=json.dumps(dict(rows=[dict(codigo='g03',lote=1,itens=[dict(id_evento=i,prova='Corrida de teste '+str(i),cidade='São Paulo' if i%2 else 'Brasília',uf='SP' if i%2 else 'DF',conclusoes=i*5) for i in range(1,421)])]),ensure_ascii=False))
html='''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>*{box-sizing:border-box}body{background:#181818;color:white;font:16px/1.4 Arial,sans-serif}button,select,input{font:inherit}select{max-width:100%;min-width:0}.business-page{padding:6px}</style>'''
a=B/'estudo/assets'
for n in [B/'assets/css/business-ui.css',a/'vendor/codemirror.css',a/'notebook.css',a/'maintenance.css']:
 html+='<link rel="stylesheet" href="'+n.as_uri()+'">'
html+=(B/'estudo/home.cfm').read_text().replace('<cfoutput>','').replace('</cfoutput>','').replace('#encodeForHTMLAttribute(SESSION.estudoCsrf)#','fixture')
html+='<script>const fixtures='+json.dumps(files,ensure_ascii=False).replace('</','<\\/')+';window.fetch=async (path,args)=>({ok:true,json:async()=>({ok:true,data:fixtures[args.body.get("action")]})});</script>'
for n in ['vendor/codemirror','vendor/sql','vendor/markdown','vendor/xml','vendor/purify','vendor/marked','notebook-data','maintenance','notebook']:
 html+='<script src="'+(a/(n+'.js')).as_uri()+'"></script>'
(base/'test.html').write_text(html)

from pathlib import Path
import json,sys,base64,re
from pypdf import PdfReader
for file in map(Path,sys.argv[1:]):
 pdf=PdfReader(file)
 src=json.loads(file.with_suffix('.json').read_text())
 ht=file.with_suffix('.html').read_text()
 pub='Resumo' in file.name
 assert len(pdf.pages)==len(src['pages'])==len(pdf.outline)==ht.count('<section class="tela"')==(8 if pub else 23)
 assert base64.b64decode(ht.split('href="data:application/pdf;base64,')[1].split('"')[0])==file.read_bytes()
 num={p.indirect_reference.idnum:i for i,p in enumerate(pdf.pages,1)}
 destinations={}
 urls=[]
 for i,p in enumerate(pdf.pages,1):
  ann=[l.get_object() for l in p['/Annots']]
  assert ann
  destinations[i]=set(num[l['/Dest'][0].idnum]for l in ann if '/Dest'in l)
  urls.extend(l['/A']['/URI']for l in ann if '/A'in l)
  assert p.extract_text().strip()
 assert not any('maratonas-revisao' in x or 'plano-anual' in x for x in urls)
 if pub:
  assert not urls and not any(s in ht for s in ['business.roadrunners.run','Vínculo cadastrado','Contas com tênis','QUANTOS PARES','A SEGUNDA PROVA?'])
  assert all(8 in destinations[i] for i in range(1,8))
 else:
  for i,(_,origins,web) in enumerate(src['details'],18):
   assert i in destinations[17] and 17 in destinations[i]
   for p,_ in origins:assert i in destinations[p] and p in destinations[i]
  assert len(urls)==18
 print(file.name,len(pdf.pages),'páginas,',sum(len(v) for v in destinations.values()),'links internos,',len(urls),'consultas externas, PDF idêntico')

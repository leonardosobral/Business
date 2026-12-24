from pathlib import Path
W=Path(__file__).resolve().parent
pt=(W/'testui.py').read_text().replace("session='mntbqc1216'", "session='idadebqc1216'").replace("dest/'processes.json'","dest/'processes-ages.json'")
s=pt[:pt.index("html=(dest")]+'''
import mimetypes
B=pathlib.Path(__file__).resolve().parents[3]
R=B/'estudos/leitor'
html=(R/'pagina.html').read_text().replace('<body data-endpoint="dados.cfm">','<body data-endpoint="/estudo/anual/dados.cfm" data-annual-draft="true"><aside class="annual-draft-banner"><strong>ANUAL 2026 · RASCUNHO INTERNO</strong><span>Idades com corte próprio indicado no capítulo. Os demais recortes ainda usam a base histórica até setembro.</span><a href="/estudo/anual/carga.cfm">Conferir carga anual →</a></aside>').replace('<script defer src="estudo.js"></script>', '<script defer src="/estudo/anual/idades.js"></script><script defer src="estudo.js"></script>').replace('<option value="2025">Edição 2025 · prévia</option>', '')
assets={'/estudo/anual/dados.cfm':((dest/'annual-379.json').read_bytes(),'application/json; charset=utf-8'),'/estudo/anual/idades.js':((B/'estudo/anual/idades.js').read_bytes(),'text/javascript')}
for file in list(R.glob('*.js'))+[R/'estudo.css']+list((R/'assets').glob('*')):
 if file.is_file() and file.suffix in ['.js','.css','.png','.woff2','.svg','.jpg']:
  assets['/'+str(file.relative_to(R))]=(file.read_bytes(),mimetypes.guess_type(file.name)[0])
'''+pt[pt.index("assets['/']="):pt.index(" cli('resize'")].replace('/?caderno=6&secao=70','/?ano=2026#idades')+'''
 def chapter(anchor,name):
  cli("eval","()=>document.getElementById('"+anchor+"').scrollIntoView({block:'start',behavior:'instant'})")
  result=cli("eval","""()=>({w:innerWidth,overflow:document.documentElement.scrollWidth-innerWidth,chart:document.querySelectorAll('#idades canvas,#idades-2 canvas').length,txt:document.querySelector('#idades .editorial-aside').innerText,source:document.querySelector('#idades .card-source').innerText,sec:document.querySelector('#idades-2 .chapter-heading').innerText.slice(0,175)})""").split("### Ran")[0]
  print(name,result,flush=True)
  cli('screenshot','--filename='+name+'.png')
  assert '"chart": 3' in result and '"overflow": 0' in result and '16/12/2026' in result
  return result
 cli('resize','1340','920')
 assert '820.878' in chapter('idades','age-desktop')
 chapter('idades-2','age-sources')
 cli("eval","()=>document.querySelector('#idades [data-value=F]').click()")
 cli('resize','390','844')
 assert '3.188.377' in chapter('idades','age-mobile')
 cli('eval',"()=>document.querySelector('#idades [data-value=M]').click()")
 assert '2.642.192' in chapter('idades-2','age-mobile-sources')
 cli('eval',"()=>document.querySelector('#idades [data-export]').click()")
 owned.update(proc())
 print('Age CSV',[(f.name,len(f.read_text().splitlines())) for f in dest.rglob('brasil-que-corre-*.csv')])
'''+pt[pt.index('finally:'):]
(W/'visual-age.py').write_text(s)

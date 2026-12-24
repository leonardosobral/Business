import subprocess, re, html, concurrent.futures, json
from collections import Counter
from pathlib import Path
def fetch(a):
 evt,sex,page=a
 base='https://esportecorrida.com.br/v3/ver_resultado.php?descricao='+sex+'&evt='+str(evt)
 url=base if page==1 else page
 r=subprocess.run(['curl','-sS','--max-time','13','--fail',url],capture_output=True)
 if r.returncode:
  raise RuntimeError(r.stderr[:160])
 s=r.stdout.decode('utf-8','replace')
 rows=re.findall(r'<tr\b.*?</tr>',s,re.S|re.I)
 dados=[]
 for row in rows:
  cells=[' '.join(html.unescape(re.sub(r'<[^>]*?>',' ',cell)).split()) for cell in re.findall(r'<t[hd]\b[^>]*>(.*?)</t[hd]>',row,re.S|re.I)]
  if len(cells)>=9 and re.match('[0-9]',cells[0]):
   dados.append((cells[0],cells[4],cells[5]))
 keys=Counter((a,b)for _,a,b in dados)
 assert all(re.fullmatch('[0-9-]{0,3}',a) and re.fullmatch('[MF]?[0-9-]{0,6}',b) for a,b in keys)
 return [evt,sex,len(dados),[[a,b,v]for (a,b),v in keys.items()],re.findall(r'([0-9.]+) resultado\(s\)',html.unescape(re.sub(r'<[^>]*?>','',s)))[:1],[int(re.match(r"[0-9]+",t[0])[0]) for t in dados]]
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(max_workers=2)as pool:
  d=list(pool.map(fetch,[(e,s,1) for e in (2715,2391) for s in ['MASCULINO','FEMININO']]))
  print(d)
  if all(t[2]>0 for t in d):Path('transf37644/apos477/esporte.json').write_text(json.dumps(d))

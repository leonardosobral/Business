"""Deriva as duas prévias offline dos mesmos textos e links usados no PDF."""
from pathlib import Path
import sys,json,base64,re
from html import escape as e
import panweb,miolo
F=Path(__file__).resolve().parent
D=F.parent/'bqc-pdf96-20261220'
def url(file):
 return 'data:'+{'.png':'image/png','.webp':'image/webp','.woff2':'font/woff2','.pdf':'application/pdf'}[file.suffix]+';base64,'+base64.b64encode(file.read_bytes()).decode()
files={'body':Path('assets/fonts/runpro-public/body.woff2'),'display':Path('assets/fonts/runpro-public/display.woff2'),'capa':Path('estudo/anual/capa-2026.webp')}
files.update({'fotos'+str(i):D/f'fotos{i}.png' for i in range(1,5)})
files['dupla']=D/'dupla.png'
files.update({k:F/(k+'.png') for k in ['50-mais','rodizio','chegada']})
def free(p,ts):
 t=list(map(e,ts))
 if p==1:return f'<div class="publica inicio"><div><b class="rubrica">{t[0]} · {t[1]}</b><h2>{t[2]}<br>{t[3]}<br><em>{t[4]}</em></h2><p class="sub">{t[5]}</p></div></div>',''
 if p==3:return panweb.conteudo(7,ts)
 if p==4:
  h,s=miolo.conteudo(14,ts)
  return h.replace('#d59610','#d3d0c7').replace('stroke="currentColor"','stroke="#00656c"'),s.replace('background:var(--gold)','background:var(--paper)')
 if p in (2,5,6):
  head=f'<em>{t[0]}</em>{t[1]}' if p!=5 else f'{t[0]}<em>{t[1]}</em>'
  return f'<div class="publica fr{p}"><div class="frfoto"></div><article><h2>{head}</h2><div><p>{t[2]}</p><p class="sub">{t[3]}</p></div></article></div>',''
 if p==7:
  values=[191045,185530,609411,498957,769353,581265,545321,808681,784935,502334,960988,375641]
  m=''.join(f'<div style="height:{100*v/max(values)}%;background:{"#ffbf23" if i==10 else "#111"}" title="{v:,}"><i>{t[2+i]}</i>'+('<b>'+t[14]+'</b>' if i==10 else '')+'</div>' for i,v in enumerate(values))
  return f'<div class="publica fr7"><div><h2>{t[0]}<strong>{t[1]}</strong></h2><p>{t[15]}</p><p class="sub">{t[16]}</p></div><div class="meses">{m}</div></div>',''
 notes=''.join(f'<div><h3>{t[i]}</h3><p>{t[i+1]}</p></div>'for i in range(1,9,2))
 return f'<div class="publica fr8"><h2>{t[0]}</h2><article>{notes}</article><p class="sub">{t[-1]}</p></div>',''

def annex(d,data):
 if d['p']==17:
  jumps=''.join(f'<a href="#p{17+i}"><b>{i:02d}</b> {e(group[0])}</a>'for i,group in enumerate(data['details'],1))
  return '<div class="ad indice"><div><div class="ilustra"></div><h2>Anexos</h2><p>Como chegamos aos números desta edição</p><p>Use os atalhos de cada anexo para voltar à leitura. Os dados são parciais e as fotos ilustrativas foram geradas com IA.</p></div><div>'+jumps+'</div></div>',''
 table='<table><thead><tr>'+''.join(f'<th>{e(m)}</th>' for m in d['head'])+'</tr></thead><tbody>'
 for row in d['table']:table+='<tr>'+''.join(f'<td>{e(m)}</td>'for m in row)+'</tr>'
 table+='</tbody></table>'
 more=''.join(f'<a href="{e(url_)}" target="_blank" rel="noopener">{e(k)} ↗</a>'for k,url_ in d['web'])
 back=''.join(f'<a href="#p{n}">{n:02d} · {e(k)}</a>'for n,k in d['origins'])
 return f"""<div class="ad"><div><b class="rubrica">Anexo {d['annex']:02d} / 06</b><h2>{e(d['title'])}</h2><p>{e(d['intro'])}</p><h3>{e(d['sub'])}</h3><p>{e(d['note'])}</p></div>
 <div>{table}<nav><b>Business</b>{more}</nav><nav><b>Voltar para</b>{back}</nav></div></div>""",''
def build(pdf):
 data=json.loads(pdf.with_suffix('.json').read_text())
 pub=len(data['pages'])==8
 blocks=[];style=(F/'app.css').read_text()
 spec={p:(i+17,name)for i,(name,origins,ws)in enumerate(data['details'],1) for p,k in origins}
 for d in data['pages']:
  p=d['p']
  if pub:
   body,css=free(p,d['texts'])
   group=['Resumo','Resumo','Quem corre','Quem corre','Distâncias','Geografia','Calendário','Fontes'][p-1]
   to,title=(8,'Como ler os dados') if p!=8 else (1,'Voltar à capa')
   color=['k','k','y','w','k','k','a','w'][p-1]
  else:
   if p>=17:body,css=annex(d,data)
   else:body,css=(panweb if p<8 else miolo).conteudo(p,d['texts'])
   group='Panorama' if p<6 else 'Quem corre' if p<13 else 'Participação feminina' if p<17 else 'Anexos'
   if p in spec:
    to,topic=spec[p]
    title=f'Anexo {to-17:02d} · {topic}'
   else:to,title={1:(2,'Conhecer o grupo'),6:(7,'Ver o perfil'),13:(14,'Ver participação'),17:(1,'Voltar ao início')}.get(p,(17,'Índice dos anexos'))
   color='kwakwkykwkawkykwk'[p-1] if p<=17 else 'w'
  bg={'a':'#85ced1','y':'#f4b120','k':'#111','w':'#f4f0e6'}[color]
  fg='#faf9f5' if color=='k' else '#111'
  blocks.append(f"""<section class="tela" id="p{p}" data-title="{e(d['title'])}" data-chapter="{group}" style="--paper0:{bg};--ink0:{fg}">{body}
   <div class="rod"><b>{'Resumo gratuito' if pub else 'Prévia'} · Até 16 dez 2026</b><a href="#p{to}">{title}</a></div></section>""")
  style+='\n'+css
 # Os ativos são estritamente os desta edição.
 if pub:
  style=style[:style.index('.indice{')]+style[style.index('.publica h2,.publica strong{font-size:clamp(55px'):]
 else:
  style=style[:style.index('.publica h2,.publica strong{font-size:clamp(55px')]+style[style.index('@media(max-width:760px)'):]
 used=set(re.findall(r"asset:([\w-]+)",style))
 if pub:assert not (used&{'50-mais','rodizio','chegada','dupla','fotos3','fotos4'})
 for key in sorted(used):
  style=style.replace('asset:'+key,url(files[key]))
 assert 'asset:' not in style
 app=(F/'leitor.html').read_text()
 if pub:
  app=app.replace(' id="rr-appendix" hidden>Anexos',' id="rr-appendix" hidden>').replace('const annex=idx(\'#p17\');','const annex=-1;')
  a=app.index(' if(annex>=0)');b=app.index(' function update(',a)
  app=app[:a]+app[b:]
  app=app.replace('Baixar PDF','Baixar PDF gratuito')
 app=app.replace('Brasil-que-Corre-2026-Piloto-Fotografia.pdf',pdf.name).replace('<!--CONTEUDO-->','\n'.join(blocks)).replace('<!--ESTILOS-->',style).replace('<!--LOGO-->',url(Path('estudos/leitor/assets/road-runners.png'))).replace('<!--PDF-->',url(pdf))
 if pub:
  assert 'business.roadrunners.run' not in app and 'aumento nas mesmas' not in app
 pdf.with_suffix('.html').write_text(app)
for path in sys.argv[1:]:build(Path(path))

"""Matriz editorial da prévia interna, coleta de 17/12/2026, execução 733, revisão 16.
Na raiz de Business, execute com um JSON local autorizado da edição e o destino.
Uso: python3 panorama.py agregado.json previa.pdf [--quem-corre | --distancias | --completo]
Para usar as imagens do acervo, mantenha RoadRunners ao lado do projeto Business.
Requer Python com reportlab, fonttools, brotli, Pillow e numpy, e Node.
Os textos e as escalas refletem o corte de 16/12. Atualize-os com os dados de cada edição.
"""
import argparse, tempfile, subprocess
from fontTools.varLib.instancer import instantiateVariableFont
from pathlib import Path
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from fontTools.ttLib import TTFont as FT
from fontTools.pens.basePen import BasePen
from fontTools.svgLib.path import parse_path
import xml.etree.ElementTree as ET
from PIL import Image
import json,math,numpy as np
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('agregado',type=Path)
parser.add_argument('destino',type=Path)
parser.add_argument('--quem-corre',action='store_true',help='Inclui o segundo capítulo e atualiza os links da capa.')
parser.add_argument('--distancias',action='store_true',help='Inclui Quem corre e Distâncias e ritmo.')
parser.add_argument('--completo',action='store_true',help='Monta o estudo inteiro em uma prévia para discussão.')
args=parser.parse_args()
if args.completo:
 args.distancias=True
 from reportlab import rl_config
 rl_config.useA85=0
if args.distancias:args.quem_corre=True
if args.destino.exists(): parser.error('Escolha um novo nome para o arquivo de saída.')
tmp=tempfile.TemporaryDirectory(prefix="bqc-pdf-")
T=Path(tmp.name)
raw=json.loads(args.agregado.read_text())
if raw['meta']['anual_r2']['corte']!='2026-12-16' or raw['comparativo']['meses_completos']['resultados_2026']!=6814468:
    parser.error('Os dados mudaram. Revise as manchetes e os gráficos desta prévia antes de gerar outra edição.')
adapter="""
const A=require('./estudos/leitor/dados.js');
const d=JSON.parse(require('fs').readFileSync(0,'utf8'));
const series={};
const qc=/^(idades_|cobertura_idades_|geracoes_2026_|alfa_z_variacao_pp_|geracao_criterio_2026_|perfil_cards$|outros_esportes$)/;
const dr=/^(distancias_detalhe$|distancia_dentro_|geracao_dentro_distancia_|performance_|cna_)/;
for(const {id} of d.series.filter(x=>process.argv[1]==='all' || /^(sexo_dentro_distancia_|distancias_faixas$|sexo_2026$)/.test(x.id) || (process.argv[1]!=='panorama' && qc.test(x.id)) || (process.argv[1]==='dr' && dr.test(x.id)))){
  series[id]=A.series(d,id,'atual').values;
}
process.stdout.write(JSON.stringify({series,highlights:A.highlights(d,'atual'),comparison:d.comparativo,meta:d.meta.anual_r2}));
"""
D=json.loads(subprocess.check_output(['node','-e',adapter,'all' if args.completo else 'dr' if args.distancias else 'qc' if args.quem_corre else 'panorama'],input=json.dumps(raw).encode()))
for family,weight in [('body',500),('body',650),('body',800),('display',800)]:
    font=FT('assets/fonts/runpro-public/'+family+'.woff2')
    if 'fvar' in font:font=instantiateVariableFont(font,{'wght':weight})
    font.flavor=None
    font.save(T/(family+str(weight)+'.ttf'))
dat=D['comparison']; tot=dat['meses_completos']; events=dat['provas']['meses_completos']; wom=dat['mulheres']
pares=D['meta']['pares'];both=pares['coorte_pareada'];same=pares['coorte_mesmos_percursos']
bands=D['series']['distancias_faixas']
female=[next(v for v in D['series']['sexo_dentro_distancia_'+a['label']] if v['label']=='F') for a in bands]
cover=D['highlights'][2]
def n(x):return f'{int(x):,}'.replace(',','.')
def f(x,d=2):return f'{float(x):.{d}f}'.replace('.',',')
def pct(x,d=2):return f(x,d)+'%'
a=tot['resultados_2025'];b=tot['resultados_2026']
x25=np.cumsum([m['resultados_2025'] for m in dat['mensais']]).tolist()
x26=np.cumsum([m['resultados_2026'] for m in dat['mensais']]).tolist()
assert x25[-1]==a and x26[-1]==b and b==D['highlights'][0]['value']
assert D['meta']['corte']==pares['corte']=='2026-12-16'
assert (x26[6]-x25[6])<1e6<(x26[7]-x25[7])
assert all(m==0 or x26[m]>=x26[m-1] for m in range(12))
assert sum(l['count'] for l in bands)==bands[0]['denominator']
assert all(y['denominator']==x['count'] for x,y in zip(bands,female))
assert both['cresceram']+both['cairam']+both['iguais']==both['pares']==991
assert n(both['delta'])==n(both['concluintes_2026']-both['concluintes_2025'])
assert all(abs(float(p['variacao_pct'])-100*(p['concluintes_2026']/p['concluintes_2025']-1))<.00001 for p in [both,same])
assert wom['denominador_2026']==b and wom['contagem_2026']==D['series']['sexo_2026'][0]['count']
W,H=612,792; L,R=36,576
Y='#F4B120'; A='#85CED1'; P='#FAF9F5'; M='#BBBBB9'; G='#414141'; K='#101011'; C='#FF9676'; BK='#08090A'
B='Barlow';U='Manrope';S='Semi';E='Extra'
for name,fn,style in [(B,'display800','ExtraBold'),(U,'body500','Medium'),(S,'body650','SemiBold'),(E,'body800','ExtraBold')]:
 orig=FT(T/(fn+'.ttf'))
 if name!=B:
  na=orig['name']
  for id_,v in [(6,'Manrope-'+style),(4,'Manrope '+style),(1,'Manrope '+style),(2,'Regular')]:
   for rec in na.names:
    if rec.nameID==id_:rec.string=v.encode(rec.getEncoding())
  orig.save(T/(name+'.ttf'));fn=name
 pdfmetrics.registerFont(TTFont(name,str(T/(fn+'.ttf'))))
c=Canvas(str(T/'previa.pdf'),pagesize=(W,H),initialFontName=U,pageCompression=1,lang='pt-BR',pdfVersion=(1,5))
c.setTitle('O Brasil que Corre Provas 2026 | Prévia para discussão' if args.completo else 'O Brasil que Corre Provas 2026 | Panorama'+(', Quem corre e Distâncias e ritmo' if args.distancias else ' e Quem corre' if args.quem_corre else ''))
c.setAuthor('Road Runners');c.setSubject('Prévia interna do estudo anual. Dados de 1º de janeiro a 16 de dezembro de 2026.')
c.setCreator('Road Runners | Estudos');c.setViewerPreference('DisplayDocTitle','true')
c._doc.Catalog.setPageLayout('SinglePage')
def col(v):return HexColor(v)
def box(x,y,w,h,color,rad=0):
 c.setFillColor(col(color))
 if rad:c.roundRect(x,H-y-h,w,h,rad,stroke=0,fill=1)
 else:c.rect(x,H-y-h,w,h,stroke=0,fill=1)
def line(x,y,x1,y1,color,width=.6,dash=None):
 c.saveState();c.setStrokeColor(col(color));c.setLineWidth(width)
 if dash:c.setDash(dash)
 c.line(x,H-y,x1,H-y1);c.restoreState()
def path(points,color,stroke=0):
 p=c.beginPath();p.moveTo(points[0][0],H-points[0][1])
 for x,y in points[1:]:p.lineTo(x,H-y)
 if stroke:c.setStrokeColor(col(color));c.setLineWidth(stroke);c.drawPath(p,stroke=1,fill=0)
 else:c.setFillColor(col(color));p.close();c.drawPath(p,stroke=0,fill=1)
def circ(x,y,r,color,w=0):
 if w:c.setStrokeColor(col(color));c.setLineWidth(w)
 else:c.setFillColor(col(color))
 c.circle(x,H-y,r,stroke=bool(w),fill=not w)
def arc(x,y,r,angle,extent,color,width,cap=0):
 c.saveState();c.setLineCap(cap);c.setStrokeColor(col(color));c.setLineWidth(width)
 c.arc(x-r,H-y-r,x+r,H-y+r,angle,extent);c.restoreState()
def width(s,font,size,ls=0):
 return pdfmetrics.stringWidth(s,font,size)+max(0,len(s)-1)*ls
def txt(x,y,s,font=U,size=14,color=P,align='l',ls=0,limit=None):
 w=width(s,font,size,ls)
 if limit is not None and w>limit+.1:print('overflow',c.getPageNumber(),round(w,1),limit,s)
 if align=='r':x-=w
 if align=='c':x-=w/2
 c.saveState();c.setFillColor(col(color))
 t=c.beginText(x,H-y);t.setFont(font,size);t.setCharSpace(ls);t.textOut(s);c.drawText(t)
 c.restoreState();return x+w
def label(x,y,s,color=M,align='l',size=9,ls=1.05):
 return txt(x,y,s,E,size,color,align,ls)
def wrap(s,font,size,limit):
 out=[]
 for word in s.split(' '):
  if out and width(out[-1]+' '+word,font,size)<=limit:out[-1]+=' '+word
  else:out.append(word)
 return out
def para(x,y,s,limit,font=U,size=14,leading=20,color=P):
 for r in wrap(s,font,size,limit):
  txt(x,y,r,font,size,color,limit=limit)
  y+=leading
 return y
def rule(y,color=G):line(L,y,R,y,color)
def picture(name,x,y,w,h,dx=.5,dy=.5):
 im=Image.open(name);iw,ih=im.size
 scale=max(w/iw,h/ih);pw,ph=iw*scale,ih*scale
 c.saveState();p=c.beginPath();p.rect(x,H-y-h,w,h);c.clipPath(p,stroke=0)
 c.drawImage(name if args.completo and im.format=='JPEG' else ImageReader(im),x+(w-pw)*dx,H-y-ph+(ph-h)*dy,pw,ph,mask='auto');c.restoreState()
def fade(y,h,color=K,end=1,up=False):
 # Máscara de transição independente da fotografia.
 pixels=np.empty((round(h*3),8,4),np.uint8)
 pixels[:,:,:3]=np.array(col(color).rgb())*255
 t=np.linspace(0,1,len(pixels))
 if up:t=1-t
 pixels[:,:,3]=np.rint((end*(3*t*t-2*t**3))*255)[:,None]
 c.drawImage(ImageReader(Image.fromarray(pixels)),0,H-y-h,W,h,mask='auto')
def texture(name,base,lights,noise=2):
 # Textura de fundo feita para a página.
 fn=T/(name+'.jpg')
 if not fn.exists():
  rng=np.random.default_rng(26)
  hh,ww=H*2,W*2
  gy,gx=np.ogrid[0:hh,0:ww];arr=np.zeros((hh,ww,3),np.float32)+np.float32(base)
  for x,y,sx,sy,delta in lights:
   g=np.exp(-((gx/2-x)/sx)**2-((gy/2-y)/sy)**2)
   arr+=g[:,:,None]*np.float32(delta)
  arr+=rng.standard_normal((hh,ww,1),dtype=np.float32)*noise
  Image.fromarray(np.clip(arr,0,255).astype('uint8')).save(fn,quality=89)
 c.drawImage(str(fn),0,0,W,H)
def logo(x,y,w=104):
 c.drawImage('estudos/leitor/assets/road-runners.png',x,H-y-w*74/390,w,w*74/390,mask='auto')
def stripes(x,y,h,color=Y,w=3.2,gap=2.6):
 slope=h*.17
 for i in range(2):
  t=x+i*(w+gap)
  path([(t,y),(t+slope,y-h),(t+slope+w,y-h),(t+w,y)],color)
index_rows=[
 ('panorama','Panorama','O que mudou de 2025 para 2026',3,Y),
 ('quem-corre','Quem corre','Idades, gerações e hábitos de treino',8,A),
 ('distancias-ritmo','Distâncias e ritmo','Dos 5 aos 42 km, com o relógio na chegada',15,C),
 ('geografia','Geografia','O mapa das provas, das capitais ao interior',23,Y),
 ('calendario','Calendário','Meses, porte das provas e preços de inscrição',28,A),
 ('maratonas','Maratonas','As dez maiores e seus tempos de chegada',35,C),
 ('fontes','Fontes e revisão','Como contamos e o que falta conferir',42,Y)]
chapters={k:(i,name,pos) for i,(k,name,_,pos,_) in enumerate(index_rows,1)}
bookmarks=set()
def mark(k,title):
 if k in bookmarks:raise ValueError('Destino de navegação repetido: '+k)
 bookmarks.add(k)
 level=0
 if args.completo:
  if k in chapters:
   idx,chapter,pos=chapters[k]
   assert c.getPageNumber()==pos,(k,c.getPageNumber(),pos)
   title=f'{idx:02}   {chapter}'
  elif k not in ['capa','sumario']:level=1
 c.bookmarkPage(k);c.addOutlineEntry(title,k,level=level,closed=(level==0))
chapter_title='PANORAMA'
def top(category):
 logo(L,24,101)
 txt(R,37,chapter_title+'     /     '+category,E,9.2,P,'r',.88)
def foot(p,ink=M):
 line(L,745,R,745,'#5E5E5E',.48)
 label(L,765,'PRÉVIA INTERNA',ink,size=8.5,ls=.82)
 txt(306,765,'O BRASIL QUE CORRE PROVAS   /   2026',E,8.5,ink,'c',.7)
 if args.completo:
  ink_toc=K if p in (2,7) else P
  for y in [757,760.5,764]:line(462,y,472,y,ink_toc,1.15)
  label(479,764,'SUMÁRIO',ink_toc,size=8.6,ls=.55)
  c.linkRect('Voltar ao sumário','sumario',(449,11,542,45),relative=0,thickness=0)
 txt(R,766,f'{c.getPageNumber():02}',B,15,(K if p in (2,7) else P),'r')
 c.linkRect('', 'capa', (L,H-52,L+103,H-19),relative=0,thickness=0)
 c.showPage()
def page(k,title,category):
 mark(k,title);texture('base',(16,16,17),[(465,520,480,445,(4,4,4))],2.0);top(category)
def eye(y,title,ink=Y):
 stripes(L,y,12,ink,2.6,2.2)
 label(L+19,y,title,ink,size=10.3,ls=1.25)
class SVG(BasePen):
 def __init__(self,p):super().__init__(None);self.p=p
 def _moveTo(self,v):self.p.moveTo(*v)
 def _lineTo(self,v):self.p.lineTo(*v)
 def _curveToOne(self,a,b,d):self.p.curveTo(*a,*b,*d)
 def _closePath(self):self.p.close()
def shoe(x,y,w,color):
 paths=ET.parse('estudo/anual/simbolos.svg').getroot()[0]
 c.saveState();c.translate(x,H-y);c.scale(w/128,-w/128);c.setFillColor(col(color))
 for shape in paths:
  p=c.beginPath();parse_path(shape.attrib['d'],SVG(p));c.drawPath(p,fill=1,stroke=0)
 c.restoreState()
def strongrow(x,y,s,size,color=Y):
 return txt(x,y,s,B,size,color,ls=-.012*size)

# 1
mark('capa','Capa')
box(0,0,W,H,BK)
picture('estudo/anual/capa-2026.webp',0,0,W,550,.862,0)
fade(0,184 if args.distancias else 125,'#000000',.97,True)
fade(262,292,BK)
logo(L,31,148)
label(R,51,'PRÉVIA INTERNA',P,'r',9.5,1.32)
stripes(L,342,14,Y,3,2.7)
label(L+22,342,'ESTUDO ANUAL',P,size=11.6,ls=2.4)
for y,s,color in [(458,'O BRASIL',P),(557,'QUE CORRE',P),(672,'PROVAS.',Y)]:strongrow(L-2,y,s,128,color)
# Número de peito
c.saveState();c.translate(510,H-631);c.rotate(8);c.translate(0,-H)
box(-63,-43,126,86,'#F4F2EA',4)
for x in [-55,55]:
 for y in [-35,35]:circ(x,y,2.4,BK)
txt(0,-26,'ROAD RUNNERS',E,7,BK,'c',1.3)
line(-48,-20,48,-20,'#777570',.6,[2,2])
txt(0,20,'2026',B,53,BK,'c',-.9)
x=-43
for i in range(41):
 w=[1,.6,2.4,.8,.6,1,2,.7,.9][i%9];box(x,26,w,6,BK);x+=w+1
c.restoreState()
line(L,716,R,716,'#787878',.6)
if not args.completo:label(L,743,'01   /   PANORAMA',Y,size=9.7)
if args.completo:
 txt(L,748,'Dados parciais de 01/01 a 16/12/2026',S,12.2,P)
 label(413,748,'ABRIR SUMÁRIO',Y,size=12,ls=1.13)
 line(545,743,574,743,Y,1.7)
 path([(566,735),(574,743),(566,751)],Y,1.7)
 c.linkRect('Abrir o sumário','sumario',(395,19,R+4,73),relative=0,thickness=0)
elif args.distancias:
 txt(R,67,'Dados parciais de 01/01 a 16/12/2026',S,11,P,'r')
 label(213,743,'02   /   QUEM CORRE',A,size=9.7)
 label(R,743,'03   /   DISTÂNCIAS E RITMO',C,'r',9.7)
 c.linkRect('Panorama','panorama',(L,31,160,73),relative=0,thickness=0)
 c.linkRect('Quem corre','quem-corre',(198,31,341,73),relative=0,thickness=0)
 c.linkRect('Distâncias e ritmo','distancias-ritmo',(396,31,R,73),relative=0,thickness=0)
elif args.quem_corre:
 label(175,743,'02   /   QUEM CORRE',A,size=9.7)
 txt(R,743,'Dados parciais de 01/01 a 16/12/2026',S,11.5,P,'r')
 c.linkRect('Panorama','panorama',(L,31,158,73),relative=0,thickness=0)
 c.linkRect('Quem corre','quem-corre',(162,31,301,73),relative=0,thickness=0)
else:
 txt(R,743,'Dados parciais de 1º de janeiro a 16 de dezembro de 2026',S,11.5,P,'r')
 c.linkRect('Panorama','panorama',(L,31,R,73),relative=0,thickness=0)
c.showPage()
# 2
if args.completo:
 mark('sumario','Sumário')
 texture('toc',(14,14,15),[(604,100,317,266,(0,31,31)),(609,792,256,289,(33,13,2))],2.2)
 logo(L,24,101)
 label(R,38,'ESTUDO ANUAL    /    2026',P,'r',9.5)
 strongrow(L-2,141,'SUMÁRIO',99,P)
 stripes(533,140,65,Y,9.5,6.5)
 para(L,178,'Quem corre, onde e em quanto tempo? Os sete capítulos reúnem os resultados de provas no Brasil registrados pela Road Runners de 1º de janeiro a 16 de dezembro de 2026.',535,S,14.2,19.4,P)
 for idx,(key,name,intro,pos,shade) in enumerate(index_rows,1):
  yy=245+(idx-1)*65
  rule(yy,'#555554')
  txt(L,yy+43,f'{idx:02}',B,38,shade)
  txt(97,yy+29,name,E,18.7,P)
  txt(97,yy+49,intro,S,12.25,M)
  label(R-33,yy+37,'PÁG.',M,'r',8.5)
  txt(R,yy+40,f'{pos:02}',B,23.6,shade,'r')
  c.linkRect('Ir para '+name,key,(L,H-yy-63,R,H-yy),relative=0,thickness=0)
 rule(700,'#555554')
 txt(L,726,'Selecione um capítulo para abrir. O link no rodapé traz você de volta ao sumário.',S,11.7,M)
 rule(745,'#5E5E5E')
 label(L,765,'PRÉVIA INTERNA',M,size=8.5,ls=.82)
 txt(306,765,'O BRASIL QUE CORRE PROVAS   /   2026',E,8.5,M,'c',.7)
 label(481,765,'CAPA',P,size=8.6)
 c.linkRect('Capa','capa',(452,11,542,44),relative=0,thickness=0)
 c.linkRect('Capa','capa',(L,H-52,L+103,H-19),relative=0,thickness=0)
 txt(R,766,'02',B,15,P,'r')
 c.showPage()

mark('panorama','Panorama | De janeiro a dezembro')
texture('glow',(12,14,16),[(642,605,465,440,(6,55,57)),(547,794,285,182,(5,60,66)),(612,820,192,130,(140,117,114))],4.4)
for r in range(257,470,26):circ(800,506,r,'#2B494B',.55)
top('VISÃO GERAL')
txt(L,135,'01',B,74,Y)
txt(L+80,134,'PANORAMA',B,73,P)
line(L,166,R,166,'#416063')
txt(L,200,'De 1º de janeiro a 16 de dezembro de 2026,',S,18,P)
txt(L,224,'a Road Runners registrou no Brasil',S,18,P)
strongrow(L-4,355,n(b),154,Y)
strongrow(L,439,'CHEGADAS.',99,P)
para(L,481,'Uma chegada vale uma participação. Quem completou três provas conta três vezes.',392,S,15.3,22,P)
line(L,563,R,563,'#527577')
txt(L,620,n(events['cadastradas_2026']),B,60,P)
txt(L,642,'provas cadastradas',E,13.5,P)
txt(243,620,n(events['elegiveis_2026']),B,60,A)
txt(243,642,'com concluintes',E,13.5,P)
txt(R,620,cover['display'],B,60,P,'r')
txt(R,642,'mapeadas',E,13.5,P,'r')
para(L,686,'Das '+n(cover['denominator'])+' provas com UF identificada, '+n(cover['count'])+' têm resultado, link para o resultado ou situação conhecida. Esse é o critério de mapeamento.',430,S,11.4,16,'#E8F2EF')
foot(2,P)

# 3
page('acumulado','Chegadas em 2025 e 2026','ANO A ANO')
eye(95,'CHEGADAS REGISTRADAS')
strongrow(L-1,175,f((b-a)/1e6)+' MILHÃO',92,Y)
strongrow(L-1,238,'DE CHEGADAS A MAIS.',64,P)
para(L,272,'Em agosto, a diferença entre 2026 e 2025 já passava de um milhão de chegadas. Em 16 de dezembro, o saldo era de '+n(b-a)+'.',539,S,15.1,21)
txt(L,344,'Chegadas acumuladas por mês',E,14.4,P)
for x,yy,co in [(447,'2025',A),(519,'2026',Y)]:
 line(x,339,x+17,339,co,3)
 txt(x+24,343,yy,E,11.5,co)
X=lambda i:64+i*38.25
V=lambda val:557-176*val/7000000
for u in [0,2000000,4000000,6000000]:
 y=V(u);line(64,y,488,y,'#464646',.6,[2,2])
 txt(54,y+3.8,(str(u//1000000)+' mi' if u else '0'),S,10.2,M,'r')
for i,m in enumerate(dat['mensais']):
 txt(X(i),580,m['rotulo']+('*' if i==11 else ''),S,10.5,P if i==7 else M,'c')
a1=[(X(i),V(val)) for i,val in enumerate(x25)];b1=[(X(i),V(val)) for i,val in enumerate(x26)]
path(a1+b1[::-1],'#43361D')
line(X(7),V(x26[7])-21,X(7),V(x25[7])+14,P,1.2,[2,3])
for points,co,vv in [(a1,A,a),(b1,Y,b)]:
 c.setLineJoin(1);path(points,co,3.4)
 for i,(x,y) in enumerate(points):
  circ(x,y,4.1 if i in (7,11) else 2.8,co)
  if i==7:circ(x,y,7.6,P,.85)
 txt(576,points[-1][1]+6,n(vv),B,21,co,'r')
txt(L,609,'* Dezembro inclui somente os dias 1 a 16 nos dois anos.',U,10.5,M)
rule(633)
strongrow(L-2,695,'+'+pct(tot['variacao_percentual']),66,Y)
txt(L,720,'em chegadas registradas',E,13,P)
para(275,665,'A cobertura também mudou. O número de provas com concluintes passou de '+n(events['elegiveis_2025'])+' para '+n(events['elegiveis_2026'])+'. O que acontece se compararmos as mesmas provas?',303,S,13.2,18.2,P)
foot(3)
# 4
page('mesmas','As mesmas provas nos dois anos','PROVAS COMPARÁVEIS')
eye(95,'2025 E 2026')
strongrow(L,158,'NAS '+n(both['pares'])+' PROVAS EM COMUM',56,P)
strongrow(L-2,270,'+'+pct(both['variacao_pct']),108,A)
para(351,214,'O total de chegadas passou de '+n(both['concluintes_2025'])+' em 2025 para '+n(both['concluintes_2026'])+' em 2026. São '+n(both['delta'])+' chegadas a mais.',226,S,14.6,20.2,P)
txt(L,339,'Em '+pct(100*both['cresceram']/both['pares'],1)+' das provas, o total de chegadas subiu.',E,15.7,P)
per=62;step=532/(per-1)
for i in range(both['pares']):
 row=i//per;z=i%per
 ink=A if i<both['cresceram'] else C if i<both['cresceram']+both['cairam'] else P
 circ(L+4+z*step,386+row*step,3.17,ink)
txt(L,364,'Cada ponto representa uma prova com edições nos dois anos.',S,11.6,M)
for x,value,co,caption in [(L,both['cresceram'],A,'com mais chegadas'),(238,both['cairam'],C,'com menos chegadas'),(461,both['iguais'],P,'com o mesmo total')]:
 circ(x+4.5,555,4.5,co)
 txt(x+18,570,n(value),B,49,co)
 txt(x,591,caption,S,12.3,P)
rule(618)
txt(L,672,'+'+pct(same['variacao_pct']),B,49,Y)
para(206,647,'Nas '+n(same['pares'])+' provas que mantiveram as mesmas distâncias cadastradas, a alta foi ainda menor.',365,S,13.6,19.2,P)
para(L,707,'As comparações usam a soma das chegadas em cada grupo, até 16 de dezembro nos dois anos. A cobertura da coleta varia. Os totais, por si só, não medem o crescimento do mercado.',529,U,10.9,15.5,M)
foot(4)

# 5
mark('mulheres','Participação feminina')
box(0,0,W,H,K)
picture('../RoadRunners/desafio/halldafama/capa.webp',0,0,W,344,.965,.5)
fade(0,128,'#080808',.91,True);fade(188,158,K)
top('PARTICIPAÇÃO FEMININA')
eye(103,'LINHA DE CHEGADA')
txt(L,176,'ELAS SÃO',B,79,P,ls=-1)
txt(L,250,'MAIORIA.',B,89,Y,ls=-1)
para(L,330,'De 1º de janeiro a 16 de dezembro de 2026, as mulheres somaram '+n(wom['contagem_2026'])+' das '+n(b)+' chegadas registradas no Brasil.',538,S,16.2,23,P)
# Pista com arcos proporcionais
kx,ky=184,535
portion=wom['percentual_2026']/100
for r_i,w_i in [(137,14),(120,14),(103,14)]:
 arc(kx,ky,r_i,90,-360,'#353637',w_i)
 arc(kx,ky,r_i,90,-360*portion,Y,w_i)
for angle,sp in [(90,1.9),(90-360*portion,1.9)]:
 u=math.cos(math.radians(angle));v=-math.sin(math.radians(angle))
 line(kx+94*u,ky+94*v,kx+147*u,ky+147*v,K,sp)
txt(kx,557,pct(wom['percentual_2026']),B,53,P,'c',-.5)
txt(kx,582,'em 2026',E,13.5,Y,'c')
txt(368,456,pct(wom['percentual_2025']),B,55,A)
para(368,484,'das chegadas eram de mulheres no mesmo período de 2025.',209,S,13.7,19.5,P)
line(368,551,575,551,G)
txt(368,611,'+'+f(wom['diferenca_pp'])+' p.p.',B,53,Y)
para(368,636,'de aumento na participação feminina em um ano.',210,S,13.5,19,P)
para(L,702,'O cálculo considera todas as chegadas, inclusive as que não têm gênero informado. A diferença entre as duas parcelas é medida em pontos percentuais (p.p.).',520,U,10.9,15.5,M)
foot(5)
# 6
page('distancias','Mulheres por distância','DISTÂNCIAS')
eye(96,'CORRIDAS DE RUA')
strongrow(L,158,'ATÉ QUE DISTÂNCIA',68,P)
strongrow(L,230,'ELAS SÃO MAIORIA?',68,Y)
para(L,264,'Nos percursos abaixo de 6 km, quase 6 em cada 10 chegadas são de mulheres. Essa faixa concentra '+pct(bands[0]['value'],1)+' das chegadas de rua com distância válida.',535,S,15.4,21.5,P)
txt(L,356,'Parcela feminina das chegadas em cada faixa',E,14.4,P)
sy=555
def bandy(pct):return sy-2.83*pct
for i,(row,name) in enumerate(zip(female,['Menos de 6 km','6 a menos de 11 km','11 a menos de 30 km','30 km ou mais'])):
 center=127+131*i
 val=row['value'];top_y=bandy(val);tone=Y if i==0 else A
 bar=80
 box(center-bar/2,top_y,bar,sy-top_y,tone,32)
 box(center-bar/2,top_y+32,bar,sy-top_y-32,tone)
 txt(center,sy-14,pct(val,1),B,26,K,'c')
 txt(center,sy+23,name,E,11.4,P,'c',-.11)
line(72,sy,R,sy,'#8E8E8E',.65)
txt(64,bandy(50)+4,'50%',E,11.6,P,'r')
line(72,bandy(50),87,bandy(50),'#EEEDEB',1,[3,3])
line(87,bandy(50),167,bandy(50),K,1,[3,3])
line(167,bandy(50),R,bandy(50),'#EEEDEB',1,[3,3])
rule(608)
shoe(35,604,78,Y)
txt(130,647,'A partir de 30 km, as mulheres representam',S,17.4,P)
txt(130,675,'1 em cada 4 chegadas.',E,23,A)
txt(L,706,'Base de '+n(bands[0]['denominator'])+' chegadas de rua com distância válida, incluindo as sem gênero informado.',U,10.9,M,limit=535)
txt(L,722,'Fonte dos dados do Panorama  /  Road Runners, Brasil, 1º de janeiro a 16 de dezembro de cada ano.',S,10.6,M,limit=538)
foot(6)

if args.quem_corre:
 # Conferências do recorte de 16/12. Usar os valores sem arredondamento do leitor.
 chapter_title='QUEM CORRE'
 src=D['series']
 assert raw['meta']['geracoes_metodo']=='proximidade_v2'
 assert raw['meta']['perfil']['corte']==raw['meta']['idades_anual']['corte']==D['meta']['corte']
 assert raw['meta']['perfil']['contas']==64360
 keys=('geral','F','M')
 totals={'geral':b,**{z['label']:z['count'] for z in src['sexo_2026']}}
 def by_name(series):
  return {v['label']:v for v in src[series]}
 def check_part(v,den):
  assert v['denominator']==den and 0<=v['count']<=den
  assert math.isclose(v['count']*100/den,v['value'],abs_tol=0.00005)
 ages=['Até 19','20–29','30–39','40–49','50–59','60–69','70+']
 generations=['Alfa','Geração Z','Millennials','Geração X','Boomers','Anteriores a 1946']
 years=['2010 a 2012','1997 a 2009','1981 a 1996','1965 a 1980','1946 a 1964','Até 1945']
 reasons=['Nascimento individual','Faixa contida numa geração','Faixa atribuída por proximidade','Indeterminada ou ausente']
 age={}; cohort={}; known={}; criteria={}; core={}; core_share={}; young={}; previous={}; delta={}
 for k in keys:
  den=totals[k]
  age[k]=[by_name('idades_'+k)[j] for j in ages]
  known[k]=[by_name('cobertura_idades_'+k)[j] for j in ('Faixas de 5 anos','Faixas de 10 anos')]
  cohort[k]=by_name('geracoes_2026_'+k)
  criteria[k]=[by_name('geracao_criterio_2026_'+k)[j] for j in reasons]
  for v in [*age[k],*known[k],*cohort[k].values(),*criteria[k]]:check_part(v,den)
  assert sum(v['count'] for v in age[k])==known[k][1]['count']
  assert sum(v['count'] for v in criteria[k])==sum(v['count'] for v in cohort[k].values())==den
  core[k]=sum(v['count'] for v in age[k][2:4]);core_share[k]=100*core[k]/den
  young[k]=sum(cohort[k][j]['count'] for j in generations[:2])
  diff=by_name('alfa_z_variacao_pp_'+k)['Versus 2025']
  assert young[k]==diff['count'] and den==diff['denominator']
  delta[k]=diff['value'];previous[k]=100*young[k]/den-delta[k]
 assert all(core_share[z]>50 and delta[z]>0 for z in keys)
 assert core['geral']==3613168
 gen=cohort['geral']
 mill=gen['Millennials']
 xz=gen['Geração X']['count']+gen['Geração Z']['count']
 assert mill['count']>xz
 accounts=raw['meta']['perfil']['contas']
 metrics=by_name('perfil_cards')
 actions=[('Associaram resultados','Associaram resultados'),('Incluíram provas ao calendário','Incluíram provas no calendário'),('Vincularam ao Strava','Conectaram o Strava'),('Com equipe/assessoria','Têm equipe ou assessoria'),('Desafios virtuais','Entraram em desafios virtuais')]
 for j,r in actions:check_part(metrics[j],accounts)
 pairs=metrics['Pares tênis ativos'];mileage=metrics['Rodagem por par']
 sports=sorted(src['outros_esportes'],key=lambda z:-z['count'])
 activities=sports[0]['denominator']
 assert [r['label'] for r in sports[:4]]==['Fortalecimento','Caminhada','Treino livre','Pedal']
 for v in sports:check_part(v,activities)
 assert sum(v['count'] for v in sports)<=activities
 def headline(y,s,size,color=P,x=L,maxw=540):
  measured=width(s,B,size,-.012*size)
  if measured>maxw:size*=maxw/measured
  return strongrow(x,y,s,size,color)
 def note(y,words,w=536):
  return para(L,y,words,w,U,10.9,15.1,M)
 def pillar(x,y,h,w,tone):
  r=min(w/2,h)
  a=x-w/2; b=x+w/2; y=H-y; z=y+h
  p=c.beginPath();p.moveTo(a,y);p.lineTo(a,z-r);p.curveTo(a,z-r*.448,a+r*.448,z,a+r,z)
  p.lineTo(b-r,z);p.curveTo(b-r*.448,z,b,z-r*.448,b,z-r);p.lineTo(b,y);p.close()
  c.setFillColor(col(tone));c.drawPath(p,fill=1,stroke=0)
 def pill(x,y,w,h,tone):
  box(x,y,w,h,tone,min(h,w)/2)

 # 7 | Abertura
 mark('quem-corre','Quem corre | Idades na chegada')
 texture('cores-qc',(18,14,13),[(628,578,410,478,(51,18,10)),(600,830,321,206,(121,58,2)),(581,834,161,124,(115,117,69))],4)
 for rad in range(225,468,27):circ(802,457,rad,'#613A25',.54)
 top('FAIXAS ETÁRIAS')
 txt(L,135,'02',B,74,Y)
 txt(L+81,134,'QUEM CORRE',B,73,P)
 rule(166,'#795941')
 headline(318,pct(core_share['geral'],0),190,Y,L-4,270)
 headline(232,'DAS CHEGADAS',46,P,321,250)
 headline(277,'SÃO DE QUEM TEM',45,P,321,252)
 headline(322,'30 A 49 ANOS.',49,Y,321,255)
 para(L,367,'De janeiro a 16 de dezembro de 2026, essa faixa respondeu por '+n(core['geral'])+' das '+n(b)+' chegadas registradas no Brasil.',522,S,15.6,21.5)
 txt(L,441,'Participação por idade',E,15.4,P)
 txt(R,441,'Parcela do total de chegadas',S,11.4,'#E6D8CC','r')
 for j,(r,name) in enumerate(zip(age['geral'],ages)):
  x=L+39+77*j
  h=r['value']*4.95
  tone=Y if j in (2,3) else A
  pillar(x,627,h,47,tone)
  txt(x,617-h,pct(r['value'],1),B,22.3,P,'c')
  txt(x,649,name.replace('–',' a '),E,12.5,P,'c')
  txt(x,666,n(r['count']),S,10.55,'#EFE7DC','c')
 line(L,627,R,627,'#AB9482',.7)
 para(L,702,'A idade de referência é a de 31 de dezembro. As '+n(b-known['geral'][1]['count'])+' chegadas sem faixa etária identificada também entram no total.',447,S,11.4,15.7,'#E6E0D9')
 foot(7,P)
 # 8 | Mulheres e homens
 page('idades-por-genero','Idades entre mulheres e homens','IDADE E GÊNERO')
 eye(95,'MULHERES E HOMENS')
 headline(155,'A FAIXA DE 30 A 39 LIDERA',57)
 headline(219,'NOS DOIS GRUPOS.',70,Y)
 para(L,260,'A faixa de 30 a 49 anos concentra uma parcela maior das chegadas entre as mulheres. A diferença é de '+f(core_share['F']-core_share['M'],1)+' pontos percentuais.',537,S,15.1,21)
 for k,x,lab,tone,align in [('F',L,'Mulheres',Y,'l'),('M',R,'Homens',A,'r')]:
  txt(x,357,pct(core_share[k],1),B,69,tone,align)
  txt(x,383,lab+' de 30 a 49 anos',E,13.6,P,align)
  txt(x,402,n(core[k])+' de '+n(totals[k])+' chegadas',S,11.3,M,align)
 txt(306,435,'IDADE',E,10.1,M,'c',1.1)
 for j,z in enumerate(ages+['Sem faixa']):
  y=463+j*30
  txt(306,y+4,z.replace('–',' a '),E,12,P,'c')
  for k,x,end,tone,al in [('F',264,L,Y,'l'),('M',348,R,A,'r')]:
   share=age[k][j]['value'] if j<7 else 100-known[k][1]['value']
   w=share*5.74
   if j==7:tone='#939392'
   pill(x-w if k=='F' else x,y-7,w,14,tone)
   txt(end,y+4.3,pct(share,1),E,12.2,P,al)
 note(713,'Cada coluna considera todas as chegadas do respectivo gênero, inclusive as sem faixa identificada.')
 foot(8)

 # 9 | Gerações
 def side_fade(x,y,w,h,color):
  shade=np.empty((6,round(w*3),4),np.uint8)
  shade[:,:,:3]=np.array(col(color).rgb())*255
  t=np.linspace(1,0,shade.shape[1])
  shade[:,:,3]=np.rint(255*(3*t*t-2*t**3))[None,:]
  c.drawImage(ImageReader(Image.fromarray(shade)),x,H-y-h,w,h,mask='auto')
 mark('geracoes','Gerações | A participação dos millennials')
 box(0,0,W,H,K)
 picture('../RoadRunners/mkt/mif2026/hero.jpg',319,0,315,430,.5,.36)
 side_fade(319,0,95,430,K)
 fade(0,112,K,.91,True);fade(230,202,K)
 top('GERAÇÕES')
 eye(96,'ANO DE NASCIMENTO')
 headline(170,'MILLENNIALS',75,P,L,339)
 headline(233,'NA FRENTE.',76,Y,L,347)
 headline(330,pct(mill['value'],1),101,A,L-2,290)
 para(L,366,'das chegadas são de quem nasceu entre 1981 e 1996. É mais do que as gerações X e Z juntas, que somam '+pct(100*xz/b,1)+'.',480,S,15.5,21.5)
 label(L,451,'GERAÇÃO',M,size=9)
 label(159,451,'NASCIMENTO',M,size=9)
 label(311,451,'CHEGADAS',M,'r',size=9)
 label(R,451,'PARCELA DO TOTAL',M,'r',size=9)
 rule(462)
 for j,idx in enumerate(sorted(range(6),key=lambda i:-gen[generations[i]]['count'])):
  key=generations[idx];r=gen[key];y=491+j*34.5
  tone=Y if idx==2 else A if idx in [1,3] else '#B5B4AF'
  txt(L,y,key,E,12.8,tone if idx==2 else P,limit=120)
  txt(159,y,years[idx],S,11.5,M)
  txt(311,y,n(r['count']),S,12.2,P,'r')
  pill(334,y-12,167*r['count']/mill['count'],15,tone)
  txt(R,y+1,pct(r['value'],1),B,20.3,tone,'r')
 rem=b-sum(gen[g]['count'] for g in generations)
 note(702,'A geração Alfa entra a partir dos 14 anos. O total inclui '+n(rem)+' chegadas de menores de 14 anos ou sem geração definida. O período vai de 1º de janeiro a 16 de dezembro de 2026.')
 foot(9)
 # 10 | Mudança de composição
 page('alfa-z','Alfa e Z em 2025 e 2026','COMPARAÇÃO ANUAL')
 eye(94,'DE 2025 PARA 2026')
 headline(158,'ALFA E Z GANHARAM',66)
 headline(222,'ESPAÇO.',72,A)
 para(L,261,'Alfa e Z passaram de 17 para 19 em cada 100 chegadas. Em 2026, as duas gerações somaram '+n(young['geral'])+' chegadas.',538,S,15.1,21.1)
 for i,(yr,share,tone) in enumerate([('2025',previous['geral'],P),('2026',100*young['geral']/b,A)]):
  left=L+287*i
  txt(left,347,yr,B,30,P)
  txt(left+248,347,pct(share),B,47,tone,'r')
  # Vinte colunas de cinco. Cada ponto equivale a uma chegada.
  for h in range(100):
   x=left+6+(h%20)*12.1+(6.5 if h%20>=10 else 0)
   y=379+int(h/20)*16.4
   circ(x,y,4.72,tone if h<round(share) else '#424242')
 line(306,319,306,450,G)
 txt(L,474,'Cada ponto vale uma chegada em 100, com arredondamento. A alta foi de '+f(delta['geral'])+' ponto percentual.',S,10.8,M)
 rule(500)
 txt(L,533,'A participação cresceu mais entre os homens',E,16.1,P)
 for x,title,tone in [(222,'2025',M),(376,'2026',A),(R,'VARIAÇÃO',M)]:label(x,563,title,tone,'r',9,.82)
 for i,(key,caption) in enumerate([('F','Mulheres'),('M','Homens')]):
  y=588+33*i
  txt(L,y,caption,E,14.1,P)
  txt(222,y,pct(previous[key]),S,15.1,P,'r')
  line(243,y-5,285,y-5,M,1.25)
  path([(280,y-10),(285,y-5),(280,y)],M,1.25)
  txt(376,y,pct(100*young[key]/totals[key]),E,15.1,A,'r')
  txt(R,y+1,'+'+f(delta[key])+' p.p.',B,25.5,Y,'r')
 para(L,656,'A idade mínima de 14 anos também pesa na comparação. Em 2026, quem nasceu em 2012 passou a entrar na geração Alfa.',535,S,13.4,18.6,P)
 note(705,'De 1º de janeiro a 16 de dezembro de cada ano. A parcela de 2025 resulta da diferença entre a de 2026 e a variação em pontos percentuais (p.p.). Cada grupo usa o total de chegadas do próprio gênero.')
 foot(10)

 # 11 | Idades, gerações e limites dos dados
 page('classificacao','Como classificamos idade e geração','MÉTODO')
 eye(96,'POR DENTRO DOS RESULTADOS')
 headline(158,'QUANDO A IDADE',67)
 headline(222,'VEM EM FAIXAS',71,Y)
 para(L,258,'Se a prova informa “30 a 39 anos”, sabemos a década. Mas como separar quem tem de 30 a 34 anos de quem tem de 35 a 39?',535,S,14.6,20)
 five,ten=known['geral']
 gain=ten['count']-five['count']
 txt(L,375,'+'+n(gain),B,65,A)
 para(307,336,'chegadas com faixa identificada ao agrupar por década. A comparação usa os mesmos '+n(b)+' resultados.',270,S,13.7,18.6,P)
 for i,(rec,tone) in enumerate([(five,'#A2A2A2'),(ten,A)]):
  y=419+32*i
  txt(L,y,'Grupos de '+str(5*(i+1))+' anos',E,12.4,P)
  pill(180,y-11,317,12,'#353537')
  pill(180,y-11,317*rec['value']/100,12,tone)
  txt(R,y+1,pct(rec['value'],1),B,20,tone,'r')
 rule(486)
 txt(L,525,'E se a faixa cruzar duas gerações?',E,20,P)
 para(L,551,'Em '+pct(criteria['geral'][2]['value'],1)+' das chegadas, usamos a idade central da faixa para estimar a geração. Em caso de empate, vale a menor das duas idades centrais.',530,S,13.1,18.5,P)
 start=L
 how=['Nascimento informado','Faixa em uma só geração','Idade central da faixa','Sem classificação']
 for i,(rec,tone) in enumerate(zip(criteria['geral'],[Y,A,C,'#939395'])):
  w=(R-L)*rec['value']/100
  box(start,604,w-1.5,18,tone);start+=w
  x=L+281*(i%2);y=651+29*(i//2)
  circ(x+5,y-4,4.6,tone);txt(x+17,y,how[i],S,12.1,P)
  txt(x+256,y,pct(rec['value'],1),E,13,tone,'r')
 note(706,'A aproximação exige uma faixa com limites definidos a partir dos 14 anos. Os demais casos ambíguos ficam sem classificação.')
 foot(11)

 # 12 | Perfis e equipamentos
 page('contas','O que fazem as contas da Road Runners','PERFIS')
 eye(94,'NA ROAD RUNNERS')
 headline(202,n(accounts),139,Y,L-3,307)
 headline(259,'CONTAS',68,P)
 para(L,301,'Até aqui, contamos chegadas em provas. Agora, olhamos para as contas cadastradas na Road Runners até 16 de dezembro de 2026.',323,S,14.5,20.3,P)
 # Registro de prova em formato de foto impressa.
 c.saveState();c.translate(465,H-216);c.rotate(5);c.translate(0,-H)
 box(-91,-125,182,250,'#EAE9E3')
 picture('../RoadRunners/maratonadefloripa/assets/images/mif08.jpg',-84,-118,168,211,.5,.08)
 stripes(-77,114,12,Y,2.7,2.1)
 txt(-58,113,'MARATONA DE FLORIPA',E,8.8,K,ls=.58)
 c.restoreState()
 txt(L,401,'O que os corredores fazem na plataforma?',E,16.4,P)
 for j,(key,description) in enumerate(actions):
  v=metrics[key];y=440+33*j
  txt(L,y,description,S,12.7,P)
  pill(251,y-12,222*v['count']/metrics[actions[0][0]]['count'],14,Y if not j else A)
  txt(R,y+1,n(v['count']),B,22.5,P,'r')
 txt(L,601,'Uma conta pode aparecer em mais de uma linha.',U,11,M)
 rule(619)
 shoe(269,644,74,Y)
 txt(148,679,f(pairs['value'],1)+' pares',B,49,Y,'c')
 txt(148,701,'de tênis ativos por conta',E,13.4,P,'c')
 txt(148,721,'Média de '+n(pairs['denominator'])+' contas',S,11,M,'c')
 txt(462,679,n(round(mileage['value']))+' km',B,49,A,'c')
 txt(462,701,'de rodagem por par',E,13.4,P,'c')
 txt(462,721,'Média de '+n(mileage['denominator'])+' pares',S,11,M,'c')
 foot(12)

 # 13 | Atividades
 mark('atividades','Atividades além da corrida')
 texture('fora',(14,15,16),[(312,401,310,220,(6,25,26)),(593,346,240,260,(0,21,24))],2.3)
 top('ATIVIDADES')
 eye(91,'ALÉM DA CORRIDA')
 headline(154,'FORTALECIMENTO',68,Y)
 headline(212,'EM PRIMEIRO LUGAR.',64,P)
 para(L,251,'O fortalecimento teve '+n(sports[0]['count']-sports[1]['count'])+' registros a mais que a caminhada, segunda colocada entre as '+str(len(sports))+' modalidades analisadas além da corrida.',531,S,14.9,20.6,P)
 def symbol(kind,x,y,size,ink):
  c.saveState();c.translate(x,H-y);c.scale(size/64,-size/64);c.translate(-32,-32)
  c.setStrokeColor(col(ink));c.setFillColor(col(ink));c.setLineWidth(4.5);c.setLineCap(1);c.setLineJoin(1)
  def shape(commands):
   path=c.beginPath();parse_path(commands,SVG(path));c.drawPath(path,stroke=1,fill=0)
  if kind==0:
   c.translate(32,32);c.rotate(-43);c.translate(-32,-32)
   c.setLineWidth(5.1);shape('M3 32h58')
   for xx,h,w in [(7,20,6),(15,34,9),(49,34,9),(57,20,6)]:c.roundRect(xx-w/2,32-h/2,w,h,2.2,fill=1,stroke=0)
  elif kind==1:
   c.circle(37,9,6,fill=1,stroke=0);c.setLineWidth(5.8)
   shape('M14 36l7-11 12-5 8 10 10 2 M33 20l-5 16 12 8 4 14 M28 36l-4 12-11 10')
  elif kind==2:
   c.circle(32,37,21,fill=0,stroke=1);shape('M25 6h14m-7 0v10m16 7 5-5m-2-2 4 4M32 25v12l9 5')
  else:
   c.setLineWidth(4.2)
   for x0 in (14,50):c.circle(x0,42,11,stroke=1,fill=0)
   shape('M14 42h18l12-18H25Zm18 0L22 17m-5 0h10m23 25L41 14h9q6 0 3 5')
  c.restoreState()
 # Áreas proporcionais às contagens, em vez dos diâmetros.
 pos=[(167,421),(379,378),(350,558),(508,496)]
 for j,(x,y) in enumerate(pos):
  v=sports[j]
  r=111*math.sqrt(v['count']/sports[0]['count'])
  tone=[Y,A,C,P][j]
  circ(x,y,r,tone)
  symbol(j,x,y-.43*r,.47*r,K)
  txt(x,y+.10*r,v['label'],E,.143*r,K,'c')
  txt(x,y+.47*r,pct(v['value']),B,.40*r,K,'c')
  txt(x,y+.68*r,n(v['count']),S,.134*r,K,'c')
 txt(L,585,'As quatro mais',E,14.7,P)
 txt(L,605,'registradas',E,14.7,P)
 txt(L,628,'Área proporcional ao total',S,11.1,M)
 txt(L,643,'de atividades por modalidade.',S,11.1,M)
 rule(661)
 para(L,691,'Os percentuais consideram todas as '+n(activities)+' atividades registradas na Road Runners de 1º de janeiro a 16 de dezembro de 2026, inclusive as corridas. Cada registro conta uma vez.',535,S,12.3,17.6,P)
 foot(13)

if args.distancias:
 # 03 | Distâncias e ritmo. Contagens de chegada, não pessoas distintas.
 chapter_title='DISTÂNCIAS E RITMO'
 km=[5,10,21,42]
 kmcolors=[Y,A,C,P]
 groups=['Até 5 km','6 a 10 km','11 a 29 km','+30 km']
 ranges=['Até 5 km','6 a 10 km','11 a 29 km','30 km ou mais']
 cohorts=generations+['Menos de 14','Geração indeterminada','Sem idade informada']
 def distribution(series,labels=None):
  values=by_name(series)
  rows=[values[s] for s in labels] if labels else list(values.values())
  assert len(rows)==len(values)==len(src[series])
  total=rows[0]['denominator']
  assert total>0 and sum(v['count'] for v in rows)==total
  for v in rows:
   assert v['unit']=='percentual'
   check_part(v,total)
  return rows
 def share(row):return 100*row['count']/row['denominator']
 def pc(row,d=1):return pct(share(row),d)
 def kml(d):return str(d)+' km'
 def center(x,y,s,size,color=P):return txt(x,y,s,B,size,color,'c',-.01*size)
 def finishline(x,y,w,h,s=4):
  for i in range(round(w/s)):
   for j in range(round(h/s)):box(x+i*s,y+j*s,s,s,P if (i+j)%2==0 else K)
 road=distribution('distancias_detalhe')
 assert road[0]['denominator']==bands[0]['denominator']==6748466
 total_road=road[0]['denominator']
 routes=[by_name('distancias_detalhe')[kml(d)] for d in km]
 five,ten=routes[:2]
 assert share(five)>50 and all(0<share(row)<60 for row in routes)
 assert [v['label'] for v in bands]==groups
 bysex={k:distribution('distancia_dentro_sexo_'+k,groups) for k in ('F','M')}
 for i,g in enumerate(groups):
  for k in bysex:
   assert bysex[k][i]['count']==by_name('sexo_dentro_distancia_'+g)[k]['count']
 distgen={group:distribution('geracao_dentro_distancia_'+group,cohorts) for group in groups}
 gendist={name:distribution('distancia_dentro_geracao_'+name,groups) for name in cohorts}
 for i,g in enumerate(groups):
  assert distgen[g][0]['denominator']==bands[i]['count']
  for j,name in enumerate(cohorts):
   assert distgen[g][j]['count']==gendist[name][i]['count']
 assert all(share(gendist[v][0])>50 for v in generations)
 time_names={5:['Até 20min','20–25min','25–30min','30+min'],10:['Até 40min','40–50min','50–60min','60+min'],21:['Até 1:30','1:30–2:00','2:00–2:30','2:30+'],42:['Até 3:00','3:00–3:30','3:30–4:00','4:00–4:30','4:30+']}
 cutoff={5:3,10:3,21:2,42:3}
 limits={5:'30 min',10:'1h',21:'2h',42:'4h'}
 timed={}; result={}; classes={}
 belts=['Branca','Laranja','Amarela','Azul','Vermelha','Marrom','Preta','Mestre']
 palette=['#FFFFFF','#FF771C','#F5B21B','#4886C2','#F44346','#895E29','#111111','#C6C6C6']
 for d in km:
  classes[d]=distribution('cna_'+str(d)+'k',belts)
  assert share(classes[d][0])>50
  for k in keys:
   rows=timed[d,k]=distribution('performance_'+str(d)+'k_'+k,time_names[d])
   result[d,k]={'count':sum(v['count'] for v in rows[:cutoff[d]]),'denominator':rows[0]['denominator']}
  for overall,women,men in zip(*(timed[d,k] for k in keys)):
   assert women['count']+men['count']<=overall['count']
 assert [result[d,'geral']['count'] for d in km]==[1075614,489656,180237,33262]

 # 14 | Largada. Cada raia usa a própria extensão como 100%.
 mark('distancias-ritmo','Distâncias e ritmo | A força dos 5 km')
 texture('largada',(16,15,15),[(620,456,375,432,(46,15,10)),(574,853,312,310,(94,38,22)),(674,828,205,233,(90,48,28))],3.9)
 for rad in range(220,478,27):circ(826,444,rad,'#583227',.56)
 top('CORRIDAS DE RUA')
 txt(L,135,'03',B,74,Y)
 headline(134,'DISTÂNCIAS E RITMO',71,P,L+80,460)
 rule(166,'#765143')
 headline(276,pc(five,2),135,Y,L-3,338)
 headline(228,'DAS CHEGADAS',41,P,387,189)
 headline(277,'NOS 5 KM.',56,P,387,190)
 para(L,318,'Os 5 km superam todas as outras distâncias somadas. Para cada chegada nos 10 km, são '+f(five['count']/ten['count'],1)+' nos 5 km.',527,S,15.3,21.4,P)
 def tracklane(x,y,h,r,part,tone):
  # Largada comum no centro da reta. Desenha arcos e tangentes à escala.
  left=x-h;right=x+h
  full=4*h+2*math.pi*r
  p=c.beginPath();p.moveTo(x,H-y+r);p.lineTo(right,H-y+r)
  p.arcTo(right-r,H-y-r,right+r,H-y+r,90,-180)
  p.lineTo(left,H-y-r)
  p.arcTo(left-r,H-y-r,left+r,H-y+r,270,-180)
  p.close()
  c.saveState();c.setLineWidth(10);c.setLineCap(0)
  c.setStrokeColor(col('#49403D'));c.drawPath(p,stroke=1,fill=0)
  c.setDash([full*part,full]);c.setStrokeColor(col(tone));c.drawPath(p,stroke=1,fill=0)
  c.restoreState()
 for i,row in enumerate(routes):
  tracklane(306,477,154,109-i*15,share(row)/100,kmcolors[i])
 finishline(294,360,12,60)
 center(306,486,n(five['count']),61,Y)
 label(306,511,'CHEGADAS NOS 5 KM',P,'c',9.4,1.32)
 for i,(row,color) in enumerate(zip(routes,kmcolors)):
  x=L+i*138
  if i:line(x-14,616,x-14,681,'#755548')
  txt(x,627,row['label'],E,14.4,color)
  txt(x,659,pc(row,2),B,35,P)
  txt(x,679,n(row['count'])+' chegadas',S,11.3,P)
 para(L,707,'A cor mostra a parcela das '+n(total_road)+' chegadas de rua com distância válida de 01/01 a 16/12/2026. Contamos os quilômetros inteiros. Por exemplo, 5,5 km entra em 5 km.',539,S,11.1,15.1,P)
 foot(14)

 # 15 | Em cada gênero, como se dividem as distâncias?
 page('distancias-genero','As distâncias de mulheres e homens','GÊNERO')
 eye(86,'AS QUATRO FAIXAS')
 headline(160,'A FAIXA DE ATÉ 5 KM',67,Y)
 headline(219,'LIDERA NOS DOIS GRUPOS.',58)
 a5=bysex['F'][0];b5=bysex['M'][0]
 gap=share(a5)-share(b5)
 assert gap>0 and share(b5)>50
 para(L,255,'De cada 100 chegadas femininas, '+f(share(a5),0)+' são em percursos de até 5 km. Entre os homens, são '+f(share(b5),0)+'.',527,S,15.4,21.6,P)
 for x,g,co,side in [(L,'F',Y,'l'),(R,'M',A,'r')]:
  txt(x,333,'Mulheres' if g=='F' else 'Homens',B,37,co,side)
  txt(x,355,n(bysex[g][0]['denominator'])+' chegadas',S,12.6,P,side)
 label(306,354,'DISTÂNCIA',M,'c',9.4)
 for j,band in enumerate(ranges):
  y=398+44*j
  vv=bysex['F'][j];mm=bysex['M'][j]
  txt(L,y+4,pc(vv,2),E,12.4,P)
  txt(R,y+4,pc(mm,2),E,12.4,P,'r')
  txt(306,y+4,band,E,12.1,P,'c')
  v=2.09*share(vv);u=2.09*share(mm)
  pill(245-v,y-8,v,16,Y)
  pill(367,y-8,u,16,A)
 rule(568)
 headline(643,f(gap,1)+' p.p.',78,Y,L,204)
 para(268,602,'É a diferença na faixa de até 5 km. Nas outras três, a participação é maior entre os homens.',300,S,15,20.4,P)
 note(692,'Cada lado soma 100% das chegadas do próprio gênero. A primeira faixa inclui todos os percursos com menos de 6 km. Além dos 5 km, ela reúne '+n(bands[0]['count']-five['count'])+' chegadas em percursos mais curtos.')
 foot(15)

 # 16 | Participação por distância
 mark('distancias-composicao','Millennials nas quatro faixas de distância')
 box(0,0,W,H,K)
 picture('../RoadRunners/maratonadefloripa/assets/images/mif07.jpg',0,0,W,295,.5,.43)
 fade(0,139,'#000000',.86,True)
 fade(104,193,K)
 top('GERAÇÕES')
 millshares=[distgen[g][2] for g in groups]
 assert [share(v)>50 for v in millshares]==[False,False,True,True]
 assert all(share(millshares[j])<share(millshares[j+1]) for j in range(3))
 eye(244,'QUEM CHEGA EM CADA DISTÂNCIA?')
 headline(305,'MILLENNIALS SÃO MAIORIA',58,Y)
 headline(357,'NAS DUAS FAIXAS MAIS LONGAS.',54,P)
 para(L,394,'A participação de quem nasceu entre 1981 e 1996 cresce a cada faixa. A diferença entre os extremos é de '+f(share(millshares[-1])-share(millshares[0]),1)+' pontos percentuais.',534,S,14.3,20.4,P)
 baseline=620
 for j,v in enumerate(millshares):
  x=101+j*136
  h=share(v)*2.66
  shade=Y if j>=2 else A
  pillar(x,baseline,h,75,shade)
  center(x,baseline-h-11,pc(v),30,shade)
  txt(x,646,ranges[j],E,12.4,P,'c')
  txt(x,667,n(v['count']),S,12.4,M,'c')
 line(L,baseline,R,baseline,'#8F8F90',.74)
 note(702,'Os números abaixo das barras contam chegadas de millennials. O percentual usa todas as chegadas de cada faixa, inclusive as que ficaram sem geração definida.')
 foot(16)

 # 17 | Participação por geração
 mark('distancias-matriz','A distância mais frequente em cada geração')
 texture('matriz',(16,16,17),[(574,192,300,294,(32,17,0))],2.4)
 top('GERAÇÕES')
 eye(91,'O PERCURSO DE CADA GERAÇÃO')
 headline(159,'SEIS GERAÇÕES.',70,P)
 headline(230,'UMA FAIXA EM COMUM.',71,Y)
 para(L,268,'A faixa de até 5 km lidera em todas as gerações. Na geração Alfa, ela reúne '+pc(gendist['Alfa'][0],0)+' das chegadas. Na geração X, a parcela é de '+pc(gendist['Geração X'][0])+'.',536,S,14.8,20.4,P)
 assert min(generations,key=lambda g:share(gendist[g][0]))=='Geração X'
 assert max(generations,key=lambda g:share(gendist[g][0]))=='Alfa'
 x0=193;step=96.5
 for j,name in enumerate(ranges):
  txt(x0+46+j*step,343,name,E,11.15,P,'c')
 label(L,343,'GERAÇÃO',M,size=9.7)
 for i,generation in enumerate(generations):
  y=356+44*i
  vals=gendist[generation]
  txt(L,y+17,generation,E,12.6,P)
  txt(L,y+33,n(vals[0]['denominator'])+' chegadas',U,10.45,M)
  for j,v in enumerate(vals):
   intensity=(share(v)/100)**.63
   tint='#'+''.join(f'{round(a+intensity*(z-a)):02X}' for a,z in zip((37,35,32),(255,183,27)))
   x=x0+j*step
   box(x,y,step-4,40,tint,3.5)
   txt(x+46,y+25.8,pc(v),E,15.6,K if intensity>.5 else P,'c')
 rule(643)
 para(L,670,'Cada linha soma 100% das chegadas de uma geração. O amarelo mais intenso indica maior participação. O arredondamento pode levar a pequenas diferenças na soma.',535,S,12.2,17.6,P)
 note(724,'Na geração Alfa, entram os nascidos de 2010 a 2012, com pelo menos 14 anos em 31/12/2026.')
 foot(17)

 # 18 | O mesmo ritmo médio em duas distâncias exatas
 mark('ritmo-curtas','Ritmo médio | 6 min/km nos 5 e nos 10 km')
 texture('relogios',(14,15,16),[(148,368,175,170,(29,19,1)),(504,381,219,220,(3,29,31))],2.55)
 top('RITMO MÉDIO')
 eye(91,'5 E 10 KM')
 headline(184,'6 MIN/KM',114,Y,L-2,324)
 headline(143,'UM RITMO,',55,P,378,199)
 headline(184,'DUAS PROVAS.',45,P,378,199)
 pace_gap=share(result[10,'geral'])-share(result[5,'geral'])
 para(L,222,'Nos 10 km, a parcela de chegadas em até 6 minutos por quilômetro é '+f(pace_gap,2)+' pontos percentuais maior que nos 5 km.',530,S,15,20.7,P)
 def dial(cx,cy,d,color,clock):
  v=result[d,'geral']
  # A cor do aro é proporcional à parcela. Os ponteiros são substituídos por tempo digital.
  box(cx-6,cy-105,12,15,M,1)
  box(cx-16,cy-110,32,9,color,2.2)
  for angle in [45,135]:
   u=math.radians(angle)
   line(cx+90*math.cos(u),cy-90*math.sin(u),cx+103*math.cos(u),cy-103*math.sin(u),color,13)
  circ(cx,cy,96,'#484849')
  circ(cx,cy,94,BK)
  circ(cx,cy,89,'#414142',6.5)
  arc(cx,cy,89,90,-360*share(v)/100,color,6.5)
  for i in range(60):
   a=i*math.pi/30
   def tick(r):return cx+math.sin(a)*r,cy-math.cos(a)*r
   line(*tick(81),*tick(75 if i%5==0 else 78.7),P if i%5==0 else '#777777',1.5 if i%5==0 else .69)
  label(cx,cy-42,kml(d).upper(),P,'c',11.6,1.1)
  center(cx,cy+6,pc(v,2),46,color)
  txt(cx,cy+33,'em até '+clock,E,13.4,P,'c')
  txt(cx,cy+125,n(v['count'])+' de '+n(v['denominator']),E,13.1,P,'c')
 dial(167,379,5,Y,'30 min')
 dial(445,379,10,A,'1 hora')
 label(306,506,'CHEGADAS',M,'c',8.5,.5)
 rule(527)
 label(L,553,'5 KM',Y,size=10)
 label(306,553,'MINUTOS POR KM',M,'c',9.2)
 label(R,553,'10 KM',A,'r',10)
 for j,perf in enumerate(['Até 4','4 a 5','5 a 6','Mais de 6']):
  y=578+28.2*j
  row5=timed[5,'geral'][j];row10=timed[10,'geral'][j]
  txt(306,y+4,perf,E,12.3,P,'c')
  txt(L,y+4,pc(row5),E,12.3,P)
  txt(R,y+4,pc(row10),E,12.3,P,'r')
  p5=share(row5)*2.23;p10=share(row10)*2.23
  pill(248-p5,y-6,p5,12,Y if j!=3 else '#8A8A8B')
  pill(364,y-6,p10,12,A if j!=3 else '#8A8A8B')
 note(701,'Consideramos o tempo total em percursos de rua de 5 e 10 km exatos, com tempo válido. Quem fecha os 5 km em 30 minutos exatos entra na faixa de 5 a 6 min/km.')
 foot(18)

 # 19 | Os marcos das provas mais longas
 mark('ritmo-longas','O tempo de chegada nos 21 e nos 42 km')
 box(0,0,W,H,K)
 picture('../RoadRunners/maratonadefloripa/assets/images/mif10.jpg',320,-21,292,430,.4,.55)
 # Integrar a foto ao fundo, com a atleta livre à direita.
 grad=np.zeros((8,330,4),np.uint8)
 grad[:,:,:3]=np.array(col(K).rgb())*255
 grad[:,:,3]=np.rint(127.5*(1+np.cos(np.linspace(0,math.pi,330))))
 c.drawImage(ImageReader(Image.fromarray(grad)),319,H-411,114,411,mask='auto')
 fade(0,140,K,.96,True)
 fade(265,147,K)
 top('TEMPO DE PROVA')
 eye(91,'21 E 42 KM')
 headline(158,'DUAS HORAS.',70,P,L,319)
 headline(225,'QUATRO HORAS.',69,Y,L,331)
 para(L,269,'Nos 21 km, a faixa mais comum vai de 2h a 2h30. Nos 42 km, um terço das chegadas passa de 4h30.',294,S,15.1,21.2,P)
 titles={21:['Até 1h30','1h30 a 2h','2h a 2h30','Mais de 2h30'],42:['Até 3h','3h a 3h30','3h30 a 4h','4h a 4h30','Mais de 4h30']}
 for d,x,co in [(21,L,Y),(42,320,A)]:
  full=result[d,'geral']
  label(x,394,kml(d).upper()+'   /   ATÉ '+limits[d].upper(),co,size=11)
  headline(451,pc(full),65,co,x)
  txt(x,476,n(full['count'])+' de '+n(full['denominator'])+' chegadas',S,12.5,P)
  line(x,496,x+254,496,G)
  for j,v in enumerate(timed[d,'geral']):
   y=520+27*j
   txt(x,y+4,titles[d][j],S,11.5,P)
   pill(x+85,y-6,share(v)*2.74,12,co if j<cutoff[d] else '#818182')
   txt(x+254,y+4,pc(v),E,12,P,'r')
 line(306,382,306,641,G)
 rule(662)
 label(L,688,'42 KM EM REVISÃO',C,size=10.2)
 txt(196,688,'A distância efetiva e a modalidade ainda precisam de confirmação.',S,11.4,P,limit=380)
 note(712,'Consideramos tempos válidos de rua nos percursos de 21 a menos de 22 km e de 42 a menos de 43 km. Cada faixa inclui o tempo exato do seu limite superior.')
 foot(19)

 # 20 | Parcela dentro da marca, por gênero
 page('ritmo-genero','Os tempos de referência por gênero','TEMPO E GÊNERO')
 eye(90,'MULHERES E HOMENS')
 headline(154,'A MAIOR DIFERENÇA',67,P)
 headline(226,'ESTÁ NOS 5 KM.',67,Y)
 gaps=[share(result[d,'M'])-share(result[d,'F']) for d in km]
 assert all(0<g<=gaps[0] for g in gaps)
 para(L,269,'Nos 5 km, '+pc(result[5,'F'],2)+' das chegadas femininas e '+pc(result[5,'M'],2)+' das masculinas ocorreram em até 30 minutos. A diferença foi de '+f(gaps[0],2)+' pontos percentuais.',533,S,14.7,20.2,P)
 for x,sex,co in [(L,'Mulheres',Y),(148,'Homens',A)]:
  circ(x+5,349,5,co)
  txt(x+18,353,sex,E,12.4,P)
 txt(R,353,'Chegadas dentro do tempo indicado',S,11.8,M,'r')
 rule(372)
 start=148; end=R-9;step=(end-start)/70
 for tick in range(0,71,10):
  x=start+tick*step
  line(x,413,x,638,'#343436',.75)
  txt(x,400,pct(tick,0),S,10.6,M,'c')
 for i,d in enumerate(km):
  y=442+58.3*i
  txt(L,y,kml(d),B,24.3,P)
  txt(L,y+18,'Até '+limits[d],S,11.9,M)
  lo=share(result[d,'F']);hi=share(result[d,'M'])
  a1=start+lo*step;a2=start+hi*step
  line(a1,y,a2,y,'#A2A2A0' if i==0 else '#696969',3.3)
  for x,v,tone in [(a1,lo,Y),(a2,hi,A)]:
   circ(x,y,9.5,K);circ(x,y,7,tone)
   txt(x,y-15,pct(v,2),E,13.3,tone,'c')
 rule(661)
 note(690,'Em cada linha, o percentual considera as chegadas de rua com tempo válido daquele gênero e daquela distância. Os tempos de referência incluem o segundo exato da marca.')
 txt(L,729,'Nos 42 km, a distância efetiva e a modalidade seguem em revisão.',S,11.1,C)
 foot(20)

 # 21 | Faixas do Corrida no Ar
 mark('ritmo-faixas','Corrida no Ar | As oito faixas de tempo')
 texture('faixas',(16,16,16),[(480,10,309,271,(17,17,17))],2.4)
 top('CORRIDA NO AR')
 eye(91,'CLASSIFICAÇÃO POR TEMPO')
 headline(158,'A FAIXA BRANCA LIDERA',64,P)
 headline(222,'NAS QUATRO DISTÂNCIAS.',62,Y)
 para(L,261,'Pelo critério de Sérgio Rocha, do Corrida no Ar, quem faz os 5 km em 30 minutos exatos entra na faixa branca. Ela reúne '+n(classes[5][0]['count'])+' chegadas nessa distância.',538,S,14.1,19.5,P)
 start=167;step=(R-start)/4
 for j,d in enumerate(km):
  vals=classes[d]; x=start+step*j;cx=x+step/2
  center(cx,351,kml(d),26)
  txt(cx,370,n(vals[0]['denominator']),S,11.3,M,'c')
  length=step-10
  left=x+5
  box(left-1,387,length+2,16,'#575757')
  for row,tone in zip(vals,palette):
   seg=length*share(row)/100
   box(left,388,seg,14,tone)
   left+=seg
 label(L,348,'DISTÂNCIA',P,size=9.3)
 label(L,370,'CHEGADAS',M,size=9.3)
 for i,name in enumerate(belts):
  y=432+i*27.5+(19 if i else 0)
  if i==0:
   box(L-6,y-19,552,46,'#343432',3)
   txt(L+30,y+17,'A partir de',S,10.5,M)
   for j,d in enumerate(km):txt(start+step*(j+.5),y+17,limits[d],E,11.2,P,'c')
  if i==6:box(L-1,y-9,20,11,'#727272')
  box(L,y-8,18,9,palette[i])
  txt(L+30,y,name,E if i==0 else S,13.1,P)
  for j,d in enumerate(km):
   txt(start+step*(j+.5),y,pc(classes[d][i],2),E if i==0 else S,14.3 if i==0 else 13.2,P if i==0 else '#DDDDDC','c')
 rule(665)
 label(L,687,'CRITÉRIOS EM REVISÃO',C,size=9.9)
 note(708,'A base do Corrida no Ar inclui todos os gêneros e pode incluir outras modalidades além da corrida de rua. Os critérios de participação e a identificação de pessoas com deficiência estão em revisão.')
 foot(21)

if args.completo:
 # 04 | Geografia. Local da prova em todos os recortes.
 chapter_title='GEOGRAFIA'
 def ranked(rows):
  return sorted(rows,key=lambda z:-z['count'])
 def combined(rows):
  den=rows[0]['denominator']
  assert all(v['denominator']==den for v in rows)
  return dict(count=sum(v['count'] for v in rows),denominator=den)
 geo=ranked(distribution('regioes_2026'))
 ufrows=ranked(distribution('ufs'))
 cidades=ranked(src['cidades'])
 national=raw['totais_atuais']['resultados']
 assert national==b==geo[0]['denominator']==ufrows[0]['denominator']==cidades[0]['denominator']
 assert len(geo)==5 and len(ufrows)==27 and len(cidades)==14
 for municipal in cidades:check_part(municipal,national)
 assert combined(cidades)['count']<national
 ufnames={v['label']:v for v in ufrows}
 geo_by_name=by_name('regioes_2026')
 regions=[r['label'] for r in geo]
 assert regions==['Sudeste','Nordeste','Sul','Centro-Oeste','Norte']
 assert [v['label'] for v in ufrows[:3]]==['SP','RJ','PR']
 assert [v['label'] for v in cidades[:2]]==['São Paulo · SP','Rio de Janeiro · RJ']
 # Malha do próprio estudo, IBGE, 2022. Sem geocodificação nem dependências remotas.
 carto=Path('estudo/anual/cartografia.js').read_text()
 shapes=json.loads(carto.split('states: ',1)[1].rsplit(']',1)[0]+']')
 states={v['uf']:v for v in shapes}
 assert set(states)==set(ufnames)
 for region in regions:
  assert sum(ufnames[s['uf']]['count'] for s in shapes if s['region']==region)==geo_by_name[region]['count']
 gsex={group:distribution('sexo_por_regiao_'+group,['F','M','X']) for group in regions}
 for group in regions:assert gsex[group][0]['denominator']==geo_by_name[group]['count']
 within={k:distribution('regioes_'+kind+'_rotulos_visiveis',regions) for k,kind in [('F','feminino'),('M','masculino')]}
 for j,key in enumerate(('F','M')):
  for i,group in enumerate(regions):
   assert within[key][i]['count']==gsex[group][j]['count'] and within[key][i]['denominator']==totals[key]
 street={group:distribution('capital_interior_'+group,['Capital','Interior','Não classificada']) for group in ['Brasil']+regions}
 for j in range(3):assert sum(street[name][j]['count'] for name in regions)==street['Brasil'][j]['count']
 geo_colors={'Sudeste':Y,'Nordeste':A,'Sul':C,'Norte':'#B8B9B4','Centro-Oeste':'#737472'}
 geo_total=combined(geo[:2])
 def geo_map(x,y,w):
  c.saveState();c.translate(x,H-y);c.scale(w/600,-w/600)
  c.setLineJoin(1);c.setStrokeColor(col('#141516'));c.setLineWidth(1.38)
  for s in shapes:
   c.setFillColor(col(geo_colors[s['region']]))
   p=c.beginPath();parse_path(s['path'],SVG(p))
   c.drawPath(p,stroke=1,fill=1)
  c.restoreState()
  centers=[(432,385),(495,205),(326,497),(294,305),(182,141)]
  for j,((cx,cy),r) in enumerate(zip(centers,geo)):
   px=x+cx*w/600;py=y+cy*w/600
   circ(px,py,12.8,K)
   center(px,py+5.3,str(j+1),15.5,P)
 def geo_credit():
  label(L,725,'IBGE',P,size=8.8)
  txt(70,725,'Malha estadual de 2022   /   Albers, SIRGAS 2000   /   Adaptação da Road Runners',S,10,M)
  label(R,725,'CC BY 4.0',P,'r',8.8)
  c.linkURL('https://www.ibge.gov.br/geociencias/organizacao-do-territorio/malhas-territoriais/15774-malhas.html',(L,H-733,184,H-714),relative=0,thickness=0)
  c.linkURL('https://creativecommons.org/licenses/by/4.0/deed.pt-br',(498,H-733,R,H-714),relative=0,thickness=0)

 # Visão geral
 mark('geografia','Geografia | As cinco regiões')
 texture('mapa',(13,16,16),[(558,480,372,422,(1,28,28)),(586,813,288,264,(2,57,62)),(620,830,177,188,(43,45,39))],3.5)
 for rad in range(246,506,26):circ(812,471,rad,'#284444',.53)
 top('O MAPA DAS CHEGADAS')
 txt(L,135,'04',B,74,Y)
 headline(134,'GEOGRAFIA',73,P,L+81,457)
 rule(166,'#437070')
 headline(277,pc(geo_total),145,Y,L-4,290)
 headline(217,'DAS CHEGADAS',43,P,339,233)
 headline(256,'NO SUDESTE E',44,P,339,233)
 headline(295,'NO NORDESTE.',44,A,339,235)
 para(L,334,'Juntas, as duas regiões somam '+n(geo_total['count'])+' das '+n(national)+' chegadas registradas no Brasil até 16 de dezembro de 2026.',518,S,14.7,20.2,P)
 geo_map(274,369,285)
 for j,r in enumerate(geo):
  yy=408+51*j
  color=geo_colors[r['label']]
  circ(L+10,yy+3,10,color)
  center(L+10,yy+7.8,str(j+1),14.6,K if j!=3 else P)
  txt(L+30,yy+1,r['label'],E,13.6,P)
  txt(L+30,yy+19,n(r['count']),S,11.7,M)
  txt(244,yy+13,pc(r),B,24,Y if not j else A if j==1 else P,'r')
  if j<4:line(L,yy+31,244,yy+31,'#484949')
 para(L,674,'A localização é a da prova. Uma pessoa pode registrar chegadas em mais de uma região. A cobertura da coleta varia pelo país.',510,S,11.8,16.1,P)
 geo_credit()
 foot(c.getPageNumber())

 # Estados
 page('geo-ufs','As 27 unidades da Federação','ESTADOS E DF')
 eye(84,'ONDE ACONTECEM AS PROVAS')
 sp=ufrows[0];dupla=combined(ufrows[1:3])
 assert sp['count']>dupla['count']
 headline(156,'SÃO PAULO SUPERA',61,Y)
 headline(219,'RIO E PARANÁ JUNTOS.',62,P)
 para(L,259,'As provas no estado de São Paulo somam '+n(sp['count'])+' chegadas. São '+n(sp['count']-dupla['count'])+' a mais do que as do Rio de Janeiro e do Paraná somadas.',535,S,14.6,20.1,P)
 for j,(who,data,tone) in enumerate([('SP',sp,Y),('RJ + PR',dupla,A)]):
  yy=313+j*37
  txt(L,yy+5,who,E,14,tone)
  pill(115,yy-9,359*share(data)/share(sp),18,tone)
  txt(R,yy+9,pc(data,2),B,29.7,tone,'r')
 rule(386)
 for k in range(3):
  x=L+185*k
  label(x,412,'UF',M,size=8.7)
  label(x+117,412,'CHEGADAS',M,'r',8.7)
  label(x+169,412,'% BR',M,'r',8.7)
  if k:line(x-8,400,x-8,674,'#373739')
  for i,r in enumerate(ufrows[9*k:9*k+9]):
   rank=9*k+i+1;yy=440+28.5*i
   tint=Y if rank==1 else A if rank<=3 else P
   txt(x,yy,f'{rank:02}',B,14.6,'#9B9B99')
   txt(x+23,yy,r['label'],E,12.3,tint)
   txt(x+117,yy,n(r['count']),S,11.7,tint,'r')
   txt(x+169,yy,pc(r,2),S,10.9,tint,'r')
 note(705,'Os 26 estados e o Distrito Federal somam '+n(national)+' chegadas. A posição considera o total registrado em cada local, sem ajuste pela população.')
 foot(c.getPageNumber())

 # Cidades. O desenho é o da edição digital.
 def editorial_svg(x,y,w,runner=False):
  name='fontes' if runner else 'mapa'
  source='fontes-chegada' if runner else 'geo-skyline'
  code=Path('estudo/anual/'+name+'.js').read_text()
  xml=code.split('class="'+source+'"',1)[1].split('</svg>',1)[0]
  svg=ET.fromstring('<svg '+xml.replace('var(--aqua)',A)+'</svg>')
  def render(node,inherit):
   atr={**inherit,**node.attrib}
   tag=node.tag.split('}')[-1]
   if tag in ('g','svg'):
    for child in node:render(child,atr)
    return
   def color(v):
    return col('#'+''.join(2*ch for ch in v[1:]) if len(v)==4 else v)
   c.saveState();f1=atr.get('fill','none');s1=atr.get('stroke','none')
   if f1!='none':c.setFillColor(color(f1))
   if s1!='none':c.setStrokeColor(color(s1))
   c.setLineWidth(float(atr.get('stroke-width',1)))
   if atr.get('stroke-dasharray'):c.setDash(list(map(float,atr['stroke-dasharray'].split())))
   if atr.get('stroke-linecap')=='round':c.setLineCap(1)
   c.setLineJoin(1)
   p=c.beginPath()
   if tag=='path':parse_path(atr['d'],SVG(p))
   elif tag=='circle':p.circle(*[float(atr[k]) for k in ('cx','cy','r')])
   c.drawPath(p,stroke=int(s1!='none'),fill=int(f1!='none'))
   c.restoreState()
  c.saveState();c.translate(x,H-y);ratio=w/(200 if runner else 500);c.scale(ratio,-ratio)
  render(svg,{})
  c.restoreState()
 page('geo-cidades','As 14 cidades com mais chegadas','CIDADES')
 eye(89,'CIDADES EM DESTAQUE')
 headline(153,'14 CIDADES REÚNEM',67,P)
 headline(215,pc(combined(cidades))+' DAS CHEGADAS.',67,Y)
 para(L,254,'São Paulo e Rio de Janeiro, juntas, somam '+n(combined(cidades[:2])['count'])+' chegadas. Isso equivale a '+pc(combined(cidades[:2]))+' do total nacional.',505,S,14.6,20.3,P)
 editorial_svg(L,289,540)
 for side in range(2):
  xx=L+side*282
  label(xx,474,'CIDADE DA PROVA',M,size=8.7)
  label(xx+201,474,'CHEGADAS',M,'r',8.6)
  label(xx+258,474,'% BR',M,'r',8.6)
  for j,r in enumerate(cidades[side*7:side*7+7]):
   place=j+1+7*side
   name,uf=r['label'].split(' · ')
   tint=Y if place<=2 else A if name=='Santos' else P
   y0=502+j*26.5
   txt(xx,y0,f'{place:02}',B,14.6,tint)
   txt(xx+24,y0,name,E,11.8,tint,limit=92)
   txt(xx+139,y0,uf,S,9.7,M,'r')
   txt(xx+201,y0,n(r['count']),S,11.45,tint,'r')
   txt(xx+258,y0,pc(r,2),S,11.2,tint,'r')
 line(306,464,306,668,G)
 assert cidades[11]['label']=='Santos · SP'
 txt(L,699,'Santos é a única cidade dessa lista que não é capital.',E,13,A)
 note(725,'Os percentuais usam o total do Brasil, inclusive chegadas sem município confirmado.')
 foot(c.getPageNumber())

 # Dois denominadores: o total regional e o total nacional de cada gênero.
 page('geo-genero','Participação feminina nas cinco regiões','GÊNERO')
 eye(87,'MULHERES NAS PROVAS')
 headline(152,'MAIORIA NAS CINCO',67,P)
 headline(220,'REGIÕES DO BRASIL.',65,Y)
 gender_rank=sorted(regions,key=lambda name:-share(gsex[name][0]))
 assert gender_rank[0]=='Norte' and share(gsex[gender_rank[-1]][0])>50
 para(L,260,'A participação feminina vai de '+pc(gsex['Sul'][0])+' no Sul a '+pc(gsex['Norte'][0])+' no Norte. No Sudeste, as mulheres somam mais de 1,6 milhão de chegadas.',534,S,14.9,20.7,P)
 for x,label_name,color in [(L,'Mulheres',Y),(149,'Homens',A),(252,'Outro ou sem informação',M)]:
  circ(x+4,322,4.4,color)
  txt(x+15,326,label_name,E,11.1,P)
 txt(R,326,'Em cada região',S,11.6,M,'r')
 for i,group in enumerate(gender_rank):
  yy=350+32*i
  txt(L,yy+14,group,E,12.5,P)
  x0=139
  for j,(v,co) in enumerate(zip(gsex[group],(Y,A,M))):
   wide=367*share(v)/100
   box(x0,yy,wide,20,co)
   if j<2:txt(x0+wide/2,yy+14,pc(v,2),E,11.7,K,'c')
   else:txt(R,yy+14,'<0,01%' if share(v)<.005 else pc(v,2),S,11.5,M,'r')
   x0+=wide
 rule(521)
 txt(L,556,'Onde ocorreram as chegadas de cada gênero?',E,17.6,P)
 para(L,583,'O Sudeste reúne mais de 43% das chegadas tanto entre as mulheres quanto entre os homens.',536,S,13.2,18.8,P)
 for k,region in enumerate(regions):
  x0=177+k*87.5
  txt(x0,631,region,E,10.9,M,'c')
  for idx,sex in enumerate(['F','M']):
   txt(x0,658+27*idx,pc(within[sex][k]),E,14,Y if idx==0 else A,'c')
 for i,s in enumerate(['Mulheres','Homens']):txt(L,658+i*27,s,E,13,P)
 note(721,'Cada linha usa o total nacional do respectivo gênero. O gráfico de cima usa todas as chegadas da região.')
 foot(c.getPageNumber())

 # Capital e interior, apenas provas de rua
 mark('geo-interior','Capital e interior nas corridas de rua')
 box(0,0,W,H,K)
 picture('../RoadRunners/maratonadefloripa/assets/images/mif05.jpg',0,0,W,295,.5,.4)
 fade(0,146,K,.96,True)
 fade(122,174,K)
 top('CAPITAL E INTERIOR')
 eye(235,'CORRIDAS DE RUA')
 headline(307,'SÓ NO SUL O INTERIOR',62,P)
 headline(372,'É MAIORIA.',63,A)
 inner_rank=sorted(regions,key=lambda name:-share(street[name][1]))
 assert inner_rank[0]=='Sul' and share(street['Sul'][1])>50 and all(share(street[g][1])<50 for g in inner_rank[1:])
 para(L,409,'No Sul, '+n(street['Sul'][1]['count'])+' das '+n(street['Sul'][1]['denominator'])+' chegadas de rua ocorreram fora das capitais. No país, o interior responde por '+pc(street['Brasil'][1])+'.',529,S,14.5,20.2,P)
 for x,lab,color in [(L,'Capital',Y),(126,'Interior',A),(219,'Sem classificação',M)]:
  circ(x+4,462,4.4,color)
  txt(x+15,466,lab,E,11.5,P)
 txt(R,466,'Total de chegadas',S,11.6,M,'r')
 for i,group in enumerate(['Brasil']+inner_rank):
  yy=487+29*i+5*(i>0)
  txt(L,yy+14,group,E,12.2,P)
  x0=139
  for j,(v,co) in enumerate(zip(street[group],(Y,A,M))):
   wide=284*share(v)/100
   box(x0,yy,wide,20,co)
   if j<2:txt(x0+wide/2,yy+14,pc(v,1),E,11.45,K,'c')
   else:txt(475,yy+14,pc(v,2),S,11.3,M,'r')
   x0+=wide
  txt(R,yy+14,n(street[group][0]['denominator']),E,12.15,P,'r')
  if i==0:rule(yy+27)
 note(685,'O interior inclui todos os municípios fora das capitais, mesmo os das regiões metropolitanas. No Brasil, '+n(street['Brasil'][2]['count'])+' chegadas de rua ficaram sem classificação municipal.')
 txt(L,727,'Na foto, a Avenida Beira-Mar Norte, em Florianópolis (SC).',S,10.4,M)
 foot(c.getPageNumber())

 # 05 | Calendário. A mesma janela de janeiro a 16 de dezembro nos dois anos.
 chapter_title='CALENDÁRIO'
 def draw_calendar():
  data=raw['comparativo']
  meta=raw['meta']
  total=data['meses_completos']['resultados_2026']
  assert total==raw['totais_atuais']['resultados']==6814468
  assert meta['anual_r2']['corte']=='2026-12-16'
  labels='Jan Fev Mar Abr Mai Jun Jul Ago Set Out Nov Dez'.split()
  races=data['provas']['mensais']
  def measure(block,key,year,series=None):
   code=key+'_'+str(year)
   rows=block['mensais']
   assert len(rows)==12 and all((v['mes'],v['rotulo'],v['parcial'])==(i+1,labels[i],i==11) for i,v in enumerate(rows))
   values=[v[code] for v in rows]
   assert sum(values)==block['meses_completos'][code]
   if series:
    lookup=by_name(series+'_'+str(year))
    assert len(lookup)==12 and [lookup[m]['value'] for m in labels]==values
   return values
  annual={}
  for year in [2025,2026]:
   annual[year]=measure(data,'resultados',year,'comparativo_mensal')
   for field in ('cadastradas','coletadas','elegiveis'):
    measure(data['provas'],field,year,'comparativo_provas_'+field if field!='elegiveis' else None)
   assert all(r['elegiveis_'+str(year)]<=r['coletadas_'+str(year)]<=r['cadastradas_'+str(year)] for r in races)
  prev,curr=annual[2025],annual[2026]
  calendar=[r['cadastradas_2026'] for r in races]
  collected=[r['coletadas_2026'] for r in races]
  included=[r['elegiveis_2026'] for r in races]
  def at_peak(values,i):
   assert values[i]==max(values) and values.count(values[i])==1
  at_peak(curr,10);at_peak(calendar,10);at_peak(collected,10)
  changes=[x-y for x,y in zip(curr,prev)]
  at_peak(changes[:-1],4)
  assert [i for i,v in enumerate(changes) if v<0]==[1,9]
  assert sum(v>0 for v in changes[:11])==9
  rates=[100*coll/events for coll,events in zip(collected,calendar)]
  at_peak(rates,6)
  shares=distribution('meses',labels)
  assert [v['count'] for v in shares]==curr
  quarters=distribution('trimestres',['1','2','3','4'])
  seasons=distribution('estacoes',['Verão','Outono','Inverno','Primavera'])
  assert [v['count'] for v in quarters]==[sum(curr[j:j+3]) for j in (0,3,6,9)]
  assert [v['count'] for v in seasons]==[sum(curr[k] for k in ids) for ids in [(0,1,11),(2,3,4),(5,6,7),(8,9,10)]]
  at_peak([v['count'] for v in quarters],2)
  at_peak([v['count'] for v in seasons],3)
  size=meta['porte']
  bands=['1–99','100–499','500–999','1.000–4.999','5.000+']
  evt=distribution('porte_provas',bands)
  fin=distribution('porte_participacoes',bands)
  big=distribution('porte_concentracao',['10% maiores provas','Demais provas'])[0]
  med=by_name('porte_resumo')['Mediana']
  assert med['value']==float(size['mediana']) and med['denominator']==size['provas']==evt[0]['denominator']
  assert fin[0]['denominator']==size['participacoes']==big['denominator']
  assert big['count']==size['maiores_participacoes'] and math.ceil(size['provas']/10)==size['maiores_provas']
  small=evt[0]['count']+evt[1]['count']
  few=fin[0]['count']+fin[1]['count']
  assert small>size['provas']*.5 and 47<share(big)<50
  def money(x):return 'R$ '+f(float(x),2)
  price_labels=['Até R$ 50','Acima de R$ 50 até R$ 100','Acima de R$ 100 até R$ 150','Acima de R$ 150 até R$ 200','Acima de R$ 200']
  prices=[]
  for key in ('inscricoes','inscricoes_geral'):
   info=meta[key]
   assert info['fim']==size['fim']==meta['anual_r2']['corte'] and info['calendario']==size['calendario']
   values=distribution(key+'_faixas',price_labels)
   coverage=distribution(key+'_cobertura')
   summary=by_name(key+'_resumo')
   assert values[0]['denominator']==info['analisadas'] and coverage[0]['denominator']==info['calendario']
   for field,k in [('Mediana','mediana'),('Média','media')]:
    entry=summary[field]
    assert entry['denominator']==info['analisadas'] and entry['unit']=='reais' and entry['value']==float(info[k])
   prices.append((info,values,coverage))
  entry,general=[v[0] for v in prices]
  assert by_name('inscricoes_cobertura')['Com valor informado']['count']==entry['informadas']==entry['analisadas']+entry['simbolicas']+entry['zeradas']+entry['negativas']
  assert by_name('inscricoes_geral_cobertura')['Categoria geral identificada']['count']==general['analisadas']
  assert entry['simbolicas']==3 and entry['zeradas']==entry['negativas']==0
  offers=[]
  for key in ['kit','lote']:
   first='inscricoes_geral_'+key
   samples=by_name(first+'_amostra')
   medians=by_name(first+'_mediana')
   assert samples.keys()==medians.keys()
   assert all(r['denominator']==samples[k]['value']<=general['analisadas'] and r['unit']=='reais' and r['value']>.01 for k,r in medians.items())
   offers.append(medians)
  def short(i):return labels[i]+('*' if i==11 else '')
  def dotkey(x,y,color,s):
   circ(x+4.5,y-4.5,4.5,color)
   txt(x+16,y,s,E,11.8,P)
  def signed(x):return ('+' if x>0 else '−')+n(abs(x))

  # O mês com mais chegadas
  mark('calendario','Calendário | O pico de novembro')
  texture('calendario',(12,15,16),[(628,474,435,445,(8,43,40)),(560,843,292,286,(13,69,65)),(652,833,218,175,(39,56,50))],3.7)
  for rad in range(218,475,27):circ(825,450,rad,'#225451',.55)
  top('MÊS A MÊS')
  txt(L,135,'05',B,74,Y)
  headline(134,'CALENDÁRIO',72,P,L+82,453)
  rule(166,'#3D6865')
  headline(278,n(curr[10]),136,Y,L-3,323)
  headline(230,'CHEGADAS',49,P,379,197)
  headline(277,'EM NOVEMBRO.',45,P,379,197)
  para(L,321,'Novembro liderou em chegadas e em provas cadastradas. Foram '+n(calendar[10])+' provas no calendário e '+pc(shares[10])+' de todas as chegadas do período.',533,S,15.2,21.4,P)
  txt(L,408,'Chegadas por mês',E,15,P)
  dotkey(431,408,A,'2025')
  dotkey(513,408,Y,'2026')
  base=617
  for i in range(12):
   x=L+22.5+45*i
   for amount,dx,co in [(prev[i],-8,A),(curr[i],8,Y)]:pillar(x+dx,base,174*amount/max(curr),13,co)
   ymax=base-174*max(curr[i],prev[i])/max(curr)
   txt(x+3,ymax-10,f(curr[i]/1000,0),E,11.6,Y,'c')
   txt(x,642,short(i),E,12.1,Y if i==10 else P,'c')
  line(L,base,R,base,'#779894',.7)
  txt(L,673,'Os números em amarelo mostram as chegadas de 2026 em milhares.',S,12.1,P)
  para(L,704,'A data de encerramento define o mês da prova. O cadastro pode incluir provas sem resultados ou que não ocorreram. * Dezembro vai até o dia 16 nos dois anos.',536,S,11.2,15.2,P)
  foot(c.getPageNumber())
  # Variação mensal
  page('cal-variacao','A diferença de chegadas entre 2025 e 2026','COMPARAÇÃO ANUAL')
  eye(88,'DE JANEIRO A NOVEMBRO')
  headline(154,'MAIS CHEGADAS EM',67,P)
  headline(215,'9 DE 11 MESES COMPLETOS.',62,Y)
  para(L,257,'Maio teve a maior alta, com '+n(changes[4])+' chegadas a mais que em 2025. Fevereiro e outubro ficaram abaixo do ano anterior.',534,S,15,21,P)
  for x,s,al in [(L,'MÊS','l'),(163,'2025','r'),(250,'2026','r'),(R,'DIFERENÇA','r')]:label(x,321,s,M,al,9.3)
  rule(334)
  start=325
  for i,d in enumerate(changes):
   y=355+i*26.25
   tone=A if d>0 else C
   if i==4:tone=Y
   if i==11:rule(y-12)
   txt(L,y+4,short(i),E,12.3,P)
   txt(163,y+4,n(prev[i]),S,12,M,'r')
   txt(250,y+4,n(curr[i]),E,12.1,P,'r')
   w=abs(d)*163/max(changes)
   box(start if d>0 else start-w,y-6,w,12,tone)
   txt(R,y+4,signed(d),E,12.1,tone,'r')
  line(start,342,start,660,'#A1A1A0',.82)
  rule(673)
  note(698,'* Dezembro inclui os primeiros 16 dias de cada ano. A coleta cobriu mais provas em 2026, o que pode elevar o total de chegadas mesmo sem aumento equivalente no número de corredores.')
  foot(c.getPageNumber())
  # Cobertura. Cada mês tem a sua própria base de provas.
  page('cal-cobertura','Cobertura mensal dos resultados','COLETA DE RESULTADOS')
  eye(87,'PROVAS COM RESULTADOS EM 2026')
  headline(152,'JULHO TEVE A MAIOR',68,P)
  headline(215,'COBERTURA.',73,Y)
  para(L,257,'O estudo reúne resultados de '+n(collected[6])+' das '+n(calendar[6])+' provas de julho. Novembro teve o maior número de provas com resultados, mas a proporção foi menor.',537,S,14.6,20.5,P)
  for i in range(12):
   x=L+(i%4)*138
   y=319+(i//4)*87
   active=i==6
   co=Y if active else A
   if active:box(x-7,y-8,132,81,'#302713',5)
   circ(x+19,y+30,16.6,'#464644',5)
   arc(x+19,y+30,16.6,90,-rates[i]*3.6,co,5,1)
   txt(x+46,y+19,short(i).upper(),E,10.3,P,ls=.7)
   txt(x+46,y+44,pct(rates[i],1),B,28,co)
   txt(x,y+65,n(collected[i])+' de '+n(calendar[i])+' provas',S,11.3,P)
  rule(588)
  txt(L,637,pct(100*sum(collected)/sum(calendar),1),B,41,A)
  txt(L,657,'no período',E,11.4,P)
  for j,(count,desc) in enumerate([(sum(calendar),'cadastradas'),(sum(collected),'com resultados'),(sum(included),'com chegadas elegíveis')]):
   x=158+135*j
   txt(x,637,n(count),B,41,[P,A,Y][j])
   txt(x,657,desc,E,11.4,P)
  note(698,'Uma lista parcial já conta como coleta. Para entrar no último grupo, a prova precisa de pelo menos uma chegada que atenda aos critérios do estudo. * Dezembro vai até o dia 16.')
  foot(c.getPageNumber())
  # Trimestres versus estações. Os quatro desenhos são vetoriais.
  mark('cal-estacoes','Estações e trimestres | A primavera na frente')
  texture('cal_estacoes',(16,15,15),[(489,353,182,182,(0,34,33)),(8,768,360,238,(23,15,0))],2.45)
  top('ESTAÇÕES E TRIMESTRES')
  eye(87,'DE SETEMBRO A NOVEMBRO')
  headline(153,'UMA EM CADA TRÊS',67,P)
  headline(215,'CHEGADAS NA PRIMAVERA.',61,A)
  para(L,255,'A primavera reuniu '+n(seasons[3]['count'])+' das '+n(total)+' chegadas. A divisão por trimestres muda o destaque para o período de julho a setembro.',537,S,14.7,20.6,P)
  def weather_icon(i,x,y,tone):
   c.saveState();c.translate(x,H-y);c.scale(.63,-.63);c.translate(-40,-40)
   c.setLineCap(1);c.setLineJoin(1)
   def weather_path(pathdata,color,w=0):
    p=c.beginPath();parse_path(pathdata,SVG(p))
    c.setStrokeColor(col(color));c.setFillColor(col(color));c.setLineWidth(w)
    c.drawPath(p,fill=not bool(w),stroke=bool(w))
   if i==0:
    c.setFillColor(col(tone));c.circle(40,40,19,fill=1,stroke=0)
    weather_path('M40 6v7m0 54v7M6 40h7m54 0h7M16 16l5 5m38 38 5 5M16 64l5-5m38-38 5-5',tone,5.5)
    weather_path('M32 28a14 14 0 0 0-6 11',K,3.7)
   elif i==1:
    c.translate(40,40);c.rotate(22);c.translate(-40,-40)
    weather_path('M40 7l8 15 7-4-4 19 10-10 2 6 10-2-4 12 5 2-18 13 2 6-18-3-18 3 2-6L6 45l5-2-4-12 10 2 2-6 10 10-4-19 7 4Z',tone)
    weather_path('M40 56v17',tone,5)
    weather_path('M40 28v27M23 43l17 12 17-12',K,3)
   elif i==2:
    weather_path('M12 28h24a9 9 0 1 0-9-9M6 40h56a10 10 0 1 0-10-10M24 52h24a9 9 0 1 1-9 9M11 52h3m50 0h4',tone,5.3)
   else:
    weather_path('M28 20a12 12 0 0 1 24 0 12 12 0 0 1 12 20 12 12 0 0 1-12 20 12 12 0 0 1-24 0 12 12 0 0 1-12-20 12 12 0 0 1 12-20Z',tone)
    c.setStrokeColor(col(K));c.setLineWidth(5);c.circle(40,40,12,fill=0,stroke=1)
   c.restoreState()
  for i,row in enumerate(seasons):
   x=99+i*138
   co=[Y,C,P,A][i]
   circ(x,355,39,'#494948',6)
   arc(x,355,39,90,-share(row)*3.6,co,6,1)
   weather_icon(i,x,355,co)
   txt(x,422,row['label'],E,14,P,'c')
   txt(x,441,['Jan · Fev · Dez*','Mar · Abr · Mai','Jun · Jul · Ago','Set · Out · Nov'][i],S,11,M,'c')
   center(x,482,pc(row),42,co)
  rule(508)
  txt(L,538,'Participação nas chegadas do período',E,14,P)
  for i,row in enumerate(quarters):
   y=551+i*31
   txt(L,y+18,str(i+1)+'º tri'+('*' if i==3 else ''),E,12.4,P)
   for j in range(3):
    k=3*i+j
    v=shares[k]
    fct=share(v)/share(shares[10])
    shade='#'+''.join(f'{round(a+fct*(b-a)):02X}' for a,b in zip((28,27,25),(251,185,32)))
    x=104+j*129
    box(x,y,125,28,shade,2)
    ink=P if fct<.52 else K
    txt(x+11,y+18,short(k),S,11.7,ink)
    txt(x+114,y+18,pc(v),E,12.4,ink,'r')
   txt(R,y+19,pc(row),E,14,Y if i==2 else P,'r')
  note(702,'As estações agrupam meses inteiros. * O verão reúne janeiro, fevereiro e dezembro de 2026. Dezembro vai até o dia 16, por isso o verão e o quarto trimestre são parciais.')
  foot(c.getPageNumber())
  # Porte e concentração. As provas elegíveis de rua têm base própria.
  page('cal-porte','O porte das corridas de rua','PORTE DAS PROVAS')
  eye(87,'CORRIDAS DE RUA')
  headline(146,'MAIS DA METADE DAS PROVAS',57,P)
  headline(211,'TEM ATÉ 499 CHEGADAS.',62,Y)
  para(L,248,'Essas '+n(small)+' provas representam '+pct(100*small/size['provas'],1)+' da amostra e '+pct(100*few/size['participacoes'],1)+' das chegadas. A mediana foi de '+n(med['value'])+' chegadas por prova e a média foi de '+f(size['participacoes']/size['provas'],1)+'.',537,S,14.7,20.6,P)
  label(L,314,'PROVAS',Y,size=10.4)
  label(306,314,'CHEGADAS POR PROVA',M,'c',9.2,.6)
  label(R,314,'CHEGADAS',A,'r',10.4)
  for i,band in enumerate(['1 a 99','100 a 499','500 a 999','1.000 a 4.999','5.000 ou mais']):
   y=341+i*29
   left=share(evt[i])*2.95;right=share(fin[i])*2.95
   txt(L,y+4,pc(evt[i]),E,12.2,P)
   pill(240-left,y-6,left,12,Y)
   txt(306,y+4,band,E,12.3,P,'c')
   pill(372,y-6,right,12,A)
   txt(R,y+4,pc(fin[i]),E,12.2,P,'r')
  rule(482)
  def field(x,y,d,tone):
   for k in range(100):
    circ(x+k%10*10.6,y+k//10*10.6,3.68,tone if k<round(d) else '#444445')
  field(L+5,544,100*size['maiores_provas']/size['provas'],Y)
  field(R-100,544,share(big),A)
  txt(L,519,'Provas',E,13.2,Y)
  txt(R,519,'Chegadas',E,13.2,A,'r')
  center(306,564,pc(big),70,A)
  for j,line_text in enumerate(['das chegadas estão nas',n(size['maiores_provas'])+' maiores provas,','cerca de 10% da amostra.']):
   txt(306,590+20*j,line_text,S,14.1,P,'c')
  txt(L,666,n(size['maiores_provas'])+' de '+n(size['provas']),E,12,P)
  txt(R,666,n(big['count'])+' de '+n(size['participacoes']),E,12,P,'r')
  note(693,'A amostra reúne provas de rua elegíveis ao ranking com ao menos uma chegada. Somamos todas as distâncias de cada prova. Uma coleta parcial pode reduzir o porte observado. Cada ponto vale cerca de 1% do total indicado.')
  foot(c.getPageNumber())
  # Dois conceitos de preço, sem inferir o gasto do atleta.
  mark('cal-precos','Inscrições | Preço de entrada e categoria geral')
  texture('cal_precos',(16,16,17),[(19,340,280,201,(27,15,0)),(552,346,228,203,(1,21,24))],2.3)
  top('INSCRIÇÕES')
  eye(86,'CORRIDAS DE RUA')
  headline(151,'QUANTO CUSTA',70,P)
  headline(221,'UMA INSCRIÇÃO?',67,Y)
  para(L,258,'O preço de entrada pode incluir descontos. Na categoria geral, usamos a menor oferta por prova para o público geral ou adulto, sem taxas.',537,S,14.3,20.2,P)
  def ticket(x,y,caption,info,tone):
   box(x,y,256,120,tone,5)
   line(x+206,y+3,x+206,y+117,K,1,[3.5,3.5])
   for edge in (y,y+120):circ(x+206,edge,6,K)
   label(x+15,y+25,caption,K,size=9.9,ls=.9)
   headline(y+80,money(info['mediana']),58,K,x+14,181)
   txt(x+15,y+104,'Mediana em '+n(info['analisadas'])+' provas',E,11.8,K)
   cy=y+13
   for j in range(32):
    h=[2.2,.9,1.25,1.8,.9][j%5]
    box(x+221,cy,22,h,K)
    cy+=h+1.48
  ticket(L,315,'ENTRADA NO CADASTRO',entry,Y)
  ticket(320,315,'CATEGORIA GERAL',general,A)
  for x,info in [(L,entry),(320,general)]:
   txt(x,462,'Média de '+money(info['media']),E,12.3,P)
  label(L,504,'PREÇO EM REAIS',M,size=9.6)
  label(175,504,'ENTRADA',Y,size=10)
  label(387,504,'GERAL',A,size=10)
  for i,desc in enumerate(['Até 50','50 a 100','100 a 150','150 a 200','Acima de 200']):
   y=532+26*i
   txt(L,y+4,desc,E,12.1,P)
   for k,x,tone in [(0,175,Y),(1,387,A)]:
    row=prices[k][1][i]
    pill(x,y-6,share(row)*2.38,12,tone)
    txt(x+189,y+4,pc(row),E,12.2,P,'r')
  rule(657)
  note(682,'Das '+n(entry['calendario'])+' provas de rua, '+n(entry['informadas'])+' tinham preço de entrada informado. Excluímos três valores de R$ 0,01. Identificamos a categoria geral em '+pct(100*general['analisadas']/general['calendario'],2)+' das provas. As amostras refletem preços anunciados. Cada faixa inclui seu limite superior.')
  foot(c.getPageNumber())
  # Camiseta vetorial a partir do desenho do capítulo na web.
  page('cal-kits','Kits e lotes na categoria geral','KITS E LOTES')
  eye(84,'CATEGORIA GERAL')
  headline(158,'KIT BÁSICO',70,P,L,345)
  headline(221,'OU COMPLETO?',69,Y,L,357)
  def shirt():
   c.saveState();c.translate(396,H-102);c.rotate(-7);c.scale(.635,-.635)
   def shape(d,tone):
    p=c.beginPath();parse_path(d,SVG(p));c.setFillColor(col(tone));c.drawPath(p,fill=1,stroke=0)
   shape('M105 0q30 7 60 0l46 15q12 4 21 14l38 44-39 31-23-22q-2 67 5 136-78 14-156 0 7-69 5-136l-23 22L0 73l38-44q9-10 21-14Z',Y)
   shape('M99 2q36 43 72 0l-6-2q-30 7-60 0Z','#BB8317')
   shape('M98 2l7-2c7 30 53 30 60 0l7 2c-8 42-66 42-74 0ZM3 69l39 31 5-5L8 64Zm264 0-39 31-5-5 39-31Z',K)
   shape('M96 3Q68 29 62 82L49 63l7 24-14-16-7 3 21-32q7-14 40-39Zm78 0q28 26 34 79l13-19-7 24 14-16 7 3-21-32q-7-14-40-39ZM62 82q8 52 30 92l-21-25 11 57-18-44Zm146 0q-8 52-30 92l21-25-11 57 18-44Z','#D79415')
   shape('M161 36h12L93 212H81Zm19 0h12l-80 176h-12Z',K)
   c.translate(135,119);c.rotate(-3);c.scale(1,-1);c.translate(0,-H)
   box(-53,-36,106,73,P,3)
   box(-35,-28,70,3,K)
   center(0,14,'2026',50,K)
   for j in range(17):box(-34+j*4,21,1+j%3*.75,7,K)
   for xx in (-45,45):
    for yy in (-28,28):circ(xx,yy,2.6,K)
   c.restoreState()
  shirt()
  miss=offers[0]['Kit não identificado']['denominator']
  lotmiss=offers[1]['Lote não informado']['denominator']
  para(L,249,'Das '+n(general['analisadas'])+' provas, '+n(miss)+' tinham ao menos uma oferta sem identificação do kit e '+n(lotmiss)+' tinham alguma oferta sem indicação do lote.',348,S,13.5,18.2,P)
  kit_labels=[('Básico / simples (rótulo)','Básico ou simples'),('Completo / premium (rótulo)','Completo ou premium'),('Com camiseta explícita','Com camiseta'),('Sem camiseta explícita','Sem camiseta'),('Outro kit identificado','Outro kit'),('Kit não identificado','Kit não identificado')]
  lot_labels=[(name,name) for name in ('1º lote','2º lote','3º lote','Lote único','Lote promocional','Outro lote identificado','Lote não informado')]
  for i,rows in enumerate([kit_labels,lot_labels]):
   tone=[Y,A][i]
   y=[315,493][i]
   label(L,y,['TIPO DE KIT','LOTE'][i],tone,size=10.5)
   label(251,y,'PROVAS',M,'r',9.4)
   label(R,y,'PREÇO MEDIANO',M,'r',9.4)
   line(L,y+9,R,y+9,G)
   assert len(rows)==len(offers[i])
   for j,(source,name) in enumerate(rows):
    rec=offers[i][source]
    pos=y+29+22.4*j
    txt(L,pos,name,S,12.1,P,limit=170)
    txt(251,pos,n(rec['denominator']),S,11.9,M,'r')
    pill(279,pos-9,rec['value']*1.67,10,tone)
    txt(R,pos,money(rec['value']),E,12.2,P,'r')
  rule(680)
  note(702,'Os nomes dos kits vêm das ofertas. Uma prova pode aparecer em vários grupos. Como as amostras mudam de um lote para outro, as diferenças de preço não medem reajustes na mesma prova.')
  foot(c.getPageNumber())
 draw_calendar()



 # 06 | Maratonas. A seleção, os limites e o quadro de medalhas usam o mesmo recorte.
 chapter_title='MARATONAS'
 def render_maratonas():
  meta=raw['meta']['maratonas']
  assert not meta['bloqueadas'] and meta['corte']=='2026-12-16' and meta['elegiveis_podio']==10
  # As chaves completas distinguem as duas provas de Porto Alegre e as duas de São Paulo.
  labels=[
   'Maratona Internacional do Rio de Janeiro 2026 · 07/06',
   'Maratona Internacional de Porto Alegre 2026 · 31/05',
   'SP City Marathon 2026 · 26/07',
   'New Balance 42k Porto Alegre · 12/07',
   'Maratona Internacional de São Paulo 2026 · 12/04',
   'Maratona Internacional de Floripa 2026 · 30/08',
   'Maratona de Curitiba 2026 · 15/11',
   '1ª MARATONA E 17ª MEIA MARATONA INTERNACIONAL DE BELO HORIZONTE · 28/06',
   'Maratona Internacional do Paraná 2026 · 02/05',
   'MARATONA MONUMENTAL DE BRASÍLIA 2026 · 22/11']
  names=['Rio de Janeiro','Internacional de Porto Alegre','SP City Marathon','New Balance 42K Porto Alegre','Internacional de São Paulo','Floripa','Curitiba','Belo Horizonte','Paraná','Monumental de Brasília']
  ids=range(10)
  rio,poa,nb,fl=0,1,3,5
  def rows(key):
   series=src['maratonas_'+key]
   lookup={r['label']:r for r in series}
   assert len(series)==len(lookup)==10 and set(lookup)==set(labels)
   return [lookup[s] for s in labels]
  def order(values,rev=True):return sorted(ids,key=lambda i:values[i],reverse=rev)
  def counts(key,base=None):
   data=rows(key)
   assert all(v['unit']=='participacoes' and v['value']==v['count'] and isinstance(v['count'],int) and v['count']>=0 for v in data)
   if base is not None:assert all(r['denominator']==m and r['count']<=m for r,m in zip(data,base))
   return [v['count'] for v in data]
  bases=counts('concluintes')
  total=sum(bases)
  assert bases==sorted(bases,reverse=True) and total==meta['top10_concluintes']==50743 and total<meta['concluintes']
  assert meta['floripa']['status']=='restaurado' and bases[fl]==meta['floripa']['concluintes']==3592
  def shares(key):
   data=rows(key)
   for v,m in zip(data,bases):
    assert v['unit']=='percentual' and v['denominator']==m and 0<=v['count']<=m and abs(v['value']-100*v['count']/m)<1e-7
   return [v['count'] for v in data]
  women=shares('feminino')
  men=shares('masculino')
  assert all(x+y==m for x,y,m in zip(women,men,bases))
  summary={r['label']:r for r in src['maratonas_destaques']}
  assert summary['Top 10 soma']['count']==total==summary['Mulheres']['denominator']
  assert summary['Mulheres']['count']==sum(women)
  assert meta['floripa']['concluintes_operacionais']-bases[fl]==16
  female=[100*u/v for u,v in zip(women,bases)]
  assert order(female)[0]==fl and order(women)[0]==rio
  cuts=[];rates=[]
  for key in ('sub4','sub3','sub2h30'):
   data=counts(key+'_contagem',bases)
   assert data==shares(key+'_percentual')
   cuts.append(data);rates.append([100*value/m for value,m in zip(data,bases)])
  assert all(a>=b>=z for a,b,z in zip(*cuts))
  totals=list(map(sum,cuts))
  times=[];clocks=[]
  for j,key in enumerate(['tempo_mediano','tempo_medio','tempo_menor','top10','top100','top5pct','top10pct','top50pct']):
   seconds=[];display=[]
   for row,m in zip(rows(key),bases):
    assert row['denominator']==m
    if j<3:assert row['unit']=='duracao_hh_mm_ss'
    else:
     expected=[10,100,math.ceil(.05*m),math.ceil(.1*m),math.ceil(.5*m)][j-3]
     assert row['unit']=='tempo' and row['count']==expected
    clock=row['value'];hh,mm,ss=map(float,clock.split(':'))
    assert 0<=mm<60 and 0<=ss<60 and hh>0
    seconds.append(3600*hh+60*mm+ss)
    display.append(clock.lstrip('0').replace('.',','))
   times.append(seconds);clocks.append(display)
  medals=[[v['value'] for v in rows('medalhas_'+key)] for key in ('ouro','prata','bronze')]
  racescores=[tuple(t) for t in zip(*medals)]
  # As posições partilhadas pulam a seguinte. Nos cortes, conta o volume absoluto.
  winning=[[[] for j in range(3)] for i in ids]
  for index,values in enumerate(times+cuts):
   for i,v in enumerate(values):
    ahead=sum((other<v if index<8 else other>v) for other in values)
    if ahead<3:winning[i][ahead].append(index)
  assert all(tuple(map(len,winning[i]))==racescores[i] for i in ids)
  assert all(order(values,False)[0]==nb for values in times)
  assert order(cuts[0])[0]==rio and order(cuts[1])[:2]==[nb,poa] and order(cuts[2])[:3]==[poa,rio,nb] and order(cuts[1])[2]==rio
  assert all(order(values)[0]==nb for values in rates)
  def race(x,y,i,tone=P,sz=11.7,maxw=179):
   s=names[i]
   return txt(x,y,s,S,min(sz,sz*maxw/width(s,S,sz)),tone)
  def coltitle(x,y,s,align='l',tone=M):
   label(x,y,s,tone,align,8.9,.75)
  def end():foot(c.getPageNumber())
  def paragraph(y,s,w=532):return para(L,y,s,w,S,14.6,20.3,P)
  def header(y):coltitle(L,y,'PROVA')
  def bar(x,y,w,ht,ink):
   if w>0:pill(x,y-ht/2,w,ht,ink)
  # As dez maiores por chegadas
  mark('maratonas','Maratonas | As dez maiores por chegadas')
  texture('mar-start',(14,15,15),[(480,295,330,338,(3,29,31)),(666,702,348,520,(3,36,41)),(660,826,228,246,(26,37,33))],3.5)
  for radius in range(207,505,27):circ(860,526,radius,'#315153',.52)
  top('AS DEZ MAIORES')
  txt(L,135,'06',B,74,Y)
  headline(134,'MARATONAS',73,P,L+82,454)
  rule(166,'#446566')
  headline(269,pct(100*total/meta['concluintes'],1),137,Y,L-3,282)
  headline(223,'DAS CHEGADAS EM',39,P,L+301,239)
  headline(272,'DEZ PROVAS.',53,P,L+301,239)
  # Número de peito da seleção
  c.saveState();c.translate(122,H-350);c.rotate(5);c.translate(0,-H)
  box(-79,-42,164,94,Y,4)
  box(-82,-46,164,93,P,4)
  box(-82,-46,164,23,Y,3)
  box(-82,-29,164,6,Y)
  label(0,-30,'42 KM',K,'c',10,1.2)
  for x in [-72,72]:
   for y in [-35,36]:circ(x,y,2.2,K)
  center(0,19,n(total),51,K)
  line(-80,26,80,26,K,.7,[2,2])
  line(-40,36,40,36,K,9,[2,1,1,1.5,3,1,1,2,2,1])
  c.restoreState()
  para(235,324,'Das '+n(meta['concluintes'])+' chegadas elegíveis em '+n(meta['eventos'])+' provas, '+n(total)+' aconteceram nas dez maiores. Nessas dez, '+pct(100*sum(women)/total,1)+' das chegadas são de mulheres. Floripa lidera em participação feminina.',337,S,14,19.5,P)
  coltitle(L,438,'MARATONA')
  coltitle(238,438,'DATA','c')
  coltitle(466,438,'CHEGADAS','r')
  coltitle(R,438,'MULHERES','r')
  rule(448,'#476063')
  for i in ids:
   y=469+i*22.65
   race(L,y,i,Y if i==rio else P,11.6,169)
   txt(238,y,labels[i][-5:],S,10.7,M,'c')
   bar(277,y-4,132*bases[i]/bases[0],10,Y if i==rio else '#6D9191')
   txt(466,y,n(bases[i]),E,12.3,Y if i==rio else P,'r')
   if i==fl:box(R-48,y-14,52,18,A,2)
   txt(R,y,pct(female[i],1),E,12.3,K if i==fl else P,'r')
  rule(686,'#597274')
  para(L,704,'Seleção parcial até 16/12/2026. Entram chegadas com tempo válido em provas de rua de 42 a 42,2 km aptas ao ranking. Excluímos modalidades especiais e registros de pessoas com deficiência. Uma pessoa pode concluir mais de uma prova.',533,S,10.9,14.5,P)
  end()

  # Três leituras do tempo
  page('mar-tempos','Mediana, média e menor tempo','TEMPOS')
  eye(91,'O MEIO DO PELOTÃO')
  headline(154,'MEDIANA ABAIXO DE 4H',66,Y)
  headline(212,'EM DUAS MARATONAS.',63,P)
  median=times[0];ordered=order(median,False)
  assert [i for i in ordered if median[i]<14400]==[nb,poa]
  paragraph(251,'As duas são de Porto Alegre. A New Balance 42K e a Internacional também registraram os dois menores tempos médios entre as dez.')
  assert order(times[1],False)[:2]==[nb,poa]
  # Eixo em segundos e linha de referência em 4h
  def coordinate(seconds):return 218+130*(seconds-13500)/2400
  coltitle(L,328,'PROVA')
  coltitle(414,328,'MEDIANA','r',Y)
  coltitle(481,328,'MÉDIA','r')
  coltitle(R,328,'MENOR TEMPO','r')
  for moment,caption in [(13500,'3h45'),(14400,'4h'),(15900,'4h25')]:
   x=coordinate(moment)
   txt(x,328,caption,E,9.5,Y if moment==14400 else M,'c')
   line(x,343,x,628,'#AE8733' if moment==14400 else G,.8,[2,2])
  for j,i in enumerate(ordered):
   y=363+28.2*j
   race(L,y,i,Y if j<2 else P,11.9,170)
   line(218,y-4,348,y-4,'#444444',.6)
   circ(coordinate(median[i]),y-4,4.85,Y if j<2 else A)
   for k,x in enumerate([414,481,R]):
    txt(x,y,clocks[k][i],E if not k else S,12.3 if not k else 11.7,Y if j<2 and not k else P,'r')
  rule(640)
  para(L,666,'A mediana divide o pelotão ao meio. A média considera todos os tempos, inclusive os extremos. O menor tempo é o de uma única chegada.',537,S,12.7,18,P)
  note(711,'O perfil do pelotão influencia os resultados. Em Floripa, a revisão da RaceTag reúne '+n(bases[fl])+' tempos líquidos das categorias geral e elite, 16 a menos que na base operacional.')
  end()

  # O tamanho da prova muda a comparação
  mark('mar-sub4','Sub-4h | Quantidade e proporção')
  texture('mar-four',(16,15,15),[(39,204,220,195,(36,19,0)),(540,210,190,201,(2,29,30))],2.2)
  top('SUB-4H')
  eye(91,'ABAIXO DE QUATRO HORAS')
  headline(157,'RIO EM VOLUME.',71,Y)
  headline(220,'PORTO ALEGRE EM PROPORÇÃO.',56,A)
  paragraph(259,'Nas dez provas, '+n(totals[0])+' chegadas ficaram abaixo de 4h, ou '+pct(100*totals[0]/total,1)+' do total. O Rio lidera com '+n(cuts[0][rio])+' chegadas. Na New Balance 42K, '+pct(rates[0][nb],1)+' do pelotão terminou antes das quatro horas.')
  coltitle(L,357,'PROVA')
  coltitle(240,357,'CHEGADAS SUB-4H',tone=Y)
  coltitle(422,357,'PARCELA DA PROVA',tone=A)
  rule(371)
  for j,i in enumerate(order(cuts[0])):
   y=397+27.8*j
   race(L,y,i)
   bar(240,y-4,101*cuts[0][i]/max(cuts[0]),12,Y if i==rio else '#AC8330')
   txt(389,y,n(cuts[0][i]),E,12.5,Y if i==rio else P,'r')
   bar(422,y-4,97*rates[0][i]/max(rates[0]),12,A if i==nb else '#548588')
   txt(R,y,pct(rates[0][i],1),E,12.5,A if i==nb else P,'r')
  rule(673)
  note(698,'Cada coluna tem escala própria. O sub-4h exige tempo inferior a quatro horas. Em Distâncias e ritmo, o recorte dos 42 km abrange mais provas e inclui as quatro horas exatas.')
  end()

  # Sub-3h | O duelo entre as provas gaúchas
  page('mar-sub3','Sub-3h | As duas provas de Porto Alegre','SUB-3H')
  eye(85,'PORTO ALEGRE EM DOSE DUPLA')
  headline(160,'SÓ QUATRO CHEGADAS',64,P)
  headline(220,'DE DIFERENÇA.',68,Y)
  assert cuts[1][nb]-cuts[1][poa]==4
  paragraph(261,'As duas provas somam '+n(cuts[1][nb]+cuts[1][poa])+' das '+n(totals[1])+' chegadas abaixo de três horas. Isso equivale a '+pct(100*(cuts[1][nb]+cuts[1][poa])/totals[1],1)+' do sub-3h nas dez maiores maratonas.')
  for i,x,cc in [(nb,169,Y),(poa,443,A)]:
   center(x,394,n(cuts[1][i]),115,cc)
   txt(x,424,names[i],E,13.7,P,'c')
   txt(x,447,pct(rates[1][i],2)+' de '+n(bases[i])+' chegadas',S,12.9,cc,'c')
  line(306,311,306,449,G)
  rule(472)
  coltitle(L,497,'NAS OUTRAS OITO PROVAS')
  coltitle(480,497,'SUB-3H','r')
  coltitle(R,497,'% DA PROVA','r')
  for j,i in enumerate(order(cuts[1])[2:]):
   y=524+22*j
   race(L,y,i)
   bar(237,y-4,170*cuts[1][i]/cuts[1][rio],10,'#8D8D8C')
   txt(480,y,n(cuts[1][i]),E,12.7,P,'r')
   txt(R,y,pct(rates[1][i],2),S,12.4,M,'r')
  rule(699)
  note(722,'O sub-3h representa '+pct(100*totals[1]/total,2)+' das '+n(total)+' chegadas nas dez provas. Três horas exatas ficam de fora.')
  end()

  # Um ponto por chegada abaixo de duas horas e meia
  mark('mar-sub230','Sub-2h30 | Uma chegada por ponto')
  box(0,0,W,H,K)
  picture('../RoadRunners/maratonadefloripa/assets/images/mif06.jpg',296,-17,316,444,.52,.52)
  side_fade(295,0,140,430,K)
  fade(0,107,K,.93,True);fade(253,176,K)
  top('SUB-2H30')
  eye(94,'MENOS DE DUAS HORAS E MEIA')
  headline(212,n(totals[2]),150,Y,L-3,258)
  headline(274,'CHEGADAS.',70,P,L,261)
  para(L,316,'Só '+pct(100*totals[2]/total,2)+' das '+n(total)+' chegadas ficaram abaixo de 2h30. A Internacional de Porto Alegre teve uma a mais que o Rio.',303,S,14.6,20.2,P)
  label(R,387,'ARQUIVO DA MARATONA DE FLORIPA',P,'r',8.1,.9)
  assert totals[2]==123 and cuts[2][poa]==cuts[2][rio]+1
  coltitle(L,414,'PROVA')
  coltitle(249,414,'CADA PONTO VALE UMA CHEGADA')
  coltitle(480,414,'TOTAL','r')
  coltitle(R,414,'% DA PROVA','r')
  rule(425)
  for j,i in enumerate(order(cuts[2])):
   y=449+24*j
   race(L,y,i,P,11.7,186)
   for k in range(cuts[2][i]):
    circ(249+k*7.1+int(k/5)*3,y-4.5,2.94,Y if i==poa else A if i==nb else '#CCCCCA')
   txt(480,y,n(cuts[2][i]),E,12.9,Y if i==poa else P,'r')
   txt(R,y,pct(rates[2][i],2),E,12.6,A if i==nb else P,'r')
  rule(682)
  note(704,'A New Balance 42K teve a maior proporção de sub-2h30. Os grupos se sobrepõem. Quem termina abaixo de 2h30 também conta no sub-3h e no sub-4h.')
  end()

  # Tempos médios de cinco grupos
  mark('mar-grupos','Dos dez primeiros à metade mais rápida')
  texture('mar-groups',(14,15,16),[(566,159,265,236,(0,31,32))],2)
  top('MÉDIAS POR GRUPO')
  eye(90,'DA PONTA À METADE DO PELOTÃO')
  headline(161,'DOIS SEGUNDOS.',75,Y)
  assert times[4][poa]-times[4][nb]==2 and order(times[4],False)[1]==poa
  paragraph(205,'É o que separa as duas provas de Porto Alegre na média dos 100 primeiros. A New Balance 42K tem a menor média nos cinco grupos.')
  for x,i,tone in [(L,nb,Y),(320,poa,A)]:
   headline(317,clocks[4][i],77,tone,x,242)
   txt(x,347,names[i],E,13.2,P)
  line(299,262,299,351,G,1)
  rule(376)
  header(400)
  for j,caption in enumerate(['Top 10','Top 100','Top 5%','Top 10%','Top 50%']):
   txt(276+66.3*j,400,caption,E,11.3,Y if j==1 else M,'c')
  for j,i in enumerate(order(times[4],False)):
   y=429+24.2*j
   if i in (nb,poa):
    box(L-5,y-16,550,21,'#392D15' if i==nb else '#163234',3)
   tone=Y if i==nb else A if i==poa else P
   race(L,y,i,tone,11.5,192)
   for k in range(5):
    txt(276+66.3*k,y,clocks[3+k][i],E if i in (nb,poa) else S,11.8,tone,'c')
  rule(669)
  note(692,'Cada coluna mostra o tempo médio dos mais rápidos na prova. As duas primeiras têm 10 e 100 chegadas. Nas demais, aplicamos a porcentagem ao total da prova e arredondamos o tamanho do grupo para cima.')
  end()

  # Pódio parcial das dez provas. Cada medalha representa um dos onze indicadores.
  mark('mar-podio','Pódio parcial | Os onze indicadores')
  texture('mar-gold',(15,14,12),[(528,206,218,191,(51,31,1)),(31,716,216,181,(14,8,0))],2.7)
  top('PÓDIO PARCIAL')
  eye(91,'AS MEDALHAS DO ESTUDO')
  headline(159,'NOVE OUROS',77,Y,L,348)
  headline(219,'EM ONZE DISPUTAS.',61,P,L,368)
  assert racescores[nb]==(9,0,2) and winning[nb][0]==list(range(8))+[9]
  # Medalha e fitas
  cx=489;cy=194
  for offset in (-1,1):
   path([(cx+offset*5,cy-43),(cx+offset*36,cy-118),(cx+offset*74,cy-118),(cx+offset*38,cy-31)],Y if offset==1 else '#AD7E16')
   for dx in (44,49):line(cx+offset*dx,cy-118,cx+offset*(dx-34),cy-38,'#4F390C',2.6)
  circ(cx,cy,64,'#9D650E');circ(cx,cy-4,63,Y)
  circ(cx,cy-4,53,'#684917',1.4)
  center(cx,cy+18,'1º',72,K)
  para(L,267,'A New Balance 42K Porto Alegre venceu nos oito indicadores de tempo e no número de chegadas abaixo de três horas.',355,S,14.2,19.8,P)
  metal=[Y,'#E0E1E2','#DC956A']
  header(380)
  def medal_x(index):return 222+index*17.75+(7 if index>=3 else 0)+(7 if index>=8 else 0)
  for index,title in [(1,'TEMPOS'),(5,'GRUPOS'),(9,'SUB')]:
   label(medal_x(index),358,title,M,'c',8.6,.7)
  for index in range(11):txt(medal_x(index),380,f'{index+1:02d}',E,9.2,P,'c')
  for j,k in enumerate(['OURO','PRATA','BRONZE']):
   label(458+j*48,380,k,metal[j],'c',8.5,.5)
  rule(392)
  leaders=[i for i in order(racescores) if sum(racescores[i])]
  assert leaders==[nb,poa,rio,fl] and winning[poa][0]==[10] and winning[rio][0]==[8]
  for rank,i in enumerate(leaders):
   y=419+31*rank
   race(L,y,i,P,12,169)
   for index in range(11):circ(medal_x(index),y-4,5.3,'#39342F',.62)
   for j,m in enumerate(racescores[i]):
    for index in winning[i][j]:
     circ(medal_x(index),y-4,5.73,metal[j])
    txt(458+j*48,y+4,n(m),B,23.5,metal[j] if m else '#898989','c')
  rule(532)
  for j,(code,meaning) in enumerate([
   ('01 a 03','Menor mediana, menor média e menor tempo individual.'),
   ('04 a 08','Menor média dos primeiros 10, 100, 5%, 10% e 50%, nessa ordem.'),
   ('09 a 11','Mais chegadas no sub-4h, no sub-3h e no sub-2h30, respectivamente.')]):
   y=559+24*j
   txt(L,y,code,E,12.4,Y)
   txt(107,y,meaning,S,12.35,P)
  rule(628)
  para(L,655,'O Rio venceu no sub-4h. A Internacional de Porto Alegre levou o ouro no sub-2h30. Floripa completou o quadro com cinco bronzes.',534,S,12.8,17.8,P)
  note(704,'As outras seis maratonas ficaram fora do pódio. Os 11 indicadores têm o mesmo peso. Percentuais não pontuam. Em caso de empate, as provas dividem a posição e pulam a seguinte.')
  end()
 render_maratonas()



 # 07 | Conferências do estudo, até 16/12/2026.
 chapter_title='FONTES E REVISÃO'
 facts=raw['meta']
 assert facts['ultima_data_evento']=='2026-12-13' and facts['corte']=='2026-12-16'
 collected={}
 for ano in [2025,2026]:
  for mode in ['Todas as modalidades','Rua/trail']:
   slug=f'{ano} · até 16/12 · '+mode
   coverage=by_name('coleta_cobertura_cadastral')[slug]
   volumes=[by_name('coleta_eventos_'+metric)[slug]['count'] for metric in ('cadastrados','coletados','concluintes')]
   check_part(coverage,volumes[0])
   assert coverage['count']==volumes[1] and volumes[2]<=volumes[1]<=volumes[0]
   collected[ano,mode]=(volumes,coverage)
 all_modes='Todas as modalidades'
 now,share_now=collected[2026,all_modes]
 past,share_past=collected[2025,all_modes]
 assert now==[12421,7969,7922] and past==[9061,4987,4985]
 assert now[0]==raw['totais_atuais']['eventos']
 mapped=by_name('mapeamento_real')['Provas mapeadas']
 map_groups=[by_name('mapeamento_real')[lab] for lab in ['Com resultado coletado','Sem coleta, com link','Sem coleta/link, situação conhecida','Sem resultado, link ou situação conhecida']]
 for v in map_groups+[mapped]:check_part(v,mapped['denominator'])
 assert combined(map_groups)['count']==mapped['denominator']
 assert combined(map_groups[:3])['count']==mapped['count'] and map_groups[0]['count']==now[1]
 flags=facts['maratonas_revisao']
 problems=ranked(src['maratonas_revisao_situacoes'])
 review_count=flags['total']
 assert review_count==sum(v['count'] for v in problems)==len(flags['casos'])==20
 for reason in problems:
  assert sum(1 for case in flags['casos'] if case['situacao']==reason['label'])==reason['count']
 assert flags['com_historico']==14 and flags['sem_historico']==6
 assert flags['data_evidencias']=='2026-10-06'
 floripa=facts['maratonas']['floripa']
 topics={v['id']:v for v in facts['edicao_trabalho']['temas']}
 assert len(topics)==8 and sum(v['status']=='Em revisão' for v in topics.values())==5

 mark('fontes','Fontes e revisão | Como contamos')
 texture('rastro',(15,15,16),[(625,552,360,509,(52,26,5)),(640,729,276,270,(80,49,5))],3.1)
 for rad in range(202,532,29):circ(840,508,rad,'#584023',.53)
 top('MÉTODO')
 txt(L,135,'07',B,74,Y)
 headline(134,'FONTES E REVISÃO',73,P,L+77,462)
 rule(166,'#86673E')
 headline(268,n(national),117,Y,L-1,493)
 headline(323,'CHEGADAS. COMO CONTAMOS?',55,P,L,538)
 para(L,363,'Quem completa três provas soma três chegadas. Contamos resultados homologados com conclusão confirmada e excluímos registros duplicados já identificados.',521,S,14.4,20.3,P)
 editorial_svg(378,414,174,True)
 labels_method=['provas cadastradas','com resultado coletado','com pelo menos uma chegada válida']
 for i,(v,desc) in enumerate(zip(now,labels_method)):
  y=481+73*i
  if i<2:line(L+11,y+5,L+11,y+59,'#92754A',1.7)
  circ(L+11,y-9,10,Y if i==2 else P)
  center(L+11,y-4.1,str(i+1),14,K)
  txt(L+38,y,n(v),B,47,Y if i==2 else P)
  txt(L+38,y+20,desc,S,13.4,P)
 rule(673,'#7D5B36')
 para(L,699,'A data de encerramento da prova define o período. O corte vai de 1º de janeiro a 16 de dezembro de 2026. A última prova com chegadas nesta base terminou em 13 de dezembro.',535,S,11.7,16.4,P)
 foot(c.getPageNumber())

 page('fontes-mapa','O que é uma prova mapeada?','MAPEAMENTO')
 eye(84,'COBERTURA DO CALENDÁRIO')
 headline(157,'O QUE É UMA PROVA',64,P)
 headline(218,'MAPEADA?',71,Y)
 para(L,259,'Das '+n(mapped['count'])+' provas mapeadas, '+n(mapped['count']-now[1])+' têm link para resultados ou situação conhecida, mesmo sem coleta.',536,S,14.7,20.6,P)
 shades=[Y,A,C,'#656565']
 start_angle=90
 for v,shade in zip(map_groups,shades):
  span=3.6*share(v)
  arc(165,456,106,start_angle,-span,shade,29)
  start_angle-=span
 center(165,462,pc(mapped,2),48,P)
 label(165,486,'MAPEADAS',Y,'c',10)
 for j,(v,body,shade) in enumerate(zip(map_groups,['Com resultado coletado','Com link e sem coleta','Só com situação conhecida','Sem informação suficiente'],shades)):
  yy=351+j*67
  circ(322,yy-3,5.3,shade)
  txt(337,yy,body,E,12.8,P)
  txt(337,yy+30,n(v['count']),B,30,P)
  txt(R,yy+29,pc(v,2),E,14.5,M,'r')
  if j<3:line(316,yy+44,R,yy+44,G)
 rule(607)
 txt(L,639,'Por que o total é diferente do cadastro?',E,16.3,P)
 para(L,669,'O mapeamento considera as '+n(mapped['denominator'])+' provas com UF reconhecida. Cinco das '+n(now[0])+' cadastradas ficam de fora. Uma prova cancelada, por exemplo, pode estar mapeada mesmo sem resultados.',533,S,13.4,18.6,P)
 foot(c.getPageNumber())

 page('fontes-coleta','O alcance da coleta em 2025 e 2026','COLETA')
 eye(87,'DOIS ANOS, O MESMO PERÍODO')
 headline(153,'A COBERTURA SUBIU',66,P)
 headline(218,f(share(share_now)-share(share_past))+' PONTOS PERCENTUAIS.',62,A)
 para(L,262,'Até 16 de dezembro, a parcela de provas com algum resultado coletado passou de '+pc(share_past,2)+' em 2025 para '+pc(share_now,2)+' em 2026.',537,S,14.9,20.8,P)
 for i,v in enumerate([share_past,share_now]):
  y=327+i*49
  txt(L,y+9,str(2025+i),B,27,P)
  pill(106,y-11,374,22,'#353536')
  pill(106,y-11,374*share(v)/100,22,P if not i else A)
  txt(R,y+9,pc(v,2),B,28,P if not i else A,'r')
 rule(422)
 for xx,lab in [(L,'MODALIDADE'),(254,'ANO'),(350,'CADASTRO'),(446,'COLETA'),(R,'COM CHEGADAS')]:
  label(xx,452,lab,M,'l' if xx==L else 'r',8.6,.76)
 for j,mode in enumerate([all_modes,'Rua/trail']):
  for i,year in enumerate([2025,2026]):
   y=482+70*j+29*i
   tone=A if i else P
   if i==0:txt(L,y+14,'Todas' if j==0 else 'Rua e trail',E,13.9,P)
   txt(254,y,str(year),S,12.6,tone,'r')
   for x,count in zip([350,446,R],collected[year,mode][0]):txt(x,y,n(count),E,13.6,tone,'r')
  if not j:rule(531)
 rule(607)
 txt(L,638,'Uma coleta pode ser parcial.',E,17.2,P)
 para(L,669,'Em '+n(now[1]-now[2])+' provas de 2026, a coleta não trouxe nenhuma chegada que atendesse aos critérios. Os percentuais medem a cobertura do calendário da Road Runners. O total de provas disputadas no país pode ser maior.',538,S,13.3,18.3,P)
 foot(c.getPageNumber())

 page('fontes-42','Revisão dos percursos de 42 km','REVISÃO DOS 42 KM')
 eye(90,'RESULTADOS E CADASTROS')
 headline(157,'20 PROVAS COM',72,Y)
 headline(219,'PERCURSO A CONFERIR.',63,P)
 para(L,264,'Os resultados indicam percursos de 42 a 42,2 km, mas o cadastro dessas provas não traz uma distância de rua correspondente.',534,S,14.5,20.6,P)
 txt(L,327,'Situação em 17 de dezembro',E,15.6,P)
 txt(R,327,'Cada ponto representa uma prova',S,11.9,M,'r')
 rule(343)
 for i,problem in enumerate(problems):
  yy=373+i*33.5
  txt(L,yy,problem['label'],S,13.2,P)
  for j in range(problem['count']):circ(366+j*27,yy-4,8,Y if i==0 else A)
  txt(R,yy+3,str(problem['count']),B,23,P,'r')
 para(L,550,'Seis provas aguardam a primeira análise. Nas outras 14, precisamos rever as evidências de 6 de outubro. Mesmo com a distância confirmada, é preciso conferir terreno, modalidade e participação individual.',539,S,13.1,18.3,P)
 rule(613)
 txt(L,645,'Floripa tem duas contagens',E,16.5,A)
 diff_fl=floripa['concluintes_operacionais']-floripa['concluintes']
 assert diff_fl==16
 para(L,673,'O capítulo de Maratonas usa os '+n(floripa['concluintes'])+' resultados oficiais da RaceTag, nas categorias geral e elite. A base operacional registra '+n(floripa['concluintes_operacionais'])+'. A equipe ainda precisa conciliar essa diferença de '+n(diff_fl)+' chegadas.',533,S,13.1,18.3,P)
 foot(c.getPageNumber())

 page('fontes-revisao','Itens para a revisão da equipe','PRÓXIMAS ETAPAS')
 eye(89,'ANTES DO FECHAMENTO')
 headline(155,'O QUE FALTA',70,P)
 headline(217,'CONFERIR?',71,A)
 para(L,254,'Cinco temas estão em revisão. Selecione uma linha para consultar os dados do capítulo correspondente.',528,S,14.2,20.2,P)
 pending=[
  ('idade_anual','Idades','Manter as chegadas sem faixa etária no total e conferir as categorias que ainda geram dúvida.','classificacao',12),
  ('inscricoes','Inscrições','Separar descontos, preços gerais e taxas. Conferir as opções de kits e lotes de cada prova.','cal-precos',33),
  ('cna','Corrida no Ar','Rever os critérios de modalidade, participação de pessoas com deficiência e inclusão no ranking.','ritmo-faixas',22),
  ('ritmo42','Tempos de 42 km','Verificar distâncias incorretas, revezamentos e provas de mountain bike registradas como corrida de rua.','ritmo-longas',20),
  ('maratonas','Maratonas','Resolver ou justificar os 20 casos e recalcular a lista das dez maiores provas.','fontes-42',45)]
 for j,(id_,lab,copy,dest,num) in enumerate(pending):
  assert topics[id_]['status']=='Em revisão'
  yy=296+64*j
  rule(yy)
  txt(L,yy+35,lab,E,13.5,Y)
  para(172,yy+25,copy,328,S,12,16.5,P)
  label(R,yy+34,'PÁG. '+str(num),A,'r',9.4,.6)
  c.linkRect('Rever '+lab,dest,(L,H-yy-62,R,H-yy-2),relative=0,thickness=0)
 rule(616)
 txt(L,647,'O ano ainda está em curso',E,16.5,P)
 para(L,676,'O fechamento exige atualizar os dois anos até 31 de dezembro e conferir os resultados prova a prova. A diferença de Floripa segue em acompanhamento. Outros estudos temáticos seguem como sugestões.',535,S,13.1,18.5,P)
 foot(c.getPageNumber())

 # Guia das fontes. Cada linha leva ao capítulo correspondente no leitor do Business.
 page('fontes-guia','Guia das fontes e créditos','REFERÊNCIAS')
 eye(89,'GUIA PARA A EQUIPE')
 headline(153,'DE ONDE VÊM',65,P)
 headline(223,'OS NÚMEROS?',65,Y)
 para(L,262,'Este PDF usa a versão 733 do estudo anual da Road Runners. Selecione uma linha para abrir a seção no Business. O acesso é restrito e os dados na web podem mudar.',534,S,14.3,20.5,P)
 guide=[
  ('Panorama','Chegadas, meses e pares de edições','panorama',[671,728,729]),
  ('Quem corre','Idades e gerações','idades',[670,674,725]),
  ('Road Runners','Perfis e atividades','perfil',[523,436]),
  ('Distâncias e ritmo','Percursos, tempos e Corrida no Ar','distancias',[671,674,675]),
  ('Geografia','Regiões, UFs, municípios e capitais','geografia',[671,720,721]),
  ('Calendário','Meses e porte das provas','calendario',[728,732]),
  ('Inscrições','Ofertas, kits e lotes','inscricoes-geral',[682,683]),
  ('Maratonas','Chegadas e tempos por prova','maratonas',[676]),
  ('Fontes e revisão','Coleta, mapeamento e 42 km','fontes',[730,731,681,687])]
 available={int(v['provenance'].split('congelamento ')[1].split()[0]) for series in src.values() for v in series[:1] if 'congelamento ' in (v.get('provenance') or '')}
 label(L,339,'SEÇÃO NA WEB',M,size=8.8)
 label(188,339,'DADOS',M,size=8.8)
 label(R,339,'EXECUÇÕES',M,'r',8.8)
 for i,(chapter,subject,slug,runs) in enumerate(guide):
  assert set(runs)<=available
  y=352+i*31.5
  rule(y)
  line(L,y+20,L+7,y+13,A,1.1)
  path([(L+1,y+13),(L+7,y+13),(L+7,y+19)],A,1)
  txt(L+16,y+20,chapter,E,12.1,A,limit=132)
  txt(188,y+20,subject,S,11.45,P,limit=230)
  txt(R,y+20,' · '.join(str(run) for run in runs),S,11.6,P,'r',limit=144)
  c.linkURL('https://business.roadrunners.run/estudo/anual/?ano=2026#'+slug,(L,H-y-30,R,H-y-1),relative=0,thickness=0)
 rule(636)
 para(L,661,'Os códigos identificam as consultas salvas no caderno do estudo. Para Floripa, os tempos vêm da RaceTag, com resultados das categorias geral e elite na execução 210.',536,S,11.9,16,P)
 note(703,'Mapa do IBGE de 2022, adaptado pela Road Runners sob licença CC BY 4.0. Imagens dos acervos da Road Runners e da Maratona Internacional de Floripa. Créditos a confirmar antes da divulgação.')
 foot(c.getPageNumber())

 mark('discussao','Para discussão | Qual crescimento estamos medindo?')
 texture('fim',(12,14,14),[(593,128,410,260,(0,36,38)),(628,804,343,350,(58,28,2))],3.15)
 for rad in range(210,570,28):circ(877,195,rad,'#214244',.5)
 top('PARA DISCUSSÃO')
 eye(94,'A LEITURA DOS NÚMEROS')
 headline(159,'QUANTO A CORRIDA',67,P)
 headline(221,'CRESCEU?',74,Y)
 para(L,260,'Comparamos 2025 e 2026 de 1º de janeiro a 16 de dezembro. O que muda em cada cálculo é o conjunto de provas.',531,S,14.6,20.3,P)
 for j,(diff,tone,main,caption) in enumerate([
  (tot['variacao_percentual'],Y,'Todas as chegadas registradas','O calendário e a coleta também cresceram.'),
  (both['variacao_pct'],A,n(both['pares'])+' pares de edições','Comparamos as mesmas provas nos dois anos.'),
  (same['variacao_pct'],P,n(same['pares'])+' pares com os mesmos percursos','Aqui, a oferta de distâncias também se manteve.')]):
  yy=309+91*j
  rule(yy,'#555556')
  headline(yy+63,'+'+pct(diff),60,tone,L,179)
  txt(235,yy+37,main,E,14.6,P,limit=340)
  para(235,yy+61,caption,340,S,12.6,16.5,M)
 rule(582)
 txt(L,613,'Qual comparação deve abrir a edição final?',E,18.2,Y)
 para(L,642,'O aumento de '+pct(tot['variacao_percentual'])+' descreve o volume de chegadas que conseguimos observar. Para avaliar as mesmas provas, a referência é '+pct(both['variacao_pct'])+'. Os três recortes contam chegadas. Uma pessoa pode cruzar a linha mais de uma vez.',535,S,13.4,18.4,P)
 note(726,'Road Runners   /   Estudo anual   /   Dados até 16/12/2026, consolidados em 17/12   /   Versão interna 733')
 foot(c.getPageNumber())

c.save()


with args.destino.open('xb') as out:
    out.write((T/'previa.pdf').read_bytes())
tmp.cleanup()





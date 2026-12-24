"""O Brasil que Corre Provas 2026. Ver LEIA-ME.md. Executar na raiz do Business."""
from itertools import accumulate
from pathlib import Path
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab import rl_config
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.ttLib import TTFont as FT
from PIL import Image
import json,math,numpy as np,tempfile,sys,re

F=Path(__file__).resolve().parent
D=Path('_codex/staging/bqc-pdf96-20261220')
if len(sys.argv)!=2:raise SystemExit('Use gerar.py destino.pdf')
out=Path(sys.argv[1])
out.parent.mkdir(exist_ok=True,parents=True)
Path('tmp/pdfs').mkdir(exist_ok=True,parents=True)
items=json.loads((D/'panorama.json').read_text())
for f in ['pessoas','territorios','mercado']:
    items.extend(json.loads((D/(f+'.json')).read_text()))
assert [i['p'] for i in items]==list(range(7,96))
chapters=[(1,'Guia e resumo executivo'),(7,'Panorama'),(19,'Quem corre'),(29,'Participação feminina'),(35,'Distâncias e ritmo'),(45,'Meias maratonas'),(51,'Geografia'),(63,'Calendário e concorrência'),(71,'Porte e organização'),(79,'Inscrições'),(85,'Maratonas'),(91,'Fontes e revisão')]
ref=Path('_codex/docs/2026-12-19_mapa_editorial_anual.md').read_text()
refs={int(i):url for i,url in re.findall(r'^\| (\d+) \| \[[^\]]+\]\((https[^)]+)\)',ref,re.M)}
assert len(refs)==119
rl_config.useA85=0
tmp=tempfile.TemporaryDirectory(prefix='piloto-foto-',dir='tmp/pdfs')
T=Path(tmp.name)
dest=out
for family,weight in [('body',500),('body',650),('body',800),('display',800)]:
    font=FT('assets/fonts/runpro-public/'+family+'.woff2')
    if 'fvar' in font:font=instantiateVariableFont(font,{'wght':weight})
    font.flavor=None
    font.save(T/(family+str(weight)+'.ttf'))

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

c=Canvas(str(dest),pagesize=(W,H),initialFontName=U,pageCompression=1,lang='pt-BR',pdfVersion=(1,6))
publico='Resumo' in out.stem
c.setTitle('O Brasil que Corre Provas 2026 | '+('Resumo gratuito' if publico else 'Piloto editorial com fotos')+' · Edição 800')
c.setAuthor('Road Runners')
c.setSubject('Prévia editorial com corte em 16/12/2026. Edição 800, pacote 11.')
c.setCreator('Road Runners | Estudos')
c.setViewerPreference('DisplayDocTitle','true')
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
capturing=False
act=None
pages=[]
def txt(x,y,s,font=U,size=14,color=P,align='l',ls=0,limit=None):
 if capturing:act['texts'].append(s)
 w=width(s,font,size,ls)
 if limit is not None and w>limit+.1:print('overflow',c.getPageNumber(),round(w,1),limit,s)
 if align=='r':x-=w
 if align=='c':x-=w/2
 c.saveState();c.setFillColor(col(color))
 t=c.beginText(x,H-y);t.setFont(font,size);t.setCharSpace(ls);t.textOut(s);c.drawText(t)
 c.restoreState();return x+w

def picture(name,x,y,w,h,dx=.5,dy=.5):
 im=Image.open(name);iw,ih=im.size
 scale=max(w/iw,h/ih);pw,ph=iw*scale,ih*scale
 c.saveState();p=c.beginPath();p.rect(x,H-y-h,w,h);c.clipPath(p,stroke=0)
 c.drawImage(name if im.format=='JPEG' else ImageReader(im),x+(w-pw)*dx,H-y-ph+(ph-h)*dy,pw,ph,mask='auto');c.restoreState()
def fade(y,h,color=K,end=1,up=False):
 # Máscara de transição independente da fotografia.
 pixels=np.empty((round(h*3),8,4),np.uint8)
 pixels[:,:,:3]=np.array(col(color).rgb())*255
 t=np.linspace(0,1,len(pixels))
 if up:t=1-t
 pixels[:,:,3]=np.rint((end*(3*t*t-2*t**3))*255)[:,None]
 c.drawImage(ImageReader(Image.fromarray(pixels)),0,H-y-h,W,h,mask='auto')

def logo(x,y,w=104):
 c.drawImage('estudos/leitor/assets/road-runners.png',x,H-y-w*74/390,w,w*74/390,mask='auto')
def stripes(x,y,h,color=Y,w=3.2,gap=2.6):
 slope=h*.17
 for i in range(2):
  t=x+i*(w+gap)
  path([(t,y),(t+slope,y-h),(t+slope+w,y-h),(t+w,y)],color)

def label(x,y,s,color=None,align='l',size=9,ls=.95):
    return txt(x,y,s,E,size,color or M,align,ls)
def fit(x,y,s,maxw,f=E,z=14,ink=None,align='l',ls=0):
    s=str(s)
    z=min(z,(maxw-ls*(len(s)-1))/max(width(s,f,1),.1))
    if z<8.35:print('small',pn,round(z,2),s)
    return txt(x,y,s,f,z,ink or P,align,ls)
def wrap(s,font,size,limit):
    lines=[]
    for word in str(s).split():
        if lines and width(lines[-1]+' '+word,font,size)<=limit:lines[-1]+=' '+word
        else:lines.append(word)
    if len(lines)>1 and len(lines[-1])<8:
        parts=lines[-2].split()
        if len(parts)>1 and width(parts[-1]+' '+lines[-1],font,size)<=limit:
            lines[-1]=parts.pop()+' '+lines[-1];lines[-2]=' '.join(parts)
    return lines
def block(x,y,s,w,h,f=U,z=14,ink=None,lh=1.35,center=False,align='l'):
    global capturing
    old=capturing
    if old:act['texts'].append(s)
    capturing=False
    while True:
        lines=wrap(s,f,z,w)
        used=z*(1+(len(lines)-1)*lh)
        if (used<=h and all(width(l,f,z)<=w for l in lines)) or z<7:break
        z-=.2
    if z<8.8:print('block small',pn,round(z,2),s)
    y+=(h-used)/2 if center else 0
    # Referências editoriais clicáveis, inclusive quando a linha quebra antes do número.
    refs_=[(m.start(),m.end(),int(m[1])) for m in re.finditer(r'\b(?:páginas?|p\.) (\d{1,2})\b',' '.join(lines),re.I)]
    pos=0
    for j,l in enumerate(lines):
        ty=y+.79*z+j*z*lh
        txt(x,ty,l,f,z,ink or P,align)
        if align=='l':
            for a,b,to in refs_:
                if a<pos+len(l) and b>pos:
                    left=x+width(l[:max(a-pos,0)],f,z)
                    right=x+width(l[:b-pos],f,z)
                    line(left,ty+1.95,right,ty+1.95,A,.68)
                    link(left,ty-z,right-left,z+3,to)
        pos+=len(l)+1
    capturing=old
    return y+used
def link(x,y,w,h,page):
    c.linkAbsolute('Página '+str(page),'p'+str(page),Rect=(x,H-y-h,x+w,H-y),thickness=0)
def target(x,y,w,h,id):
    assert 1<=id<=117
    c.linkURL(refs[id],(x,H-y-h,x+w,H-y),relative=0,thickness=0)
def arrow(x,y,color,sz=5):
    line(x-13,y,x,y,color,1.15);line(x-sz,y-sz,x,y,color,1.15);line(x-sz,y+sz,x,y,color,1.15)
def rule(y,color=None):line(L,y,R,y,color or G)
def asset(idx,band,h,focus):
    if idx==5:
        picture(str(D/'dupla.png'),0,0,W,h,.5,.435)
        fade(0,54,'#000000',.68,True)
        fade(h-51,52,K)
        return
    image=D/('fotos'+str(idx)+'.png')
    iw,ih=Image.open(image).size
    bounds=[(0,.33333),(.33333,.66667),(.66667,1)][band]
    if idx==4:bounds=[(0,.350),(.354,.668),(.674,1)][band]
    top,bottom=bounds
    sh=ih*(bottom-top)-6
    scale=max(W/iw,h/sh);dw=iw*scale;dh=ih*scale
    x=max(W-dw,min(0,W*.61-dw*focus))
    c.saveState();path=c.beginPath();path.rect(0,H-h,W,h);c.clipPath(path,stroke=0,fill=0)
    c.drawImage(str(image),x,H-dh+(top*ih+3)*scale+(sh*scale-h)*(.86 if pn==63 else .46),dw,dh,mask='auto')
    c.restoreState()
    fade(0,min(85,h*.4),'#000000',.84,True)
    fade(h-47,48,'#111111')

DARK='#111111';CREAM='#f4f0e6';DEEP='#073b3f'; TEAL='#00656c'
def begin(i,title,bg,ink,code,photo=None):
 global pn,fcolor
 pn=i;fcolor=ink
 c.bookmarkPage('p'+str(i));c.addOutlineEntry(title,'p'+str(i),0)
 box(0,0,W,H,bg)
 if photo:
  idx,band,h,fx=photo
  if isinstance(idx,str):
   picture(str(F/(idx+'.png')),0,0,W,h,fx,band)
   fade(0,86,'#000000',.82,True)
  else:asset(idx,band,h,fx)
  fh=(225 if h>470 else 78)
  fade(h-fh,fh+1,DARK)
 if ink==DARK:
  box(36,0,139,56,DARK);logo(48,18,114)
 else:logo(36,23,114)
 if code:label(R,39,code,ink,'r',10,.8)
 global act,capturing
 act=dict(p=i,title=title.split(' / ')[-1].strip(),code=code,texts=[])
 pages.append(act)
 capturing=True
chapters_=[
('Como comparamos as provas', [(2,'Porte'),(3,'Critérios')],[('Seleção',22),('Perfil',23),('Critérios',24)]),
('Percursos que mudaram',[(4,'Origem do saldo')],[('Saldos',25),('Distâncias',26),('Provas',27)]),
('Quatro anos de chegadas',[(5,'Dois ritmos')],[('Série',35),('Recortes',36),('137 provas',37)]),
('Idades e gerações',[(7,'Faixas'),(8,'50+'),(9,'Gerações')],[('Cobertura',40),('50+',41),('Gerações',45)]),
('Hábitos dos usuários',[(10,'Tênis'),(11,'Intervalo'),(12,'Retorno')],[('Contas',48),('Frequência',51),('Retorno',52)]),
('Participação feminina',[(14,'Brasil'),(15,'Aumento'),(16,'Distâncias')],[('Gênero',15),('Distâncias',21),('Maioria',54)])]
def end(*links):
 global capturing
 capturing=False
 line(36,732,576,732,fcolor,.55)
 label(36,761,'PRÉVIA   /   ATÉ 16 DEZ 2026',fcolor,size=9,ls=.45)
 txt(576,764,str(pn).zfill(2),B,20,fcolor,'r')
 entries=[(i,t) for i,(t,pp,web) in enumerate(chapters_,1) if pn in [n for n,s in pp]]
 if publico:
  name,to=('COMO LER OS DADOS',8) if pn!=8 else ('VOLTAR À CAPA',1)
  label(501,761,name,fcolor,'r',10,.55)
  arrow(526,757,fcolor,3.7)
  link(222,738,310,39,to)
 elif entries:
  i,name=entries[0]
  desc=f'Anexo {i:02d}   /   {name}   ·   p. {17+i}'
  fit(504,761,desc,304,E,11.3,fcolor,'r')
  arrow(527,757,fcolor,3.7)
  link(193,736,344,45,17+i)
 else:
  name,to=links[0]
  label(501,761,name,fcolor,'r',10,.55)
  arrow(526,757,fcolor,3.7)
  link(222,738,310,39,to)
 if pn!=17:
  link(30,0,150,64,1 if publico else 17)
 c.showPage()


if publico:
 begin(1,'Capa',DARK,P,'RESUMO GRATUITO')
 picture('estudo/anual/capa-2026.webp',0,0,W,592,.86,0)
 fade(0,159,'#000000',.95,True)
 fade(235,360,DARK)
 logo(L,22,126)
 label(R,39,'RESUMO GRATUITO',P,'r',10,1.1)
 stripes(37,363,14,Y)
 label(62,363,'ESTUDO ANUAL   /   2026',P,size=12)
 for y,s_,color in [(465,'O BRASIL',P),(555,'QUE CORRE',P),(646,'PROVAS.',Y)]:txt(33,y,s_,B,111,color,ls=-1.1)
 txt(36,695,'Dados parciais de 1º de janeiro a 16 de dezembro de 2026',S,15,P)
 end()
 
 begin(2,'Participações',DARK,P,'01   /   PANORAMA',(1,0,244,.62))
 txt(32,402,'6.813.461',B,139,Y,limit=550)
 txt(35,487,'CHEGADAS.',B,91,P)
 block(36,532,'Uma pessoa que concluiu três provas entra três vezes nessa conta.',510,86,S,22,P,1.34)
 block(36,631,'O estudo encontrou chegadas válidas em 7.922 provas no Brasil. A cobertura varia entre eventos e regiões.',524,77,S,16,M,1.35)
 end()
 
 begin(3,'Idade',Y,DARK,'02   /   QUEM CORRE')
 c.saveState()
 c.translate(306,H-337);c.rotate(5);c.translate(-306,-H+337)
 box(82,160,448,350,'#c7890c',10);box(78,155,448,350,CREAM,10)
 for x in (96,508):
  for y in (173,487):
   circ(x,y,4,DARK)
 label(302,206,'CHEGADAS NO BRASIL     /     2026',DARK,'c',13.6,1.7)
 line(111,232,492,232,DARK,.9,[3,4])
 txt(302,407,'53%',B,202,DARK,'c')
 for k in range(79):
  box(146+4*k,439,[1,2.7,.7,3.2,1.5,1.5,.65][k%7],29,DARK)
 c.restoreState()
 txt(306,606,'DAS CHEGADAS SÃO DE QUEM',B,45,DARK,'c',limit=547)
 txt(306,663,'TEM DE 30 A 49 ANOS.',B,53,DARK,'c',limit=546)
 end()
 
 
 begin(4,'Participação feminina',CREAM,DARK,'02   /   QUEM CORRE')
 txt(35,158,'ELAS SÃO',B,93,DARK)
 fit(32,276,'MAIORIA.',545,B,145,DARK,ls=-2)
 # Raia com a parcela feminina das chegadas brasileiras.
 for j in range(3):
  r=100+j*13
  circ(178,485,r,'#D3D0C7',8)
  arc(178,485,r,90,-360*(3704101/6813461),TEAL,8)
 txt(178,505,'54,36%',B,57,DARK,'c')
 block(338,377,'das chegadas no Brasil em 2026 foram de mulheres.',233,210,E,22.7,DARK,1.34,True)
 line(36,662,576,662,DARK,.7)
 txt(36,696,'Em 2025, no mesmo período, a parcela era de 52,90%.',S,16,DARK)
 end()
 
 
 begin(5,'A distância mais frequente',DARK,P,'03   /   DISTÂNCIAS',(1,1,225,.7))
 txt(34,319,'OS 5 KM LIDERAM.',B,68,P,limit=544)
 txt(31,486,'56,94%',B,149,A)
 block(36,535,'das chegadas de rua com distância válida foram na faixa de 5 km.',504,92,E,22,P,1.32)
 block(36,657,'A faixa reúne percursos de 5 km a menos de 6 km. Os percursos mais curtos entram em outras faixas.',517,58,S,14.8,M)
 end()
 begin(6,'Onde estão as provas?',DARK,P,'04   /   GEOGRAFIA',(2,0,362,.6))
 txt(34,439,'DUAS EM TRÊS',B,84,Y)
 txt(34,520,'CHEGADAS',B,91,P)
 block(36,555,'ocorreram em provas do Sudeste ou do Nordeste.',504,85,S,23,P,1.35)
 block(36,654,'As duas regiões somaram 65,72% das chegadas. A localização indica onde a prova aconteceu, não onde mora o atleta.',526,65,S,14.6,M)
 end()
 begin(7,'O mês mais movimentado',A,DARK,'05   /   CALENDÁRIO')
 txt(34,156,'NOVEMBRO',B,95,DARK)
 txt(35,215,'FOI O MÊS MAIS CHEIO.',B,53,DARK)
 vals=[191045,185530,609411,498957,769353,581265,545321,808681,784935,502334,960988,375641]
 for k,v in enumerate(vals):
  x=36+45*k;h=214*v/max(vals)
  box(x,514-h,35,h,DARK if k!=10 else '#FFBF23')
  txt(x+17.5,538,['Jan','Fev','Mar','Abr','Mai','Jun','Jul','Ago','Set','Out','Nov','Dez*'][k],E,11,DARK,'c')
 txt(503,286,'960.988',B,32,DARK,'c')
 block(36,583,'Novembro reuniu 14,10% das chegadas registradas no ano até o corte.',537,75,E,19,DARK)
 txt(36,692,'* Dezembro inclui apenas os dias 1 a 16.',S,14,DEEP)
 end()
 begin(8,'Como ler os dados',CREAM,DARK,'06   /   FONTES')
 fit(34,143,'COMO LER OS DADOS',544,B,66,TEAL)
 for i,(name,par) in enumerate([
 ('O que contamos','Cada conclusão de prova com resultado válido conta uma chegada. Uma pessoa pode participar de vários eventos.'),
 ('Período e cobertura','O recorte vai de 1º de janeiro a 16 de dezembro de 2026. A data é a de encerramento da prova. A coleta ainda é parcial.'),
 ('Como calculamos as parcelas','Idade e gênero usam todas as chegadas, inclusive as sem classificação. A distância considera corridas de rua com percurso informado.'),
 ('Fonte','Road Runners. O Brasil que Corre Provas 2026. Edição 800, pacote 11. Consolidação de 19 de dezembro de 2026.')]):
  y=186+117*i;line(36,y,576,y,'#9A9A91')
  txt(36,y+31,name,E,18,TEAL)
  block(36,y+48,par,529,63,S,15,DARK,1.29)
 block(36,680,'Prévia do resumo gratuito. Imagens internas ilustrativas geradas com IA.',536,40,S,13,DARK)
 end()
 
else:
 begin(1,'01   /   A pergunta',DARK,P,'01   /   PANORAMA',(2,1,501,.58))
 stripes(37,415,14,Y);label(60,415,'2025 E 2026',P,size=11)
 txt(34,497,'E NAS MESMAS',B,88,P,limit=548)
 txt(34,587,'PROVAS?',B,114,Y,limit=545)
 block(37,637,'Para comparar um ano com o outro, acompanhamos as mesmas 1.611 provas.',474,71,S,21,P,1.26)
 end(('CONHECER O GRUPO',2))
 
 begin(2,'02   /   Tamanho das provas',CREAM,DARK,'01   /   PANORAMA')
 txt(34,153,'O GRUPO REÚNE',B,69,DARK,limit=550)
 txt(34,218,'PROVAS MAIORES.',B,64,TEAL,limit=552)
 txt(36,274,'Mediana de chegadas por prova em 2026',S,18,DARK)
 for j,(val,name,ink) in enumerate([(408,'Brasil',DARK),(745,'Provas comparáveis',TEAL)]):
  x=37+281*j
  for k in range(val):
   u=k%32;v=k//32
   circ(x+u*7.55+4,506-v*7.55,2.68,ink)
  line(x,521,x+242,521,ink)
  txt(x,590,str(val),B,76,ink)
  txt(x,622,name,E,17,DARK)
 txt(36,686,'Cada ponto representa uma chegada na prova mediana.',S,13.5,DARK)
 end()
 
 begin(3,'03   /   Critérios de comparação',A,DARK,'01   /   PANORAMA')
 txt(36,134,'E SE O CRITÉRIO',B,69,DARK,limit=542)
 txt(36,201,'FOR MAIS RIGOROSO?',B,66,DARK,limit=542)
 block(37,246,'O crescimento das chegadas continua perto de 2%.',460,70,E,22,DEEP,1.28)
 for j,(lab,cap,score) in enumerate([('Todas as provas comparáveis','1.611 provas','+2,20%'),('Com os três critérios juntos','1.138 provas','+2,06%')]):
  y=353+j*119
  line(36,y,576,y,DARK,.9)
  txt(36,y+52,lab,E,17,DARK,limit=267)
  txt(36,y+80,cap,S,15,DEEP)
  txt(576,y+82,score,B,83,DARK,'r',limit=252)
 line(36,591,576,591,DARK,.9)
 block(36,623,'O recorte mais rigoroso exige vínculo no cadastro, listas completas e as mesmas distâncias nas duas edições.',508,80,S,16,DARK,1.39)
 end()
 
 begin(4,'04   /   As distâncias mantidas',DARK,P,'01   /   PANORAMA',(1,1,209,.73))
 fit(34,248,'DE ONDE VEIO O GANHO?',544,B,58,P)
 # O comprimento destacado da raia equivale à proporção do saldo.
 for j in range(5):
  radius=86+j*9
  c.setStrokeColor(col('#393939'));c.setLineWidth(5.7)
  c.roundRect(174-radius,H-428-radius,264+2*radius,2*radius,radius,stroke=1,fill=0)
 r=104
 pi=math.pi
 gap=(1-52094/55487)*(2*264+2*pi*r)
 line(174,428-r,438,428-r,Y,7)
 arc(438,428,r,90,-180,Y,7)
 line(438,428+r,174,428+r,Y,7)
 arc(174,428,r,-90,-180+gap/r*180/pi,Y,7)
 line(174,428-r-27,174,428-r+27,P,2)
 txt(306,471,'94%',B,135,Y,'c')
 block(36,595,'Das 55.487 chegadas a mais nas provas comparáveis, 52.094 vieram de distâncias presentes nos dois anos.',530,110,S,21,P,1.35)
 end()
 begin(5,'05   /   Quatro anos de provas',CREAM,DARK,'01   /   PANORAMA')
 txt(35,137,'EM QUATRO ANOS,',B,62,DARK)
 txt(35,197,'DOIS RITMOS.',B,70,TEAL)
 block(36,234,'O total de chegadas registradas mais que quadruplicou. Parte do avanço vem da ampliação da coleta.',531,88,S,19,DARK,1.34)
 def xx(i):return 58+108*i
 def yy(v):return 575-(v-100)*.59
 for i in range(4):
  line(xx(i),334,xx(i),591,'#cecabc',.68,[2,3])
  txt(xx(i),617,str(2023+i),E,14,DARK,'c')
 for values,ink,out,lab in [([100,218.9,356.8,472.3],TEAL,'+372%','Base nacional'),([100,131.1,152.5,153.2],DARK,'+53%','Mesmas 137 provas')]:
  for i,v in enumerate(values):
   if i:line(xx(i-1),yy(values[i-1]),xx(i),yy(v),ink,4.7)
   circ(xx(i),yy(v),6,ink)
  y=yy(values[-1])
  txt(405,y+6,out,B,46,ink)
  txt(406,y+33,lab,E,14.4,ink)
 block(36,658,'As duas séries partem de 100 em 2023. A segunda acompanha só as provas com resultados nos quatro anos, sempre até 16 de dezembro.',523,57,S,13,DARK,1.3)
 end()
 
 begin(6,'06   /   Quem corre',DARK,P,'',(3,0,616,.758))
 txt(30,531,'02',B,100,A)
 txt(29,664,'QUEM CORRE?',B,100,P,limit=550,ls=-1.4)
 end(('VER O PERFIL',7))
 
 begin(7,'07   /   Idade',Y,DARK,'02   /   QUEM CORRE')
 c.saveState()
 c.translate(306,H-337);c.rotate(5);c.translate(-306,-H+337)
 box(82,160,448,350,'#c7890c',10);box(78,155,448,350,CREAM,10)
 for x in (96,508):
  for y in (173,487):
   circ(x,y,4,DARK)
 label(302,206,'CHEGADAS NO BRASIL     /     2026',DARK,'c',13.6,1.7)
 line(111,232,492,232,DARK,.9,[3,4])
 txt(302,407,'53%',B,202,DARK,'c')
 for k in range(79):
  box(146+4*k,439,[1,2.7,.7,3.2,1.5,1.5,.65][k%7],29,DARK)
 c.restoreState()
 txt(306,606,'DAS CHEGADAS SÃO DE QUEM',B,45,DARK,'c',limit=547)
 txt(306,663,'TEM DE 30 A 49 ANOS.',B,53,DARK,'c',limit=546)
 end()
 
 begin(8,'08   /   Depois dos 50',DARK,P,'02   /   QUEM CORRE',('50-mais',.5,335,.67))
 txt(33,272,'50+',B,104,A)
 txt(34,407,'MAIS DE UM MILHÃO',B,66,P,limit=545)
 txt(34,474,'DE CHEGADAS.',B,75,P)
 block(36,531,'Quem tem 50 anos ou mais respondeu por 14,75% das chegadas registradas no Brasil em 2026.',519,95,S,21,P,1.34)
 block(36,651,'A melhora na identificação das idades explica quase toda a alta dessa parcela em relação a 2025.',505,56,S,15.2,M,1.3)
 end()
 
 begin(9,'09   /   Gerações',CREAM,DARK,'02   /   QUEM CORRE')
 txt(34,140,'QUEM SÃO OS',B,62,DARK)
 fit(34,217,'MILLENNIALS?',530,B,86,TEAL)
 txt(37,274,'Na classificação do estudo, são os nascidos de',S,19,DARK)
 for i in range(16):
  x=36+34*i
  line(x,335,x,368 if i in (0,15) else 350,TEAL if i in (0,15) else '#8B958D',2.4 if i in (0,15) else 1)
 line(36,334,546,334,TEAL,3)
 for x,year in [(36,'1981'),(546,'1996')]:
  circ(x,334,6,TEAL)
  txt(x-2,478,year,B,129,DARK,'l' if x==36 else 'r')
 txt(291,461,'a',B,65,TEAL,'c')
 line(36,540,576,540,'#B2B3AB',1)
 txt(36,639,'45,9%',B,91,TEAL)
 block(283,562,'das chegadas de 2026 são dessa geração, a mais presente nas provas.',293,108,E,18.5,DARK,1.35,True)
 end()
 
 begin(10,'10   /   Os tênis de quem corre',DARK,P,'02   /   QUEM CORRE',('rodizio',.5,264,.5))
 stripes(37,299,13,Y);label(60,299,'USUÁRIOS DO ROAD RUNNERS',A,size=10.2)
 txt(34,377,'QUANTOS PARES',B,69,P,limit=541)
 txt(34,445,'DE TÊNIS?',B,77,P)
 txt(34,606,'2,4',B,162,Y)
 block(264,497,'pares ativos, em média, entre as contas com dados de tênis.',305,123,E,20.7,P,1.31,True)
 block(37,652,'A média considera apenas as 8.341 contas que registraram tênis na plataforma.',500,55,S,15.4,M,1.3)
 end()
 
 begin(11,'11   /   A segunda largada',A,DARK,'02   /   USUÁRIOS DO ROAD RUNNERS')
 fit(35,139,'QUANTO TEMPO ATÉ',543,B,65,DARK)
 fit(35,206,'A SEGUNDA PROVA?',543,B,66,DARK)
 for i in range(35):
  x=39+(i%7)*40
  y=286+(i//7)*40
  box(x,y,33,33,DARK if i<34 else Y,5)
  if i==34:
   path([(x+8,y+16),(x+14,y+22),(x+26,y+9)],DARK,3)
 line(39,506,312,506,DEEP,.9)
 txt(39,533,'Cada quadrado vale um dia.',S,14,DEEP)
 txt(566,411,'35',B,181,DARK,'r')
 txt(566,478,'DIAS',B,67,DARK,'r')
 block(36,592,'Esse foi o intervalo mediano entre as duas primeiras datas de prova nas 2.982 contas com participações em dias diferentes em 2026.',531,112,S,18.3,DARK,1.4)
 end()
 
 begin(12,'12   /   A mesma prova no ano seguinte',CREAM,DARK,'02   /   USUÁRIOS DO ROAD RUNNERS')
 fit(34,141,'QUEM VOLTOU À',536,B,65,DARK)
 fit(34,206,'MESMA PROVA?',536,B,73,TEAL)
 for i in range(10):
  x=37+(i%5)*110;y=270+(i//5)*85
  ink=DARK if i==0 else '#CCC9BF'
  box(x,y,96,68,ink,4)
  for dx in (7,89):
   for dy in (7,61):circ(x+dx,y+dy,1.8,CREAM)
  txt(x+48,y+45,'2026' if i==0 else '2025',B,31,A if i==0 else '#62625B','c')
 txt(36,538,'1 EM 10',B,94,TEAL)
 block(36,563,'A cada dez participações vinculadas a contas em 2025, cerca de uma se repetiu na mesma prova em 2026.',535,93,S,19,DARK,1.32)
 block(36,668,'O retorno só aparece quando a conta também associa o novo resultado.',534,38,S,14,'#444444')
 end()
 
 begin(13,'13   /   Participação feminina',DARK,P,'',('chegada',.32,768,.5))
 fade(334,392,DARK,.92)
 txt(32,495,'03',B,84,P)
 fit(30,585,'PARTICIPAÇÃO',556,B,97,P,ls=-1)
 fit(30,674,'FEMININA',550,B,112,A,ls=-1)
 end(('VER PARTICIPAÇÃO',14))
 
 begin(14,'14   /   Maioria feminina no Brasil',Y,DARK,'03   /   PARTICIPAÇÃO FEMININA')
 txt(35,158,'ELAS SÃO',B,93,DARK)
 fit(32,276,'MAIORIA.',545,B,145,DARK,ls=-2)
 # Raia com a parcela feminina das chegadas brasileiras.
 for j in range(3):
  r=100+j*13
  circ(178,485,r,'#D59610',8)
  arc(178,485,r,90,-360*(3704101/6813461),DARK,8)
 txt(178,505,'54,36%',B,57,DARK,'c')
 block(338,377,'das chegadas no Brasil em 2026 foram de mulheres.',233,210,E,22.7,DARK,1.34,True)
 line(36,662,576,662,DARK,.7)
 txt(36,696,'Em 2025, no mesmo período, a parcela era de 52,90%.',S,16,DARK)
 end()
 
 begin(15,'15   /   O crescimento nas mesmas provas',DARK,P,'03   /   PARTICIPAÇÃO FEMININA',(5,0,247,.605))
 stripes(37,277,14,Y)
 label(61,277,'NAS MESMAS 1.611 PROVAS',P,size=11)
 fit(30,443,'93,4%',530,B,177,A)
 fit(35,515,'DO AUMENTO VEIO DAS',540,B,55,P)
 fit(35,575,'CHEGADAS FEMININAS.',540,B,55,P)
 block(36,635,'De 2025 para 2026, as mulheres responderam por 51.831 das 55.487 chegadas a mais nesse grupo.',523,75,S,18.6,P,1.34)
 end()
 
 begin(16,'16   /   Mulheres por distância',CREAM,DARK,'03   /   PARTICIPAÇÃO FEMININA')
 fit(35,138,'EM QUAL FAIXA ELAS',540,B,65,DARK)
 fit(35,210,'SÃO MAIORIA?',540,B,77,TEAL)
 block(36,254,'Nas corridas de rua, as mulheres passam da metade das chegadas só na faixa de até 5 km.',525,82,S,18,DARK,1.36)
 rows=items[30-7]['rows']
 x0,x1=173,479
 half=(x0+x1)/2
 label(half,370,'50%',DARK,'c',11)
 for i,(name,v,caption) in enumerate(rows):
  y=410+i*63
  txt(36,y+5,name,E,14.4,DARK)
  line(x0,y,x1,y,'#D6D4CC',10)
  x=x0+(x1-x0)*v/100
  line(x0,y,x,y,TEAL if i==0 else '#595B56',10)
  circ(x,y,8,TEAL if i==0 else '#595B56')
  txt(576,y+7,caption,B,23,TEAL if i==0 else DARK,'r')
 line(half,381,half,624,DARK,1.15,[4,3])
 block(36,658,'A primeira faixa inclui percursos com menos de 6 km. Cada percentual considera todas as chegadas da respectiva faixa.',520,59,S,14,DARK,1.36)
 end()
 
 begin(17,'17   /   Anexos',DARK,P,'CONSULTA   /   EDIÇÃO 800',(4,0,217,.66))
 txt(33,267,'ANEXOS',B,95,P)
 txt(36,304,'Como chegamos aos números desta edição',S,17,A)
 for idx,(title,pp,ws) in enumerate(chapters_,1):
  y=339+(idx-1)*49
  line(36,y,576,y,G)
  txt(37,y+32,f'{idx:02d}',B,24,Y)
  txt(89,y+31,title,E,16,P)
  txt(535,y+31,str(17+idx),E,14,A,'r')
  arrow(575,y+26,A)
  link(32,y,548,49,idx+17)
 block(36,655,'Use os atalhos de cada anexo para voltar à leitura. Os dados são parciais e as fotos ilustrativas foram geradas com IA.',499,62,S,14,M)
 end(('VOLTAR AO INÍCIO',1))
 
 def rows(n):return items[n-7]['rows']
 details=[
 ('A prova mediana tem 745 chegadas no grupo comparável e 408 no Brasil. As 1.611 provas acompanhadas reúnem 37,89% das chegadas de 2026.',
 ['Critério','Provas','Saldo','Variação'],rows(14),
 'O que muda na seleção?',
 'Cada linha compara 2026 com 2025 no mesmo grupo. As seleções se sobrepõem. O último recorte exige vínculo cadastrado, listas completas e as mesmas distâncias nos dois anos.'),
 ('O saldo das 1.611 provas reúne o ganho nas distâncias que permaneceram e a diferença entre os percursos que entraram e saíram da base.',
 ['Distâncias registradas','Chegadas no saldo'],[[r[0],r[2]] for r in rows(15)]+[['Saldo total','+55.487']],
 '42 km ou 42,195 km?',
 'Em Curitiba, o registro passou de 42 a 42,195 km. Quando consideramos as duas marcas equivalentes, o percurso perdeu 241 chegadas. A equivalência serve para comparar cadastros e não certifica o traçado.'),
 ('O índice parte de 100 em 2023 para as duas séries. Ele permite comparar o ritmo de crescimento mesmo quando os totais são muito diferentes.',
 ['Ano','Chegadas no país','Índice nacional','Índice · 137 provas'],[[r[0],r[2],s[2],s[4]]for r,s in zip(rows(17),rows(18))],
 'Por que as curvas se afastam?',
 'A coleta passou de 28,64% para 64,16% das provas cadastradas. No conjunto fixo, as chegadas passaram de 357.580 para 547.849. A seleção privilegia eventos com registros em todos os anos.'),
 ('A idade de referência é a de 31 de dezembro. A participação de cada faixa usa o total nacional, inclusive as chegadas sem idade identificada.',
 ['Faixa etária','Chegadas em 2026','Do total'],[['30 a 39 anos','1.943.241','28,52%'],['40 a 49 anos','1.669.376','24,50%'],['50 anos ou mais','1.004.894','14,75%'],['Sem faixa','1.076.184','15,79%']],
 'Faixa etária ou geração?',
 'A faixa acompanha a idade no ano da prova. A geração acompanha o ano de nascimento. Os millennials, nascidos de 1981 a 1996, registraram 3.129.875 chegadas. A tabela mostra as faixas destacadas no capítulo.'),
 ('As contas com resultados vinculados representam uma parcela do público. Cada indicador tem sua própria base, que varia conforme a informação disponível.',
 ['Indicador','Base observada','Resultado'],[['Tênis ativos','8.341 contas com tênis','2,4 pares em média'],['Intervalo','2.982 contas em datas distintas','35 dias de mediana'],['Retorno','27.372 participações em 2025','2.700 em 2026']],
 'O que conta como retorno?',
 'Uma conta associada à mesma prova em dois anos consecutivos. Entre as participações vinculadas de 2025, o retorno observado foi de 9,86%. Se a conta não associa o novo resultado, o retorno pode ficar invisível.'),
 ('O total nacional de 2026 inclui 3.704.101 chegadas femininas em 6.813.461. Para medir o aumento nas mesmas provas, consideramos 1.611 pares.',
 ['Grupo','Ganho nas mesmas provas'],[[r[0],r[2]] for r in rows(29)]+[['Ganho total','+55.487']],
 'Participação e crescimento',
 'Os 54,36% usam todas as chegadas do país. Os 93,4% usam apenas o saldo das provas comparáveis. Já a distribuição por distância considera as chegadas de rua em cada faixa, inclusive as sem gênero identificado.')]
 for i,((name,origins,web),(intro,head,table,sub,note)) in enumerate(zip(chapters_,details),1):
  begin(17+i,name,CREAM,DARK,f'ANEXO  {i:02d}    /    06')
  capturing=False
  act.update(annex=i,origins=origins,web=[(k,refs[n]) for k,n in web],intro=intro,head=head,table=table,sub=sub,note=note)
  fit(34,138,name.upper(),543,B,55,TEAL)
  block(36,175,intro,534,88,S,16,DARK,1.35)
  weights={2:[.60,.40],3:[.41,.32,.27],4:[.45,.15,.18,.22]}[len(head)]
  if i==3:weights=[.11,.28,.28,.33]
  if i==5:weights=[.20,.49,.31]
  for r,row in enumerate([head]+table):
   yy=268+r*35
   if not r:box(36,yy,540,35,DEEP)
   else:line(36,yy+35,576,yy+35,'#ccc9bc')
   x=36
   for j,(cell,q) in enumerate(zip(row,weights)):
    w=q*540
    fit(x+8 if not j else x+w-8,yy+22,cell,w-16,E if not r or j==len(row)-1 else S,12.7 if r else 11.8,P if not r else TEAL if j==len(row)-1 else DARK,'r' if j else 'l')
    x+=w
  yy=268+35*(len(table)+1)+38
  txt(36,yy,sub,E,17,DARK)
  block(36,yy+17,note,535,91,S,14,DARK,1.32)
  line(36,635,576,635,DARK,.65)
  label(36,660,'NO BUSINESS',TEAL,size=9.3)
  label(36,704,'VOLTAR PARA',TEAL,size=9.3)
  for k,group in enumerate([web,[(f'P. {n:02d}   {l}',n) for n,l in origins]]):
   for j,(text_,n) in enumerate(group):
    w=419/len(group);x=154+w*j; yy=660+k*44
    endx=fit(x,yy,text_,w-11,E,12.5,DARK)
    line(x,yy+4,endx,yy+4,TEAL,.7)
    (link if k else target)(x-3,yy-20,w-6,32,n)
  end(('ÍNDICE DOS ANEXOS',17))
c.save()
tmp.cleanup()
assert len(pages)==(8 if publico else 23)
dest.with_suffix('.json').write_text(json.dumps(dict(pages=pages,details=[] if publico else chapters_),ensure_ascii=False,indent=2))

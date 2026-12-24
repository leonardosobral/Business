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
from fontTools.pens.basePen import BasePen
from fontTools.svgLib.path import parse_path
from PIL import Image
import json,math,numpy as np,tempfile,sys,re,hashlib
from panorama import dados,num,signed
D=Path(__file__).resolve().parent
dest=Path(sys.argv[-1])
Path('tmp/pdfs').mkdir(exist_ok=True,parents=True)
items=json.loads((D/'panorama.json').read_text())
if len(sys.argv)==3:
    src=Path(sys.argv[1])
    if hashlib.sha256(src.read_bytes()).hexdigest()!='11178b049954a28b4487bfb16c8c9bb3d0dc4457695d8eb905746324a975431b':
        raise ValueError('O texto e os gráficos estão vinculados ao arquivo original 800/11. Confira a edição antes de gerar.')
    data=json.loads(src.read_text())
    assert data['anual_publicacao']['edicao']==800 and data['anual_publicacao']['pacote']==11
    assert data['meta']['corte']=='2026-12-16'
    assert items==json.loads(json.dumps(dados(data)))
elif len(sys.argv)!=2:
    raise SystemExit("Uso: gerar.py [800f.json] arquivo.pdf")
for f in ['pessoas','territorios','mercado']:
    items.extend(json.loads((D/(f+'.json')).read_text()))
assert [i['p'] for i in items]==list(range(7,96))
chapters=[(1,'Guia e resumo executivo'),(7,'Panorama'),(19,'Quem corre'),(29,'Participação feminina'),(35,'Distâncias e ritmo'),(45,'Meias maratonas'),(51,'Geografia'),(63,'Calendário e concorrência'),(71,'Porte e organização'),(79,'Inscrições'),(85,'Maratonas'),(91,'Fontes e revisão')]
ref=Path('_codex/docs/2026-12-19_mapa_editorial_anual.md').read_text()
refs={int(i):url for i,url in re.findall(r'^\| (\d+) \| \[[^\]]+\]\((https[^)]+)\)',ref,re.M)}
assert len(refs)==119
rl_config.useA85=0
tmp=tempfile.TemporaryDirectory(prefix='estudo96-',dir='tmp/pdfs')
T=Path(tmp.name)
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
c.setTitle('O Brasil que Corre Provas 2026 | Estudo anual · Edição 800')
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
def txt(x,y,s,font=U,size=14,color=P,align='l',ls=0,limit=None):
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

class SVG(BasePen):
 def __init__(self,p):super().__init__(None);self.p=p
 def _moveTo(self,v):self.p.moveTo(*v)
 def _lineTo(self,v):self.p.lineTo(*v)
 def _curveToOne(self,a,b,d):self.p.curveTo(*a,*b,*d)
 def _closePath(self):self.p.close()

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
    return y+used
def link(x,y,w,h,page):
    c.linkAbsolute('Página '+str(page),'p'+str(page),Rect=(x,H-y-h,x+w,H-y),thickness=0)
def target(x,y,w,h,id):
    assert 1<=id<=117
    c.linkURL(refs[id],(x,H-y-h,x+w,H-y),relative=0,thickness=0)
def arrow(x,y,color,sz=5):
    line(x-13,y,x,y,color,1.15);line(x-sz,y-sz,x,y,color,1.15);line(x-sz,y+sz,x,y,color,1.15)
def rule(y,color=None):line(L,y,R,y,color or G)
def start(i,title):
    global pn,K,P,A,Y,M,G,C,HUE,chapter,ix,light,tones
    pn=i
    c.bookmarkPage('p'+str(i))
    ix=max(j for j,(p,_) in enumerate(chapters) if p<=i)
    chapter=chapters[ix][1]
    if i==chapters[ix][0]:c.addOutlineEntry('%02d    %s'%(i,chapter),'p'+str(i),level=0,closed=True)
    else:c.addOutlineEntry('%02d    %s'%(i,title),'p'+str(i),level=1)
    light=i in (6,12,20,27,33,42,49,55,60,65,72,78,82,88,94)
    K,P,Y,A,C,M,G=('#101010','#faf9f5','#f4b120','#85ced1','#ff9676','#c1c1bf','#404040')
    if light:
        K,P,Y,A,C,M,G=('#f5f3ec','#101010','#995200','#00666c','#ae3f25','#484848','#c8c6be')
    tones=[Y,A,C,'#9385ac' if light else '#d0b9eb','#758d48' if light else '#bdd28a','#917569' if light else '#cdb08c','#858585','#505050' if light else '#e2e0d7']
    HUE=A if i in (11,16,18,21,25,28,30,34,38,40,43,46,50,53,56,58,62,67,69,74,77,80,83,87,89,92,95) else Y
    box(0,0,W,H,K)
def header():
    if light:box(0,0,W,49,'#101010')
    logo(L,16,98)
    tag=chapter if not 25<=pn<=28 else 'Usuários do Road Runners'
    if pn in photos and pn!=96:
        link(34,9,115,34,2)
        return
    label(R,29,'%02d   /   %s'%(ix,tag.upper()),'#faf9f5','r',9,.9)
    link(34,9,115,34,2)
    link(340,9,236,34,chapters[ix][0])
webTopics={9:['Saldo','Mediana','Provas'],13:['Critérios','Perfil'],15:['Saldo','Distâncias'],16:['Equivalências','Provas'],17:['Série','Perfil'],18:['Edições','Provas'],
20:['Cobertura','Nos pares'],21:['Evolução','Grupos'],24:['Gerações','Alfa e Z'],27:['Vínculos','Frequência'],30:['Mulheres','Nos pares'],32:['Volume','Porte','Filtros'],34:['Exclusivas','Filtros'],35:['Distâncias','Gênero'],39:['5 e 10 km','Trio'],40:['Público','Grupos'],45:['Meias','Distâncias'],52:['Ranking','Fichas das UFs'],54:['Gênero','Mapa'],58:['Cidades','Saldo','Pares'],61:['Pares','Cidades'],62:['Mercado','Municípios'],63:['Pico','Coleta','Saldo'],64:['Meses','Trimestres'],66:['Datas','Meses'],67:['Conflitos','Meses'],68:['Mudança','Saldos'],69:['Impacto','Raios'],70:['Porte','Provas','Datas'],74:['Percentis','Provas'],92:['Chegadas','Gerações']}
def foot(web=None):
    rule(743)
    label(L,765,'PRÉVIA INTERNA',M,size=8.1,ls=.65)
    label(132,765,'01 JAN — 16 DEZ 2026',M,size=8.1,ls=.6)
    if pn in webTopics:
        topics=webTopics[pn]
        ids=items[pn-7]['web']
        assert len(ids)==len(topics) and web==ids[0]
        x=417
        for j in reversed(range(len(topics))):
            title_=topics[j].upper()
            label(x,765,title_,A,'r',8.1,.32)
            w=width(title_,E,8.1,.32)
            target(x-w-5,749,w+10,26,ids[j])
            x-=w+15
            if j:line(x+7.5,758,x+7.5,765,M,.45)
        assert x>264,(pn,x)
        label(x+1,765,'WEB',M,'r',8.1,.5)
    elif web:
        label(333,765,'VER NA WEB',A,size=8.1,ls=.7);arrow(412,762,A,3)
        target(327,748,92,27,web)
    for j in range(3):line(448,758+j*3.6,459,758+j*3.6,P,.9)
    label(466,765,'SUMÁRIO',P,size=8.1,ls=.55);link(439,748,90,27,2)
    txt(R,767,'%02d'%pn,B,17,P,'r')
    c.showPage()
def base(s):
    line(L,694,R,694,G,.6)
    label(L,714,'BASE',HUE,size=8.6,ls=.65)
    block(L+47,703,s,492,32,S,10,M,1.26,True)
def title(s,y=64,h=110,z=55,w=540):
    s=s.upper()
    while z>24:
        lines=wrap(s,B,z,w)
        if z*(len(lines)*.91)<=h and all(width(l,B,z)<=w for l in lines):break
        z-=.5
    for j,l in enumerate(lines):
        txt(L,y+z*(.74+j*.92),l,B,z,HUE if j==len(lines)-1 and j>0 else P,ls=-.005*z)
    return y+z*.92*len(lines)
def pointer(y,text,to,ink=None,x=L,w=540):
    ink=ink or HUE
    fit(x,y,text,w-58,E,11.7,ink);txt(x+w-21,y,str(to).zfill(2),E,11,ink,'r');arrow(x+w,y-4,ink,3.6);link(x,y-15,w,22,to)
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
    fade(0,min(63,h*.4),'#000000',.86 if pn in (35,79,96) else .59,True)
    fade(h-47,48,K)
def front():
    start(1,'Capa')
    box(0,0,W,H,BK)
    picture('estudo/anual/capa-2026.webp',0,0,W,550,.862,0)
    fade(0,184,'#000000',.97,True)
    fade(262,292,BK)
    logo(L,31,148)
    label(R,51,'PRÉVIA INTERNA',P,'r',9.5,1.32)
    stripes(L,342,14,Y,3,2.7)
    label(L+22,342,'ESTUDO ANUAL',P,size=11.6,ls=2.4)
    for y,s,color in [(458,'O BRASIL',P),(557,'QUE CORRE',P),(672,'PROVAS.',Y)]:txt(L-2,y,s,B,128,color,ls=-1.5)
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
    txt(L,747,'Dados parciais de 01/01 a 16/12/2026',S,12.3,P)
    label(529,747,'ABRIR SUMÁRIO',Y,'r',9.3,1);arrow(R,743,Y);link(392,722,192,43,2)
    c.showPage()

def diamond(x,y,r,ink):
    path([(x-r,y),(x,y-r),(x+r,y),(x,y+r)],ink)
def chart(it,t,b):
    rows,head,kind=it['rows'],it['head'],it['kind']
    w=R-L
    n=len(rows)
    fit(L,t+13,it['chart'],w,E,15.3)
    t+=28
    h=b-t
    if h<120:print('shallow',pn,h)
    if kind=='table':
        lengths=[max(width(str(row[i]),S,12) for row in [head]+rows) for i in range(len(head))]
        if pn==52:lengths=[1,1,1]
        elif pn==90:lengths=[55,235,90,90]
        else:lengths=[v**.8+12 for v in lengths]
        widths=[w*v/sum(lengths) for v in lengths]
        th=25
        rh=min(62,(h-th)/n)
        sz=min(14.5,rh*.52)
        if rh<17:print('short rows',pn,rh)
        box(L,t,w,th,'#e1ddd1' if light else '#282828')
        for j,row in enumerate([head]+rows):
            x=L
            height=rh if j else th
            y=t if j==0 else t+th+(j-1)*rh
            if j:
                line(L,y+rh,R,y+rh,G,.55)
                if pn==63 and j==11:box(L,y,w,rh,'#312817')
                if pn==42 and j%2==0:box(L,y,w,rh,'#e5edea')
            for k,(s,colw) in enumerate(zip(row,widths)):
                left=k==0 or pn==52 or (pn==90 and k==1)
                size=10.6 if j==0 else sz
                color=HUE if j==0 else P if k==0 else A if k==len(head)-1 and pn not in (52,42,44) else P
                if pn==63 and j==11:color=Y
                align='l' if left else 'r'
                xx=x+7 if left else x+colw-7
                font=E if (j==0 or k==0 or color==A) else S
                if width(str(s),font,size)>colw-14 and height>26:
                    block(xx,y+2,s,colw-14,height-4,font,size,color,1.15,True,align)
                else:fit(xx,y+height*.5+size*.32,s,colw-14,font,size,color,align)
                x+=colw
        return
    if kind=='matrix':
        cw=88;rh=min(48,(h-28)/5)
        for i,lab in enumerate(head):fit(L+i*cw+43,t+15,lab,cw-4,E,11,M,'c')
        for i,row in enumerate(rows):
            yy=t+26+i*rh
            fit(L+42,yy+rh*.57,head[i+1],78,E,11,P,'c')
            for j,v in enumerate(row):
                x=L+(j+1)*cw
                ink=('#f4b120' if j>i else '#85ced1' if j==i else '#ff9676')
                if not v:ink='#e8e6dc'
                box(x,yy,cw-3,rh-3,ink)
                txt(x+cw*.5,yy+rh*.5+5,str(v),B,min(23,rh*.69),'#121212','c')
        return
    if kind=='flow':
        u,v,x,z=[r[1] for r in rows];t+=20
        scl=(h-102)/(u+v+x+z); gap=12
        left,right=L+6,R-6; mid=w*.42
        for a,d,m,hue in [(0,0,u,Y),(u*scl+gap,u*scl,v,A),(u*scl,(u+v)*scl+gap,x,C),((u+v)*scl+gap,(u+v+x)*scl+gap,z,'#777777')]:
            hi=m*scl;a+=t;d+=t
            q=c.beginPath();q.moveTo(left,H-a);q.curveTo(left+mid,H-a,right-mid,H-d,right,H-d);q.lineTo(right,H-d-hi);q.curveTo(right-mid,H-d-hi,left+mid,H-a-hi,left,H-a-hi);q.close()
            c.saveState();c.setFillAlpha(.81);c.setFillColor(col(hue));c.drawPath(q,fill=1,stroke=0);c.restoreState()
            box(L,a,6,hi,hue);box(right,d,6,hi,hue)
        txt(L,t-8,'2025    /    '+num(u+x)+' com maioria',E,11,P)
        txt(R,t-8,'2026    /    '+num(u+v)+' com maioria',E,11,P,'r')
        for i,r in enumerate(rows):
            xx=L+i%2*282;yy=b-47+i//2*31
            box(xx,yy-9,9,9,[Y,A,C,'#888888'][i])
            fit(xx+16,yy,r[0],185,S,11.7,P)
            txt(xx+253,yy+1,r[2],B,20,[Y,A,C,M][i],'r')
        return
    if kind=='map':
        states=[json.loads(l.strip().rstrip(','))for l in Path('estudo/anual/cartografia.js').read_text().splitlines() if l.strip().startswith('{"uf"')]
        assert len(states)==27
        reg={r[0]:i for i,r in enumerate(rows)}
        size=min(268,h-3)
        c.saveState();c.translate(L+5,H-t);c.scale(size/600,-size/600)
        c.setLineJoin(1);c.setStrokeColor(col(K));c.setLineWidth(2)
        for s in states:
            c.setFillColor(col(tones[reg[s['region']]]));q=c.beginPath();parse_path(s['path'],SVG(q));c.drawPath(q,stroke=1,fill=1)
        c.restoreState()
        rh=min(55,h/n)
        for j,(s,val,lab) in enumerate(rows):
            yy=t+rh*(j+.5)
            box(327,yy-11,11,11,tones[j]);txt(348,yy-3,s,E,12,P)
            txt(348,yy+13,lab,S,11.6,tones[j]);line(327,yy+rh*.5-1,R,yy+rh*.5-1,G,.55)
        return
    if kind=='waterfall':
        net=sum(r[1] for r in rows)
        vals=list(accumulate([r[1]for r in rows],initial=0))
        low,high=min(vals),max(vals)
        end=t+h-75
        ypos=lambda v:end-(v-low)/max(1,high-low)*(end-t-5)
        unit=w/(n+1); bw=unit*.63
        line(L,ypos(0),R,ypos(0),M,.7);txt(L,ypos(0)-4,'0',S,8.6,M)
        for i,(s,v,l) in enumerate(rows+[['Saldo',net,signed(net)]]):
            x=L+unit*(i+.5);ink=A if i==n else C if v<0 else Y
            frm,to=(0,net) if i==n else (vals[i],vals[i+1])
            top,bt=sorted([ypos(frm),ypos(to)])
            box(x-bw/2,top,bw,max(.9,bt-top),ink)
            if i!=n:line(x+bw/2,ypos(to),x+unit-bw/2,ypos(to),M,.8,[2,2])
            fit(x,end+29,l,unit-5,B,24,ink,'c')
            block(x,end+39,s,unit-6,34,S,10.5,P,1.15,False,'c')
        return
    if kind=='line':
        duo=len(rows[0])>3
        vals=[q for r in rows for q in r[1::2] if q is not None]
        lo=min(0,min(vals));hi=max(vals)
        if duo:
            for k in range(2):
                xx=L+178*k;line(xx,t+6,xx+20,t+6,[A,Y][k],2)
                txt(xx+27,t+10,head[k+1],E,10.5,[A,Y][k])
            t+=24
        many=n>6
        end=b-(48 if many and not duo else 34)
        if pn==7:end=b-32
        yy=lambda v:end-(end-t-15)*(v-lo)/(hi-lo)
        xs=lambda i:L+28+i*(w-56)/(n-1)
        if pn==64:xs=lambda i:L+20+i*(w-40)/(n-1)
        if pn==7:xs=lambda i:L+18+i*(w-120)/(n-1)
        for k in range(5):
            y=yy(lo+k*(hi-lo)/4);line(L,y,R,y,G,.6,[2,3])
        line(L,yy(0),R,yy(0),M,.65)
        if lo<0:txt(L,yy(0)-4,'0',S,9,M)
        for i,row in enumerate(rows):
            x=xs(i);txt(x,end+20,str(row[0]),S,10.1,M,'c')
            for k in range(1+duo):
                v,lab=row[1+2*k:3+2*k]
                ink=[A,Y][k] if duo else HUE
                if i:line(xs(i-1),yy(rows[i-1][1+2*k]),x,yy(v),ink,2.1,[4,3] if many and i==n-1 else None)
                circ(x,yy(v),4,K);circ(x,yy(v),3.1,ink)
                if pn==7:
                    if i==n-1:fit(x+10,yy(v)+5,lab,87,B,19,ink)
                elif many:
                    fit(x,end+40,lab,37,B,12.8,C if v<0 else ink,'c')
                elif not (duo and k==1 and i==0 and row[1]==v):
                    fit(x,yy(v)+(-9 if k==0 else 20),lab,115,B,20,ink,'c')
        return
    if kind in ('stack','waffle','ring'):
        total=sum(r[1] for r in rows)
        colors=tones[:]
        if light:colors[:3]=['#efaa16','#65b7be','#d46549']
        if pn==36:colors[1],colors[0]=colors[0],colors[1]
        if kind=='ring':
            rr=min(98,h*.4)
            circ(176,t+h/2,rr,G,15)
            arc(176,t+h/2,rr,90,-3.6*rows[0][1],colors[0],15)
            if pn==45:
                fit(176,t+h/2+13,rows[0][2],rr*1.6,B,45,HUE,'c')
                txt(316,t+h/2-7,'409.006',B,49,A)
                block(316,t+h/2+6,'das 6.747.479 chegadas de rua com distância válida foram nos 21 km.',244,72,E,13.7,P,1.25)
            else:
                fit(176,t+h/2+10,'196',rr*1.55,B,43,P,'c')
                label(176,t+h/2+28,'VÍNCULOS',M,'c',9)
                for i,(value,cap) in enumerate([('102','no mesmo circuito em 2025'),('94','com vínculo só em 2026')]):
                    yy=t+h/2+(i-.5)*min(h/2,78)
                    box(310,yy-6,12,12,colors[0] if i==0 else G)
                    txt(334,yy+10,value,B,32,Y if i==0 else M)
                    block(394,yy-25,cap,179,50,E,13.6,P,1.22,True)
            return
        if kind=='waffle':
            cell=min(22,(h-1)/10)
            cum=list(accumulate([100*r[1]/total for r in rows],initial=0))
            for j in range(100):
                for k,(lo,hi) in enumerate(zip(cum,cum[1:])):
                    a,d=max(lo-j,0),min(hi-j,1)
                    if d>a:box(L+(j%10)*cell+a*(cell-2),t+(j//10)*cell,(d-a)*(cell-2),cell-2,colors[k])
            x=L+10*cell+23
            txt(x,t+10,'Cada quadrado equivale a 1% do total.',S,10,M)
            t+=20
        else:
            x=L
            for i,r in enumerate(rows):
                seg=w*r[1]/total
                box(x,t,seg,min(h*.19,43),colors[i]);x+=seg
            t+=min(h*.19,43)+14;x=L
        step=min(62,(b-t)/n)
        for i,(s,v,lab) in enumerate(rows):
            y=t+step*(i+.5)+3
            box(x,y-9,9,9,colors[i])
            fit(x+16,y,s,(R-x)*.57,S,12.7,P)
            fit(R,y+2,lab,(R-x)*.37,B,min(step*.7,24),(tones[i] if i<3 else P) if light else colors[i],'r')
            line(x,t+step*(i+1),R,t+step*(i+1),G,.55)
        return
    if kind=='interval':
        maxx=max(r[3] for r in rows);step=(h-25)/n
        for xx,st in zip([L,205,390,477,576],['Região','Faixa central','25%','Mediana','75%']):
            txt(xx,t+11,st,E,10,M,'l' if xx<390 else 'r')
        for i,(s,low,m,high,l) in enumerate(rows):
            cy=t+25+step*(i+.5)
            line(L,cy-step/2,R,cy-step/2,G,.55)
            txt(L,cy-1,s,E,12,P);txt(L,cy+12,l,S,9.5,M)
            X=lambda v:174+151*v/maxx
            line(X(0),cy,X(maxx),cy,G,1);line(X(low),cy,X(high),cy,A,4);circ(X(m),cy,4.8,Y)
            for j,q in enumerate([low,m,high]):fit([390,477,576][j],cy+4,('R$ %.2f'%q).replace('.',','),74,E,11.7,Y if j==1 else P,'r')
        return
    if pn in (20,50,74):
        for i,(name,v,lab) in enumerate(rows):
            x=L+w*(i+.5)/n
            r=min(w/n*.378,h*.33)
            cy=t+h*.46
            ink=A if (pn==50 and i!=2 or pn!=50 and i==0) else Y
            ratio=v/170 if pn==50 else v/100
            circ(x,cy,r,G,8 if n>2 else 13)
            arc(x,cy,r,90,-360*ratio,('#65b7be' if i==0 else '#efaa16') if light else ink,8 if n>2 else 13)
            if pn==50:
                txt(x,cy+4,str(v),B,27,ink,'c')
                txt(x,cy+20,lab.split(' · ')[1],E,10.5,P,'c')
            else:fit(x,cy+14,lab,r*1.64,B,43,ink,'c')
            block(x,cy+r+17,name,w/n-4,35,E,11.3 if n>2 else 13.6,P,1.12,False,'c')
        return
    if pn in (23,57,89):
        low=min(min(row[1],row[3])for row in rows)
        high=max(max(row[1],row[3])for row in rows)
        ht=h-58
        ordinate=lambda v:t+36+ht*(high-v)/(high-low)
        for i,x in enumerate((218,394)):
            label(x,t+10,head[1+i],M,'c',11)
            line(x,t+20,x,b-4,G,.7)
        for i,(name,v1,lab1,v2,lab2) in enumerate(rows):
            ink=[Y,A][i]
            a,d=ordinate(v1),ordinate(v2)
            line(218,a,394,d,ink,3)
            for x,y,value,offset,al in [(218,a,lab1,-15,'r'),(394,d,lab2,15,'l')]:
                circ(x,y,5,ink)
                fit(x+offset,y+7,value,110,B,23,ink,al)
            fit(L,a+4,name,94,E,11.6,P)
        return
    assert kind in ['bars','slope','dots'],kind
    duo=len(rows[0])==5
    vals=[q for r in rows for q in r[1::2]]
    lo,hi=min(0,min(vals)),max(0,max(vals))
    if pn in (20,30,35,41,54,71,74):hi=100
    paired=kind=='slope'
    startx=L+min(203,max(96,max(width(r[0],S,12)for r in rows)+16))
    endx=402 if duo else 475
    if paired:startx+=80;endx=R-98
    if kind=='bars':endx=R-max(82,max(width(r[2],B,19)for r in rows)+16)
    if pn==83:endx=466
    X=lambda v:startx+(v-lo)*(endx-startx)/(hi-lo)
    h0=24;step=min(87,(h-h0)/n)
    left=endx+82 if not paired else startx-20
    fit(L,t+11,head[0],startx-L-(100 if paired else 14),E,10,M)
    if duo:
        for j,(xx,colr) in enumerate([(left,A),(R,Y)]):
            fit(xx,t+11,head[j+1],77,E,10,colr,'r')
    else:fit(R,t+11,head[1],R-endx-8,E,10,HUE,'r')
    if kind=='dots' and lo<0:
        txt(X(0),t+11,'0',E,9,M,'c')
        line(X(0),t+17,X(0),t+24+step*n,G,.75)
    for i,r in enumerate(rows):
        cy=t+h0+step*(i+.5)
        line(L,cy-step/2,R,cy-step/2,G,.55)
        block(L,cy-step*.45,r[0],startx-L-(98 if paired else 13),step*.90,S,12.5,P,1.12,True)
        line(startx,cy,endx,cy,G,1.8 if kind!='bars' else 7)
        ink=C if r[1]<0 else HUE
        if duo:
            xa,xb=X(r[1]),X(r[3])
            shift=4 if abs(xa-xb)<11 else 0
            line(xa,cy-shift,xb,cy+shift,P,1.4)
            diamond(xa,cy-shift,5.5,A);circ(xb,cy+shift,4.2,Y)
            fit(left,cy+6,r[2],76,B,min(step*.63,21),A,'r');fit(R,cy+6,r[4],78,B,min(step*.63,21),Y,'r')
        else:
            if kind=='bars':line(X(0),cy,X(r[1]),cy,ink,7)
            else:circ(X(r[1]),cy,5.2,ink)
            fit(R,cy+6,r[2],R-endx-10,B,min(step*.67,22),ink,'r')
    line(L,t+h0+step*n,R,t+h0+step*n,G,.55)

photos={7:(1,0,.65,172),19:(3,0,.65,179),29:(5,0,.5,192),35:(1,1,.71,170),45:(2,1,.58,208),51:(2,0,.59,184),63:(3,1,.6,137),71:(3,2,.57,175),79:(4,1,.58,179),85:(2,2,.58,204),91:(4,2,.7,171),96:(4,0,.69,197)}
def mast(i):
    idx,band,focus,h=photos[i]
    asset(idx,band,h,focus)
    header()
    return h
def bigfig(it,y,h=96):
    w=225;z=min(h*.83,w/width(it['big'],B,1))
    txt(L,y+h*.5+z*.33,it['big'],B,z,HUE)
    block(280,y+4,it['caption'],295,h-8,E,16.5,P,1.27,True)
def story(it):
    p=it['p'];start(p,it['title'])
    if p==45:it=dict(it,big='+71.864',caption='chegadas nos 21 km em relação ao mesmo período de 2025.')
    many=len(it['rows'])>=8
    if p in photos:
        h=mast(p)
        stripes(L,h-17,12,Y,2.7,2.2)
        fit(L+18,h-17,'%02d   /   %s'%(ix,chapter.upper()),470,E,10,P,ls=1.2)
        y=title(it['title'],h+2,84 if p!=63 else 62,45)
        y=block(L,y+6,it['lead'],540,58,S,13.2,P,1.29)+17
        end=579 if p!=63 else 593
        chart(it,y,end)
        rule(end+8)
        fit(L,end+50,it['big'],197,B,49,HUE)
        block(L,end+60,it['caption'],218,670-end-46,E,11.1,P,1.23)
        block(275,end+16,it['note'],300,663-end,S,11.8,P,1.31,True)
    else:
        header()
        if p in (8,13,16,20,23,26,30,34,38,41,48,53,57,61,66,68,74,78,83,89,95):
            y=title(it['title'],65,118,56)
            rule(y+8,HUE);bigfig(it,y+12,83)
            y=block(L,y+102,it['lead'],540,70,S,13.6,P,1.36)+26
            chart(it,y,592)
            rule(603);block(L,613,it['note'],535,62,S,13,P,1.35,True)
        elif p in (10,14,17,22,24,28,32,36,37,40,43,46,50,54,56,59,62,65,69,72,75,80,84,87,92,94):
            y=title(it['title'],64,112,55)
            y=block(L,y+10,it['lead'],533,76,S,14,P,1.36)+28
            chart(it,y,525)
            rule(541,HUE)
            fit(L,612,it['big'],224,B,76,HUE)
            block(L,625,it['caption'],227,54,E,12.3,P,1.22)
            block(289,551,it['note'],282,122,S,13.2,P,1.37,True)
        else:
            y=title(it['title'],66,118,57)
            y=block(L,y+11,it['lead'],535,78,S,14.3,P,1.35)+23
            if not many and p!=31:
                bigfig(it,y,85);y+=112
            chart(it,y,551 if many or p==31 else 594)
            if many or p==31:
                rule(562);fit(L,615,it['big'],207,B,60,HUE)
                block(L,627,it['caption'],223,51,E,12,P,1.27)
                block(282,572,it['note'],293,104,S,12.6,P,1.36,True)
            else:
                rule(608)
                block(L,619,it['note'],538,55,S,13,P,1.34,True)
    base(it['base'])
    foot(it['web'][0])
def toc():
    start(2,'Sumário e roteiros');header()
    title('Sumário',63,80,70);label(R,110,'EDIÇÃO 800   /   PACOTE 11',A,'r',9)
    for i,(np_,cap) in enumerate(chapters):
        y=147+26.2*i
        rule(y-3)
        txt(L,y+15,str(i).zfill(2),B,16,Y)
        txt(78,y+15,cap,E,12.5,P)
        last=chapters[i+1][0]-1 if i<11 else 96
        txt(R-26,y+15,('%02d'%np_)+'  –  '+('%02d'%last),E,11.5,A,'r')
        arrow(R,y+11,A,3)
        link(L,y-3,540,26,3 if i==0 else np_)
    label(L,494,'SEIS ROTEIROS DE LEITURA',Y,size=10)
    routes=[('Organizador',73,'Porte, preço e escolha de data'),('Marca esportiva',30,'Gênero, idade e distância'),('Patrocinador',76,'Alcance e concentração'),('Prefeitura',62,'Mercados municipais e calendário'),('Assessoria esportiva',27,'Frequência e retorno às provas'),('Imprensa',3,'Conclusões, fontes e citação')]
    for i,(role,no,sub) in enumerate(routes):
        x=L+(i%2)*282;y=522+45*(i//2)
        pointer(y,role,no,A,x,254);txt(x,y+15,sub,S,10.2,M)
    rule(655)
    txt(L,679,'Ferramentas do leitor web',E,13,P)
    for i,(name,n) in enumerate([('Comparar UFs, cidades, portes e distâncias',4),('Arquivos e dicionário',5)]):
        x=L if i==0 else 369
        end=txt(x,702,name,E,10.8,Y);arrow(end+21,698,Y,3.3);target(x,687,end-x+27,21,n)
    txt(L,724,'Os atalhos da web exigem acesso ao Business. Toque em Sumário para voltar a esta página.',S,10,M)
    foot(3)
def summary():
    start(3,'O tamanho do crescimento');header()
    title('O que mudou de um ano para o outro?',66,122,59)
    txt(L,267,'+32,39%',B,77,Y);txt(319,267,'+2,20%',B,77,A)
    for x,s in [(L,'no total nacional de chegadas'),(319,'nas mesmas 1.611 provas')]:
        txt(x,299,s,E,14,P)
    block(L,326,'O Brasil passou de 5.146.648 para 6.813.461 chegadas registradas. Nas provas com resultados comparáveis, o total passou de 2.526.043 para 2.581.530.',533,74,S,15,P)
    rule(406)
    for i,col_ in enumerate([G,G,G]):
        c.setLineWidth([1,1,9][i]);c.setStrokeColor(col(col_))
        c.roundRect(36+7*i,H-568+7*i,244-14*i,132-14*i,66-7*i,fill=0,stroke=1)
    line(102,450,102+(.033289*551.25),450,Y,9);line(102,431,102,461,P,1.4)
    txt(158,520,'3,33%',B,54,Y,'c')
    block(305,425,'Dos 1.666.813 registros adicionais, 55.487 vieram do saldo das provas comparáveis. O restante inclui mudanças de cobertura e de calendário.',268,150,E,15,P,1.34,True)
    pointer(607,'Consolidado   /   A base nacional',7,Y)
    pointer(635,'Comparável   /   Ganhos e perdas nos pares',9,A)
    pointer(663,'Comparável   /   As 137 provas com quatro edições cresceram 0,44% no último ano',18,A)
    base('Corte de 1º de janeiro a 16 de dezembro nos dois anos. A comparação de quatro edições vai de 2023 a 2026.');foot(1)
    res=[
    (4,'Quem corre e onde','O perfil das chegadas depende da cobertura de cada informação.',[
        ('54,36%','das chegadas foram femininas','3.704.101 de 6.813.461 chegadas, incluindo as sem classificação de sexo no total. Em 2025, a parcela era de 52,90%.',29,'Consolidado'),
        ('56,94%','das chegadas de rua na faixa de 5 km','3.842.149 de 6.747.479 chegaram em percursos de 5 km a menos de 6 km. O grupo de até 5 km inclui percursos menores.',35,'Consolidado'),
        ('2.034','municípios com chegadas','Em 2025, eram 1.304. A sede é o local da prova, e mudanças de coleta também influenciam a comparação.',58,'Consolidado'),
        ('84,21%','com idade classificável por década','São 5.737.277 chegadas. Em faixas de cinco anos, a cobertura cai para 72,77%.',20,'Consolidado')]),
    (5,'O mercado em três recortes','Uma prova, uma oferta de inscrição e uma conta de atleta são unidades diferentes. Cada uma responde a uma pergunta.',[
        ('48,39%','das chegadas nas 10% maiores provas de rua','As 774 maiores entre 7.732 provas elegíveis somaram 3.264.435 de 6.746.141 chegadas. O porte considera a prova inteira.',72,'Consolidado'),
        ('R$ 90','de mediana da inscrição geral','Em 902 das 12.045 provas elegíveis, identificamos o menor preço geral anunciado. O valor pago depende de lote, kit e outras condições.',79,'Amostral'),
        ('53,23%','das contas vinculadas em duas ou mais provas','São 2.987 de 5.612 contas. As 19.965 chegadas vinculadas representam 0,29% das chegadas nacionais.',27,'Exploratório')])]
    for i,name,lead,points in res:
        start(i,name);header()
        y=title(name,64,100,53)
        y=block(L,y+10,lead,530,60,S,14,P)+28
        step=(685-y)/len(points)
        for j,(v,lab,sub,to,tag) in enumerate(points):
            yy=y+j*step;col_=Y if j%2==0 else A
            rule(yy)
            label(L,yy+23,tag.upper(),col_,size=8.5,ls=.7)
            fit(L,yy+step*.67,v,182,B,64,col_)
            end=block(235,yy+15,lab,330,step*.31,E,15,P,1.18)
            block(235,end+8,sub,337,yy+step-end-12,S,11.9,M,1.27)
            pointer(yy+step-15,'Evidência',to,col_,L,125)
        base('As páginas indicadas detalham os universos de 2026 e as comparações com o mesmo período de 2025. A legenda de confiança está na página 6.');foot(1)
def method():
    start(6,'Como ler os dados');header()
    title('Uma chegada por conclusão',65,83,52)
    block(L,161,'A mesma pessoa pode participar de várias provas. Cada chegada válida entra na soma. O calendário conta eventos, enquanto a análise de recorrência acompanha contas vinculadas.',530,69,S,14,P)
    chart(dict(chart='Do calendário às chegadas',kind='table',head=['Etapa','2025','2026'],rows=[['Provas cadastradas','9.061','12.421'],['Com resultado coletado','4.987','7.969'],['Com chegada elegível','4.985','7.922'],['Chegadas','5.146.648','6.813.461']]),249,432)
    txt(L,478,'Até onde vai cada conclusão?',B,32,P)
    for j,(lab,s) in enumerate([('Consolidado','Valor conferido na base indicada. A cobertura do mercado pode ser parcial.'),('Comparável','As mesmas provas aparecem nos períodos analisados. O filtro favorece eventos recorrentes.'),('Amostral','Há informação para uma parte das provas. As demais podem ter outro perfil.'),('Exploratório','O perfil das contas vinculadas pode influenciar o resultado. É preciso testar a hipótese em outra base.')]):
        yy=498+j*46;rule(yy);txt(L,yy+26,lab,E,13,A)
        block(180,yy+2,s,395,42,S,11.7,P,1.21,True)
    base('Usamos a data final da prova e descontamos cópias confirmadas. Os critérios de mapeamento, coleta e revisão aparecem nas páginas 91 a 96.');foot(2)
def close():
    start(96,'Como citar esta edição');mast(96)
    title('Como citar esta edição',204,70,53)
    block(L,289,'Road Runners. O Brasil que Corre Provas 2026. Estudo anual, edição 800, pacote 11. Dados de 1º de janeiro a 16 de dezembro de 2026. Consolidação de 19 de dezembro de 2026.',537,110,E,16,P,1.4)
    rule(399);label(L,429,'O QUE MUDOU ENTRE EDIÇÕES',Y,size=10)
    block(L,449,'O total nacional permaneceu em 6.813.461 chegadas entre as edições 798 e 800. A revisão do pareamento ampliou o conjunto comparável de 991 para 1.611 provas. Ao comparar números publicados, confira também a edição e o corte.',530,99,S,13.6,P)
    block(L,552,'O último evento com chegadas na base de 2026 é de 13 de dezembro. Ainda falta incluir o período de 17 a 31 de dezembro nos dois anos para fechar o estudo anual.',530,66,S,13.2,M)
    label(L,647,'FONTES E CRÉDITOS',A,size=9.6)
    block(L,662,'Dados e edição da Road Runners. Malha estadual do IBGE, 2022, adaptada em projeção Albers/SIRGAS 2000, CC BY 4.0. Capa do estudo web. Imagens internas geradas com IA para ilustração, sem vínculo com provas específicas.',534,68,S,11,M)
    c.linkURL('https://creativecommons.org/licenses/by/4.0/deed.pt-br',(L,H-725,R,H-662),thickness=0)
    foot(6)
front();toc();summary();method()
for it in items:story(it)
close()
assert c.getPageNumber()==97
c.save()
tmp.cleanup()

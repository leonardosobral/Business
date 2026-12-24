import pymupdf as pdf
from PIL import Image, ImageDraw
import collections,sys
from pathlib import Path
doc=pdf.open(sys.argv[1])
out=Path(sys.argv[2])
assert len(doc)==96
links=collections.Counter()
bad=[]
sizes=[]
for j in range(6):
    a=Image.new('RGB',(1040,1336),'#555555')
    for i in range(16):
        p=doc[j*16+i];n=p.number+1
        pix=p.get_pixmap(matrix=pdf.Matrix(1.2,1.2))
        im=Image.frombytes('RGB',(pix.width,pix.height),pix.samples)
        im.save(out/('p%02d.png'%n))
        im.thumbnail((254,329))
        a.paste(im, (i%4*260,i//4*334))
        text=p.get_text()
        if not text or '\ufffd' in text or 'NaN' in text:print('problem',n)
        seen=[]
        for b in p.get_text('dict',flags=pdf.TEXT_PRESERVE_WHITESPACE)['blocks']:
            for l in b.get('lines',[]):
                for s in l['spans']:
                    if not s['text'].strip(): continue
                    sizes.append(s['size'])
                    rect=pdf.Rect(s['bbox'])
                    x,y=s['origin']
                    if rect.x0<5 or rect.y0<4 or rect.x1>608 or rect.y1>786:bad.append((n,'fora',s['text'][:28]))
                    box=pdf.Rect(rect.x0+1,y-.70*s['size'],rect.x1-1,y+.07*s['size'])
                    for pos,ots in seen:
                        inter=box&pos
                        if inter.get_area()>3:bad.append((n,'overlap',s['text'][:31],ots[:30],round(inter.get_area())))
                    seen.append((box,s['text']))
        for l in p.get_links():
            links[l['kind']]+=1
            if l['kind']==1: assert 0<=l['page']<96
            elif l['kind']==2: assert 'business.roadrunners.run/estudo/anual/' in l['uri'] or 'creativecommons' in l['uri']
            else: print('other',n,l)
    a.save(out/('mont%d.jpg'%j),quality=94)
print('Sumário',len(doc.get_toc()),'links',links,'size',min(sizes),'riscos',len(bad))
for hit in bad[:28]:print(hit)
print('sem links', [p.number+1 for p in doc if not p.get_links()])
import re
toc=doc.get_toc()
assert [t[2] for t in toc]==list(range(1,97))
assert [t[2] for t in toc if t[0]==1]==[1,7,19,29,35,45,51,63,71,79,85,91]
ns=lambda page:{a['page']+1 for a in doc[page-1].get_links() if a['kind']==1}
for i in range(1,97):
    assert 2 in ns(i),i
assert {3,7,19,29,35,45,51,63,71,79,85,91,73,30,76,62,27}<=ns(2)
for i,j in [(7,64),(30,35),(36,37),(47,89),(43,85)]:
    assert j in ns(i) and i in ns(j)
ref=Path('_codex/docs/2026-12-19_mapa_editorial_anual.md').read_text()
expected={int(i):url for i,url in re.findall(r'^\| (\d+) \| \[[^\]]+\]\((https[^)]+)\)',ref,re.M)}
urls={a['uri'] for p in doc for a in p.get_links() if a['kind']==2 and 'business.roadrunners.run' in a['uri']}
assert urls=={expected[i] for i in range(1,118)}
assert not bad
print(len(urls),'quadros da edição, capítulos e remissões conferidos.')
def painel(numeros,ncol,largura,arquivo):
    gutter=16
    pix=doc[0].get_pixmap(matrix=pdf.Matrix(largura/612,largura/612))
    xw,yh=pix.width+gutter,pix.height+gutter
    sheet=Image.new('RGB',(xw*ncol+gutter,yh*((len(numeros)-1)//ncol+1)+gutter),'#373737')
    for i,n in enumerate(numeros):
        pg=doc[n-1].get_pixmap(matrix=pdf.Matrix(largura/612,largura/612))
        sheet.paste(Image.frombytes('RGB',(pg.width,pg.height),pg.samples),(i%ncol*xw+gutter,i//ncol*yh+gutter))
    sheet.save(out/arquivo,quality=96,subsampling=0)
painel([1,7,19,29,35,45,51,63,71,79,85,91],4,447,'amostra.jpg')
painel([3,12,23,31,36,37,50,57,65,78,81,96],4,447,'graficos.jpg')

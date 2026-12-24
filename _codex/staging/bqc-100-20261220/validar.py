"""Conferência de edição, links, anexos, navegação e equivalência dos arquivos."""
from pypdf import PdfReader
import sys,json,re,base64,html
from pathlib import Path
tmp=Path(sys.argv[1]); w=tmp/'index.html'
d=Path(__file__).resolve().parent
pdf=tmp/'livro.pdf'
r=PdfReader(pdf)
assert len(r.pages)==101
assert len(r.named_destinations)==101
for id,dest in r.named_destinations.items():
    assert id=='/p'+str(r.get_destination_page_number(dest)+1)
web=w.read_text()
assert web.count('<section class="tela ')==101
catalog='https://business.roadrunners.run/estudos/'
editions={catalog+'?produto='+book for book in ('elas','meias','interior','maratonas')}
editions.add(catalog+'?produto=colecao-2027')
ref=Path('_codex/docs/2026-12-19_mapa_editorial_anual.md').read_text()
refs={int(i):url for i,url in re.findall(r'^\| (\d+) \| \[[^\]]+\]\((https[^)]+)\)',ref,re.M)}
all_ext=set()
edges=set()
for i,page in enumerate(r.pages,1):
    assert page.mediabox.width==612 and page.mediabox.height==792
    assert len(page.extract_text())>55
    chunk=web.split(f'id="p{i}" data-title=')[1].split('</section>')[0]
    dests=set();urls=set()
    for a in page.get('/Annots',[]):
        obj=a.get_object()
        if '/Dest' in obj:
            loc=str(obj['/Dest'])
            assert loc in r.named_destinations
            dests.add(int(loc[2:]))
            edges.add((i,int(loc[2:])))
        else:
            url=str(obj['/A']['/URI'])
            all_ext.add(url);urls.add(url)
    assert urls=={html.unescape(u) for u in re.findall('href="(https://[^"]+)"',chunk)},(i,urls)
    assert {int(x) for x in re.findall('href="#p([0-9]+)"',chunk)}==dests,(i,dests)
    if 85<i<=100:assert 85 in dests and 2 in dests
    if i==101:assert urls==editions and dests=={1,2}
    else:assert not urls.intersection(editions)
assert all_ext=={refs[i]for i in range(1,118)}|editions
assert {p for p,q in edges if q==101}=={2,32,46,56,78,100}
for n in range(86,101):assert (85,n) in edges
for f in ['inicio','percurso','negocio']:
    for t in json.loads((d/(f+'.json')).read_text()):
        if 'a' in t:
            i=t['p'];j=t['a']+85
            assert (i,j) in edges and (j,i) in edges
name='Brasil-que-Corre-Provas-2026-Completo'
out=Path('output/pdf')
assert (out/(name+'.pdf')).read_bytes()==pdf.read_bytes()
offline=(out/(name+'.html')).read_text()
assert offline==web.replace('pdf.cfm?ano=2026','data:application/pdf;base64,'+base64.b64encode(pdf.read_bytes()).decode())
print(len(r.pages),'páginas,',len(r.named_destinations),'destinos,',len(edges),'ligações internas,',len(all_ext-editions),'consultas e',len(editions),'links de coleção. PDF e web equivalentes.')

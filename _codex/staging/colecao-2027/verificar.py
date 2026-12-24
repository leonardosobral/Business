from pathlib import Path
from pypdf import PdfReader
import json
specials=json.loads(Path(__file__).with_name('especiais.json').read_text())
pub=Path('estudos/colecao')
catalog='https://business.roadrunners.run/estudos/'
approved={catalog+'?produto=colecao-2027',catalog+'?interesse=editorial','https://roadrunners.run/brasilquecorreprovas/web/?ano=2025&fonte=publicado'}
for d in specials:
    p=PdfReader(pub/'amostras'/(d['id']+'.pdf'))
    assert len(p.pages)==3
    assert d['big'] in p.pages[1].extract_text()
    links=set()
    for page in p.pages:
        assert (page.mediabox.width,page.mediabox.height)==(540,720)
        for note in page.get('/Annots',[]):
            links.add(note.get_object()['/A']['/URI'])
    assert links==approved,links
    print(d['title'], 'OK')
    assert (pub/(d['id']+'.html')).read_text().count('amostras/'+d['id']+'.pdf')==1
for f in pub.glob('*.html'):
    assert all(x not in f.read_text() for x in ('/estudo/anual/', '?colecao=', '?especial=', 'edicao=800', 'pacote=', 'lancamento/', 'R$'))
print('Amostras públicas verificadas.')

"""Resumo gratuito. Montagem isolada dos seis destaques e coleção em nove páginas."""
from pathlib import Path
from reportlab.graphics.barcode.qrencoder import QRCode,QRErrorCorrectLevel
import base64,html,json,math,subprocess,sys,re
src=Path(__file__).resolve().parent
tmp=Path(sys.argv[1]).resolve()
tmp.mkdir(exist_ok=True,parents=True)
full=src.parent/'bqc-100-20261220'
art=src.parent/'bqc-pdf96-20261220'
pilot=src.parent/'bqc-foto-piloto-v2'
out=Path('output/pdf')
name='Brasil-que-Corre-Provas-2026-Resumo-Gratuito'
notice='https://business.roadrunners.run/estudos/?interesse=anual'
home='https://business.roadrunners.run/estudos/'
catalog=home+'?produto=colecao-2027'
specials={'elas':('Elas correm','Março'),'meias':('O Brasil dos 21 km','Abril'),'interior':('O Brasil corre no interior','Maio'),'maratonas':('Maratonas do Brasil','Agosto')}
allowed={notice,catalog}|{home+'?produto='+code for code in specials}
data={t['p']:t for f in ['inicio','percurso','negocio'] for t in json.loads((full/(f+'.json')).read_text())}
# Guardar os denominadores junto das chamadas. Uma atualização exige rever a narrativa e os nomes dos recortes.
assert data[3]['big']=='6.813.461' and '7.922' in data[83]['note']
assert data[52]['big']=='68,43%' and data[52]['rows'][0][0]=='Sul'
assert data[29]['big']=='93,4%' and '1.611' in data[29]['note']
assert data[40]['big']=='28,2%' and '3.812.962' in data[40]['note']
assert data[71]['big']=='95,7%' and '279' in data[71]['note']
assert data[58]['big']=='960.988' and 'novembro' in data[58]['caption']
assert all(data[i]['a']==a for i,a in [(3,15),(52,10),(29,6),(40,8),(71,13),(58,11)])
def encode(path,mime):
    return f'data:{mime};base64,'+base64.b64encode(path.read_bytes()).decode('ascii')
def link(p,label,cls=''):
    return f'<a class="{cls}" href="#p{p}">{label}</a>'
def qr(dest=notice):
    q=QRCode(None,QRErrorCorrectLevel.M)
    q.addData(dest);q.make()
    dim=len(q.modules)+8
    path=''.join(f'M{x+4} {y+4}h1v1h-1z'for y,row in enumerate(q.modules)for x,b in enumerate(row)if b)
    return f'<svg class="qr" viewBox="0 0 {dim} {dim}" role="img" aria-label="QR Code para abrir o site do estudo" shape-rendering="crispEdges"><rect width="{dim}" height="{dim}" fill="white"/><path fill="black" d="{path}"/></svg>'
def oval():
    parts=''.join(f'<rect x="{x}" y="{x}" width="{660-2*x}" height="{300-2*x}" rx="{150-x}" fill="none" stroke="#f8f3e9" opacity=".21" stroke-width="8"/>'for x in [8,21,34,47,60])
    return f'''<div class="stadium"><svg viewBox="0 0 660 300" aria-hidden="true">{parts}
    <path d="M160 34h350a116 116 0 0 1 0 232H150a116 116 0 0 1 0-232Z" pathLength="100" fill="none" stroke="#f4b120" stroke-width="10" stroke-dasharray="95.7 4.3"/><path d="M160 0v70" stroke="white" stroke-width="3"/></svg><strong>95,7%</strong></div>'''
def bib():
    return '''<div class="ticket"><div>Chegadas no Brasil　 /　 2026</div><strong>6.813.461</strong><i></i></div>'''
def mapa():
    states=[json.loads(l.strip().rstrip(',')) for l in Path('estudo/anual/cartografia.js').read_text().splitlines() if l.strip().startswith('{"uf"')]
    assert len(states)==27 and {s['uf'] for s in states if s['region']=='Sul'}=={'PR','SC','RS'}
    shape=''.join(f'<path d="{s["path"]}" fill="{("#f4b120" if s["region"]=="Sul" else "#85ced1")}" />'for s in states)
    return f'''<svg class="brasil" viewBox="0 0 600 612" role="img" aria-label="Brasil com Paraná, Santa Catarina e Rio Grande do Sul em amarelo">
    <g stroke="#0d2120" stroke-width="2.6" stroke-linejoin="round">{shape}</g></svg>'''
def watch():
    marks=[]
    for i in range(60):
        x=math.sin(math.pi*i/30)
        y=-math.cos(math.pi*i/30)
        r=135 if i%5==0 else 143
        marks.append(f'<path d="M{180+153*x:.3f} {220+153*y:.3f} L{180+r*x:.3f} {220+r*y:.3f}" stroke-width="{4 if i%5==0 else 2}"/>')
    return f'''<div class="relogio"><svg viewBox="0 0 360 400" role="img" aria-label="Cronômetro com 28,2% da volta em aqua">
    <g fill="#121212"><rect x="166" y="10" width="28" height="38"/><rect x="148" y="2" width="64" height="21" rx="5"/><rect x="274" y="66" width="44" height="25" rx="4" transform="rotate(40 296 78)"/><circle cx="180" cy="220" r="179"/></g>
    <g stroke="#f6f3ea">{''.join(marks)}</g>
    <circle cx="180" cy="220" r="165" fill="none" stroke="#464646" stroke-width="10"/>
    <circle cx="180" cy="220" r="165" transform="rotate(-90 180 220)" pathLength="100" fill="none" stroke="#85ced1" stroke-width="10" stroke-dasharray="28.2 71.8"/>
    </svg><strong>28,2%</strong></div>'''
def arrow():
    return '''<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M2 12h19m-8-8 8 8-8 8" fill="none" stroke="currentColor" stroke-width="2.1"/></svg>'''
def invitation():
    return f'''<div class="invitation">
    <a class="notify" href="{notice}" target="_blank" rel="noopener noreferrer">Quero o aviso de lançamento {arrow()}</a>
    <p>Entre com o Google e confirme o aviso por e-mail. Você receberá o preço e as condições de compra.</p>
    </div>'''
def gallery():
    # Somente as quatro miniaturas rasterizadas saem no resumo. Sem texto, links ou objetos do PDF original.
    original=out/'Brasil-que-Corre-Provas-2026-Completo.pdf'
    selected=[(18,'Quem corre'),(33,'Ritmo'),(25,'Intervalo'),(73,'Maratonas')]
    tiles=[]
    for n,caption in selected:
        path=tmp/f'amostra-{n}'
        subprocess.run(['pdftoppm','-f',str(n),'-l',str(n),'-scale-to','300','-singlefile','-jpeg','-jpegopt','quality=87',str(original),str(path)],check=True)
        data_uri=encode(path.with_suffix('.jpg'),'image/jpeg')
        tiles.append(f'<figure><img alt="{caption}, página {n} da edição completa" src="{data_uri}"><figcaption><span>{caption} · </span><b>p. {n}</b></figcaption></figure>')
    return '<div class="amostras">'+''.join(tiles)+'</div>'
def collection():
    art=[]
    for code,(label,month) in specials.items():
        cover=encode(Path('estudos/colecao/capas')/(code+'.jpg'),'image/jpeg')
        art.append(f'<a href="{home}?produto={code}" target="_blank" rel="noopener noreferrer"><img src="{cover}" alt="{label}"><b>{month}　↗</b></a>')
    return f'''<div class="pitch">
    <div class="tag">Estudos especiais　 /　 2027</div>
    <h1>A corrida não<br><em>termina aqui.</em></h1>
    <p class="lead">Quatro olhares sobre a corrida no Brasil.</p></div>
    <div class="livros">{''.join(art)}</div>
    <div class="offer"><p>Lançamentos previstos para 2027. Escolha um especial ou o passe anual.</p>
    <div class="conversion"><div class="invitation"><a class="notify" href="{catalog}" target="_blank" rel="noopener noreferrer">Conheça a coleção {arrow()}</a>
    <p>Leia as amostras grátis e receba avisos dos próximos lançamentos.</p></div>
    <a class="scan" href="{catalog}" target="_blank" rel="noopener noreferrer">{qr(catalog)}</a></div></div>'''
def finish():
    return f'''<div class="pitch">
    <div class="tag">Edição completa　 /　 Web + PDF</div>
    <h1>Por dentro da<br><em>edição completa.</em></h1>
    <p class="lead">Como seu tempo se compara ao de quem corre a mesma distância?</p></div>
    {gallery()}
    <div class="offer"><p>11 capítulos e 15 anexos sobre provas, ritmos e regiões.</p>
    <div class="conversion">{invitation()}<a href="{notice}" class="scan" target="_blank" rel="noopener noreferrer">{qr()}</a></div></div>
    <p class="source">Fonte · Road Runners, <i>O Brasil que Corre Provas 2026</i>. Corte parcial de 1º/1 a 16/12 de cada ano, por data de encerramento. Mapa do IBGE, 2022, adaptado em Albers/SIRGAS 2000, CC BY 4.0. Imagens internas ilustrativas geradas com IA.</p>'''
# A chamada editorial leva à apresentação da oferta, nunca às rotas administrativas da edição de trabalho.
stories=[
 ('Abertura','Abertura','O Brasil que Corre Provas 2026','capa night',
  '''<div class="tag">Estudo anual　/　Resumo gratuito</div>
  <h1>O Brasil<br>que corre<br><em>provas</em> <b>2026</b></h1>
  <p class="lead">Resultados parciais de 1º de janeiro a 16 de dezembro</p>''',None),
 ('Panorama','Brasil','Quantas vezes cruzamos a linha de chegada?','sedes water',
  f'''<div class="pitch"><div class="tag">Panorama　 /　 2026</div>
  <h2>Quantas vezes<br><em>cruzamos a linha?</em></h2></div>
  <figure>{bib()}</figure>
  <p class="lead">Esse foi o total de chegadas em 7.922 provas no Brasil até 16 de dezembro.</p>
  <p class="note">Se você terminou três provas com resultado válido, entrou três vezes nessa conta.</p>''',
  ('Panorama','Quanto cresceram as chegadas nas mesmas provas?',4)),
 ('Geografia','Brasil','Onde o interior supera as capitais?','geografia petrol',
  f'''<div class="pitch"><div class="tag">Geografia　 /　 Corridas de rua</div>
  <h2>No Sul, o interior<br><em>vai na frente.</em></h2></div>
  <figure>{mapa()}<figcaption><strong>68,43%</strong><p>das chegadas de rua no Sul aconteceram fora das capitais.</p></figcaption></figure>
  <p class="note">Só no Sul o interior passou da metade. Vale a sede da prova. Fora da capital, até as cidades da região metropolitana contam como interior.</p>''',
  ('Geografia','Quanto o interior representa na sua região?',52)),
 ('Mulheres','Quem corre','Quem puxou o crescimento?','elas night',
  '''<div class="pitch"><div class="tag">Participação feminina　 /　 2025 e 2026</div>
  <h2>Quem puxou<br><em>o crescimento?</em></h2>
  <strong class="hero">93,4%</strong>
  <p class="lead">do aumento das chegadas veio das mulheres.</p></div>
  <p class="note">Comparamos as mesmas 1.611 provas nos dois anos. De cada 100 chegadas a mais, cerca de 93 foram de mulheres.</p>''',
  ('Participação feminina','Em quais distâncias elas são maioria?',30)),
 ('Ritmo','Ritmo e preço','5 km em meia hora?','tempo sun',
  f'''<div class="pitch"><div class="tag">Ritmo　 /　 Corridas de rua</div>
  <h2>5 km em<br><em>meia hora?</em></h2></div>
  <figure>{watch()}</figure>
  <p class="lead">das chegadas nos 5 km foram em até 30 minutos.</p>
  <p class="note">A conta inclui quem marcou 30 minutos cravados. São 3.812.962 tempos líquidos válidos em percursos de 5 km exatos.</p>''',
  ('Tempos e ritmos','E nos 10 km, quantos chegam em até uma hora?',93)),
 ('Inscrições','Ritmo e preço','De 5 para 10 km. E o preço?','preco night',
  f'''<div class="pitch"><div class="tag">Inscrições　 /　 2026</div>
  <h2>De 5 para 10 km.<br><em>E o preço?</em></h2></div>
  <figure>{oval()}</figure>
  <p class="lead">das 279 provas com as duas ofertas anunciaram o mesmo preço mínimo na categoria geral.</p>
  <p class="note">O valor anunciado pode diferir do que o atleta pagou.</p>''',
  ('Inscrições','Quanto separa a oferta de entrada da inscrição geral?',72)),
 ('Calendário','Calendário','O mês com mais chegadas','data night',
  '''<div class="pitch"><div class="tag">Calendário　 /　 2026</div>
  <h2>Quase um milhão<br><em>em um mês.</em></h2>
  <strong class="hero">960.988</strong>
  <p class="lead">chegadas em novembro, o mês mais movimentado do ano até aqui.</p></div>
  <p class="note">Cada prova entra no mês em que terminou. Dezembro inclui só os primeiros 16 dias.</p>''',
  ('Calendário','Qual fim de semana reuniu mais provas no calendário?',60)),
 ('Edição completa','Edição completa','Por dentro da edição completa','finale petrol',finish(),None),
 ('Coleção 2027','Coleção 2027','A corrida não termina aqui','colecao finale',collection(),None)]
def section(i,rec):
    short,chapter,title,cls,body,hook=rec
    prefix=f'{i-1:02d}　/　'if hook else ''
    label=prefix+short
    if hook:
        topic,question,page=hook
        box=link(8,f'<span><small>Na edição completa <i>　/　{topic}</i>　·　p. {page}</small><b>{question}</b></span>'+arrow(),'hook')
    elif i==1:
        box=''
    else:
        box=''
    head=f'<header class="folio">{link(1,"","mark")}<span>{label}</span></header>'
    end='Resumo gratuito　 /　 2026'if i<8 else (link(9,'Coleção 2027　→') if i==8 else link(1,'Voltar à capa'))
    bottom=f'<footer><span>Parcial　/　1 jan a 16 dez 2026</span><span>{end}</span><b>{i:02d}</b></footer>'
    if i==1:
        head='<header class="folio">'+link(2,'','mark')+'<span>Abertura</span></header>'
        bottom='<footer><span>Parcial　/　16 dez 2026</span>'+link(2,'Ler o resumo　→','start')+'<b>01</b></footer>'
    photo='<div class="crop" aria-hidden="true"><div></div></div>' if i in [1,4,6,7] else ''
    return f'''<section class="tela {cls} s{i}" id="p{i}" data-title="{title}" data-chapter="{chapter}"><div class="frame">{photo}{head}<article>{body}</article>{box}{bottom}</div></section>'''
content='\n'.join(section(i,s)for i,s in enumerate(stories,1))
logo=encode(Path('estudos/leitor/assets/road-runners.png'),'image/png')
fonts=(pilot/'app.css').read_text().splitlines()[:2]
style='\n'.join(fonts)+'\n'+(src/'resumo.css').read_text()+'\n.mark{background-image:url("'+logo+'")}\n'
for f in ['body','display']:
    style=style.replace('asset:'+f,encode(Path('assets/fonts/runpro-public')/(f+'.woff2'),'font/woff2'))
shell=(pilot/'leitor.html').read_text()
shell=shell.replace('Brasil-que-Corre-2026-Piloto-Fotografia.pdf',name+'.pdf').replace('O Brasil que Corre Provas 2026','O Brasil que Corre Provas 2026 · Resumo gratuito')
shell=shell.replace('Baixar PDF','Baixar resumo gratuito em PDF').replace('<!--CONTEUDO-->',content).replace('<!--LOGO-->',logo)
shell=shell.replace('<a id="rr-appendix" hidden>Anexos</a>','')
shell=shell[:shell.index(' const annex=')]+shell[shell.index(' function update(i){'):]
shell=shell.replace("make('b',pad(chapters.length+1),a);a.append(chapter);","a.append(chapter);")
shell=shell.replace("const group=chapters.filter(g=>g.start<=i).pop();","""const group=chapters.filter(g=>g.start<=i).pop();
   tabs.scrollLeft+=group.a.getBoundingClientRect().left-tabs.getBoundingClientRect().left-(tabs.clientWidth-group.a.offsetWidth)/2;""")
shell=shell.replace('   e.preventDefault();navigate(i);',"""   e.preventDefault();
   if(a.matches('.hook')) {
     const ret=$('#p8 footer a');
     if(!ret.dataset.collection){ret.after(ret.cloneNode(true));ret.dataset.collection='yes'}
     ret.href='#'+pages[current].id;ret.textContent='← Página '+pad(current+1);
   }
   navigate(i);""")
shell=shell.replace('<body>','<body class="resumo">')
shell=shell.replace('if(menu.open||e.altKey','if(document.querySelector("dialog[open]")||e.altKey')
shell=shell.replace('</body>',(src/'amostras.html').read_text()+'</body>')
# Apenas as imagens usadas pelo resumo, sem consultas, anexos ou PDF integral.
assets={'capa':Path('estudo/anual/capa-2026.webp'),'elas':art/'dupla.png','preco':full/'fotos7.png','data':art/'fotos2.png'}
def css(press=False):
    main=style
    for cls,original in assets.items():
        suffix='jpg' if press else 'webp'
        target=tmp/(cls+'-'+original.stem+'.'+suffix)
        if not target.exists() or original.stat().st_mtime>target.stat().st_mtime:
            if press:subprocess.run(['sips','-s','format','jpeg','-s','formatOptions','92',str(original),'--out',str(target)],check=True,stdout=subprocess.DEVNULL)
            elif original.suffix=='.webp':target.write_bytes(original.read_bytes())
            else:subprocess.run(['cwebp','-q','90','-quiet',str(original),'-o',str(target)],check=True)
        main+='\n.'+cls+' .crop div{background-image:url("'+encode(target,'image/jpeg'if press else'image/webp')+'")}'
    return main
web=shell.replace('<!--ESTILOS-->',css())
(tmp/'index.html').write_text(web.replace('<!--PDF-->','pdf.cfm?ano=2026'))
press=shell.split('<body')[0].replace('<!--ESTILOS-->',css(True))
(tmp/'print.html').write_text(press+'<body class="resumo"><main id="leitura">'+content+'</main></body></html>')
if '--deliver' in sys.argv:
    from pypdf import PdfReader
    pdf=tmp/'resumo.pdf'
    r=PdfReader(pdf)
    assert len(r.pages)==9
    assert web.count('<figure><img alt=')==4
    assert 'class="amostras"' in web
    assert 0 < len(pdf.read_bytes()) < 8_000_000
    for idx,page in enumerate(r.pages,1):
        links=[x.get_object()for x in page.get('/Annots',[])]
        assert page.mediabox.width==612 and page.mediabox.height==792
        assert len(page.extract_text())>90
        for it in links:
            if '/Dest' in it:
                n=int(it['/Dest'][2:])
                assert 1<=n<=9 and r.get_destination_page_number(r.named_destinations[it['/Dest']])+1==n
            else:assert it['/A']['/URI'] in allowed
        if 2<=idx<=7:assert any(l.get('/Dest')=='/p8'for l in links)
        if idx==8:assert any(l.get('/A',{}).get('/URI')==notice for l in links)
    assert set(re.findall(r'href="(https?://[^"]+)"',web))==allowed
    assert all(x not in web for x in ('/estudo/anual/','pacote=','edicao=','/lancamento/','Completo.pdf','data:application/pdf','#p85','anexos.json'))
    (out/(name+'.html')).write_text(web.replace('<!--PDF-->',encode(pdf,'application/pdf')))
    (out/(name+'.pdf')).write_bytes(pdf.read_bytes())
    print('9 páginas, seis chamadas para a edição completa, quatro especiais e dois destinos de lançamento.')

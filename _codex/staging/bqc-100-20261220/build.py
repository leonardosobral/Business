"""Edição de leitura 800/11. Executar a partir da raiz de Business."""
import base64, html,json,re,subprocess,sys
from reportlab.graphics.barcode.qrencoder import QRCode,QRErrorCorrectLevel
from pathlib import Path
d=Path(__file__).resolve().parent
tmp=Path(sys.argv[1]).resolve()
tmp.mkdir(exist_ok=True,parents=True)
pilot=d.parent/'bqc-foto-piloto-v2'
prev=d.parent/'bqc-pdf96-20261220'
name='Brasil-que-Corre-Provas-2026-Completo'
def load(f,base=d):
    return json.loads((base/(f+'.json')).read_text())
old={t['p']:t for f in ['panorama','pessoas','territorios','mercado'] for t in load(f,prev)}
pages=load('inicio')+load('percurso')+load('negocio')
ann=load('anexos')
assert [t['p'] for t in pages]==list(range(1,85))
assert [t['n'] for t in ann]==list(range(1,16))
pages.append(dict(p=85,kind='directory',title='Índice dos anexos'))
pages.extend(dict(t,p=t['n']+85,kind='appendix')for t in ann)
pages.append(dict(p=101,kind='collection',title='A corrida não termina aqui'))
library='https://business.roadrunners.run/estudos/'
catalog=library+'?produto=colecao-2027'
specials={
    32:('elas','Elas correm','Março','Em quais cidades as mulheres já são maioria?'),
    46:('meias','O Brasil dos 21 km','Abril','Quem completa a meia em até duas horas?'),
    56:('interior','O Brasil corre no interior','Maio','Onde as provas do interior ganham público?'),
    78:('maratonas','Maratonas do Brasil','Agosto','Quais maratonas têm mais chegadas abaixo de quatro horas?'),
}
ref=Path('_codex/docs/2026-12-19_mapa_editorial_anual.md').read_text()
refs={int(i):url for i,url in re.findall(r'^\| (\d+) \| \[[^\]]+\]\((https[^)]+)\)',ref,re.M)}
assert len(refs)>=117
def esc(s):return html.escape(str(s))
def jump(p,label,cl=''):
    return f'<a class="{cl}" href="#p{p}">{label}</a>'
def ext(i,label):
    assert 1<=i<=117
    return f'<a href="{esc(refs[i])}" target="_blank" rel="noopener">{esc(label)} <span>↗</span></a>'
def uri(p,mime):
    return 'data:'+mime+';base64,'+base64.b64encode(Path(p).read_bytes()).decode()
def webp(path):
    output=tmp/(path.stem+'.webp')
    if not output.exists() or path.stat().st_mtime>output.stat().st_mtime:
        subprocess.run(['cwebp','-quiet','-q','89',str(path),'-o',str(output)],check=True)
    return uri(output,'image/webp')
logo=uri('estudos/leitor/assets/road-runners.png','image/png')
fonts=Path('assets/fonts/runpro-public')
style='\n'.join((pilot/'app.css').read_text().splitlines()[:2])
for font in ['body','display']:style=style.replace('asset:'+font,uri(fonts/(font+'.woff2'),'font/woff2'))
style+='\n'+(d/'estilo.css').read_text()+'\n'
assets={'capa':uri('estudo/anual/capa-2026.webp','image/webp')}
for i in range(1,9):
    im=(prev if i<5 else d)/f'fotos{i}.png'
    assets[str(i)]=webp(im)
for f in ['50-mais','chegada','rodizio','dupla']:
    assets[f]=webp((prev if f=='dupla' else pilot)/(f+'.png'))
for k,v in assets.items():style+=f'.bg{k}{{background-image:url("{v}")}}\n'
style+='.brand{background-image:url("'+logo+'")}'
for key,_,_,_ in specials.values():
    artwork=Path('estudos/colecao/capas')/(key+'.jpg')
    style+='.art-'+key+'{background-image:url("'+uri(artwork,'image/jpeg')+'")}'
# Each triptych is used whole. A CSS viewport selects the photographic strip.
photos={1:('capa',0,86),3:(1,1,47),7:(2,2,48),11:(8,1,55),15:(1,2,55),
17:(3,1,73),19:('50-mais',0,66),22:('rodizio',0,50),27:('chegada',0,50),29:('dupla',0,50),
33:(5,1,53),36:(5,2,50),39:(5,3,42),43:(6,1,53),44:(1,1,80),47:(2,1,58),
51:(6,2,50),54:(6,3,50),57:(3,2,68),60:(7,1,50),63:(3,3,52),66:(7,2,50),
69:(4,2,60),71:(7,3,53),73:(2,3,70),76:(8,2,55),79:(4,3,67),82:(8,3,50),84:(4,1,69),85:(1,3,75)}
def pic(p):
    if p not in photos:return ''
    k,band,x=photos[p]
    y,scale=50,100
    if band:
        a,b=([(.0,.35),(.354,.668),(.674,1)] if k==4 else [(0,1/3),(1/3,2/3),(2/3,1)])[band-1]
        y=50*(a+b)
        scale=100/(b-a-.018)
    return f'<div class="crop" aria-hidden="true"><div class="bg{k}" style="height:{scale:.3f}%;top:{50-y*scale/100:.3f}%;background-position:{x}% {y:.3f}%"></div></div>'
chap={1:'Abertura',7:'Panorama',17:'Quem corre',27:'Participação feminina',33:'Distâncias e ritmo',
43:'Meias maratonas',47:'Geografia',57:'Calendário',63:'Porte e organização',69:'Inscrições',73:'Maratonas',79:'Fontes e revisão',85:'Anexos',101:'Coleção 2027'}
opener={7:'O que muda quando acompanhamos as mesmas provas de um ano para o outro?',17:'A idade aparece nos resultados. Os hábitos aparecem nas contas de quem corre.',27:'Da linha de chegada no país à distância em que elas são maioria.',33:'Os percursos mais curtos lideram. O relógio conta outra parte da história.',43:'Onde os 21 km crescem e com quais distâncias dividem a rua?',47:'Uma viagem da região da prova às cidades que entraram no mapa.',57:'Há meses de pico e fins de semana em que várias provas dividem a cidade.',63:'As provas mais comuns e as que reúnem mais gente têm portes diferentes.',69:'O que o preço anunciado revela sobre o custo de largar?',73:'Quem completa os 42 km e onde ficam as maiores linhas de chegada?',79:'Como contamos as chegadas e o que ainda pode mudar até o fechamento.'}
aLabels=['Como comparamos as provas','Percursos que mudaram','Quatro anos de chegadas','Idades e gerações','Hábitos e retorno','Participação feminina','Faixas de distância','Tempos e ritmos','Meias maratonas','Regiões e sedes','Datas e coincidências','Porte e organização','Preços e ofertas','Maratonas','Fontes e revisão']
def listing(items):
    return '<nav class="items">'+''.join(jump(p,f'<b>{i}</b><span>{esc(label)}</span><small>{p:02d}</small>')for i,p,label in items)+'</nav>'
def idx(t):
    if t['p']==2:
        return '<h1>Sumário</h1>'+listing([('00',3,'O ano em perspectiva'),('→',5,'Quatro pistas para ler o ano')]+[({85:'A',101:'+'}.get(p,f'{i:02d}'),p,v)for i,(p,v) in enumerate(chap.items())if p>1])
    return '<h1>Anexos</h1>'+listing([(f'{i:02d}',85+i,label)for i,label in enumerate(aLabels,1)])
def guide():
    routes=[('Organização','Porte das provas',64),('Marcas','Perfil por idade',18),('Patrocínio','Maior público',65),('Prefeituras','Cidades e sedes',50),('Assessorias','Ritmo nos 5 km',40),('Imprensa','Saldo nacional',8)]
    return '<h2>Por onde <em>começar?</em></h2><p class="cap">Escolha um assunto ou siga a sequência dos capítulos. Cada destaque indica onde conferir os cálculos.</p>'+listing([(k,p,l)for k,l,p in routes])+'<div class="tools"><h3>Consultar no Business</h3><nav>'+''.join(ext(i,l) for i,l in enumerate(['Síntese','Método','Roteiros','Comparar','Exportar dados','Edições'],1))+'</nav></div>'
def summary():
    return '<h2>Quatro pistas <em>para ler o ano</em></h2><div class="pistas">'+''.join(jump(p,f'<b>{v}</b><span>{s}</span><small>p. {p}</small>') for p,v,s in [(18,'53%','das chegadas são de quem tem de 30 a 49 anos.'),(28,'54,36%','das chegadas no Brasil são de mulheres.'),(34,'56,94%','das chegadas de rua com distância válida estão na faixa dos 5 km.'),(58,'Novembro','liderou em provas cadastradas e em chegadas.')])+'</div>'
def title(s):
    ss=s.split()
    n=min(range(1,len(ss)),key=lambda i:abs(len(' '.join(ss[:i]))-len(s)*.53)) if len(ss)>1 else 1
    return ' '.join(ss[:n])+' <em>'+' '.join(ss[n:])+'</em>'
def appendix(t):
    n=t['n']
    ids=[p['p'] for p in pages if p.get('a')==n or (p['p']==84 and n==15)]
    assert ids
    links=''.join(ext(i,l)for i,l in t['web'])
    ret=''.join(jump(p,f'{p:02d}') for p in ids)
    h=''.join(f'<th scope="col">{esc(c)}</th>'for c in t['head'])
    r=''.join('<tr>'+''.join(f'<td>{esc(c)}</td>'for c in row)+'</tr>'for row in t['rows'])
    return f'''<div class="intro"><div class="kicker">Anexo {n:02d}</div><h2>{t['title']}</h2><p>{t['intro']}</p></div>
    <table><thead><tr>{h}</tr></thead><tbody>{r}</tbody></table>
    <div class="method"><h3>{t['sub']}</h3><p>{t['note']}</p></div>
    <div class="tools"><h3>Consultar no Business</h3><nav>{links}</nav></div>
    <div class="backs">Voltar às páginas <nav>{ret}</nav></div>'''
def close():
    return '''<h2>Como citar <em>esta edição</em></h2><blockquote>Road Runners. <i>O Brasil que Corre Provas 2026.</i> Edição 800, pacote 11. Resultados de 1º de janeiro a 16 de dezembro de 2026.</blockquote>
    <p class="cap">A edição é parcial. Ao comparar dois anos, use o mesmo intervalo e informe se a análise considera todas as provas ou só as que se repetem.</p>
    <p class="note">Dados e edição da Road Runners. Malha do IBGE, 2022, adaptada em Albers/SIRGAS 2000, CC BY 4.0. Imagens internas geradas com IA para ilustração, sem vínculo com provas específicas.</p>'''+'<div class="tools"><nav>'+ext(6,'Histórico de edições')+jump(100,'Anexo 15 · Fontes e revisão　→')+'</nav></div>'
def next_reading(page):
    key,book,_,question=specials[page]
    return jump(101,f'''<span class="volume art-{key}" aria-hidden="true"></span>
        <span><small>Especial　/　{esc(book)}</small><strong>{esc(question)}</strong></span>
        <b>Coleção · p. 101　→</b>''','to-collection')
def qr():
    q=QRCode(None,QRErrorCorrectLevel.M)
    q.addData(catalog);q.make()
    dim=len(q.modules)+8
    path=''.join(f'M{x+4} {y+4}h1v1h-1z' for y,row in enumerate(q.modules) for x,b in enumerate(row) if b)
    return f'<svg viewBox="0 0 {dim} {dim}" role="img" aria-label="QR Code da coleção 2027" shape-rendering="crispEdges"><rect width="{dim}" height="{dim}" fill="white"/><path fill="black" d="{path}"/></svg>'
def collection():
    covers=''.join(f'''<a href="{library}?produto={key}" target="_blank" rel="noopener noreferrer">
        <span class="volume art-{key}" role="img" aria-label="{esc(book)}"></span>
        <span>{month} <b aria-hidden="true">↗</b></span></a>''' for key,book,month,_ in specials.values())
    return f'''<div class="next-head"><div class="kicker">Estudos complementares　/　2027</div>
        <h1>A corrida não<br><em>termina aqui.</em></h1>
        <p>Quatro temas desta edição ganham estudos próprios. Veja as datas previstas.</p></div>
        <nav class="specials" aria-label="Estudos previstos para 2027">{covers}</nav>
        <div class="catalog">
        <div><p>Cada especial poderá ser adquirido separadamente ou com o passe anual.</p>
        <a class="view-catalog" href="{catalog}" target="_blank" rel="noopener noreferrer">Conheça a coleção <span aria-hidden="true">↗</span></a></div>
        <a class="qr" href="{catalog}" target="_blank" rel="noopener noreferrer">{qr()}</a></div>'''
def svg(w,h,contents,label):
    return f'<svg viewBox="0 0 {w} {h}" role="img" aria-label="{esc(label)}" xmlns="http://www.w3.org/2000/svg">{contents}</svg>'
def dots():
    s=''
    for i,(num,label) in enumerate([(408,'Brasil'),(745,'Provas comparáveis')]):
        x=i*354
        color='var(--pop)' if i else 'currentColor'
        s+=f'<g fill="{color}">'+''.join(f'<circle cx="{x+5+j%32*10}" cy="{250-j//32*10}" r="3.3"/>' for j in range(num))
        s+=f'<rect y="266" x="{x}" width="320" height="2"/><text x="{x}" y="354" class="digit" font-size="100">{num}</text></g><text x="{x}" y="389" font-size="23" fill="currentColor">{label}</text>'
    return svg(685,400,s,'Medianas de 408 chegadas no Brasil e 745 no grupo comparável.')
def lineplot(t):
    k=t['kind']
    slope=k=='slope'
    rows=t.get('rows') or old[t['src']]['rows']
    msg=''
    if slope:
        vals=[v for r in rows for v in [r[1],r[3]]]
        def yy(v):return 222-151*(v-min(vals))/(max(vals)-min(vals))
        for x,lab in [(196,2025),(495,2026)]:msg+=f'<text x="{x}" y="26" fill="currentColor" font-size="22" text-anchor="middle">{lab}</text>'
        for i,(label,v1,a,v2,b) in enumerate(rows):
            c='currentColor' if i else 'var(--pop)'
            y,z=yy(v1),yy(v2)
            offset=-17 if v2>rows[1-i][3] else 40
            msg+=f'<g fill="{c}"><path d="M196 {y}L495 {z}" fill="none" stroke="{c}" stroke-width="6"/><circle cx="196" cy="{y}" r="9"/><circle cx="495" cy="{z}" r="9"/><text x="175" y="{y+9}" class="digit" text-anchor="end" font-size="38">{a}</text><text x="515" y="{z+9+((-11 if i==0 else 11) if t['p']==53 else 0)}" class="digit" font-size="38">{b}</text><text x="346" y="{(y+z)/2+offset}" text-anchor="middle" font-size="23">{label}</text></g>'
        return svg(692,262,msg,t['chart']+'. '+'. '.join(f'{l}, de {a} para {b}' for l,_,a,_,b in rows))
    hist=k=='history'
    ymax=495 if hist else 7000000
    for j,r in enumerate(rows):
        x=28+418*j/(len(rows)-1)
        msg+=f'<path d="M{x} 25v250" stroke="currentColor" opacity=".28" stroke-dasharray="3 5"/>'
        if hist or j in [0,3,6,8,11]:msg+=f'<text x="{x}" y="303" fill="currentColor" text-anchor="middle" font-size="20">{r[0].rstrip('*')}</text>'
    for i,idx0 in enumerate([1,3]if hist else [3,1]):
        c='var(--pop)'if not i else 'currentColor'
        points=[(28+418*j/(len(rows)-1),265-230*(r[idx0]-(100 if hist else 0))/(ymax-(100 if hist else 0)))for j,r in enumerate(rows)]
        label,num=[('Base nacional','+372%'),('Mesmas 137 provas','+53%')][i] if hist else [('2026','6,81 mi'),('2025','5,15 mi')][i]
        end=points[-1][1]
        msg+=f'<g fill="{c}"><polyline points="'+' '.join(f'{x},{y}'for x,y in points)+f'" stroke="{c}" fill="none" stroke-width="6"/>'
        msg+=''.join(f'<circle cx="{x}" cy="{y}" r="7"/>'for x,y in points)+f'<text x="474" y="{end+5}" class="digit" font-size="51">{num}</text><text x="474" y="{end+34}" font-size="21">{label}</text></g>'
    return svg(690,321,msg,t['chart']+('. Brasil +372%, mesmas 137 provas +53%.' if hist else '. 2025, 5,15 milhões. 2026, 6,81 milhões.'))
def region():
    states=[json.loads(l.strip().rstrip(','))for l in Path('estudo/anual/cartografia.js').read_text().splitlines() if l.strip().startswith('{"uf"')]
    assert len(states)==27
    rows=old[51]['rows']
    col={r[0]:c for r,c in zip(rows,['#f4b120','#85ced1','#ff9377','#c8b8ef','#bcbc89'])}
    m=svg(600,603,''.join(f'<path fill="{col[s["region"]]}" stroke="#171717" stroke-width="2" d="{s["path"]}"/>' for s in states),'Brasil por região de realização da prova')
    return m+'<div>'+''.join(f'<p style="color:{col[l]}">{l} <strong>{v.split()[-1]}</strong></p>'for l,_,v in rows)+'</div>'

def graph(t):
    k,p=t['kind'],t['p']
    rows=t.get('rows',[])
    big=esc(t.get('big',''))
    v=t.get('value',0)
    if k in ['growth','slope','history']:return lineplot(t)
    if k=='dots':return dots()
    if k=='map':return region()
    if k=='pair':
        return ''.join(f'<div><span>{esc(l)}</span><strong>{b}</strong></div>' for l,_,b in rows)
    if k=='list':
        return ''.join(f'<div><i>{i:02d}</i><span>{esc(l)}</span><strong>{b}</strong></div>' for i,(l,_,b) in enumerate(rows,1))
    if k=='bars':
        mx=100 if '%' in rows[0][2]else max(r[1] for r in rows)
        return ''.join(f'<div><span>{esc(l)}</span><s style="--pct:{r/mx*100:.2f}%"></s><strong>{s}</strong></div>'for l,r,s in rows)
    if k=='months':
        return ''.join(f'<div title="{val}"><i style="height:{int(val.replace(".",""))/960988*88}%"></i>{month.rstrip('*')}</div>'for month,_,_,val in old[63]['rows'])
    if k=='ring':
        paths=''.join(f'<circle cx="150" cy="150" r="{r}" fill="none" stroke="currentColor" opacity=".17" stroke-width="9"/><circle cx="150" cy="150" r="{r}" transform="rotate(-90 150 150)" fill="none" pathLength="100" stroke="var(--pop)" stroke-dasharray="{v} {100-v}" stroke-width="9"/>' for r in [142,128,114])
        return svg(300,300,paths+f'<text x="150" y="170" font-size="57" text-anchor="middle" fill="currentColor" class="digit">{big}</text>',big)
    if k=='track':
        tracks=''.join(f'<rect x="{x}" y="{x}" width="{660-2*x}" height="{316-2*x}" rx="{158-x}" fill="none" stroke="currentColor" opacity=".22" stroke-width="8"/>' for x in range(8,60,13))
        tracks+=f'<path d="M164 34h338a124 124 0 0 1 0 248H158a124 124 0 0 1 0-248Z" pathLength="100" stroke="var(--pop)" stroke-width="9" stroke-dasharray="{v} {100-v}" fill="none"/><path d="M164 0v66" stroke="currentColor" stroke-width="3"/>'
        return svg(660,316,tracks+f'<text x="330" y="198" text-anchor="middle" fill="var(--pop)" font-size="120" class="digit">{big}</text>',big)
    if k=='waffle':
        return '<div class="grid100" aria-hidden="true">'+''.join(f'<i style="--q:{min(100,max(0,100*(v-i))):.2f}%"></i>'for i in range(100))+'</div>'
    if k=='bib':
        label={18:'Chegadas no Brasil',56:'Municípios',70:'Inscrições',81:'Unidade de contagem'}[p]
        return f'<div class="ticket"><small>{label}　 /　2026</small><strong>{big}</strong><div></div></div>'
    if k=='years':return '<strong>1981</strong> a <strong>1996</strong>'
    if k=='days':return '<div aria-hidden="true">'+'<i></i>'*34+'<i>✓</i></div><strong>35<small>dias</small></strong>'
    if k=='repeat':return '<b>2026</b>'+'<b>2025</b>'*9
    return ''
def inside(t,c):
    p,k=t['p'],t['kind']
    if k=='cover':
        return '<div class="kicker">Estudo anual　/　Edição integral</div><h1>O Brasil<br>que corre<br><em>provas</em> <b>2026</b></h1><p class="cap">Resultados parciais de 1º de janeiro a 16 de dezembro</p>'
    if k in ['index','directory']:return idx(t)
    if k=='summary':return summary()
    if k=='guide':return guide()
    if k=='appendix':return appendix(t)
    if k=='collection':return collection()
    if k=='close':return close()
    if k=='open':
        return f'<div class="number">{c:02d}</div><h1>{title(t["title"])}</h1><p class="cap">{opener[p]}</p>'
    if p==20:t['rows']=old[23]['rows']
    if p==23:t['rows']=old[26]['rows'][:5]
    if p==30:t['rows']=old[30]['rows']
    if p==58:t['chart']='Chegadas por mês · dezembro até o dia 16'
    label={22:'Contas do Road Runners',23:'Atividades no Road Runners',24:'Contas do Road Runners',25:'Contas do Road Runners',26:'Contas do Road Runners',39:'Contas do Road Runners',29:'Nas mesmas 1.611 provas'}.get(p)
    txt=t['title']
    h=f'<h2>{title(txt)}</h2>'
    if p==18:h='<h2 class="rr-sr">Dos 30 aos 49 anos</h2>'
    if label:h=f'<div class="kicker">{label}</div>'+h
    g=graph(t)
    chart=f'<h3>{t["chart"]}</h3>' if t.get('chart') else ''
    fig=f'<figure>{chart}<div class="plot">{g}</div></figure>' if g else ''
    big=''if not t['big'] or k in ['track','ring','bib','days']else f'<strong class="big" style="--size:{min(29,151/len(t["big"])):.2f}">{t["big"]}</strong>'
    cap=f'<p class="cap">{t["caption"]}</p>'
    note=f'<p class="note">{t["note"]}</p>'
    if k=='days':cap=''
    if k=='years':note=f'<p class="cap">{t["note"]}</p>'
    takeaway=f'<div class="fact">{big}{cap}</div>' if big or cap else ''
    if k in ['years','repeat','bib','days','ring','waffle','track']:
        return f'<div class="words">{h}{note if k=="years" else ""}</div>{fig}{takeaway}'+(''if k=='years'else note)
    return f'<div class="words">{h}{takeaway}</div>{fig}{note}'
def theme(t):
    p=t['p']
    if p==101:return 'teal'
    if p in photos:return 'photoBg'
    if p>=86:return ['aqua','teal','paper','gold','black'][(p-86)%5]
    for key,ps in {'gold':[5,12,18,28,35,42,46,56,61,67,70,77,81],
       'aqua':[4,10,14,25,32,37,40,49,53,59,64,72,75,80],
       'paper':[6,13,21,30,45,52,68,78],
       'rust':[9,23,38,55,65,83],
       'teal':[2,8,16,24,34,41,50,58,62,74]}.items():
        if p in ps:return key
    return 'black'
def render(t):
    k,p=t['kind'],t['p']
    start=max(s for s in chap if s<=p)
    c=list(chap).index(start)
    chapter=chap[start]
    label=(f'{c:02d}　/　' if 0<c<12 else '')+chapter
    if t.get('a'):
        a=t['a']
        goto=jump(85+a,f'Anexo {a:02d} <span> / {aLabels[a-1]}</span>　·　p. {85+a}　→')
    elif k=='appendix':
        goto=jump(85,'←　Índice dos anexos<span>　·　p. 85</span>')+jump(2,'Sumário')
        if p==100:goto+=jump(101,'Coleção　→')
    elif k=='collection':
        goto=jump(2,'←　Sumário','return')+jump(1,'Voltar à capa')
    else:
        go={1:'Sumário',2:'Ler o estudo',5:'Roteiros',6:'Panorama',84:'Ver os anexos',85:'Anexo 01'}.get(p,'Ler o capítulo')
        goto=jump(p+1,go+'　→')
    head=jump(2,'','brand')+jump(2,label,'secname')
    foot=f'<footer>{jump(1,"Parcial　/　16 dez 2026","cut")}<div>{goto}</div>{jump(2,f"{p:02d}","num")}</footer>'
    body=inside(t,c)
    extra=next_reading(p) if p in specials else ''
    return f'''<section class="tela {k} {theme(t)} side{p%3}" id="p{p}" data-title="{esc(t['title'])}" data-chapter="{chapter}">
    <div class="frame">{pic(p)}<div class="paperhead">{head}</div><article>{body}</article>{extra}{foot}</div></section>'''
content='\n'.join(render(t)for t in pages)
assert all(esc(refs[i]) in content for i in range(1,118))
assert all(f'id="p{t}"'in content for t in re.findall(r'href="#p(\d+)"',content))
shell=(pilot/'leitor.html').read_text().replace('#p17','#p85').replace('Brasil-que-Corre-2026-Piloto-Fotografia.pdf',name+'.pdf')
shell=shell.replace('pad(chapters.length+1)','i===0?"":i===84?"A":i===100?"+":pad(chapters.length)').replace("$('#rr-place b').textContent",'''tabs.scrollLeft+=group.a.getBoundingClientRect().left-tabs.getBoundingClientRect().left-(tabs.clientWidth-group.a.offsetWidth)/2;
   fade();
   $('#rr-place b').textContent''')
shell=shell.replace(' function update(i){',""" function fade(){
   tabs.style.setProperty('--fadeStart',tabs.scrollLeft>5?'transparent':'black');
   tabs.style.setProperty('--fadeEnd',tabs.scrollWidth-tabs.scrollLeft-tabs.clientWidth>5?'transparent':'black');
 }
 tabs.addEventListener('scroll',fade,{passive:true});
 addEventListener('resize',fade);
 function update(i){""")
shell=shell.replace('   e.preventDefault();navigate(i);',"""   e.preventDefault();
   if(a.hash==='#p101'){
     const back=$('#p101 a.return'), source=a.closest('.tela');
     const origin=source ? idx('#'+source.id) : 1;
     back.href='#'+pages[origin].id;
     back.textContent=origin===1?'←　Sumário':'←　Voltar à página '+pad(origin+1);
   }
   navigate(i);""")
shell=shell.replace('<!--ESTILOS-->',style).replace('<!--LOGO-->',logo).replace('<!--CONTEUDO-->',content)
(tmp/'index.html').write_text(shell.replace('<!--PDF-->','pdf.cfm?ano=2026'))
# Preserve the full photographic files in the printed edition, using JPEG encoding for PDF.
press=shell.split('<body>')[0]
for k,v in assets.items():
    src=Path('estudo/anual/capa-2026.webp') if k=='capa' else (prev if (k=='dupla' or k in ['1','2','3','4']) else (d if k.isdigit() else pilot))/(('fotos'+k if k.isdigit() else k)+'.png')
    dest=tmp/('print-'+k+'.jpg')
    if not dest.exists() or dest.stat().st_mtime<src.stat().st_mtime:
        subprocess.run(['sips','-s','format','jpeg','-s','formatOptions','92',str(src),'--out',str(dest)],stdout=subprocess.DEVNULL,check=True)
    press=press.replace(v,uri(dest,'image/jpeg'))
(tmp/'print.html').write_text(press+'<body><main id="leitura">'+content+'</main></body></html>')
if '--deliver' in sys.argv:
    from pypdf import PdfReader
    pdf=tmp/'livro.pdf'
    reader=PdfReader(pdf)
    assert len(reader.pages)==101
    print('páginas, destinos, links',len(reader.pages),len(reader.named_destinations),sum(len(p.get('/Annots',[]))for p in reader.pages))
    out=Path('output/pdf')
    (out/(name+'.pdf')).write_bytes(pdf.read_bytes())
    (out/(name+'.html')).write_text(shell.replace('<!--PDF-->',uri(pdf,'application/pdf')))
if '--contact' in sys.argv:
    from PIL import Image
    from pypdf import PdfReader
    out=Path('output/pdf')
    pdf=out/(name+'.pdf')
    assert len(PdfReader(pdf).pages)==101
    sheet=Image.new('RGB',(296*13,381*8),'#393939')
    # O último espaço de duas colunas por duas linhas destaca as capas da coleção.
    for number in range(1,102):
        i=number-1
        if i<78:row,col=divmod(i,13)
        elif i<100:
            row,col=divmod(i-78,11)
            row+=6
        else:row,col=6,11
        scale='756' if number==101 else '375'
        subprocess.run(['pdftoppm','-scale-to',scale,'-f',str(number),'-l',str(number),'-singlefile','-png',str(pdf),str(tmp/'miniatura')],check=True)
        with Image.open(tmp/'miniatura.png') as tile:
            sheet.paste(tile,(col*296+3,row*381+3))
    sheet.save(out/(name+'.jpg'),quality=90)

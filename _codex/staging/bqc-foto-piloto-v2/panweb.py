"""Miolo de Panorama e abertura de Quem corre. Os textos vêm da edição impressa."""

from html import escape


def _pontos(valor):
    """Cada fileira completa representa 32 chegadas, como no PDF."""
    total = int(valor.replace(".", ""))
    rows, rest = divmod(total, 32)
    # Um único caminho, sem IDs compartilhados entre as duas séries.
    marcas = "".join(
        f"M{i % 32 * 8 + 1.2:g} {188 - i // 32 * 8}a2.8 2.8 0 1 0 5.6 0a2.8 2.8 0 1 0 -5.6 0"
        for i in range(rows * 32 + rest)
    )
    return f'<svg aria-hidden="true" viewBox="0 0 256 192"><path fill="currentColor" d="{marcas}"/></svg>'


def _pista():
    raias = "".join(
        f'<rect x="{174-r}" y="{142-r}" width="{264+2*r}" height="{2*r}" rx="{r}"/>'
        for r in (86, 95, 104, 113, 122)
    )
    fracao = 52094 / 55487
    return f"""<svg viewBox="0 0 612 284" aria-hidden="true" fill="none">
    <g stroke="#404040" stroke-width="5.7">{raias}</g>
    <path stroke="#f4b120" stroke-width="7" pathLength="1" stroke-dasharray="{fracao:.8f} 1"
        d="M174 38H438a104 104 0 0 1 0 208H174a104 104 0 0 1 0-208Z"/>
    <path stroke="#faf9f5" stroke-width="3" d="M174 10V66"/></svg>"""


def _serie():
    # Escala de índice em que 2023 vale 100 nos dois grupos.
    paths = []
    for cor, valores in (("#00656c", [100, 218.9, 356.8, 472.3]),
                         ("#111", [100, 131.1, 152.5, 153.2])):
        coordenadas = [(i * 108, 252 - (n-100)*.59) for i, n in enumerate(valores)]
        pontos = ' '.join(f'{x},{y:.2f}' for x, y in coordenadas)
        marcas = ''.join(f'<circle cx="{x}" cy="{y:.2f}" r="5.8"/>' for x, y in coordenadas)
        paths.append(f'<g fill="{cor}"><polyline points="{pontos}" fill="none" stroke="{cor}" stroke-width="4.5"/>{marcas}</g>')
    return f"""<svg aria-hidden="true" viewBox="0 0 324 280">
        <path stroke="#bab6aa" stroke-width="1" stroke-dasharray="2 4" d="M0 0V266M108 0V266M216 0V266M324 0V266"/>
        {''.join(paths)}</svg>"""


# A composição se adapta ao espaço disponível no leitor.
_BASE = """
@ {position:relative;isolation:isolate;box-sizing:border-box;width:100%;max-width:1200px;
 margin:0 auto;container-type:inline-size;font-family:Manrope,sans-serif;line-height:1.4;
 --pad:clamp(22px,5vw,72px);--ink:#111;--paper:#f4f0e6;--aqua:#85ced1;--gold:#f4b120;--teal:#00656c;
 background:var(--paper);color:var(--ink);text-align:left}
@ *,@ *::before,@ *::after{box-sizing:border-box}
@ :is(h2,p,figure,figcaption){margin:0;padding:0;border:0}
@ .pw{width:100%;padding:clamp(44px,6cqw,76px) var(--pad);min-height:clamp(495px,51cqw,620px);
 display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.2fr);gap:5cqw;align-items:center}
@ .pw>*{min-width:0}
@ .pw h2,@ .pw strong{font:800 clamp(40px,6cqw,76px)/.97 Barlow,sans-serif;letter-spacing:-.015em;text-wrap:balance;color:inherit}
@ .pw h2 span{color:var(--teal);display:block}
@ .pw p{font-size:clamp(17px,1.75cqw,22px);line-height:1.43;margin-top:1.3em;font-weight:600;text-wrap:pretty}
@ .pw figcaption{font:550 clamp(13px,1.3cqw,16px)/1.46 Manrope,sans-serif;text-wrap:pretty}
@ .pw svg{display:block;width:100%;height:auto}
@ .pw-img{position:absolute;inset:0;overflow:hidden;z-index:-1;pointer-events:none}
@ .pw-img::before,@ .pw-img::after{content:"";position:absolute;inset:0}
@ .pw-img::before{height:300%;background-repeat:no-repeat;background-size:cover}
@container (max-width:760px){
 @ .pw{display:flex;flex-direction:column;justify-content:center;gap:38px;min-height:clamp(540px,74svh,750px)}
 @ .pw>*{width:100%}
 @ .pw h2{font-size:clamp(34px,10.2cqw,66px)}
 @ .pw p{font-size:clamp(16px,4.4cqw,20px);margin-top:20px}
}
"""

_HERO = """
@{background:#111;color:#faf9f5}
@ .pw{display:flex;flex-direction:column;align-items:flex-start;justify-content:flex-end;
 min-height:clamp(510px,53cqw,660px);gap:0}
@ .pw-img::after{background:linear-gradient(90deg,rgba(10,10,10,.97) 0%,rgba(10,10,10,.8) 28%,transparent 70%),
 linear-gradient(0deg,#111 0%,transparent 43%)}
@ .pw h2{font-size:clamp(56px,8.25cqw,105px)}
@ .pw h2 span{color:var(--gold);font-size:1.22em;line-height:.93}
@ .pw p{max-width:22em}
@container (max-width:760px){
 @ .pw{min-height:clamp(535px,77svh,790px);padding-top:clamp(255px,45svh,420px)}
 @ .pw h2{font-size:clamp(47px,13.1cqw,88px)}
 @ .pw-img::after{background:linear-gradient(0deg,#111 2%,#111 19%,rgba(17,17,17,.8) 37%,transparent 76%)}
}
"""


def conteudo(p, texts):
    t = [escape(str(s), quote=True) for s in texts]
    if p == 1:
        data, inicio, fim, resumo = t
        html = f"""<div class="pw-img" aria-hidden="true"></div><div class="pw">
            <div class="pw-tag">{data}</div><h2>{inicio} <span>{fim}</span></h2><p>{resumo}</p></div>"""
        css = _HERO + """
@ .pw-img::before{top:-100%;background-image:url('asset:fotos2');background-position:31% 50%}
@ .pw-tag{display:flex;gap:12px;align-items:center;font-weight:800;letter-spacing:.1em;font-size:14px;margin-bottom:18px}
@ .pw-tag::before{content:"";width:11px;height:16px;border-inline:4px solid var(--gold);transform:skewX(-10deg)}
@container (max-width:760px){
 @ .pw-img{height:70%}
 @ .pw-img::before{background-position:58% center}
 @ .pw-img::after{background:linear-gradient(0deg,#111,rgba(17,17,17,.83) 12%,transparent 59%)}
}
"""
    elif p == 2:
        ini, fim, pergunta, a, la, b, lb, legenda = t
        html = f"""<div class="pw"><div><h2>{ini} <span>{fim}</span></h2><p>{pergunta}</p></div>
          <figure><div class="pw-meds">
          <div>{_pontos(a)}<strong>{a}</strong>{la}</div>
          <div>{_pontos(b)}<strong>{b}</strong>{lb}</div></div><figcaption>{legenda}</figcaption></figure></div>"""
        css = """
@ .pw-meds{display:grid;grid-template-columns:1fr 1fr;gap:3cqw;font-weight:800;font-size:clamp(12px,1.55cqw,18px)}
@ .pw-meds div+div{color:var(--teal)}
@ .pw-meds svg{border-bottom:1px solid currentColor;padding-bottom:12px;margin-bottom:10px}
@ .pw-meds strong{display:block;margin-bottom:6px;font-size:clamp(44px,6cqw,82px)}
@ .pw figcaption{margin-top:32px}
"""
    elif p == 3:
        ini, fim, resumo, lab1, cap1, score1, lab2, cap2, score2, nota = t
        html = f"""<div class="pw"><div><h2>{ini} {fim}</h2><p>{resumo}</p></div>
        <figure><div class="pw-par"><div>{lab1}<small>{cap1}</small></div><strong>{score1}</strong></div>
        <div class="pw-par"><div>{lab2}<small>{cap2}</small></div><strong>{score2}</strong></div>
        <figcaption>{nota}</figcaption></figure></div>"""
        css = """
@{background:var(--aqua)}
@ .pw p{color:#073b3f;font-weight:800}
@ .pw-par{display:grid;grid-template-columns:1fr auto;align-items:center;gap:14px;
 border-top:1px solid #1f494b;padding:24px 0;font-weight:800;font-size:clamp(14px,1.6cqw,18px)}
@ .pw-par small{display:block;margin-top:.44em;font-size:88%;font-weight:600;color:#073b3f}
@ .pw figcaption{border-top:1px solid #1f494b;padding-top:22px}
@container (max-width:760px){
 @ .pw-par strong{font-size:clamp(37px,11cqw,72px)}
}
"""
    elif p == 4:
        titulo, numero, texto = t
        html = f"""<div class="pw-img" aria-hidden="true"></div><div class="pw">
        <h2>{titulo}</h2><figure>{_pista()}<strong>{numero}</strong></figure><p>{texto}</p></div>"""
        css = """
@{background:#111;color:#faf9f5}
@ .pw-img{height:clamp(170px,21cqw,272px)}
@ .pw-img::before{background-image:url('asset:fotos1');background-position:73% center;top:-100%}
@ .pw-img::after{background:linear-gradient(0deg,#111,transparent 48%)}
@ .pw{padding-top:clamp(148px,20cqw,250px);grid-template-rows:auto auto;gap:21px 4cqw}
@ .pw h2{align-self:end}
@ .pw figure{position:relative;grid-column:2;grid-row:1/3}
@ .pw strong{position:absolute;inset:0;display:grid;place-items:center;color:var(--gold);font-size:10cqw}
@ .pw p{margin:0;align-self:start;font-size:clamp(16px,1.6cqw,20px)}
@container (max-width:760px){
 @ .pw{padding-top:clamp(161px,26cqw,192px);gap:27px}
 @ .pw strong{font-size:19cqw}
}
"""
    elif p == 5:
        ini, fim, resumo, *anos, v1, l1, v2, l2, nota = t
        assert len(anos) == 4
        labels = ''.join(f'<span>{a}</span>' for a in anos)
        html = f"""<div class="pw"><div><h2>{ini} <span>{fim}</span></h2><p>{resumo}</p></div>
        <figure><div class="pw-plot">{_serie()}<div class="pw-anos">{labels}</div>
        <div class="pw-v pw-s1"><strong>{v1}</strong>{l1}</div>
        <div class="pw-v pw-s2"><strong>{v2}</strong>{l2}</div></div>
        <figcaption>{nota}</figcaption></figure></div>"""
        css = """
@ .pw-plot{position:relative;margin-left:5%;width:59%;font-size:clamp(11px,1.34cqw,15px);font-weight:800}
@ .pw-plot svg{overflow:visible}
@ .pw-anos{position:absolute;inset:100% 0 auto;display:flex;justify-content:space-between}
@ .pw-anos span{width:0;display:flex;justify-content:center}
@ .pw-v{position:absolute;left:110%;width:55%;transform:translateY(-50%);line-height:1.16}
@ .pw-v strong{display:block;font-size:clamp(28px,4.45cqw,52px);margin-bottom:6px}
@ .pw-s1{top:12%;color:var(--teal)}
@ .pw-s2{top:79%}
@ .pw figcaption{margin-top:48px}
@container (max-width:760px){
 @ .pw-plot{font-size:clamp(11px,3.1cqw,15px)}
 @ .pw-v strong{font-size:clamp(27px,8.75cqw,50px)}
}
"""
    elif p == 6:
        num, titulo = t
        html = f"""<div class="pw-img" aria-hidden="true"></div>
        <div class="pw"><strong>{num}</strong><h2>{titulo}</h2></div>"""
        css = _HERO + """
@ .pw-img::before{background-image:url('asset:fotos3');background-position:77% top}
@ .pw strong{font-size:clamp(68px,10cqw,140px);color:var(--aqua);margin-bottom:22px}
@ .pw h2{font-size:clamp(68px,10.1cqw,128px)}
@container (max-width:760px){
 @ .pw h2{font-size:clamp(45px,14.1cqw,88px)}
 @ .pw-img{height:86%}
 @ .pw-img::before{background-position:78% top}
 @ .pw-img::after{background:linear-gradient(0deg,#111,transparent 51%)}
}
"""
    elif p == 7:
        lab, perc, ini, fim = t
        html = f"""<div class="pw"><div class="pw-bib"><div>{lab}</div>
        <strong>{perc}</strong><i aria-hidden="true"></i></div><h2>{ini} {fim}</h2></div>"""
        css = """
@{background:var(--gold)}
@ .pw{grid-template-columns:1fr 1fr;gap:7cqw}
@ .pw h2{font-size:clamp(42px,5.9cqw,74px)}
@ .pw .pw-bib{width:95%;margin:auto;color:#111;transform:rotate(-5deg);border-radius:8px;
 box-shadow:5px 7px 0 #c7890c;text-align:center;padding:9% 8%;
 background:radial-gradient(circle 4px at 5% 6%,#111 98%,transparent 100%),
 radial-gradient(circle 4px at 95% 6%,#111 98%,transparent 100%),
 radial-gradient(circle 4px at 5% 94%,#111 98%,transparent 100%),
 radial-gradient(circle 4px at 95% 94%,#111 98%,transparent 100%),var(--paper)}
@ .pw-bib div{font-weight:800;font-size:clamp(10px,1.23cqw,15px);letter-spacing:.08em;border-bottom:1px dashed;padding-bottom:5%}
@ .pw-bib strong{display:block;font-size:clamp(72px,16cqw,198px)}
@ .pw-bib i{display:block;height:clamp(14px,2.4cqw,30px);margin:6% 7% 0;
 background:repeating-linear-gradient(90deg,#111 0 1px,transparent 1px 3px,#111 3px 6px,transparent 6px 8px,#111 8px 10px,transparent 10px 14px)}
@container (max-width:760px){
 @ .pw{gap:56px;text-align:center}
 @ .pw .pw-bib{width:87%;max-width:430px;margin:0;padding:clamp(24px,7cqw,40px) 6cqw}
 @ .pw-bib strong{font-size:clamp(80px,30cqw,168px)}
 @ .pw-bib div{font-size:clamp(9px,2.5cqw,14px)}
 @ .pw h2{font-size:clamp(37px,9.7cqw,63px)}
}
"""
    else:
        raise ValueError(f'Tela desconhecida {p}')
    # Manter as regras de contêiner e isolar todas as demais no número da tela.
    style = (_BASE + css).replace('@container', 'CONTAINER').replace('@', f'.m{p}').replace('CONTAINER', '@container')
    return f'<div class="m{p}">{html}</div>', style

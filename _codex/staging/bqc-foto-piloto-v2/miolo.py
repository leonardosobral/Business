"""As telas 8 a 16 usam as mesmas legendas e os mesmos valores do desenho em PDF."""
from html import escape


def conteudo(p, texts):
    t = [escape(str(s)) for s in texts]
    expected = {8: 5, 9: 8, 10: 6, 11: 6, 12: 15, 13: 3, 14: 5, 15: 5, 16: 13}
    if len(t) != expected[p]:
        raise ValueError(f"Tela {p} recebeu {len(t)} textos, esperados {expected[p]}.")

    # Todas as medidas fluidas tomam por referência o espaço disponível no leitor.
    style = """
@p{container-type:inline-size;width:100%;max-width:1200px;margin:auto;font-family:Manrope,sans-serif;
 --ink:#111;--paper:#f4f0e6;--aqua:#85ced1;--teal:#00656c;--gold:#f4b120}
@p *{box-sizing:border-box;min-width:0}
@p .frame{background:var(--paper);color:var(--ink);position:relative;
 min-height:clamp(490px,50cqw,610px);display:grid;gap:clamp(26px,4cqw,48px);
 grid-template-columns:1fr 1fr;padding:clamp(24px,5cqw,60px);align-items:center}
@p h2,@p strong,@p .display{font:800 clamp(34px,6.1cqw,73px)/.97 Barlow,Impact,sans-serif;
 margin:0;letter-spacing:-.016em;text-wrap:balance}
@p h2 span{display:block;color:var(--teal)}
@p p{font:600 clamp(16px,1.78cqw,22px)/1.38 Manrope,sans-serif;margin:1.25em 0 0;text-wrap:pretty}
@p .small{font-size:clamp(14px,1.35cqw,16px);font-weight:550;color:#454545}
@container (max-width:730px){
 @p .frame{grid-template-columns:1fr;min-height:0;padding:36px 6cqw;gap:26px}
 @p h2{font-size:clamp(30px,10.5cqw,64px)}
}
"""
    if p in (8, 10, 15):
        style += """
@p .frame{background:var(--ink);color:#faf9f5;display:flex;flex-direction:column;gap:0;padding:0;align-items:stretch}
@p .scene{overflow:hidden;position:relative;isolation:isolate;height:clamp(195px,23cqw,280px)}
@p .scene::before,@p .scene::after{content:"";position:absolute;inset:0;z-index:-1}
@p .scene::after{background:linear-gradient(transparent 61%,#111 100%)}
@p .story{display:grid;grid-template-columns:1fr 1fr;align-items:center;
 gap:5cqw;position:relative;padding:2cqw 5cqw clamp(36px,4.3cqw,54px);flex:1}
@p .story p:first-child{margin:0}
@p .small{color:#c8c8c5}
@p .kicker{display:flex;gap:12px;align-items:center;font:800 clamp(11px,1.1cqw,14px)/1.4 Manrope,sans-serif;
 letter-spacing:.09em;margin:0 0 1.25em}
@p .kicker::before{content:"";width:4px;height:1.15em;border-inline:3px solid var(--gold);transform:skewX(-10deg)}
@container (max-width:730px){
 @p .story{grid-template-columns:1fr;padding:3cqw 6cqw 34px;gap:20px}
 @p .scene{height:clamp(177px,49cqw,260px)}
}
"""
    if p == 8:
        body = f"""
<div class="scene"><strong>{t[0]}</strong></div>
<div class="story">
 <h2>{t[1]}<br>{t[2]}</h2>
 <div><p>{t[3]}</p><p class="small">{t[4]}</p></div>
</div>"""
        style += """
@p .scene::before{background:url('asset:50-mais') center 24%/cover no-repeat}
@p .scene strong{position:absolute;left:5cqw;bottom:0;color:var(--aqua);
 font-size:clamp(78px,13.5cqw,162px);text-shadow:0 1px 16px #0005}
@p h2{font-size:clamp(35px,5.55cqw,67px)}
@container (max-width:730px){
 @p .scene::before{background-position:67% 22%}
 @p h2{font-size:10.9cqw}
}
"""
    elif p == 9:
        ticks = '<i></i>' * 16
        body = f"""
<div><h2>{t[0]} <span>{t[1]}</span></h2><p>{t[2]}</p>
 <div class="ruler" aria-hidden="true">{ticks}</div>
 <div class="dates display">{t[3]} <b>{t[5]}</b> {t[4]}</div>
</div>
<div class="share"><strong>{t[6]}</strong><p>{t[7]}</p></div>"""
        style += """
@p .frame{grid-template-columns:1.3fr 1fr;gap:7cqw}
@p .ruler{display:flex;justify-content:space-between;margin:2.3em 0 .8em;border-top:3px solid var(--teal)}
@p .ruler i{width:1px;height:14px;background:#86887f;position:relative}
@p .ruler i:is(:first-child,:last-child){height:22px;background:var(--teal);width:2px}
@p .ruler i:is(:first-child,:last-child)::before{content:"";position:absolute;top:-6px;left:-4px;
 width:10px;height:10px;border-radius:50%;background:var(--teal)}
@p .dates{font-size:9.2cqw;display:flex;justify-content:space-between;align-items:center}
@p .dates b{font-size:.55em;color:var(--teal)}
@p .share{border-left:1px solid #b6b4ab;padding:3cqw 0 3cqw 5cqw}
@p .share strong{font-size:12cqw;color:var(--teal)}
@container (max-width:730px){
 @p .frame{grid-template-columns:1fr}
 @p .ruler{margin-top:1.5em}
 @p .dates{font-size:17cqw}
 @p .share{border-left:0;border-top:1px solid #b6b4ab;padding:20px 0 0}
 @p .share strong{font-size:18cqw}
 @p .share p{margin-top:.5em}
}
"""
    elif p == 10:
        body = f"""
<div class="scene"></div>
<div class="story">
 <div><div class="kicker">{t[0]}</div><h2>{t[1]}<br>{t[2]}</h2></div>
 <div><div class="pairs"><strong>{t[3]}</strong><p>{t[4]}</p></div><p class="small">{t[5]}</p></div>
</div>"""
        style += """
@p .scene{height:clamp(180px,26cqw,312px)}
@p .scene::before{background:url('asset:rodizio') center 50%/cover no-repeat}
@p .scene::after{background:linear-gradient(transparent 68%,#111)}
@p .pairs{display:flex;gap:2.2cqw;align-items:center}
@p .pairs strong{font-size:clamp(58px,12cqw,144px);color:var(--gold);flex:none}
@p .pairs p{margin:0}
@p .kicker{color:var(--aqua)}
@container (max-width:730px){
 @p .scene{height:43cqw}
 @p .pairs{gap:5cqw}
 @p .pairs strong{font-size:22cqw}
}
"""
    elif p == 11:
        cells = '<span></span>' * 35
        body = f"""
<h2>{t[0]}<br>{t[1]}</h2>
<div class="calendar"><div aria-hidden="true">{cells}</div><p class="small">{t[2]}</p></div>
<div class="interval"><strong>{t[3]} <span>{t[4]}</span></strong><p>{t[5]}</p></div>"""
        style += """
@p .frame{background:var(--aqua);grid-template-columns:1.4fr 1fr;gap:2.2cqw 7cqw}
@p h2{font-size:5.68cqw}
@p .calendar{grid-area:1/2/3/3}
@p .calendar div{display:grid;grid-template-columns:repeat(7,1fr);gap:1cqw}
@p .calendar span{aspect-ratio:1;background:var(--ink);border-radius:12%}
@p .calendar span:last-child{background:var(--gold);display:grid;place-items:center}
@p .calendar span:last-child::after{content:"";width:27%;height:50%;margin-top:-12%;
 border-right:3px solid var(--ink);border-bottom:3px solid var(--ink);transform:rotate(42deg)}
@p .calendar p{border-top:1px solid #073b3f;padding-top:1em;color:#073b3f}
@p .interval strong{font-size:12cqw}
@p .interval span{font-size:.59em}
@p .interval p{margin-top:1em;font-size:clamp(15px,1.6cqw,20px)}
@container (max-width:730px){
 @p .frame{grid-template-columns:1fr;gap:22px}
 @p h2{font-size:10.2cqw}
 @p .calendar{grid-area:auto}
 @p .calendar div{gap:1.6cqw;max-width:280px}
 @p .calendar p{border:0;padding:0;margin-top:12px}
 @p .interval strong{font-size:19cqw}
}
"""
    elif p == 12:
        bibs = ''.join(f'<span>{year}</span>' for year in t[2:12])
        body = f"""
<div><h2>{t[0]} <span>{t[1]}</span></h2><div class="bibs display" aria-hidden="true">{bibs}</div></div>
<div><strong>{t[12]}</strong><p>{t[13]}</p><p class="small">{t[14]}</p></div>"""
        style += """
@p .bibs{margin-top:4cqw;display:grid;grid-template-columns:repeat(5,1fr);gap:1cqw}
@p .bibs span{position:relative;display:grid;place-items:center;font-size:2.8cqw;
 aspect-ratio:1.35;background:#ccc9bf;color:#484843;border-radius:4px}
@p .bibs span:first-child{background:#111;color:var(--aqua);transform:rotate(-7deg)}
@p .bibs span::before{content:"";position:absolute;inset:0;background:
 radial-gradient(circle at 9% 12%,var(--paper) 4%,transparent 4.5%),
 radial-gradient(circle at 91% 12%,var(--paper) 4%,transparent 4.5%),
 radial-gradient(circle at 9% 88%,var(--paper) 4%,transparent 4.5%),
 radial-gradient(circle at 91% 88%,var(--paper) 4%,transparent 4.5%)}
@p strong{color:var(--teal);font-size:10cqw}
@container (max-width:730px){
 @p .bibs{gap:2cqw;margin-top:26px}
 @p .bibs span{font-size:5.6cqw}
 @p strong{font-size:18cqw}
 @p p{margin-top:.65em}
}
"""
    elif p == 13:
        body = f"""
<div><strong>{t[0]}</strong><h2>{t[1]} <span>{t[2]}</span></h2></div>"""
        style += """
@p .frame{display:flex;align-items:flex-end;min-height:clamp(510px,53cqw,650px);background:#111;color:white;
 isolation:isolate;position:relative}
@p .frame::before,@p .frame::after{position:absolute;inset:0;z-index:-1;content:""}
@p .frame::before{left:30%;background:url('asset:chegada') center 12%/cover no-repeat}
@p .frame::after{background:linear-gradient(90deg,#111 30%,#111d 38%,#1110 58%),
 linear-gradient(0deg,#111 0%,#1115 26%,transparent 55%)}
@p strong{color:#faf9f5;display:block;font-size:9cqw;margin:0 0 .23em}
@p h2{font-size:8.6cqw;text-shadow:0 2px 16px #1116}
@p h2 span{font-size:1.13em;color:var(--aqua)}
@container (max-width:730px){
 @p .frame{min-height:clamp(450px,125cqw,740px)}
 @p .frame::before{left:0;background-position:50% 12%}
 @p .frame::after{background:linear-gradient(0deg,#111 1%,#111d 18%,transparent 56%)}
 @p strong{font-size:14cqw}
 @p h2{font-size:13cqw}
}
"""
    elif p == 14:
        ratio = _percent(t[2])
        arcs = ''.join(
            f'<circle cx="135" cy="135" r="{r}" pathLength="100" stroke-dasharray="{ratio} {100 - ratio:.4f}"/>'
            for r in (100, 113, 126))
        base = ''.join(
            f'<circle cx="135" cy="135" r="{r}"/>' for r in (100, 113, 126))
        body = f"""
<h2>{t[0]} <span>{t[1]}</span></h2>
<div class="laps">
 <svg viewBox="0 0 270 270" fill="none" stroke-width="8" aria-hidden="true" focusable="false">
 <g stroke="#d59610">{base}</g><g stroke="currentColor" transform="rotate(-90 135 135)">{arcs}</g>
 </svg>
 <strong>{t[2]}</strong>
</div>
<div><p>{t[3]}</p><p class="small">{t[4]}</p></div>"""
        style += """
@p .frame{grid-template-columns:1.18fr 1fr;background:var(--gold);gap:1.4cqw 5cqw}
@p h2{font-size:9cqw;align-self:end}
@p h2 span{color:var(--ink);font-size:1.3em}
@p .laps{grid-area:1/2/3/3;display:grid;place-items:center;position:relative}
@p svg{width:100%;height:auto;display:block}
@p .laps strong{position:absolute;font-size:8.4cqw;letter-spacing:-.025em}
@p .frame>div:last-child{align-self:start}
@p p{font-size:clamp(18px,2.1cqw,25px);margin:0;max-width:33ch}
@p .small{color:var(--ink);border-top:1px solid #1118;margin-top:1.3em;padding-top:1.15em;max-width:none}
@container (max-width:730px){
 @p .frame{grid-template-columns:1fr;gap:22px}
 @p h2{font-size:12cqw}
 @p h2 span{display:inline;font-size:1em}
 @p .laps{grid-area:auto;width:70%;max-width:285px;justify-self:center}
 @p .laps strong{font-size:min(14cqw,64px)}
}
"""
    elif p == 15:
        body = f"""
<div class="scene"></div>
<div class="story">
 <div><div class="kicker">{t[0]}</div><strong>{t[1]}</strong></div>
 <div><h2>{t[2]}<br>{t[3]}</h2><p>{t[4]}</p></div>
</div>"""
        style += """
@p .scene{height:clamp(165px,20cqw,240px)}
@p .scene::before{background:url('asset:dupla') 56% 53%/cover no-repeat}
@p .scene::after{background:linear-gradient(transparent 60%,#111 100%)}
@p .story{grid-template-columns:1fr 1.16fr;padding-top:0;padding-bottom:4.5cqw;gap:4cqw}
@p .story strong{font-size:15.8cqw;display:block;color:var(--aqua)}
@p .story h2{font-size:4.9cqw}
@p p{margin-top:1em;font-size:clamp(15px,1.62cqw,20px)}
@container (max-width:730px){
 @p .scene{height:max(180px,39cqw)}
 @p .story{grid-template-columns:1fr;gap:20px;padding-bottom:34px}
 @p .story strong{font-size:26cqw}
 @p .kicker{margin-bottom:.4em}
 @p .story h2{font-size:9.45cqw}
}
"""
    elif p == 16:
        bars = []
        for name, caption in zip(t[4:12:2], t[5:12:2]):
            v = _percent(caption)
            bars.append(f'<div class="row"><dt>{name}</dt><dd><i aria-hidden="true" style="--w:{v}%"></i>{caption}</dd></div>')
        body = f"""
<div><h2>{t[0]} <span>{t[1]}</span></h2><p>{t[2]}</p></div>
<div class="chart">
 <div class="guide"><span>{t[3]}</span></div><dl>{''.join(bars)}</dl>
 <p class="small">{t[12]}</p>
</div>"""
        style += """
@p .frame{grid-template-columns:.9fr 1.1fr}
@p h2{font-size:5.5cqw}
@p .chart{--name:clamp(105px,10.8cqw,130px);--n:clamp(62px,5.9cqw,71px);--bar:#595b56}
@p dl,@p dt,@p dd{margin:0}
@p .row{display:grid;grid-template-columns:var(--name) 1fr;align-items:center}
@p .row:first-child{color:var(--teal);--bar:var(--teal)}
@p dt{font:800 clamp(13px,1.24cqw,15px)/1.3 Manrope,sans-serif}
@p dd{display:grid;position:relative;grid-template-columns:1fr var(--n);align-items:center;
 font:800 clamp(18px,1.95cqw,24px)/1 Barlow,Impact,sans-serif;text-align:right;height:clamp(44px,5.6cqw,68px)}
@p .guide{margin-left:var(--name);margin-right:var(--n);text-align:center;font-size:14px;font-weight:800}
@p dd::after{content:"";position:absolute;inset:0 var(--n) 0 0;
 background:repeating-linear-gradient(0deg,currentColor 0 4px,transparent 4px 8px) center / 1px 100% no-repeat}
@p dd i{position:relative;height:9px;background:linear-gradient(90deg,var(--bar) var(--w),#d6d4cc var(--w))}
@p dd i::after{position:absolute;content:"";background:var(--bar);top:50%;left:var(--w);
 transform:translate(-50%,-50%);border-radius:100%;height:15px;width:15px}
@p .small{margin-top:1.65em;padding-top:1.25em;border-top:1px solid #bcbdb7}
@container (max-width:880px){
 @p .frame{grid-template-columns:1fr}
 @p h2{font-size:min(10.2cqw,62px)}
}
@container (max-width:360px){
 @p .chart{--name:89px;--n:52px}
 @p dt{font-size:12px}
}
"""
    return (f'<div class="m{p}"><div class="frame">{body}</div></div>',
            style.replace('@p', f'.m{p}'))


def _percent(label):
    value = float(label.removesuffix('%').replace(',', '.'))
    if not 0 <= value <= 100:
        raise ValueError('Porcentagem fora do intervalo esperado')
    return value


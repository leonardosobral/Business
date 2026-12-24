"""Monta o leitor privado com o mesmo shell da edição ilustrada do anual."""
import base64
import hashlib
import re
import subprocess
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
root = here.parents[2]
pilot = here.parent / 'bqc-foto-piloto-v2'
photos = here.parent / 'bqc-100-20261220'
collection = here.parent / 'bqc-pdf96-20261220'
name = 'RunnerHub-Tendencias-Corrida-de-Rua-2027.pdf'
edition = 'b5cee59ab60447924abfbd17d37ad034135368530cde4f6da20a06b080599cd3'


def uri(kind, data):
    return 'data:' + kind + ';base64,' + base64.b64encode(data).decode('ascii')


def webp(src):
    return uri('image/webp', subprocess.check_output(['cwebp', '-quiet', '-q', '87', str(src), '-o', '-']))


def build(pdf, target):
    if target == root or root in target.parents:
        raise ValueError('Use uma pasta privada fora da raiz do Business.')
    raw = pdf.read_bytes()
    if hashlib.sha256(raw).hexdigest() != edition:
        raise ValueError('O PDF não corresponde à primeira edição de Tendências 2027.')
    shell = (pilot / 'leitor.html').read_text()
    shell = shell.replace('O Brasil que Corre Provas 2026', 'Tendências da corrida de rua 2027')
    shell = shell.replace('Brasil-que-Corre-2026-Piloto-Fotografia.pdf', name)
    shell = shell.replace('<title>', '<meta name="robots" content="noindex,nofollow">\n<title>')
    # Centraliza a aba ativa em larguras intermediárias, como no livro anual.
    anchor = "$('#rr-place b').textContent"
    shell = shell.replace(anchor, 'tabs.scrollLeft+=group.a.getBoundingClientRect().left-tabs.getBoundingClientRect().left-(tabs.clientWidth-group.a.offsetWidth)/2;\n   ' + anchor)
    styles = '\n'.join((pilot / 'app.css').read_text().splitlines()[:2]) + '\n'
    for font in ('body', 'display'):
        data = (root / 'assets/fonts/runpro-public' / (font + '.woff2')).read_bytes()
        styles = styles.replace('asset:' + font, uri('font/woff2', data))
    styles += (here / 'leitor.css').read_text()
    sources = {1: pilot / 'chegada.png', 4: photos / 'fotos6.png', 6: pilot / '50-mais.png',
               8: collection / 'fotos2.png', 11: collection / 'fotos3.png', 12: photos / 'fotos5.png'}
    for page, pic in sources.items():
        selector = '.cover:before' if page == 1 else f'.f{page}>div'
        styles += f'\n{selector}{{background-image:url("{webp(pic)}")}}'
    content = (here / 'conteudo.html').read_text()
    content = content.replace('asset:hub', uri('image/png', (root / 'assets/runnerhub_logo_negativo.png').read_bytes()))
    logo = uri('image/png', (root / 'estudos/leitor/assets/road-runners.png').read_bytes())
    for key, value in [('ESTILOS', styles), ('LOGO', logo), ('CONTEUDO', content), ('PDF', 'pdf.cfm')]:
        assert shell.count('<!--' + key + '-->') == 1
        shell = shell.replace('<!--' + key + '-->', value)
    assert re.findall(r'<section [^>]+id="p(\d+)"', shell) == [str(i) for i in range(1, 16)]
    assert 'asset:' not in shell and 'data:application/pdf' not in shell and 'RunTV' in shell
    target.mkdir(mode=0o700, parents=True, exist_ok=True)
    (target / 'index.html').write_text(shell)
    (target / 'relatorio.pdf').write_bytes(raw)


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit('Uso: python3 build.py <pdf da edição> <diretório privado>')
    build(Path(sys.argv[1]), Path(sys.argv[2]).resolve())


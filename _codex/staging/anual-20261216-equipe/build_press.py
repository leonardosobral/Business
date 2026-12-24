"""Retire the Q3 selectors from each environment's generated readers. No network."""
from pathlib import Path
import hashlib
import json
import re

HERE = Path(__file__).resolve().parent
CHECKOUT = HERE.parents[3] / 'RoadRunners'
MANIFEST = json.loads((HERE / 'baseline.json').read_text())


def once(text, pattern, replacement):
    if len(re.findall(pattern, text)) != 1:
        raise ValueError(f'Unexpected reader markup: {pattern}')
    return re.sub(pattern, replacement, text)


def reader(source, kind):
    html, marker, payload = source.partition('<script id="study-data"')
    if (kind == 'maratonas') != bool(marker):
        raise ValueError('Unexpected reader schema')
    html = once(html, r"\? toString\(URL\.ano\) : '2026';", "? toString(URL.ano) : '2025';")
    if kind == 'principal':
        html = once(html, r'principal/\?ano=2026"', 'principal/?ano=2025&fonte=atual"')
        if html.count('<option value="2026">2026 · janeiro–setembro</option>') != 2:
            raise ValueError('Unexpected edition picker')
        html = html.replace('<option value="2026">2026 · janeiro–setembro</option>', '')
        # Keep the 2025 title set by the CFML shell.
        html = html.replace('''<script>
    // Also resolve the edition when this HTML is opened directly or previewed locally.
    (function () {
      const partial = new URL(location.href).searchParams.get('ano') === '2026';
      document.title = 'O Brasil que Corre Provas · ' + (partial ? '2026 · Parcial' : '2025 · Prévia');
      document.querySelector('meta[name="description"]').content = 'Uma leitura do Brasil que corre provas: perfil, distâncias, desempenho e geografia. ' + (partial ? 'Edição parcial de 2026.' : 'Prévia web do estudo de 2025.');
    })();
  </script>
  ''', '', 1)
    else:
        # The existing JS reads the selected year from the query string.
        guard = '<cfinclude template="../_guard.cfm"/>'
        html = once(html, re.escape(guard), guard + """
<cfif NOT structKeyExists(URL,'ano')>
<cflocation url="/brasilquecorreprovas/imprensa/maratonas/?ano=2025" addtoken="false" statuscode="302"/>
</cfif>""")
        html = once(html, '<title>Maratonas do Brasil · 2026 · janeiro a setembro</title>',
                    '<title>Maratonas do Brasil · 2025 · janeiro a dezembro</title>')
        html = once(html, '<p id="hero-intro" class="hero-intro">[^<]+</p>',
                    '<p id="hero-intro" class="hero-intro">Veja todas as maratonas da seleção de 2025, os destaques das dez maiores e a comparação com 2024.</p>')
        html = once(html, '<button [^>]*data-year="2026"[^>]*>[^\\n]+</button>\\n', '')
        html = once(html, 'class="edition-button" type="button" data-year="2025" aria-pressed="false"',
                    'class="edition-button active" type="button" data-year="2025" aria-pressed="true"')
        html = once(html, 'Você está lendo 2026 · janeiro a setembro', 'Você está lendo 2025 · janeiro a dezembro')
        html = once(html, '<option value="2026">2026 · Jan–Set</option>', '')
        html = once(html, 'id="comparison-nav">2025 × 2026', 'id="comparison-nav">2024 × 2025')
        html, n = re.subn('<a [^>]*data-year-only="2026">[^<]+</a>', '', html)
        if n != 3:
            raise ValueError('Unexpected marathon inserts')
    if re.search(r'ano=2026|/2026/kit/|(?:value|data-year|data-year-only)="2026"', html):
        raise ValueError('Retired UI still present')
    return html + marker + payload


def build():
    writes = {}
    for env in ('dev', 'portal'):
        for kind in ('principal', 'maratonas'):
            rel = f'brasilquecorreprovas/imprensa/{kind}/index.cfm'
            src = (HERE / 'before' / env / rel).read_bytes()
            if hashlib.sha256(src).hexdigest() != MANIFEST[env][rel]:
                raise ValueError(f'Changed baseline: {env}/{rel}')
            candidate = reader(src.decode(), kind).encode()
            targets = [HERE / 'candidate' / env / rel]
            if env == 'dev':
                targets.append(CHECKOUT / rel)
            for target in targets:
                if target.is_symlink() or (target.exists() and target.read_bytes() not in (src, candidate)):
                    raise ValueError(f'Concurrent edits: {target}')
                writes[target] = candidate
    for path, candidate in writes.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.exists() or path.read_bytes() != candidate:
            path.write_bytes(candidate)
        print(hashlib.sha256(candidate).hexdigest(), path)


if __name__ == '__main__':
    build()

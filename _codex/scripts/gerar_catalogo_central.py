"""Regenera a parte editorial da Central a partir do plano, do mapa e do acervo."""
import argparse
import json
from pathlib import Path
import re
import subprocess

BASE = Path(__file__).resolve().parents[2]
DOCS = BASE / '_codex/docs'
DEST = BASE / 'estudo/central/catalogo.cfm'
MENU = {
    "inicio": "Visão geral",
    "edicoes": "Estudos e edições",
    "dados": "Dados e notebook",
    "qualidade": "Controle de qualidade",
    "editorial": "Produção editorial",
    "publicacoes": "Publicações",
    "lancamentos": "Lançamentos",
    "comercial": "Comercial e vendas",
    "clientes": "Clientes e acessos",
    "imprensa": "Imprensa e parceiros",
    "indicadores": "Indicadores",
    "documentacao": "Documentação"
}



def text(value):
    value = re.sub(r'\[([^\]]+)\]\([^)]+\)', r'\1', value)
    return value.replace('**','').replace('`','').strip()


def handbook():
    # Somente material editorial selecionado. Não incluir instruções de implantação,
    # código ou documentos arbitrários indicados pelo cliente.
    source = (DOCS/'plano_evolucao_estudo_anual_2026.md').read_text()
    detail, history, operations, notes = [], [], [], []
    for line in source.splitlines():
        row = re.match(r'^- \[([ x])\] \*\*(\d\d\.\d\d)\*\* (.+)', line)
        if row:
            done, code, body = row.groups()
            target = re.search(r'/estudo/anual/[^)]+#([\w-]+)',body)
            detail.append(dict(id=code, done=done=='x', text=text(body), anchor=target[1] if target else ''))
        if re.match(r'^\| (?:OP\d\d|\d\d/\d\d/\d{4}) \|',line):
            cells = [text(x) for x in line.strip('|').split(' | ')]
            assert len(cells)==4
            (operations if cells[0].startswith('OP') else history).append(cells)
    assert len(detail)>=54 and len({d['id'] for d in detail})==len(detail)
    assert [x[0] for x in operations]==[f'OP{i}' for i in range(18,28)]
    seen=set()
    for name in re.findall(r'\]\((2026-12-[\w-]+\.md)',source):
        if name in seen or not (DOCS/name).is_file():
            continue
        seen.add(name)
        lines = (DOCS/name).read_text().splitlines()
        headings = [text(x.lstrip('# ')) for x in lines if x.startswith('## ')]
        intro = [text(x) for x in lines[1:] if len(x)>55 and x[0].isalpha() and
                 not re.search(r'/var/|/Users/|/tmp/|senha|token|SHA-256|ssh |R\$',x,re.I)]
        notes.append(dict(file=name,title=text(lines[0].lstrip('# ')),topics=headings[:10],intro=intro[:3]))
    sections=[]
    for part in re.split(r'(?m)^## ',source)[1:]:
        heading,_,body=part.partition('\n')
        lines=[text(x) for x in body.strip().splitlines() if x.strip() and not x.startswith(('<a ','- [','| ---','### '))]
        if heading not in ('Histórico de entregas e decisões','Controle das etapas','Estudos específicos e fontes para investigar') and 'etapas 18 a 27' not in heading:
            sections.append([text(heading),lines])
    return dict(detail=detail,history=history,operations=operations,notes=notes,sections=sections)

def catalog():
    frames = []
    chapter = ''
    for line in (DOCS / '2026-12-19_mapa_editorial_anual.md').read_text().splitlines():
        if line.startswith('### '):
            chapter = line[4:]
        row = re.match(r'^\| (\d+) \| \[(.*?)\]\(https://business\.roadrunners\.run/estudo/anual/[^)]+#([\w-]+)\) \| ([^|]*) \| ([^|]+) \| (\d+) / (\d+) \| (.*) \|$', line)
        if row:
            num, title, anchor, kind, pages, tables, charts, note = row.groups()
            frames.append(dict(id=int(num), title=title, anchor=anchor, kind=kind, pages=pages,
                               chapter=chapter, tables=int(tables), charts=int(charts), note=note))
    plan = []
    for line in (DOCS / 'plano_evolucao_estudo_anual_2026.md').read_text().splitlines():
        row = re.match(r'^\| (?:\[(\d\d)\]\(#e\d+\)|(\d\d|V\d\d)) \| ([^|]+) \| ([^|]+) \| (.*) \|$', line)
        if row:
            stage, number, title, state, info = row.groups()
            item = stage or number
            anchor = re.search(r'https://business\.roadrunners\.run/estudo/anual/[^)]+#([\w-]+)', info)
            plan.append(dict(id=item, title=title, state=state, anchor=anchor[1] if anchor else '',
                             note=re.sub(r'\[(.*?)\]\([^)]+\)', r'\1', info) if item.startswith('V') else ''))
    files = dict(re.findall(r"'([\w-]+)':'([\w-]+\.(?:csv|pdf))'", (BASE/'estudos/lancamento/arquivo.cfm').read_text()))
    assert [x['id'] for x in frames] == list(range(1, 120)), len(frames)
    assert [x['id'] for x in plan] == [f'{p}{i:02}' for p in ['', 'V'] for i in range(1,18)], len(plan)
    assert len(files) >= 17
    # Apenas cenários de exemplo. O código e as condições de preço continuam
    # no modelo privado. Não publicar a proposta em arquivos JS públicos.
    scenario = """
      const {simular,precos,especiais}=require('./_codex/staging/colecao-2027/modelo.cjs');
      const conta='exemplo', anual='brasil-2026', combo='combo-2027', passe='passe-2027';
      const compra={conta,pedido:'exemplo-1',oferta:anual,pago:precos[anual],status:'PAGO'};
      const acordo={conta,produto_codigo:'anual-2026',percentual:50,status:'ELIGIBLE',origemAtiva:true,vigente:true};
      const geral=simular({conta,oferta:anual,beneficios:[acordo]});
      console.log(JSON.stringify({
        especial:precos[especiais[0]],trio:precos['trio-2027'],passe:precos[passe],anual:precos[anual],
        combo:precos[combo],parceiro:geral.diferenca,
        migracao:simular({conta,oferta:combo,compras:[compra]}).diferenca
      }))
    """
    prices = json.loads(subprocess.check_output(['node','-e',scenario],cwd=BASE))
    return dict(menu=MENU, frames=frames, plan=plan, files=files, prices=prices, guide=handbook())


def generate():
    data = json.dumps(catalog(), ensure_ascii=False, separators=(',', ':'))
    return ('<cfif getFileFromPath(getBaseTemplatePath()) EQ "catalogo.cfm" OR NOT isDefined("studyOwner")>'
            '<cfheader statuscode="404"/><cfabort/></cfif>\n'
            '<!--- Gerado por _codex/scripts/gerar_catalogo_central.py --->\n'
            '<script type="application/json" id="sh-catalog">\n'
            + data.replace('<', r'\u003c').replace('#', r'\u0023') + '\n</script>\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    if parser.parse_args().check:
        if DEST.read_text() != generate():
            raise SystemExit('Regere o catálogo da Central de estudos.')
    else:
        DEST.write_text(generate())

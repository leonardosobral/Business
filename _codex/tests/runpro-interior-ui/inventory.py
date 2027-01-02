"""Static coverage guard. From the checkout, run this file with Python 3.
Inventory tuples reference source files only, never authenticated URLs.
"""
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
inventory = json.loads((HERE / "inventory.json").read_text())
ignored = {"_codex", "_legado", "assets", "api", "docs", "lib", "output", "outputs", "tmp",
           "relatorios", "pesquisa", "estudos"}
includes = re.compile(r"""<cfinclude\s+template\s*=\s*['"]([^#'"]+)['"]""", re.I)

def source(file):
    return (ROOT / file).read_text(encoding="utf-8")

def related(entry, target):
    pending, seen = [ROOT / entry], set()
    while pending:
        file = pending.pop()
        if file == ROOT / target:
            return True
        if file in seen or not file.is_file() or ROOT not in file.parents:
            continue
        seen.add(file)
        for name in includes.findall(file.read_text(encoding="utf-8")):
            base = ROOT if name.startswith("/") else file.parent
            pending.append((base / name.lstrip("/")).resolve())
    return False

registered = set()
def register(entry):
    assert entry not in registered, "Duplicate entry: " + entry
    assert (ROOT / entry).is_file(), "Missing entry: " + entry
    registered.add(entry)

shell = source("includes/estrutura/header.cfm")
exempt = re.search(r'NOT listFindNoCase\("([^"]+)",\s*VARIABLES.template',shell,re.I)[1].split(",")
for view, selector, entry in inventory["shell"]:
    register(entry)
    s = source(entry)
    layout = s if 'estrutura/header.cfm' in s else source(view + '.cfm')
    start = layout.index('estrutura/header.cfm')
    assert '<main' in layout[start:], entry
    # Some workspaces set their template in the access include before the layout.
    settings = s
    for name in includes.findall(s[:s.find('estrutura/head.cfm')]):
        if name in ('includes/access.cfm', 'acesso.cfm'):
            settings += source((Path(entry).parent / name).as_posix())
    setting = re.search(r'<cfset\s+VARIABLES.template\s*=\s*([^>]+)>',settings,re.I)
    assert setting, entry
    values = re.findall(r"""['"](/[^'"]*)['"]""",setting[1])
    assert values and not set(values).intersection(exempt), entry
    assert selector and related(entry, view+".cfm"), (entry,view)
for entry, view in inventory["standalone"]:
    register(entry)
    assert related(entry,view), (entry,view)
    if view == 'convites/home.cfm':
        # Invitations use the server preference with inline styles and no scripts.
        assert 'html[data-mdb-theme="light"] main' in source(view) and 'invite-light' not in source(view)
    else:
        assert 'runpro-standalone.css' in source(view), view
for entry in inventory["dedicated"] + inventory["independent"]:
    register(entry)
for entry, target in inventory["alias"]:
    assert target in registered, (entry,target)
    register(entry)
    expected_url = "/" + target.removesuffix("index.cfm")
    assert expected_url in source(entry) or related(entry,target), (entry,target)
for entry, target in inventory["sharedView"]:
    register(entry)
    assert related(entry,target), (entry,target)
    assert any(related(route,entry) for _, _, route in inventory["shell"]), entry
for directory in ROOT.iterdir():
    if not directory.is_dir() or directory.name.startswith('.') or directory.name in ignored:
        continue
    for file in directory.rglob("*.cfm"):
        path = file.relative_to(ROOT).as_posix()
        if path.startswith('leaderboard/') and not path.startswith('leaderboard/admin/'):
            continue
        if file.name == 'index.cfm' or 'estrutura/head.cfm' in file.read_text(encoding='utf-8',errors='replace'):
            assert path in registered, "New entry needs a test: " + path
for group, rows in inventory.items():
    print(group, len(rows))

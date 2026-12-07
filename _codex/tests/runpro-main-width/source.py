"""Guard rendered layout sources. Run from any directory with Python 3."""
from pathlib import Path
import json
import os
import re

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
inventory = json.loads((HERE.parent / "runpro-interior-ui/inventory.json").read_text())
excluded = {"_codex", "_legado", "docs", "lib", "output", "outputs", "tmp",
            "relatorios", "pesquisa", "estudos"}
fluid = re.compile(r"(?<![\w-])container-fluid(?![\w-])", re.I)


def active(text):
    # ColdFusion permits nested <!--- comments --->.
    visible, depth = [], 0
    for chunk in re.split(r"(<!---|--->)", text):
        if chunk == "<!---":
            depth += 1
        elif chunk == "--->" and depth:
            depth -= 1
        elif not depth:
            visible.append(chunk)
    return re.sub(r"<!--.*?-->", "", "".join(visible), flags=re.S)


errors = []


def check(path, message, condition):
    if not condition:
        errors.append(f"{path}: {message}")


for directory, subdirs, names in os.walk(ROOT):
    folder = Path(directory)
    subdirs[:] = [d for d in subdirs if not d.startswith(".") and d not in {"node_modules", "vendor"}]
    if folder == ROOT:
        subdirs[:] = [d for d in subdirs if d not in excluded]
    if folder == ROOT / "leaderboard":
        subdirs[:] = [d for d in subdirs if d == "admin"]
        continue  # Public race display, including maps and TVs.
    for name in names:
        file = folder / name
        if file.suffix.lower() not in {".cfm", ".cfc", ".html", ".css", ".js"}:
            continue
        if folder == ROOT / "assets/css" and name in {"mdb.min.css", "mdb.rtl.min.css"}:
            continue
        content = file.read_text(errors="replace")
        if fluid.search(content):
            check(file.relative_to(ROOT), "Bootstrap fluid wrapper in use", not fluid.search(active(content)))

for view, selector, name in inventory["shell"]:
    source = (ROOT / name).read_text()
    shell = active(source if "estrutura/header.cfm" in source else (ROOT / (view + ".cfm")).read_text())
    check(name, "explicit page geometry required",
          re.search(r"""<main\b""", shell, re.I) and "runpro-main-content" in shell)

if errors:
    raise SystemExit("\n".join(errors))
print(f'All {len(inventory["shell"])} shared entry points declare main geometry. RunPro templates use no fluid wrapper.')

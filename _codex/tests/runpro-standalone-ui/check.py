"""From the repo root, run python3 _codex/tests/runpro-standalone-ui/check.py.
Requires Chrome, Node with Playwright and a JDK with CommandBox's Lucee libraries.
Set BOX_HOME and NODE_PATH if needed. Nothing is sent to a service.
"""
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
BOX = Path(os.environ.get("BOX_HOME", Path.home() / ".CommandBox"))
STATES = "invite denied support active access waiting unavailable live one team invitation stats bi".split()
VIEW_ONLY = {
    "convites/home.cfm": "<!doctype",
    "suporte/acesso/index.cfm": "<!doctype",
    "saude-eventos/central/index.cfm": "<head>",
    "saude-eventos/central/access-request.cfm": "<!doctype",
    "teams/convites/index.cfm": '<cfinclude template="../includes/header.cfm">',
}
INCLUDES = [
    "bi/includes/seo-web-tools-head.cfm",
    "includes/seo-web-tools-head.cfm",
    "includes/parts/business_delegation_form.cfm",
    "includes/estrutura/business_support_banner.cfm",
    *(f"teams/includes/{f}.cfm" for f in ("header", "registration", "fields", "admins", "footer"))
]

def prepare(web):
    for name in [*VIEW_ONLY, *INCLUDES]:
        source = Path(name).read_text()
        if name in VIEW_ONLY:
            marker = VIEW_ONLY[name]
            source = source[source.lower().index(marker):]
            if marker == "<head>":
                source = "<!doctype html><html>" + source
            source = source.replace("URL.percurso", "pageDistance")
            source = source.replace("pendingToken(SESSION)", "pendingToken({})")
            source = source.replace("SESSION.businessInviteCsrf", "inviteCsrf")
        if "<cfquery" in source.lower():
            raise ValueError("Unexpected SQL in " + name)
        target = web / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(source)
    team = Path("_codex/tests/teams/render.cfm").read_text().replace("../teams/", "teams/")
    team = team[:team.index("writeOutput('TEAMS_RENDER_PASSED")] + "writeOutput(html);</cfscript>"
    (web / "team.cfm").write_text(team)
    for name, head in (("bi",INCLUDES[0]), ("stats",INCLUDES[1])):
        (web / f"{name}.cfm").write_text(f"""<!doctype html>
<html data-mdb-theme="dark"><head><meta name="viewport" content="width=device-width, initial-scale=1">
<cfinclude template="{head}"/></head><body><main class="rp-bi-main px-3 mt-3">
<div class="card bg-warning text-white py-2 px-3">2026</div>
<label>Prova<input class="form-control" value="Maratona da Orla"></label>
<div class="table-responsive"><table style="width:950px"><tr><td>Dados</td></tr></table></div>
</main></body></html>""")

if __name__ == "__main__":
    with TemporaryDirectory() as folder:
        prepare(Path(folder) / "web")
        subprocess.run(["java","-cp",str(BOX/"lib"/"*"),str(HERE/"Render.java"),
                        folder,str(HERE/"fixture.txt"),*STATES],check=True)
        subprocess.run(["node",str(HERE/"browser.cjs"),folder,*STATES],check=True)

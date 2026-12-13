"""Render the real Business edit anchor with Adobe CF CLI, without DB or HTTP."""
from html.parser import HTMLParser
from pathlib import Path
import os
import re
import subprocess
import sys
import tempfile


class Links(HTMLParser):
    def __init__(self):
        super().__init__()
        self.hrefs = []

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            self.hrefs.append(dict(attrs)["href"])


def check(template, cli):
    src = Path(template).read_text()
    loop = re.search(r'<cfoutput\s+query="qContents">', src, re.I)
    row = src[loop.end():].split("</tr>", 1)[0]
    anchor, = [a for a in re.findall(r"<a\s[^\n]+>\s*Editar\s*</a>", row, re.I)
               if "/admin/content_edit" in a]
    ids = [3185, 3186, 3183, 3184, 3179, 3182, 3180, 3181, 3169, 3175,
           3178, 3177, 3164, 3176, 3163, 3162, 3174, 3173, 3172, 3171]
    base = "https://conteudo.roadrunners.run"
    with tempfile.TemporaryDirectory() as directory:
        work = Path(directory)
        render = (
            '<cfset qContents=queryNew("id","integer")>'
            f'<cfloop list="{",".join(map(str, ids))}" index="articleId">'
            '<cfset queryAddRow(qContents)><cfset querySetCell(qContents,"id",articleId)></cfloop>'
            '<cfsavecontent variable="out">'
            f'<cfloop array="#[\'{base}\',\'{base}/\']#" index="contentAdminBaseUrl">'
            + loop.group() + anchor + '</cfoutput></cfloop></cfsavecontent>'
            '<cfset fileWrite(getDirectoryFromPath(getCurrentTemplatePath()) & "result",out)>'
        )
        page = work / "check.cfm"
        page.write_text(render)
        env = {**os.environ, "JAVA_TOOL_OPTIONS": f"-Djava.io.tmpdir={work}"}
        subprocess.run([cli, str(page)], cwd=work, env=env, capture_output=True,
                       timeout=80, check=True)
        parser = Links()
        parser.feed((work / "result").read_text())
        expected = [f"{base}/admin/content_edit?id={i}" for i in ids] * 2
        if parser.hrefs != expected:
            raise SystemExit("FAIL: href differs from the ID of its row")
        print("PASS: 20 row-specific edit links, both base URL formats")


if __name__ == "__main__":
    check(*sys.argv[1:])

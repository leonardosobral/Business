"""Gera uma cópia portátil da demonstração e o pacote de avaliação do Run PRO."""
import re
from base64 import b64encode
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

SOURCE = Path(__file__).resolve().parent
BUSINESS = SOURCE.parents[2]
DESTINATION = BUSINESS / "outputs" / "road-runners-pass"
NAME = "Road-Runners-Pass-Business-v3"


def embed(path, mime):
    return f"data:{mime};base64," + b64encode(path.read_bytes()).decode("ascii")


def runpro_styles():
    # Só a tipografia e as faixas pertencem à demonstração, sem o restante do shell.
    styles = BUSINESS / "assets/css"
    fonts = BUSINESS / "assets/fonts/runpro-public"
    css = (styles / "runpro-standalone.css").read_text().split(":is(", 1)[0]
    css = re.sub(r'@import url\("runpro-stripes\.css[^"]*"\);',
                 lambda _: (styles / "runpro-stripes.css").read_text(), css)
    for font in ("body", "display"):
        data = embed(fonts / (font + ".woff2"), "font/woff2")
        css = css.replace("../fonts/runpro-public/" + font + ".woff2", data)
        css += "\n/*\n" + (fonts / (font + "-LICENSE.txt")).read_text() + "\n*/"
    return css


def standalone():
    page = (SOURCE / "index.html").read_text()
    for href in ("../../../assets/css/business-ui.css", "../../../assets/css/runpro-standalone.css", "business.css"):
        styles = runpro_styles() if "runpro-standalone" in href else (SOURCE / href).read_text()
        page = page.replace(f'<link rel="stylesheet" href="{href}">', f"<style>\n{styles}\n</style>")
    scripts = ""
    for source in ("simulador.js", "business.js"):
        page = page.replace(f'<script defer src="{source}"></script>', "")
        scripts += "<script>\n" + (SOURCE / source).read_text() + "\n</script>\n"
    page = page.replace("</body>", scripts + "</body>")
    for image, mime in (("v3/artes/rr-v3-lane.png", "image/png"), ("../../../lib/images/runpro.svg", "image/svg+xml")):
        page = page.replace(f'"{image}"', '"' + embed(SOURCE / image, mime) + '"')
    if re.search(r'(?:src|href)="(?!data:|#)|@import |url\("(?!data:)', page):
        raise ValueError("Dependência externa na demonstração")
    return page.encode("utf-8")


def build():
    html = standalone()
    files = {
        NAME + ".html": html,
        "Geraldo.html": (SOURCE / "v3/Geraldo.html").read_bytes(),
        "README.md": (SOURCE / "README.md").read_bytes(),
    }
    for name, content in files.items():
        if re.search(rb"BEGIN (?:RSA )?PRIVATE KEY|private_key_id|iam\.gserviceaccount\.com", content):
            raise ValueError("Revise o conteúdo de " + name)
    DESTINATION.mkdir(parents=True, exist_ok=True)
    (DESTINATION / (NAME + ".html")).write_bytes(html)
    package = DESTINATION / (NAME + ".zip")
    with ZipFile(package, "w", compression=ZIP_DEFLATED) as archive:
        for filename, content in files.items():
            archive.writestr(NAME + "/" + filename, content)
    with ZipFile(package) as archive:
        if archive.testzip() or len(archive.namelist()) != len(files):
            raise ValueError("Pacote incompleto")
    print(package)


if __name__ == "__main__":
    build()

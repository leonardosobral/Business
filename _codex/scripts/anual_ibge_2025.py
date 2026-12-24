"""Referência municipal estável da comparação de 2025 com 2026.

Baixar os três arquivos públicos abaixo em uma pasta fora do site, sem
descompactá-los. Executar com Python 3.10 ou posterior, sem bibliotecas extras.

    python3 anual_ibge_2025.py pasta_das_fontes > municipios.js

Cada linha contém código IBGE, UF, nome, população de 1/7/2025, indicador de
capital, latitude e longitude da sede e rótulo dos recortes metropolitanos.
"""
import hashlib
import json
import re
import sqlite3
import sys
import tempfile
import unicodedata
import xml.etree.ElementTree as ET
import zipfile
from collections import Counter, defaultdict
from contextlib import closing
from pathlib import Path

TERRITORIO = "https://geoftp.ibge.gov.br/organizacao_do_territorio/estrutura_territorial/"
POPULACAO = "https://ftp.ibge.gov.br/Estimativas_de_Populacao/Estimativas_2025/POP2025_20260828.ods"
RECORTES = TERRITORIO + "municipios_por_regioes_metropolitanas/Situacao_2020a2029/Composicao_RM_2025_v2.ods"
SEDES = TERRITORIO + "localidades/Localidades_do_Brasil/2022/Localidades_Brasil_gpkg.zip"
ARQUIVOS = {
    POPULACAO: "748303510fb724f11a6e36b3d3ba19d1655397cacabe7dad5ba82ac11d781629",
    RECORTES: "ca7623f79de3a6296e9986825f2ebadb30b03bc52426c4f12cbd737d2367b561",
    SEDES: "1d96d5f0b379972a506d4b18c3696af974fbe59f8f6680557cb3a6dd38a0eb57",
}


def planilhas(arquivo):
    with zipfile.ZipFile(arquivo) as planilha:
        raiz = ET.fromstring(planilha.read("content.xml"))
    for aba in raiz.findall(".//{*}table"):
        yield [
            ["".join(c.itertext()).strip() for c in linha.findall("./{*}table-cell")]
            for linha in aba.findall(".//{*}table-row")
        ]


def sedes(arquivo):
    # As capitais estaduais têm também uma linha como sede. O DF usa Brasília.
    sql = """
        SELECT CD_MUN, SIGLA_UF, NM_UF, SCT_LOCALIDADE, LAT_LOCALIDADE, LONG_LOCALIDADE
        FROM BR_localidades_2022
        WHERE CT_LOCALIDADE IN ('Cidade', 'Distrito Estadual de Fernando de Noronha')
    """
    with tempfile.TemporaryDirectory() as pasta:
        with zipfile.ZipFile(arquivo) as ibge:
            gpkg = ibge.extract("BR_localidades_2022.gpkg", pasta)
        with closing(sqlite3.connect(Path(gpkg).as_uri() + "?mode=ro", uri=True)) as db:
            locais = {}
            capitais = set()
            for codigo, uf, estado, categoria, lat, lon in db.execute(sql):
                cod = int(codigo)
                sede = (uf, estado, round(lat, 5), round(lon, 5))
                if locais.setdefault(cod, sede) != sede or not (-34 < lat < 6 and -74 < lon < -32):
                    raise ValueError(f"Coordenadas incompatíveis em {cod}")
                if (categoria or "").startswith("Capital"):
                    capitais.add(cod)
    if len(locais) != 5571 or len(capitais) != 27:
        raise ValueError("Conferir o cadastro de sedes e capitais")
    return locais, capitais


def referencia(pasta):
    fontes = {url: pasta / Path(url).name for url in ARQUIVOS}
    for url, arquivo in fontes.items():
        if hashlib.sha256(arquivo.read_bytes()).hexdigest() != ARQUIVOS[url]:
            raise ValueError(f"Fonte alterada. Conferir versão de {url}")
    locais, capitais = sedes(fontes[SEDES])
    grupos = defaultdict(set)
    # Primeira aba, apenas RM e RIDE (inclui a RAIDE Petrolina/Juazeiro).
    # A categoria é a coluna LABEL_CATMETROPOL, não sua subcategoria.
    # Guardar todas as associações oficiais sem duplicar o município.
    for linha in next(planilhas(fontes[RECORTES]))[1:]:
        if len(linha) > 12 and linha[8].startswith(("RM ", "RIDE ", "RAIDE ")):
            cod = int(linha[12])
            if locais[cod][0] != linha[2]:
                raise ValueError(f"Conferir estado do recorte {cod}")
            grupos[cod].add(linha[8])
    if len(grupos) != 1368 or len(set().union(*grupos.values())) != 86:
        raise ValueError("Conferir os recortes territoriais")

    brasil, municipios = planilhas(fontes[POPULACAO])
    habitantes = Counter()
    linhas = []
    for linha in municipios[2:]:
        if not linha or not re.fullmatch("[A-Z]{2}", linha[0]):
            continue
        codigo = int(linha[1] + linha[2])
        uf, estado, lat, lon = locais[codigo]
        if uf != linha[0]:
            raise ValueError(f"Conferir UF de {codigo}")
        pop = int(linha[4].replace(".", ""))
        habitantes[estado] += pop
        rm = " / ".join(sorted(grupos.get(codigo, ())))
        linhas.append([codigo, uf, linha[3], pop, int(codigo in capitais), lat, lon, rm])
    if len(linhas) != 5571 or {r[0] for r in linhas} != set(locais):
        raise ValueError("Incompatibilidade entre população e sedes")
    if len(habitantes) != 27 or sum(habitantes.values()) != 213421037:
        raise ValueError("Total populacional divergente")
    for nome, total in habitantes.items():
        oficial, = [int(r[1].replace(".", "")) for r in brasil if r and r[0] == nome]
        if oficial != total:
            raise ValueError(f"Conferir população de {nome}")
    chaves = {(r[1], re.sub("[^a-z0-9]", "", unicodedata.normalize("NFD", r[2].lower()))) for r in linhas}
    if len(chaves) != len(linhas):
        raise ValueError("Nomes ambíguos para a mesma UF")
    return linhas


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    dados = referencia(Path(sys.argv[1]))
    cabecalho = """/* IBGE · Referência fixa para os dois períodos. Ver nota metodológica da etapa 4.
 * Código IBGE, UF, nome, habitantes (01/07/2025), capital, latitude/longitude da sede
 * (Localidades do Brasil 2022), RM ou região integrada (composição de 2025). */
window.MunicipiosAnual = [
"""
    linhas = (json.dumps(row, ensure_ascii=False, separators=(",", ":")) for row in dados)
    sys.stdout.buffer.write((cabecalho + ",\n".join(linhas) + "\n];\n").encode("utf-8"))

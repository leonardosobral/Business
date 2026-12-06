"""Gera a busca local do mapa a partir do GeoPackage Localidades do Brasil 2022, do IBGE."""
import argparse
import json
import shutil
import sqlite3
import tempfile
import zipfile
from pathlib import Path


def cidades(arquivo):
    with tempfile.TemporaryDirectory() as pasta:
        banco = Path(pasta) / "localidades.gpkg"
        with zipfile.ZipFile(arquivo) as pacote, pacote.open("BR_localidades_2022.gpkg") as origem, banco.open("wb") as destino:
            shutil.copyfileobj(origem, destino)
        conexao = sqlite3.connect(banco.as_uri() + "?mode=ro", uri=True)
        try:
            linhas = conexao.execute("""
                SELECT CD_MUN, NM_LOCALIDADE, SIGLA_UF, LAT_LOCALIDADE, LONG_LOCALIDADE
                FROM BR_localidades_2022
                WHERE CT_LOCALIDADE IN ('Cidade', 'Distrito Estadual de Fernando de Noronha')
                ORDER BY CASE WHEN SCT_LOCALIDADE IN ('Capital Estadual', 'Capital Federal') THEN 0 ELSE 1 END, CD_MUN
            """).fetchall()
        finally:
            conexao.close()

    sedes = {}
    for codigo, nome, uf, latitude, longitude in linhas:
        if not codigo or not nome or not uf or not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
            raise ValueError(f"Sede municipal inválida: {codigo}")
        sedes.setdefault(codigo, [nome, uf, round(latitude, 5), round(longitude, 5)])
    if len(sedes) != 5571:
        raise ValueError(f"Esperadas 5571 sedes na edição de 2022, encontradas {len(sedes)}.")
    return sorted(sedes.values(), key=lambda linha: (linha[0], linha[1]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("arquivo", type=Path, help="Localidades_Brasil_gpkg.zip")
    parser.add_argument("--saida", type=Path, default=Path(__file__).resolve().parents[2] / "ads/gorunners/cidades.json")
    args = parser.parse_args()
    linhas = [json.dumps(cidade, ensure_ascii=False, separators=(",", ":")) for cidade in cidades(args.arquivo)]
    args.saida.write_text("[\n" + ",\n".join(linhas) + "\n]\n", encoding="utf-8")

"""Gera sugestões de bairros e sedes distritais, com um ponto de referência por local.

Execute com Shapely 2 e os dois GeoPackages oficiais do IBGE:
- Censo 2022, malha de bairros (BR_bairros_CD2022.gpkg)
  https://geoftp.ibge.gov.br/organizacao_do_territorio/malhas_territoriais/malhas_de_setores_censitarios__divisoes_intramunicipais/censo_2022/bairros/gpkg/BR/
- Localidades do Brasil 2022 (BR_localidades_2022.gpkg)
  https://geoftp.ibge.gov.br/organizacao_do_territorio/localidades/Localidades_do_Brasil/2022/Localidades_Brasil_gpkg.zip
"""
import argparse
import json
import sqlite3
import unicodedata
from collections import defaultdict
from pathlib import Path

from shapely import from_wkb
from shapely.geometry import Point


def chave(texto):
    return ''.join(c for c in unicodedata.normalize('NFD', texto.lower()) if not unicodedata.combining(c)).strip()


def grupo(nome):
    letra = chave(nome)[0]
    return 'ac' if letra <= 'c' else 'dh' if letra <= 'h' else 'iq' if letra <= 'q' else 'rz'


def geometria(blob):
    # O cabeçalho do GeoPackage antecede a geometria WKB e seu envelope é opcional.
    assert blob[:2] == b'GP'
    env = (blob[3] >> 1) & 7
    return from_wkb(blob[8 + (0, 32, 48, 48, 64)[env]:])


def banco(path):
    return sqlite3.connect(path.resolve().as_uri() + '?mode=ro', uri=True)


def gerar(bairros, localidades, destino):
    with banco(localidades) as db:
        municipios = {cod: (cidade, uf) for cod, cidade, uf in db.execute(
            'SELECT DISTINCT CD_MUN, NM_MUN, SIGLA_UF FROM BR_localidades_2022')}
        distritos = db.execute("""
            SELECT CD_MUN, NM_LOCALIDADE, CT_LOCALIDADE, LAT_LOCALIDADE, LONG_LOCALIDADE
            FROM BR_localidades_2022 WHERE CT_LOCALIDADE IN ('Vila','Regiões Administrativas do Distrito Federal')
            ORDER BY CD_MUN, CD_LOCALIDADE
        """).fetchall()

    pontos = defaultdict(dict)
    with banco(bairros) as db:
        assert db.execute("SELECT srs_id FROM gpkg_contents WHERE table_name='BR_bairros_CD2022'").fetchone() == (4674,)
        # Os polígonos descontínuos podem vir em múltiplas linhas com o mesmo código.
        # Para a câmera, o ponto deve estar dentro da maior parte do bairro.
        maiores = {}
        for codigo, municipio, nome, blob in db.execute('SELECT CD_BAIRRO, CD_MUN, NM_BAIRRO, geom FROM BR_bairros_CD2022'):
            forma = geometria(blob)
            if forma.geom_type == 'MultiPolygon':
                forma = max(forma.geoms, key=lambda parte: parte.area)
            if codigo in maiores and maiores[codigo][0] >= forma.area:
                continue
            ponto = forma.representative_point()
            lat, lng = round(ponto.y, 5), round(ponto.x, 5)
            if not forma.covers(Point(lng, lat)):
                lat, lng = ponto.y, ponto.x
            maiores[codigo] = (forma.area, municipio, nome.strip(), lat, lng)
        for area, municipio, nome, lat, lng in sorted(maiores.values()):
            pontos[municipio][chave(nome)] = [nome, lat, lng]

    for municipio, nome, tipo, lat, lng in distritos:
        if chave(nome) == chave(municipios[municipio][0]):
            continue
        codigo_tipo = 1 if tipo == 'Vila' else 2
        pontos[municipio].setdefault(chave(nome), [nome, round(lat, 5), round(lng, 5), codigo_tipo])

    grupos = defaultdict(lambda: defaultdict(list))
    for municipio, itens in pontos.items():
        for item in itens.values():
            assert -85 < item[1] < 85 and -180 < item[2] < 180 and item[0]
            grupos[grupo(item[0])][municipios[municipio]].append(item)
    for nome, cidades in sorted(grupos.items()):
        dados = [[cidade, uf, sorted(lista)] for (cidade, uf), lista in sorted(cidades.items())]
        linhas = [json.dumps(item, ensure_ascii=False, separators=(',', ':')) for item in dados]
        (destino / f'locais-ibge-{nome}.json').write_text('[\n' + ',\n'.join(linhas) + '\n]\n', encoding='utf-8')
    print('Municípios com sugestões intramunicipais:', len(pontos))
    for n, tipo in enumerate(['bairro', 'sede distrital', 'região administrativa']):
        print(tipo, sum((item[3] if len(item)>3 else 0) == n for locais in pontos.values() for item in locais.values()))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('bairros', type=Path)
    parser.add_argument('localidades', type=Path)
    parser.add_argument('--saida', type=Path, default=Path(__file__).resolve().parents[2] / 'ads/gorunners')
    args = parser.parse_args()
    gerar(args.bairros, args.localidades, args.saida)

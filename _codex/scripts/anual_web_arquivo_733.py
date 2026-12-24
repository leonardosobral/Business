"""Reconstitui em UTF-8 os complementos privados da edição anual 733."""
import hashlib
import json
import re
import sys
from pathlib import Path


ANUAL = Path(__file__).resolve().parents[2] / "estudo" / "anual"
SHA256 = "c13aa10fedcdfeb0c60a66a2775fc7266c742d4585157a7679b329a01a0624fd"


def reconstruir():
    dados = {}
    for nome, chave in (
        ("crescimento", "panorama_crescimento"),
        ("perfil-crescimento", "panorama_perfil"),
        ("maratonas", "maratonas_panorama"),
    ):
        arquivo = ANUAL / f"{nome}-733.cfm"
        blocos = re.findall(
            r"<cfsavecontent[^>]+>(.*?)</cfsavecontent>",
            arquivo.read_text(encoding="utf-8"),
            re.DOTALL,
        )
        if len(blocos) != 1:
            raise ValueError(f"Conteúdo inesperado em {arquivo.name}")
        dados[chave] = json.loads(blocos[0])
    bruto = json.dumps(dados, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    if hashlib.sha256(bruto).hexdigest() != SHA256:
        raise ValueError("O arquivo reconstruído diverge da edição original 733.")
    return bruto


if __name__ == "__main__":
    if sys.stdout.isatty():
        sys.exit("Direcione a saída para um arquivo temporário privado ou um verificador.")
    sys.stdout.buffer.write(reconstruir())

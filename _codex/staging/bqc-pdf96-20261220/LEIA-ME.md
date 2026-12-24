# O Brasil que Corre Provas 2026

Prévia interna de 96 páginas. Edição 800, pacote 11, apuração de 1º de janeiro a 16 de dezembro nos anos comparados, consolidação de 19/12/2026. O estudo está em revisão, em especial os recortes de 42 km nas páginas 43, 44 e 85 a 90.

## Gerar novamente

Execute a partir da raiz de Business, com Python 3.12, ReportLab, Pillow, fontTools com Brotli, NumPy e PyMuPDF.

```sh
pasta=_codex/staging/bqc-pdf96-20261220
saida=output/pdf/Brasil-que-Corre-Provas-2026-Edicao-800-96-paginas.pdf
mkdir -p tmp/pdfs output/pdf
python3 -B "$pasta/gerar.py" "$saida"
revisao=$(mktemp -d tmp/pdfs/prova96.XXXXXXXX)
python3 -B "$pasta/revisar.py" "$saida" "$revisao"
```

O comando de revisão renderiza o miolo e a capa, cria as amostras visuais `amostra.jpg` e `graficos.jpg`, verifica a posição dos textos, os destinos das remissões, os marcadores e a correspondência com as 117 seções editoriais do [mapa da consultoria](../../docs/2026-12-19_mapa_editorial_anual.md). Os dois quadros reservados à equipe não entram nos links. A consulta no Business exige acesso ao leitor.

## Fontes e escopo

- Abertura, sumário, resumo, metodologia e créditos em `gerar.py`. As páginas 7 a 95 usam `panorama.json`, `pessoas.json`, `territorios.json` e `mercado.json`. O campo `web` aponta para os números no mapa. Textos, notas, realces e escalas foram compostos para esta edição.
- Para conferir os cálculos do Panorama a partir do arquivo consolidado original, use `python3 -B "$pasta/gerar.py" /caminho/800f.json "$saida"`. O gerador verifica integridade, edição, pacote, corte, totais, saldos e a matriz de transição dos 1.611 pares. O original não faz parte da diagramação.
- A capa, o logotipo, as fontes e a cartografia do IBGE vêm do projeto Business. As imagens do miolo foram geradas por IA para a edição. Os recortes usam máscaras na página. Os originais permanecem intactos.
- A diagramação é específica deste recorte. Para usar outra edição, atualizar os quatro arquivos de conteúdo, a síntese, a citação, os destinos web, os testes e as referências cruzadas. Revalidar as ressalvas de acordo com os [controles de qualidade](../../docs/2026-12-19_qualidade_anual.md) antes de publicar.

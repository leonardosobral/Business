# O Brasil que Corre Provas 2026 · estudo de leitura

Dois protótipos locais, um resumo gratuito de oito páginas e um trecho de 16 páginas editoriais, uma abertura de anexos e seis anexos. Corte parcial em 16/12/2026, edição 800, pacote 11. Consultar a [proposta de organização e acesso](../../../output/pdf/Proposta-editorial-e-acesso-2026.md).

## Reproduzir

A partir da raiz de Business, usar Python 3.12, reportlab, fontTools, brotli, numpy, pillow e pypdf. Preservar a pasta vizinha `bqc-pdf96-20261220` e as fontes e imagens do Business.

```sh
pasta=_codex/staging/bqc-foto-piloto-v2
destino=$(mktemp -d tmp/pdfs/fotos.XXXXXXXX)
for nome in Brasil-que-Corre-2026-Piloto-Fotografia Brasil-que-Corre-2026-Resumo-gratuito
do
  python3 -B "$pasta/gerar.py" "$destino/$nome.pdf"
  python3 -B "$pasta/web.py" "$destino/$nome.pdf"
  python3 -B "$pasta/conferir.py" "$destino/$nome.pdf"
done
```

O gerador usa o nome da saída para selecionar o resumo. Ele produz a página impressa e um arquivo JSON de trabalho com seus textos, títulos, notas e remissões. As composições HTML usam esse arquivo e os mesmos ativos. As proporções dos gráficos devem ser revistas junto dos dados ao trocar de edição. As telas de consulta mantêm os links de pesquisa da equipe. As novas imagens ilustrativas e respectivas instruções estão em [fotos.md](fotos.md).

## Limites do piloto

Cada HTML contém o próprio PDF e as imagens para uso sem servidor. O arquivo do resumo não incorpora o PDF da edição ampliada. Os links de consulta do piloto ampliado apontam para o leitor autenticado no Business. Para o lançamento, separar as mídias e os PDFs em arquivos próprios, ligar o download às permissões da edição e substituir os endereços internos por destinos acessíveis ao público de cada produto. Nenhum arquivo desta pasta é uma rota publicada.

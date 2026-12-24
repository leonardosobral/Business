# Edição ilustrada de O Brasil que Corre Provas 2026

[Leitor de 101 telas](https://business.roadrunners.run/estudo/anual/editorial/?ano=2026) · [PDF de 101 páginas](https://business.roadrunners.run/estudo/anual/editorial/pdf.cfm?ano=2026) · [Leitor de consultas](https://business.roadrunners.run/estudo/anual/?ano=2026&edicao=800&pacote=11)

A edição integral do estudo usa o corte parcial de 16/12/2026, edição 800, pacote 11. Os dados são uma fotografia dessa edição. Alterações no painel de consultas não recalculam esta publicação. Para um novo corte, conferir os textos, valores, notas e endereços, gerar os dois formatos juntos e versionar o destino de ambos.

## Leitura

O menu Equipe do anual abre a edição ilustrada ou baixa o PDF. Os dois endpoints incluem o controle de administrador de `estudo/anual/_guard.cfm`. O servidor só entrega arquivos fixos em `/var/lib/runnerhub/business-anual/editorial/800-11/` após a autorização. As consultas e a versão gratuita foram preservadas.

As 84 páginas editoriais incluem capa, guia, 11 aberturas fotográficas, resultados e citação. A página 85 é o índice dos anexos de 86 a 100. Os destaques remetem aos detalhes e os anexos oferecem os caminhos de volta. As 117 consultas editoriais do [mapa de origem](2026-12-19_mapa_editorial_anual.md) são acessíveis por links que fixam a edição e o pacote. Os controles 118 e 119 continuam no ambiente da equipe. As imagens internas geradas com IA são ilustrativas. A malha estadual, adaptada do IBGE, mantém a atribuição e a licença na página de créditos.

## Coleção de 2027

A [página 101](https://business.roadrunners.run/estudo/anual/editorial/?ano=2026#p101) apresenta quatro estudos complementares. O sumário, o último anexo e os quatro capítulos relacionados dão acesso à coleção. No leitor web, o link de retorno conduz à página que abriu a coleção. Cada capa abre a ficha do estudo. O botão e o QR Code apontam para o [catálogo da coleção](https://business.roadrunners.run/estudos/?produto=colecao-2027).

| Chamada | Especial | Previsão |
| --- | --- | --- |
| 32 · Participação feminina | [Elas correm](https://business.roadrunners.run/estudos/?produto=elas) | Março |
| 46 · Meias maratonas | [O Brasil dos 21 km](https://business.roadrunners.run/estudos/?produto=meias) | Abril |
| 56 · Geografia | [O Brasil corre no interior](https://business.roadrunners.run/estudos/?produto=interior) | Maio |
| 78 · Maratonas | [Maratonas do Brasil](https://business.roadrunners.run/estudos/?produto=maratonas) | Agosto |

As datas são previsões. A página apresenta a modalidade avulsa e o passe anual, sem preço ou cobrança. As capas vêm de `estudos/colecao/capas/` e ficam incorporadas aos dois formatos. Antes de distribuir uma nova edição, conferir os meses em `specials` no gerador e na biblioteca de estudos.

## Reprodução

[Fontes da edição](../staging/bqc-100-20261220) · [Piloto fotográfico](../staging/bqc-foto-piloto-v2) · [Quadros de origem](../staging/bqc-pdf96-20261220)

Execute na raiz do Business no macOS, com Python 3.12, pypdf, reportlab, Pillow, pdftoppm, cwebp, sips, Node com Playwright CLI e Chrome. O diretório temporário é individual por execução.

```sh
base=_codex/staging/bqc-100-20261220
pasta=$(mktemp -d tmp/pdfs/anual101.XXXXXXXX)
python3 -B "$base/build.py" "$pasta"
node "$base/render.cjs" "$pasta"
python3 -B "$base/build.py" "$pasta" --deliver
python3 -B "$base/validar.py" "$pasta"
node "$base/render.cjs" "$pasta" screen offline
python3 -B "$base/build.py" "$pasta" --contact
```

A entrega local em `output/pdf/Brasil-que-Corre-Provas-2026-Completo.html` incorpora o PDF para uso offline. Para o ambiente restrito, usar apenas `index.html` e `livro.pdf` da pasta de montagem, fora da raiz web. O download do leitor hospedado passa por `pdf.cfm`. O leitor usa o fragmento `#pN` para marcar cada página e permite alternar para leitura contínua.

## Conferência da coleção em 21/12/2026

- PDF com 101 páginas e 101 destinos. As 414 ligações internas distintas, 117 consultas e cinco destinos da coleção conferem entre web e PDF. A comparação do texto das 100 páginas anteriores apontou acréscimos apenas no sumário, nos quatro destaques e no link do último anexo.
- Leitura óptica do QR Code na página 101, download local idêntico ao PDF, navegação por teclado, sumário, leitura contínua e retorno à origem no leitor. Conferência do layout em seis larguras de 320 a 1440 px. As sessões do Chrome usadas na validação foram encerradas.

A atualização de 21/12/2026 incluiu a nova dupla na capa de Elas correm. A versão de 101 páginas foi publicada somente na área de equipe. Ver [catálogo, conferência e reversão](2026-12-21_colecao_estudos.md).

## Conferência da primeira versão em 20/12/2026

- PDF de 100 páginas, 100 destinos e 406 conexões internas distintas. Atalhos de ida e volta verificados nos dois formatos. Download do leitor local idêntico ao PDF entregue.
- Chrome isolado em seis larguras de 320 a 1440 px. Testes de sumário, índice, retorno, leitura contínua, teclado e endereço direto. Conferência visual do conjunto com miniaturas. Os dois novos links do menu foram verificados localmente em 320, 390 e 1440 px.
- 70 testes do anual aprovados. Três templates compilados no ColdFusion. Conferência dos cinco arquivos publicados por SHA-256 e leitura dos dois arquivos privados pelo usuário do serviço.
- HTTPS sem sessão devolveu 401 para o anual e os dois formatos, 400 para ano incorreto, 405 para POST e 404 para caminhos estáticos diretos. Não houve teste com sessão administrativa em produção.
- Backup da entrada anterior e manifestos em `/var/backups/business-anual-editorial-800-11-sBeEAYCG`. Para reverter, conferir se o manifesto de produção continua válido, restaurar a entrada anterior e retirar apenas as rotas novas e seus dois arquivos privados, preservando as outras edições.

# Resumo gratuito de O Brasil que Corre Provas 2026

[Revisar a web](https://business.roadrunners.run/estudo/anual/resumo/?ano=2026) · [Revisar o PDF](https://business.roadrunners.run/estudo/anual/resumo/pdf.cfm?ano=2026) · [Edição ilustrada integral](2026-12-20_edicao_ilustrada_anual.md)

## Distribuição

O material é destinado ao público geral. Nesta etapa só administradores do Business podem abri-lo pelo menu Equipe do anual. Os dois endpoints usam o controle existente em `estudo/anual/_guard.cfm`. Não houve alteração no hotsite, no acesso antecipado, no produto pago, na campanha da ABRACEO ou na venda. O botão da página 8 abre o [aviso oficial de lançamento](https://business.roadrunners.run/estudos/?interesse=anual), que exige login e confirmação da preferência. A revisão não cadastrou nenhuma pessoa.

As duas versões usam a edição 800, pacote 11. O corte parcial vai de 1º de janeiro a 16 de dezembro, pela data de encerramento das provas. A capa abre seis descobertas. O convite da página 8 apresenta a íntegra e, no PDF, inclui QR Code para o mesmo aviso. Cada descoberta informa a página da resposta na edição integral e leva à apresentação da oferta.

| Resumo | Descoberta | Detalhe na íntegra |
| --- | --- | --- |
| 2 | 6.813.461 chegadas em 7.922 provas no Brasil | Crescimento nas mesmas provas, p. 4 |
| 3 | Sul, única região com maioria das chegadas de rua fora das capitais (68,43%) | Participação do interior nas cinco regiões, p. 52 |
| 4 | Mulheres respondem por 93,4% do aumento das chegadas em 1.611 provas comparáveis | Distâncias com maioria feminina, p. 30 |
| 5 | 28,2% das chegadas com tempo líquido válido em até meia hora nos 5 km de rua | Tempos de 10 km até uma hora, p. 93 |
| 6 | Preço mínimo anunciado igual nos 5 e 10 km em 95,7% das 279 provas comparadas | Entrada e categoria geral, p. 72 |
| 7 | 960.988 chegadas em novembro | Fim de semana com mais provas, p. 60 |

A capa usa a foto e o título da edição completa, com a identificação de resumo gratuito. A página 8 mostra miniaturas reais das páginas 18, 33, 25 e 73 da íntegra. O leitor web permite ampliar cada imagem, percorrer a seleção com setas e fechar com Esc. O PDF mostra as quatro na mesma página. Só entram imagens JPEG com 300 pixels de altura. Nenhum dos formatos permite baixar a íntegra a partir das amostras.

A [página 9](https://business.roadrunners.run/estudo/anual/resumo/?ano=2026#p9) apresenta Elas correm, O Brasil dos 21 km, O Brasil corre no interior e Maratonas do Brasil. As capas abrem as amostras públicas. O botão e o QR Code levam ao [catálogo de especiais](https://business.roadrunners.run/estudos/?produto=colecao-2027). Ver [montagem e publicação da coleção](2026-12-21_colecao_estudos.md).

Antes da distribuição pública, atualizar o corte e os denominadores dos dois anos, conferir as perguntas com a paginação definitiva e seguir a [trilha de lançamento](2026-12-16_estudo_anual.md). Só substituir o aviso pelo acesso à compra quando houver oferta ativa e testada.

## Montagem e conferência

[Gerador e testes](../staging/bqc-resumo-20261220). Executar na raiz do Business no macOS com Python 3.12, reportlab, pypdf, sips, cwebp, pdftoppm (Poppler), Node, Playwright CLI e Chrome. Usar o PDF integral de 100 páginas da mesma edição em `output/pdf/Brasil-que-Corre-Provas-2026-Completo.pdf` e a malha de `estudo/anual/cartografia.js`.

```sh
src=_codex/staging/bqc-resumo-20261220
pasta=$(mktemp -d tmp/pdfs/resumo8.XXXXXXXX)
python3 -B "$src/build.py" "$pasta"
node "$src/render.cjs" "$pasta"
python3 -B "$src/build.py" "$pasta" --deliver
node "$src/render.cjs" "$pasta" offline
```

Em `output/pdf`, o HTML portátil incorpora só o PDF de nove páginas. Para revisão no servidor, usar `index.html` e `resumo.pdf` na pasta privada `/var/lib/runnerhub/business-anual/resumo/800-11/`. O leitor hospedado pede o PDF ao servidor após autorização. A montagem define uma lista restrita de conteúdos e valida os links do PDF e do HTML antes de gerar os arquivos finais.

Verificações em 20/12/2026 cobriram seis larguras de tela, links de ida e volta, leitura contínua, sumário, paginação, teclado, QR Code e download offline. Passaram 70 testes do anual e três compilações de templates. Em produção, as duas rotas responderam 401 sem sessão, 400 para ano inválido e 405 para POST. Os nomes de arquivo diretos retornaram 404. Os cinco arquivos publicados conferem por SHA-256. Não houve navegação com sessão administrativa em produção.

A revisão anterior de oito páginas substituiu apenas o HTML e o PDF privados. Para conferir essa versão, usar os manifestos `site.sha256` e `geral.sha256` em `/var/backups/business-anual-resumo-800-11-PdJrXJwP`. A versão anterior está em `antes-geral`, com o manifesto `elas.sha256`. A primeira versão está em `antes-elas`, com `privado.sha256`. Para reversão completa, conferir os manifestos, recuperar apenas a entrada anterior se continuar compatível e retirar exclusivamente os dois endpoints e os dois arquivos privados do resumo.

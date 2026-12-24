# Biblioteca de estudos e coleção 2027

O [catálogo público](https://business.roadrunners.run/estudos/) reúne os estudos anuais de 2025 e 2026 e [oito amostras gratuitas](https://business.roadrunners.run/estudos/?produto=colecao-2027). A edição de 2025 abre o leitor publicado e a página oficial de download da Road Runners. A de 2026 informa a previsão de janeiro de 2027 e oferece o aviso. O [resumo de nove páginas](2026-12-20_resumo_gratuito_anual.md) e a [íntegra de 101](2026-12-20_edicao_ilustrada_anual.md) continuam em revisão administrativa, com o corte parcial de 16/12/2026.

## Páginas dos especiais

Cada capa abre uma leitura web e um PDF de três páginas. A página 2 traz uma descoberta de O Brasil que Corre Provas 2025, v3.10.3, com a referência impressa e link para a versão publicada. A terceira página apresenta as perguntas da pesquisa futura. As artes são ilustrativas. A dupla jovem de Elas correm foi gerada para esta edição. As demais imagens são do acervo ilustrado do anual. Os meses são previsões.

| Especial | Previsão | Base pública de 2025 |
| --- | --- | --- |
| [Elas correm](https://business.roadrunners.run/estudos/?produto=elas) | Março | p. 6 |
| [O Brasil dos 21 km](https://business.roadrunners.run/estudos/?produto=meias) | Abril | p. 8 |
| [O Brasil corre no interior](https://business.roadrunners.run/estudos/?produto=interior) | Maio | p. 10 |
| [Maratonas do Brasil](https://business.roadrunners.run/estudos/?produto=maratonas) | Agosto | p. 13 |
| [A corrida depois dos 50](https://business.roadrunners.run/estudos/?produto=longevidade) | Setembro | p. 4 |
| [A disputa pelo calendário](https://business.roadrunners.run/estudos/?produto=calendario) | Outubro | p. 11 |
| [Organizadores e circuitos](https://business.roadrunners.run/estudos/?produto=organizadores) | Em pesquisa | p. 6 |
| [Quanto custa correr?](https://business.roadrunners.run/estudos/?produto=precos) | Em pesquisa | p. 6 |

Organizadores e preços ficam por último. Mostram, por enquanto, a presença dos 5 km nos eventos e o peso das distâncias nos resultados. Atribuição por organizador e vendas pagas dependem de conferência.

## Acesso e ofertas

A rota usa o parâmetro de produto que a biblioteca já aceita e uma lista fechada de arquivos. Os atalhos antigos de conta, gestão e arquivo são preservados. O aviso do anual usa ANUAL e os lançamentos dos especiais usam EDITORIAL. O acesso continua pelo login do Business. As preferências são independentes, explícitas e revogáveis. Não há cadastro por tema nem envio automático novo.

O [modelo comercial](2026-12-20_modelo_comercial_colecao.md) só simula a compra. Na página pública aparecem as modalidades previstas sem valores, datas de cobrança ou checkout. O passe inclui os especiais lançados no ano civil de 2027. Só o combo agrega o estudo anual de 2026 ao passe. Nenhuma migração ou concessão de acesso foi feita.

## Reprodução

Usar a raiz do Business, com Python 3, ReportLab, pypdf e Playwright CLI com o Chrome instalado no macOS. Os geradores escrevem em estudos/colecao. O arquivo de 2025 é uma cópia da capa já publicada e deve ser mantido. Regenerar as edições privadas após alterar as capas. A edição completa vem antes do resumo, que usa as miniaturas do PDF integral.

```sh
src=_codex/staging/colecao-2027
pasta=$(mktemp -d tmp/pdfs/colecao27.XXXXXXXX)
node "$src/capas.cjs" "$pasta"
python3 -B "$src/qr.py"
node "$src/catalogo.cjs" "$pasta"
python3 -B "$src/verificar.py"
node "$src/preferencias.cjs" "$pasta"
node --test _codex/tests/estudo_*anual.test.cjs "$src/modelo.test.cjs"
```

## Entrega de 21/12/2026

- Compilação do template no ColdFusion. Testes de 12 páginas em seis larguras locais, desktop e celular em produção. Arquivos dos oito PDFs recebidos por HTTPS idênticos aos validados. QR Codes conferidos. Passaram 81 testes do anual e da proposta comercial.
- Preferências conferidas com respostas simuladas, sem gravar na base. Conferência das telas de login sem sessão. Acesso direto à íntegra e ao resumo de 2026 retornou 401 sem login. Não houve sessão administrativa em produção.
- Backup em `/var/backups/business-estudos-uNrIaSYK`. Manifestos `catalogo.sha256` e `privados.sha256`. As versões anteriores ficam em `site/estudos`, `resumo` e `editorial`, com os manifestos anteriores. Em caso de reversão, conferir os hashes atuais, restaurar os dois diretórios de leitura privada, a entrada e o script da biblioteca. Retirar só os novos arquivos que ainda coincidirem com o manifesto. Preservar alterações posteriores. Sem mudanças no controle de acesso global.

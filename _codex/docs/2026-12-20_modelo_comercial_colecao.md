# Estudos Road Runners · proposta comercial para 2027

**Uso interno, valores em avaliação.** O catálogo apresenta o que a equipe está preparando. O [simulador](../staging/colecao-2027/modelo.cjs) serve para comparar propostas antes de abrir a venda. Não grava dados, processa pagamentos, envia e-mails ou concede acesso.

## O que o leitor compra

Separar na vitrine o ano estudado e o ano de lançamento. **O Brasil que Corre Provas 2026** cobre a temporada de 2026. O **Passe de especiais 2027** reúne as edições temáticas lançadas em 2027, inclusive as anteriores à compra. Uma pessoa pode querer qualquer um dos dois ou ambos. Manter as opções avulsas e oferecer a migração pela diferença ajuda quem prefere conhecer a qualidade de um título primeiro.

| Opção | Conteúdo previsto em web e PDF | Preço em estudo |
| --- | --- | ---: |
| Resumo | Seleção gratuita do Brasil 2026 | Grátis |
| Brasil 2026 · `brasil-2026` | Edição completa com anexos | R$ 199 |
| Um especial | Um título publicado, escolhido pelo leitor | R$ 99 |
| Três especiais · `trio-2027` | Três títulos diferentes, já publicados e ainda sem acesso | R$ 249 |
| Passe de especiais · `passe-2027` | Especiais efetivamente publicados na coleção durante 2027 | R$ 399 |
| Brasil 2026 + passe · `combo-2027` | Edição completa de 2026 e todos os especiais do passe | R$ 499 |

O arquivo de 2025 mantém as condições originais. A edição anual sobre a temporada de 2027 fica fora destas ofertas. A proposta considera uma compra por conta, sem renovação automática. A duração da licença, as regras de uso institucional e a política de reembolso ainda precisam de aprovação.

Os temas previstos são Elas Correm, meias maratonas, maratonas, interior, corredores 50+, calendário e, ao fim da fila, organizadores e preços. Priorizar a qualidade dos dados. Tratar como previsão cada mês divulgado. O passe acompanha as publicações efetivas do ano, sem garantir uma quantidade ou um tema em avaliação. Se uma edição passar a 2028, fica fora do passe de 2027.

## Quando a coleção compensa

| Interesse | Menor custo em títulos e trios | Com Brasil 2026 a preço cheio |
| --- | ---: | ---: |
| 1 especial | R$ 99 | R$ 298 |
| 2 especiais | R$ 198 | R$ 397 |
| 3 especiais | R$ 249 | R$ 448 |
| 4 especiais | R$ 348 | R$ 547 |
| 5 especiais | R$ 447 | R$ 646 |

O combo começa a compensar com **quatro especiais** e o passe sozinho com **cinco**. São comparações de custo para o leitor. Não medem margem da operação. Enquanto a publicação desses títulos estiver incerta, recomendo priorizar avulsos e permitir a migração posterior pelo valor pago. A equipe pode testar interesse antes de assumir o compromisso de vender o passe.

### Migração e ABRACEO

| Compra anterior | Próximo interesse | Simulação |
| --- | --- | ---: |
| Brasil 2026 por R$ 199 | Combo | R$ 300 |
| Passe por R$ 399 | Combo | R$ 100 |
| Especial por R$ 99 | Passe | R$ 300 |
| Trio por R$ 249 | Passe | R$ 150 |
| Trio por R$ 249 e migração ao passe por R$ 150 | Combo | R$ 100 |
| Brasil 2026 com 50% por R$ 99,50 | Passe em separado | R$ 399 |

O [benefício ABRACEO](2026-11-04_estudo_abraceo_beneficio_anual_50.md) se aplica uma vez à compra avulsa do Brasil 2026, mediante elegibilidade vigente e validada para a conta. O valor reduzido de R$ 99,50 somado ao passe custa **R$ 498,50**, uma economia de R$ 0,50 frente ao combo. Mostrar essa alternativa sem somar o desconto à promoção do combo.

Na migração, descontar o valor efetivamente pago uma vez por pedido conciliado da mesma conta. Por exemplo, na compra do passe após um trio, o segundo pedido registra apenas a diferença. Uma migração seguinte soma R$ 249 e R$ 150. Não incluir a prévia, convites, benefícios sem pagamento, compras de terceiros, estornos ou pagamentos pendentes. Se a conta já possui o conteúdo, indicar a biblioteca. Em caso de divergência ou diferença nula por acúmulo de pagamentos, encaminhar à revisão sem criar crédito sacável.

## Integração futura no Business

1. **Catálogo.** Manter o produto existente `anual-2026` como referência de `brasil-2026`. O [esquema dos estudos](../sql/2026-10-09_estudo_acesso_q3.sql) aceita os tipos `PREVIA` e `ANUAL` a partir de 2026. O arquivo de 2025 pode usar sua URL original. Para os especiais será necessário suportar um tipo próprio e vincular cada publicação aprovada a uma versão explícita. Modelar passe, trio e combo como ofertas que reúnem conteúdos.
2. **Interesse.** O [serviço da biblioteca](../../estudos/includes/StudyAccess.cfc) permite os tipos `ANUAL` e `EDITORIAL`. Preservar a finalidade do aviso da edição anual. Avisos de especiais exigem preferência própria por tema ou coleção, com registro de consentimento e retirada.
3. **Cotação e compra.** A [API da biblioteca](../../estudos/api.cfm) gerencia conta, interesses e convites. O módulo ainda precisa de pedidos pagos e de integração com um provedor de pagamento. Versionar a tabela de preços, calcular a cotação no servidor em centavos, conferir identidade, elegibilidade, produtos liberados, direitos existentes e pagamentos conciliados. Registrar composição, descontos e créditos usados em cada pedido. Impedir a reutilização simultânea do mesmo crédito.
4. **Leitura.** Hoje `estudo.acessos` exige um voucher. Prever direitos por pedido e publicação separadamente, mantendo os vouchers originais. Após confirmação verificada e idempotente, liberar web e PDF da versão aprovada. Recalcular a cobertura do passe a cada lançamento. Em estorno, preservar os demais direitos independentes da conta. Manter a revisão administrativa em rotas próprias.
5. **Antes de ativar.** Confirmar preços, política de migração, títulos viáveis, licença e suporte. Validar as etapas da [trilha do anual](2026-12-16_estudo_anual.md) com conta comum, ABRACEO, conta errada, aprovação, recusa, clique repetido, confirmação duplicada, estorno, revogação, novo login, PDF direto e chegada de novo especial.

## Simulação local

Executar na raiz do Business, com Node.js. As entradas são fictícias. O histórico representa o estado conciliado, uma linha por pedido. O simulador compara ofertas individuais e a composição do combo. A tabela de quantidades acima serve para comparar avulsos com trios.

```sh
node _codex/staging/colecao-2027/modelo.cjs
node --test _codex/staging/colecao-2027/modelo.test.cjs
```

Exemplo de cenário com uma publicação e um pedido já pago.

```js
const { simular } = require('./_codex/staging/colecao-2027/modelo.cjs')
const proposta = simular({
  conta: 'exemplo',
  oferta: 'combo-2027',
  publicacoes: [{ id: 'elas', ano: 2027, status: 'PUBLICADO' }],
  compras: [{ conta: 'exemplo', pedido: 'A', oferta: 'brasil-2026', status: 'PAGO', pago: 19900 }]
})
console.log(proposta.diferenca) // 30000 centavos
```

Os [testes](../staging/colecao-2027/modelo.test.cjs) exercitam os cenários de produto, titularidade, migração e benefício com dados sintéticos. O simulador fica restrito à pasta de trabalho da equipe. Ele não é uma fonte de autorização, de preço público ou de confirmação de pagamento.

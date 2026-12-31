# Estudos do Business · Biblioteca e atendimento comercial

Em 27/12/2026, a biblioteca passa a concentrar as leituras da conta pessoal e o acompanhamento de solicitações da edição anual. A central administrativa reúne o acompanhamento da operação. A entrega da íntegra paga continua bloqueada.

Em **28/12/2026**, o logotipo e o link de retorno passaram a abrir a [vitrine do Road Runners](https://roadrunners.run/estudos/). Os dois atalhos de especiais abrem a [coleção pública](https://roadrunners.run/estudos/?produto=colecao-2027). A navegação de conta segue no Business. Os endereços do catálogo antigo agora redirecionam à ficha correspondente no portal por HTTP 302. A divulgação de preços e o pagamento seguem desativados. [Verificação e recuperação](2026-12-27_central_estudos.md#redirecionamento-do-catálogo-antigo).

Em **28/12/2026**, a [Central integrada](2026-12-28_organizacao_estudos.md) passou a receber o atendimento da equipe. A biblioteca conserva as abas anteriores e exibe a edição, os formatos e os lugares disponíveis conforme as [licenças vigentes](2026-12-28_licencas_estudos.md). A entrega aguarda o fechamento e a aprovação da edição anual.

## Caminhos do leitor

| Entrada | O que acontece |
| --- | --- |
| [Meus estudos](https://business.roadrunners.run/estudos/?interesse=anual#biblioteca) | Mostra o estudo aberto de 2025 e o anual de 2026 em preparação, inclusive para quem ainda não tem leitura privada. Há caminhos para amostras, publicidade e eventos. |
| [Licenças](https://business.roadrunners.run/estudos/?interesse=anual#licencas) | O leitor solicita condições de uso individual, empresarial ou institucional e acompanha a resposta. |
| [Imprensa](https://business.roadrunners.run/estudos/?interesse=anual#imprensa) | Abre a mesma área com a modalidade de imprensa para apresentar uma pauta. Quem tem solicitação existente pode editá-la. |
| [Avisos do anual](https://business.roadrunners.run/estudos/?interesse=anual#anual) e [avisos dos especiais](https://business.roadrunners.run/estudos/?interesse=editorial) | Cada preferência tem seu próprio consentimento. Solicitar proposta, fazer login ou consultar o acervo não inscreve a conta em avisos. |
| [Primeiro acesso](https://business.roadrunners.run/estudos/primeiro-acesso/) | Mantém as regras de validação da parceria ABRACEO. O benefício de 50% elegível aparece separado da leitura da prévia e da compra. |
| [Clientes e acessos](https://business.roadrunners.run/estudo/central/?aba=clientes) e [Gestão de convites](https://business.roadrunners.run/estudos/?interesse=anual#gestao) | O atendimento do anual fica na Central, com filtros e paginação. A gestão anterior permanece disponível. |

Ao compartilhar um link da conta, use os endereços da tabela. Favoritos antigos que trazem somente `#biblioteca`, `#gestao`, `#anual` ou `#licencas` depois de `/estudos/` passam pela vitrine. Como o servidor não recebe o trecho depois de `#`, o navegador usa JavaScript para abrir a aba correspondente no Business. Sem JavaScript, use o link direto de Meus estudos. `#imprensa` na vitrine mostra a seção pública. Para enviar uma pauta, use o link de Imprensa da tabela.

O login usa os retornos permitidos pelo Business. Para voltar à área escolhida, o navegador guarda por até cinco minutos a âncora interna e o momento da entrada. O retorno consome o registro na mesma aba. A identidade permanece no Business. A biblioteca consulta a conta autenticada mesmo que a pessoa também tenha acesso a uma empresa.

A leitura arquivada de janeiro a setembro usa o produto `previa-2026-q3`. A prévia do anual usa `previa-anual-2026`, condicionado à liberação da parceria e à publicação aprovada. Um convite resgatado antes da liberação aparece como pendente de publicação. A edição completa em preparação não aponta para o relatório interno. As rotas de leitura, convite e resgate continuam válidas.

## Como atender

1. Em **Clientes e acessos** na Central ou em **Gestão de convites**, localize a solicitação pelo número, nome ou e-mail. Confira a finalidade, a organização informada e o tamanho da equipe. O nome declarado no formulário não comprova representação da empresa.
2. Em **Atualizar atendimento**, escolha **Em análise**, **Respondida** ou **Encerrada sem liberação**. As duas últimas exigem uma mensagem. Escreva somente o que o leitor pode ver.
3. A biblioteca mostra a resposta e a última atualização. A equipe vê quem respondeu. O fluxo não envia e-mail. Preços, condições, convites e cobranças continuam sem aprovação automática.
4. O solicitante pode atualizar a finalidade, mudar a modalidade ou reabrir uma solicitação encerrada. Informe necessidades simultâneas no mesmo texto. Um registro já vinculado a convite permanece protegido. Havendo alterações em outra aba, recarregue antes de reenviar.

## Dados e indicadores

- `estudos/api.cfm` aceita POST com CSRF da sessão. `StudyAccess.cfc` valida o usuário autenticado a cada operação e exige administrador para `reviewAnnualInquiry`. O envio `annualInquiry` grava uma solicitação por usuário e produto em `estudo.solicitacoes`. A modalidade de imprensa usa `EDITORIAL`. As demais usam `PROFISSIONAL`.
- O campo `empresa` tem até 160 caracteres. A finalidade tem até 1.200. A modalidade individual fixa uma pessoa. Nas demais, o pedido inclui o número inteiro de leitores de 1 a 999.999. A resposta tem até 1.000 caracteres. São limites do formulário, sem definição de pacote comercial.
- `estudo.auditoria_comercial` registra `ANNUAL_INQUIRY` no envio e nas edições, com modalidade e tamanho da equipe. `ANNUAL_INQUIRY_REVIEW` registra andamento e resposta. O texto da finalidade vigente fica no pedido. A resposta pública vem do evento mais recente. A nota administrativa permanece privada. A revisão usa o identificador do último evento e bloqueio da linha durante a escrita. A criação concorrente usa a unicidade do banco.
- **Solicitações abertas** inclui recebidas, em análise e respondidas enquanto `status=PENDING`. O encerramento marca `DECLINED`. As respostas não geram vendas. O painel de gestão mostra até 200 pedidos, priorizando os em aberto. Os agregados da central são calculados sobre todos os registros. **Leitores** conta usuários distintos com acesso ativo por produto. A mesma pessoa pode ter mais de um voucher.
- A atualização usa o banco atual. Nenhuma migração, concessão de acesso, inscrição de empresa ou alteração de campanha é necessária para receber solicitações.

## Entrega privada e gestão dos lugares

Em **Meus estudos**, a conta pessoal vê os materiais autorizados e suas datas. O titular de empresa ou instituição pode atribuir lugares por e-mail e retirar um acesso para realocá-lo. Consulte as [regras da entrega](2026-12-28_publicacoes_entrega.md) e o [controle de licenças](2026-12-28_licencas_estudos.md). Cada entrega verifica os direitos da pessoa e a identificação dos arquivos aprovados.

## Histórico do protótipo de licenças pagas

O arquivo `_codex/tests/biblioteca_licencas_prototipo.sql` serve exclusivamente a um teste em memória. Ele verifica a relação entre pedido, comprador, produto, publicação específica, pagamento conciliado, estorno integral e assentos nominais. Um uso empresarial depende da conta ativa e do vínculo direto da pessoa. A revogação permite realocar a posição mantendo o histórico. Uma segunda publicação no mesmo ano não assume a licença da primeira.

A aplicação não carrega esse SQL. Para vender, ainda será preciso decidir condições comerciais, política de atualização da edição adquirida, validade e transferência dos acessos, faturamento, estornos e canal de pagamento. A integração precisará confirmar a autoridade de quem administra os assentos, autenticar os eventos do provedor, conciliá-los com idempotência e verificar a permissão no leitor para cada abertura. As regras comerciais devem ser testadas em ambiente isolado antes de qualquer disponibilização.

## Verificações reproduzíveis

Com as dependências locais de `_codex/tests`, execute na raiz do Business.

```sh
node --check estudos/biblioteca.js
node --test _codex/tests/biblioteca_licencas.test.cjs _codex/tests/estudo_central_banco.cjs
```

Em 27/12 passaram os cinco testes com a versão do PGlite fixada no projeto e com a versão 0.6.4. As consultas foram extraídas dos componentes e executadas sobre dados sintéticos. A suíte cobre o contrato das ações, consultas da biblioteca, revisão e reabertura, protótipo de assentos, isolamento dos históricos da central por produto, edição, pacote e item, conflito e agregados comerciais.

`_codex/tests/biblioteca_fluxo.cjs` gera um cenário para `playwright-cli run-code --filename`. Gere o arquivo em uma pasta temporária, use uma sessão exclusiva com página inicial em branco e garanta o encerramento da sessão mesmo em caso de erro. O cenário usa o HTML de entrada e da área autenticada do template, os estilos e o script da biblioteca. Intercepta todas as requisições e simula o retorno de login sem chamar o provedor. Foram verificados 320, 390 e 1.440 px, atendimento e resposta, conflito, retorno à imprensa, bloqueio da prévia, arquivo liberado e preferências. As duas sessões isoladas foram fechadas. Cada uma teve oito processos rastreados pelo PID e pela hora de início, sem remanescentes. Esses testes locais não executam o motor ColdFusion nem gravam em produção.

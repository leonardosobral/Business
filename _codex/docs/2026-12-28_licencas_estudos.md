# Licenças, convites de imprensa e entrega da edição anual

**28/12/2026 · Etapas 23, 24, 25 e 27.** [Central de estudos](https://business.roadrunners.run/estudo/central/?aba=clientes) · [Biblioteca pessoal](https://business.roadrunners.run/estudos/?interesse=anual#biblioteca) · [Atendimento](2026-12-27_biblioteca_estudos.md)

A equipe pode conceder um convite nominal sem cobrança para uma publicação aprovada. Isso exige uma ação explícita de administrador global. A solicitação da pessoa, a resposta da equipe e a aprovação editorial têm registros próprios. Cada leitor precisa de um direito vigente para abrir o material. As vendas permanecem bloqueadas. Não há rota pública para criar oferta, cobrar ou confirmar pagamento.

## Operação no Business

1. Abra a solicitação do anual. Confira a finalidade, o nome e a identidade da pessoa. Se o solicitante alterar o pedido durante a análise, recarregue o registro.
2. Confira os controles da publicação na Central. A edição deve cobrir o ano completo. A última aprovação da referência precisa continuar válida e coincidir com o conteúdo disponível.
3. Se houver autorização para distribuir o material, escolha o período, os formatos permitidos e registre a justificativa interna. O servidor determina a modalidade pelo pedido. A atualização da solicitação informa à pessoa que há um convite. Nenhuma mensagem é enviada por e-mail.
4. A equipe pode revogar a licença. A operação preserva o histórico, encerra as posições da equipe vinculadas à licença e reabre o atendimento do convite vigente para análise.

| Modalidade | Quem pode receber | Material e ações |
| --- | --- | --- |
| Imprensa | Pessoa da solicitação de imprensa | Resumo em HTML. O administrador pode liberar o PDF do resumo e definir embargo de leitura. A exportação permanece indisponível. |
| Individual | Pessoa da solicitação individual | Edição integral em HTML. PDF e exportação dependem de opções expressas. |
| Empresa e instituição | Pessoa com vínculo direto de titular ativo da conta informada | O titular administra os lugares em Meus estudos. A leitura é nominal. Se o titular desejar ler, precisa ocupar um dos lugares. |

As datas são de Brasília. Início e fim são inclusivos. O embargo de leitura impede a abertura antes da data registrada, inclusive para quem possui um convite. A data de embargo precisa cair dentro da vigência. O início da leitura não dispara publicação pública.

O titular informa o e-mail de um integrante ativo da conta. O servidor exige uma única correspondência e registra o vínculo original. A autorização cessa se a conta, o usuário, a titularidade ou o vínculo se tornar inválido. Um novo vínculo com outro identificador exige nova atribuição. As posições continuam ocupadas até o titular liberar o lugar ou a licença ser revogada. Atribuir um lugar não cria uma conta empresarial. A alteração exige a versão atual da licença e trava a linha enquanto calcula a ocupação.

## Contratos da aplicação

- [Serviço de licenciamento](../../estudos/includes/StudyLicensing.cfc). As ações administrativas passam por `estudo/central/dados.cfm` e pelo controle global da Central. `licenses` consulta, `grantLicense` concede por solicitação e `revokeLicense` encerra. A concessão recebe o identificador da revisão do pedido. A revogação recebe a versão da licença.
- A [API da biblioteca](../../estudos/api.cfm) utiliza a identidade pessoal e o token da biblioteca. `myLicenses` consulta, `assignSeat` atribui pelo e-mail e `revokeSeat` retira pelo identificador do assento. O titular só vê seus próprios contratos empresariais. Os dois comandos exigem a versão atual da licença.
- [Entrega](../../estudo/includes/StudyRelease.cfc). Cada requisição de HTML, PDF ou exportação revalida a identidade, o direito, a publicação e o material. `releaseId` identifica a aprovação assinada do lançamento. A autorização é específica da edição e do pacote. Uma consolidação posterior preserva a referência anterior. Reabrir a aprovação, rever um controle obrigatório da mesma edição ou substituir os arquivos validados impede entregar uma versão divergente.
- O histórico administrativo apresenta os 200 eventos de licenciamento mais recentes. O registro completo permanece em `estudo.auditoria_comercial`. As justificativas internas ficam fora da resposta da biblioteca. A identificação da empresa digitada no formulário não comprova vínculo.

## Venda bloqueada e ensaio de conciliação

A [migração aditiva](../sql/2026-12-28_estudos_licencas.sql) instala a função `estudo.vendas_estudos_abertas()` com retorno constante falso. Não existe chave no URL, na sessão ou no formulário para habilitar venda. O catálogo de ofertas começa vazio. O componente CFML sempre responde com `salesOpen=false` e não chama funções de pedido ou de pagamento.

O [ensaio em PostgreSQL descartável](../tests/estudos_licenciamento.test.cjs) usa valores fictícios. Apenas nesse banco em memória a suíte substitui a função de bloqueio. A simulação percorre a compra de uma oferta anual pessoal ou empresarial com vigência e direitos explícitos. A conta institucional precisa ter titular ativo. A versão da oferta é imutável. Uma compra conciliada cria ou um direito pessoal ou uma licença empresarial com vagas por atribuir.

O ensaio de benefício verifica o vínculo de origem com o convite resgatado, a campanha anual da ABRACEO, sua vigência e a elegibilidade no pedido e novamente na confirmação. A redução vale uma vez, só no anual avulso pessoal, sem somar benefícios. Quando os centavos não permitem divisão exata, a operação exige revisão.

A conciliação exige um operador autorizado e a referência do pedido, identificador do evento, moeda e valor integral correspondentes. Uma repetição idêntica retorna o resultado de repetição e preserva a operação original. Divergência, pagamento posterior ao cancelamento e estorno anterior à confirmação são recusados. O estorno integral invalida a licença e seus lugares. O teste também confirma que repetir a notificação do pagamento original não restaura o direito.

Para vender ainda será preciso aprovar ofertas, licenças e vigências comerciais, faturamento, tratamento de estornos e condições dos parceiros. Uma integração com o provedor escolhido deverá autenticar o evento e o recebedor antes da conciliação. Nenhum provedor ou integração fiscal foi configurado. Os especiais, trios, passe e combo permanecem no [simulador privado](2026-12-20_modelo_comercial_colecao.md), sem emissão de pedido para produtos ainda em pesquisa.

## Instalação e conferência

A migração foi aplicada uma única vez em transação com o proprietário do esquema, com o [resultado verificado pelo Business](2026-12-28_organizacao_estudos.md). Não reaplicar. Ela exige as tabelas atuais de conta, vínculos, situação das pessoas e o schema comercial de estudos. Cria objetos novos, sem alterar o conteúdo existente, cadastrar preços, conceder licenças ou publicar materiais. As funções usam os privilégios do chamador. Nenhum objeto do pacote concede acesso público. Se a instalação falhar, reverter a transação. Para desfazer a aplicação depois de publicada, reverter os componentes e rotas conforme o manifesto de implantação. Preservar os registros privados e a auditoria. O protótipo SQL antigo de testes não faz parte da instalação.

A suíte usa PGlite, com o pacote disponível no ambiente ou seu caminho no parâmetro de ambiente `BIBLIOTECA_PGLITE`. Na raiz do Business, executar `node --test _codex/tests/estudos_licenciamento.test.cjs`. Os sete testes usam tabelas sintéticas, a definição comercial original, a migração completa e as consultas extraídas do componente. Não enviam convites, não utilizam dados pessoais reais e não escrevem no servidor do Business.

# Road Runners Pass no Business · v3

## Experimente a operação do parceiro

Abra `Road-Runners-Pass-Business-v3.html` em um navegador. O arquivo funciona sozinho, inclusive sem rede. O guia imprimível do Juan está em `Geraldo.html`. Seus itens de liberação são verificações a fazer.

A versão 3 separa a instalação pelo atleta da validação pelo parceiro. O operador usa o **Leitor**. A carteira, o QR do atleta e os botões de instalação ficam fora dessa tela. O simulador usa apenas dados fictícios, sem câmera, autenticação, carteira, servidor ou crédito real. Recarregar ou reiniciar apaga a sessão.

### Roteiro rápido

1. Em **Leitor**, mantenha **Passe válido** e escolha **Simular leitura do QR**. Abra **Retirada de kit** e cancele. A consulta mantém o saldo. Confirme uma nova consulta e veja o recibo.
2. Faça uma nova leitura. A segunda retirada de kit fica bloqueada. Selecione **Ver motivo** para registrar a consulta recusada. A hidratação tem três usos e o desconto da loja é ilimitado enquanto houver estoque. Cada entrega exige outra leitura.
3. Em **Run Points**, confirme o resgate de 50 RP. Abra **Histórico → Só pendentes**, selecione o recibo e use **Simular retorno do jogo**. Confira que o mesmo recibo passa a confirmado. Essa ação representa o retorno do serviço na demonstração.
4. Em **Campanhas**, pause ou retome uma oferta. Crie uma de teste com evento, tipo, público, local, período, quantidade, estoque em unidades, limite, intervalo, custo por resgate e orçamento. A quantidade de RP ou tickets é definida no cadastro. A unidade e a operadora são fixas. As datas incluem o último dia no horário de Brasília.
5. Em **Relatórios**, escolha uma campanha para conferir consultas, atleta único, entregas confirmadas, pendências, recusas por motivo, estoque e orçamento. A seleção de um benefício registra uma consulta. Abrir a lista não conta. Um recibo pendente reserva estoque e orçamento até a conciliação.

| Cenário de teste | Resultado esperado |
| --- | --- |
| Passe válido | A operadora consulta e confirma uma entrega por leitura. A confirmação expira em dois minutos. |
| Sem vínculo com Go Runners | RP e tickets ficam indisponíveis antes da reserva. |
| Sem inscrição no evento | Não há retirada de kit ou outro benefício exclusivo para inscritos. |
| Passe revogado, operador de outra empresa ou sem conexão | O leitor recusa a operação antes de mostrar a atleta. |

Os cenários alteram apenas a leitura simulada. O restante do painel continua acessível para treinamento. Uma única atleta de exemplo é usada em todos os cenários.

## Próximas decisões para o piloto

Para o primeiro teste, sugerimos uma empresa, um evento e um kit por atleta com inscrição confirmada. Definir fonte e status das inscrições, locais, horários, estoque, orçamento, operadores autorizados, suporte e responsável por pausar. As mudanças de premiação, acesso e orçamento exigem um fluxo de aprovação próprio no plano da v3.

O roteiro recebido relata que a solicitação de publicação do Google foi enviada. O pacote não comprova envio ou aprovação. Também não contém o passe Apple assinado. Conferir o console da RunnerHub, validar o certificado utilizado pelo serviço e testar o cartão já salvo em Android e iPhone antes de divulgar.

| Responsável | Escopo proposto | O que confirmar |
| --- | --- | --- |
| Road Runners | Emitir uma credencial revogável por atleta e manter o vínculo com o ID canônico. Disponibilizar um serviço de validação ao Business. | Emissor técnico, domínio de validação, autenticação entre serviços, revogação e reemissão. |
| Business / Run PRO | Configurar campanhas, locais, operadores, público e estoque. Autorizar consulta, confirmação e histórico por empresa. | Empresa e evento piloto, fonte de inscrições válidas, funções que podem criar campanhas e efetuar a entrega. |
| Go Runners | Apresentar o mesmo passe com vínculo confirmado e, em uma fase posterior, processar créditos uma única vez por resgate. | Vínculo por `rr_user_id` e contrato para crédito, consulta do resultado e tratamento de falhas. |

### Como aproveitar o Business

- O login existente em `includes/backend/backend_login.cfm` e o contexto em `includes/backend/business_account_context.cfm` fornecem identidade e empresa ativa. Consultar os vínculos de gestão e operação e conferir, no servidor, a autorização específica de cada campanha e ponto de retirada. O navegador não escolhe a empresa.
- Como referência de navegação, `includes/estrutura/sidenav.cfm` já agrupa os cupons em **Marketing e audiência → Campanhas** para administração e em **Divulgação** para empresas. O controle de acesso precisa proteger a rota e os dados além do menu.
- A consulta de `tb_inscricoes` em `notificacoes/includes/send_backend.cfm` relaciona atleta e evento. Antes de liberar o kit, definir como a origem confirma pagamento, cortesia, cancelamento e transferência. O simples vínculo com o evento é insuficiente.
- `portal/funil/includes/report_backend.cfm` já lê o vínculo com o Go Runners para métricas. `administracao/gorunners/RunPointsAdmin.cfc` consulta relatórios. Um resgate que concede crédito ainda depende de uma operação de escrita acordada com o jogo.

### Fluxo a validar antes de produção

1. O QR de uso leva um identificador opaco. O navegador remove o fragmento antes de carregar integrações externas. O operador se autentica e a consulta segue por POST. O endereço sugerido pelo Juan é `https://business.roadrunners.run/pass/validar`. Sem sessão autorizada, pedir login e nova leitura. A instalação da carteira fica separada. Sem autorização, ocultar as informações do atleta.
2. A operação de consulta proposta, `POST /pass/check`, valida passe, conta, operador, local, período e elegibilidade. Ela mostra as campanhas permitidas sem consumir saldo e entrega uma autorização de curta duração para a opção escolhida.
3. Após confirmação explícita, `POST /pass/redeem` recebe a autorização e um identificador único da tentativa. Revalidar as regras e atualizar orçamento, estoque, contador por atleta e recibo na mesma transação. Reenviar a mesma tentativa deve recuperar o recibo original. Outra tentativa com uma autorização já usada deve ser rejeitada.
4. Registrar empresa, campanha, operador, horário, resultado e recibo. Manter o token fora de logs. Para RP ou tickets, usar uma fila transacional e um identificador único no Go Runners. O crédito permanece pendente até a confirmação do jogo.

Os dois caminhos de API são propostas. A validação real ainda precisa cobrir isolamento entre empresas, duas confirmações concorrentes do último item, queda de rede, revogação, reemissão e falha de crédito. O piloto deve conferir o QR no cartão já salvo em Android e iPhone.

### Observações para a equipe técnica

- A entrega sugerida ocorre exclusivamente pelo app oficial autenticado, com o botão da carteira compatível no próprio aparelho. O roteiro começa pelo modelo Generic do Google. Loyalty aparece como alternativa. A web e a PWA do atleta ficam sem a carteira.
- A referência de provisionamento depende da origem de elegibilidade e de um serviço de identidade. Ela não implementa autenticação, leitura, entrega nem as rotas propostas. A emissão, a confirmação transacional e o crédito pelo Go Runners precisam de testes separados.
- Alinhar o formato de `appleAuthToken` antes da integração. O guia do Juan cita base64url e o exemplo Node usa hexadecimal. Os modelos Google de instalação deixam `iat` para inclusão pelo serviço, conforme o guia.
- A demonstração usa dados em memória e o fuso de Brasília. As ações de cadastro e operação estão juntas para facilitar a avaliação. A validação de papéis, as aprovações, o uso simultâneo de dois leitores, a compensação de falhas e a conciliação com sistemas reais ficam para a homologação.

## Arquivos do Business

No repositório, `_codex/docs/road-runners-pass/index.html` abre o protótipo com os recursos do projeto. A subpasta `v3/` preserva a entrega original do Juan para consulta interna. Os arquivos `Cartao.html`, `LEIA-ME.md` e `artes/` da pasta superior são da versão anterior. Os modelos e scripts de referência ficam fora do HTML distribuído e do pacote de demonstração.

Execute `node --test _codex/tests/road-runners-pass-demo.test.cjs` na raiz do Business para verificar as regras da simulação. Para gerar o HTML e o ZIP em `outputs/road-runners-pass/`, execute `python3 _codex/docs/road-runners-pass/empacotar.py`.

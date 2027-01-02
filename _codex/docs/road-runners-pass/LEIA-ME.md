# Road Runners Pass | Entrega para o Leo

Objetivo: uma credencial permanente por atleta, reutilizável em várias campanhas. Abrir Cartao.html com a pasta artes ao lado para ver o layout aprovado nos apps. Toque para alternar o QR fictício. Este exemplo funciona offline e não emite passes.

## O que já existe
- Google Wallet de teste no projeto runnerhub-wallet-br, emissor RunnerHub 3388000000023284462, classe 3388000000023284462.road_runners_pass. O objeto de demonstração usa rede local e imagens temporárias. Não reutilizar seu QR em produção.
- O piloto do Go Runners usa cartões por campanha. O exemplo local de passe permanente simula a escolha de benefício. A integração Run PRO e a emissão permanente estão por implementar.
- A conta de serviço deve permanecer no backend. Não enviar chaves em mensagens nem incluí-las no app.

## Apresentação
1. Usar o layout integral de Cartao.html no Road Runners e no Go Runners. Adaptar nome, referência e QR dinamicamente, mantendo o cartão no topo. A referência visível é apenas informativa.
2. Google Wallet: hospedar artes/pass.png em HTTPS estável como heroImage, artes/pass-wide.png como wideLogo e usar #151619 como hexBackgroundColor. artes/logo.png é uma alternativa de cabeçalho simples para evitar duplicar a marca. Nome em header, Titular em subheader, referência em barcode.alternateText. A tela de instalação mostrou apenas o cabeçalho e o titular. No Android testado, o passe salvo mostra wideLogo, titular, QR e só então a arte grande de heroImage, repetindo a marca. A imagem acima do QR em cardBarcodeSectionDetails é limitada a 20 dp. Para evitar repetição, preferir um cabeçalho único e retirar o banner duplicado na próxima versão. Reservar a composição integral acima do QR para os apps e a web. Não embutir dados pessoais nas artes públicas.
3. Apple Wallet: prototipar como storeCard no Pass Designer, com logo, faixa strip adaptada, nome em campo nativo e QR. Conferir recortes e contraste em iPhone antes de assinar. A composição das duas carteiras é controlada pelo sistema.
4. Separar link de instalação e QR de uso. Nunca publicar o link de instalação individual como imagem do cartão.

## Proposta de integração para o Run PRO
- Road Runners emite uma credencial opaca revogável por atleta. Vincular à identidade canônica. No Go Runners, usar users.rr_user_id quando confirmado. Sem vínculo, não creditar RP nem criar associação por nome.
- Parceiro configura campanha, operadores, período e fuso, locais, público elegível, estoque, benefício e limite por atleta (1, N ou ilimitado). A identidade do parceiro vem da sessão autenticada.
- QR comum abre https://<dominio>/validar#<token>. A câmera abre a página. Limpar o fragmento do histórico após leitura e enviar o token por POST HTTPS. Não registrar o token em logs. Sem sessão de operador autorizada, pedir login e não expor dados do atleta. Um QR estático pode ser fotografado. Para acesso sensível exigir uma confirmação adicional.
- POST /pass/check {token, campaignId} consulta sem consumir. Se não houver seleção, retornar apenas campanhas autorizadas para aquele operador e elegíveis para o atleta. Fornecer saldo de usos, motivo de bloqueio ou autorização de confirmação de curta duração vinculada ao operador, atleta e campanha.
- POST /pass/redeem {confirmationId, requestId} exige confirmação explícita. Revalidar permissões, validade, revogação, elegibilidade, estoque e limite dentro da transação. Serializar por campanha e atleta, conferir versão do contador e impedir repetição da confirmação. A mesma chave de idempotência deve retornar o mesmo recibo. Registrar campanha, operador, horário, resultado e recibo.
- Para RP ou tickets, encaminhar ao Go Runners com identificador único do resgate, fila transacional e consumidor idempotente. Manter pendente até confirmação, permitindo repetir a entrega sem crédito duplo. O parceiro não define a quantidade no leitor.
- Os caminhos acima são uma proposta de contrato. Confirmar com o Leo a autenticação entre sistemas, o domínio, a fonte das inscrições e a gestão das permissões.

## Aceite
Testar leitura sem consumo, operador de outra empresa, duas confirmações simultâneas do último uso, repetição após queda de rede, uso 4 de 3, ilimitado, vencimento, revogação e reemissão sem zerar histórico. Testar saldo e estoque após falha de crédito. Verificar cartão salvo em Android e iPhone, além da tela inicial de instalação. Sem conexão, não autorizar resgate.

## Referências oficiais
- https://developers.google.com/wallet/generic/resources/template
- https://developers.google.com/wallet/reference/rest/v1/genericobject
- https://developer.apple.com/pass-designer/

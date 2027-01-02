# Google Wallet • somente app Android
Projeto runnerhub-wallet-br • emissor RunnerHub • Issuer ID 3388000000023284462 (string, nunca converter para Number).
Conta de serviço runnerhub-wallet-issuer@runnerhub-wallet-br.iam.gserviceaccount.com
Classes de teste existentes: 3388000000023284462.road_runners_pass e 3388000000023284462.road_runners_pass_loyalty_test.

1. Confirmar acesso de publicação em https://pay.google.com/business/console/ e conferir a conta de serviço como desenvolvedora no emissor. Conferir API em https://console.cloud.google.com/apis/library/walletobjects.googleapis.com?project=runnerhub-wallet-br . O acesso ao projeto Cloud sozinho não basta. Não usar Merchant ID do Google Pay.
2. No backend obter OAuth com o escopo https://www.googleapis.com/auth/wallet_object.issuer . Base REST https://walletobjects.googleapis.com/walletobjects/v1/ . Usar SDK oficial e credenciais de serviço gerenciadas. Nunca enviar a chave para o navegador.
3. Escolher um prefixo de arquivos, generic ou loyalty. Para a classe, GET {prefixo}Class/{id}, POST {prefixo}Class só em 404. Para Loyalty verificar APPROVED antes de criar objetos. Um erro de acesso não é ausência. Validar a classe já existente antes de reaproveitar. Não alterar os testes.
4. Por atleta usar {prefixo}Object.json e um serial UUID estável. Criar com POST {prefixo}Object, reler em conflito, garantir titular correto e atualizar com PATCH {prefixo}Object/{id}. Para testes use um ambiente restrito. O nome e ID vêm do Road Runners. O número legível não autoriza resgates. A arte no rodapé é deliberadamente estreita.
5. Preencher {prefixo}Save.json com o ID já criado, ajustar origins aos sites efetivos, incluir iat em segundos e assinar JWT RS256 no servidor com a identidade de serviço. Referência do link assinado do Google para a camada de integração, sem publicá-lo no site do atleta: https://pay.google.com/gp/v/save/{JWT}. Usar POST autenticado para solicitar o link, resposta privada e sem cache. Em Meu Pass, exibir apenas “Adicionar à Carteira do Google”. O toque abre a confirmação no mesmo celular. Nunca transformar o link de instalação em QR. No app, preferir PayClient.getPayApiAvailabilityStatus e savePassesJwt do SDK Android, passando o JWT gerado no servidor. Tratar sucesso, cancelamento e erro. Não expor a emissão em sites ou PWA. Uma WebView própria deve chamar somente uma ponte nativa autorizada. Proteger o link como credencial. Não registrar a URL completa. O QR de uso contém apenas a URL de validação com token.
6. Atualizar o mesmo objeto quando o token, nome ou arte mudar. Campos de classe afetam todos. Em revogação bloquear primeiro no servidor e depois atualizar o estado para INACTIVE. Monitorar erros e repetir falhas transitórias com limites. Antes do lançamento desativar os objetos piloto que ainda apontem para IP local, após combinar com o titular. Remover textos de demonstração apenas nos objetos reais.
7. Homologar com uma conta externa à equipe após a liberação, confirmar os dados no aparelho e testar um segundo dispositivo. Não prometer posição fixa no carrossel de pagamento.

Referências
https://developers.google.com/wallet/generic/web
https://developers.google.com/wallet/generic/resources/brand-guidelines
https://developers.google.com/wallet/retail/loyalty-cards/web
https://developers.google.com/wallet/retail/loyalty-cards/getting-started/request-publishing-access

https://developers.google.com/wallet/generic/android

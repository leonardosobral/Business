# Apple Wallet • instalação em dois toques
Pass Type ID pass.run.roadrunners.beneficios • Team ID FNZV5RW8C2. Certificado do piloto válido até 31/01/2028 UTC. Conferir a validade do certificado efetivamente instalado. Não há chave privada neste pacote.

## Somente no app iOS
1. Renderizar apenas PKAddPassButton na tela nativa Meu Pass. Não oferecer carteira, emissão, links, QR ou instalação no site, Safari ou PWA. Se o conteúdo vier de uma WebView interna, enviar a intenção ao código nativo por uma ponte restrita à origem e rota permitidas. A interface web pública nunca deve ativar a função por user-agent, parâmetros ou cabeçalhos avulsos.
2. No toque, buscar com sessão nativa autenticada POST /me/pass/apple. Usar a identidade do servidor. A resposta é binária com Content-Type: application/vnd.apple.pkpass e Cache-Control: private, no-store. Não mostrar seletor de arquivos ou tela de download. Manter as rotas de atualização do sistema Apple separadas da emissão inicial.
3. Verificar PKAddPassesViewController.canAddPasses(), validar PKPass(data:) e apresentar PKAddPassesViewController(pass:) na thread principal. Atleta confirma Adicionar. Tratar cancelamento e indisponibilidade sem invalidar o cartão. Para consultar passes existentes da equipe configurar Wallet e os entitlements de PKPassLibrary. Se já instalado, oferecer a abertura nativa. Nenhuma importação manual.
## Emissão no servidor
- Usar apenas pass.json preenchido e os 15 PNG desta pasta. Não incluir este guia nem os exemplos. Preservar as chaves posterGeneric para iOS 27+ e storeCard como alternativa. Conferir se o SDK de serialização preserva ambos os campos. As posições finais são do iOS. Conferir os dois formatos em dispositivos.
- Serial UUID estável por atleta. Criar appleAuthToken aleatório separado do QR com pelo menos 32 bytes aleatórios codificados em base64url. Conservar de forma segura para atualizações. Confirmar URLs reais e preencher valores antes da assinatura. Sem web service implementado não anunciar atualização automática.
- Usar biblioteca PassKit confiável ou implementar o empacotamento conforme a documentação Apple. Gerar manifest.json com SHA-1 de cada arquivo fonte. Assinar o manifesto com assinatura PKCS#7 destacada DER, certificado do identificador, chave correspondente, intermediário WWDR e atributo de data da assinatura. Compactar os arquivos na raiz, incluindo manifest.json e signature, extensão .pkpass. Verificar assinatura e conteúdo antes de servir. Nunca incluir chaves, arquivos de ambiente ou identidade de outro usuário.
- Reemissão mantém passTypeIdentifier e serialNumber. Para revogar, rejeitar o QR no servidor imediatamente, marcar voided e notificar os dispositivos. Um passe salvo pode estar offline.

## Atualizações automáticas do Wallet
Implementar em webServiceURL, sob HTTPS, as rotas do protocolo Apple. Proteger as operações individuais de registro, remoção e leitura com Authorization: ApplePass {authenticationToken}. Usar os identificadores e respostas previstos pela Apple.
- POST /v1/devices/{deviceLibraryIdentifier}/registrations/{passTypeIdentifier}/{serialNumber} salva pushToken e associação. 201 para nova e 200 se já existente.
- DELETE no mesmo caminho remove só a associação indicada.
- GET /v1/devices/{deviceLibraryIdentifier}/registrations/{passTypeIdentifier}?passesUpdatedSince=... retorna serialNumbers e lastUpdated apenas daquele dispositivo, ou 204. Usar marcador monotônico.
- GET /v1/passes/{passTypeIdentifier}/{serialNumber} entrega o pacote atualizado com Last-Modified ou 304 quando adequado.
- POST /v1/log recebe diagnóstico sanitizado. Aplicar limites e descartar segredos.
- Ao alterar o passe, persistir nova versão, enviar push vazio via APNs para registros ativos usando a identidade correta, remover tokens inválidos e testar atualização sem reinstalar.

Referências
https://developer.apple.com/wallet/add-to-apple-wallet-guidelines/
https://developer.apple.com/documentation/passkit/pkaddpassesviewcontroller
https://developer.apple.com/documentation/walletpasses/distributing-and-updating-a-pass
https://developer.apple.com/documentation/walletpasses/adding-a-web-service-to-update-passes
https://developer.apple.com/documentation/walletpasses/creating-a-poster-generic-pass

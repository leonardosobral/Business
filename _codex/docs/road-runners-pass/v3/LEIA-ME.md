# Road Runners Pass • roteiro de produção para o Leo

Versão 3 • 01/01/2027 • RunnerHub

## Situação e decisão
As artes estão hospedadas e os objetos Google de demonstração foram atualizados. O teste Android mostrou a arte grande abaixo do QR. A versão atual usa a marca original e uma faixa curta nessa posição. A Apple tem certificado e um pacote de teste assinado, ainda sem homologação em iPhone. A RunnerHub solicitou acesso de publicação ao Google. Confirmar a aprovação no console antes de liberar. O status aprovado da classe de teste não confirma o acesso de publicação.

A proposta é uma credencial permanente por conta Road Runners. Um QR serve a várias campanhas. Começar pelo modelo Generic no Google para destacar nome e ID. Loyalty é alternativa, evitar emitir os dois para o mesmo atleta. NFC fica fora da primeira entrega. O piloto Go Runners por campanha não substitui o serviço permanente. A validação dos cartões de teste ainda depende de rede local. Não promover nem distribuir os objetos de teste.

## Ordem de implantação
1. Alinhar com Geraldo os parceiros, critérios, orçamento, responsáveis e piloto. Confirmar domínio, sessões, permissões entre sistemas, fonte das inscrições e canal de suporte. Os endpoints e os nomes de classe de produção aqui são propostas, ainda sem implantação. A equipe do Run PRO deve adaptar as rotas ao projeto.
2. Construir o serviço de identidade, o leitor e a confirmação transacional descritos em integracao/contrato.md. Validar em homologação antes de emitir cartões que apontem para a rota. Separar dados, chaves de acesso, classes e domínios de homologação e produção.
3. Implementar a emissão segundo google/GUIA.md e apple/GUIA.md. Usar os JSON como objetos de referência. Preencher os campos marcados com chaves duplas em memória e serializar com biblioteca JSON. Nunca montar JSON por concatenação. Impedir a emissão com campos pendentes ou URL de teste.
4. Apenas dentro dos apps oficiais, após validar sessão e plataforma, habilitar Meu Pass. Mostrar um único botão por plataforma. No Android, “Adicionar à Carteira do Google”. No iPhone, “Adicionar à Carteira da Apple”. O toque abre a confirmação da carteira no próprio celular. Não mostrar QR na instalação. O QR dentro do cartão salvo serve exclusivamente para validar benefícios. Navegador comum, navegador móvel, PWA e sessão desconhecida não mostram entrada, passe ou ação de instalação. O leitor web de parceiros é independente. Cartao.html é um protótipo offline fictício do cartão já salvo para revisão, nunca publicar essa tela. Ver integracao/contrato.md para o lote e a matriz de acesso.
5. Executar integracao/aceite.md e a validação do Geraldo. Liberar primeiro para equipe interna e um parceiro. Acompanhar resgates e reconciliação antes de ampliar. Manter chave de desligamento para emissão, campanha e crédito separadamente.

## Mídia e operação
As seis imagens em artes/ são públicas em https://gorunners.roadrunners.run/rr-pass/v3/ . O arquivo artes-publicadas.txt associa URL a SHA-256. Rodar python3 verificar-artes.py após qualquer alteração de infraestrutura. O diretório de origem no servidor Go Runners é /var/www/rr-pass/v3, servido pelo Nginx em /rr-pass/ fora do build. Preservar a configuração e incluir as artes no backup. Para nova arte criar v4 e trocar URLs nos objetos. Não sobrescrever a versão com cache de um ano. O ícone rr_icon.jpg é o original. Os PNG da pasta apple/ são variantes locais incorporadas ao pacote assinado. Nenhum arquivo pessoal deve ir para o diretório público.

## Acessos a providenciar
- Administrador RunnerHub confirma acesso de publicação no console Google, projeto e autorização da conta de serviço. Leo solicita acesso individual com o menor privilégio necessário.
- Responsável Apple disponibiliza certificado, chave privada correspondente e intermediário WWDR no cofre do serviço, ou emite novo conjunto. Nunca enviar chaves por conversa, ZIP ou Git. Planejar rotação e alertas 60 e 30 dias antes do vencimento.
- Definir responsáveis por suporte e revogação, coleta mínima de dados e retenção. Evitar logs de CPF, QR, links de instalação, tokens, arquivos pessoais e dados de push. A distribuição é individual e autenticada.

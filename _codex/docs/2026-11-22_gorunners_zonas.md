# Homologação de zonas patrocinadas no Business

O item **GoRunners** fica logo abaixo de **Publicidade** no menu lateral, em **Marketing e audiência → Campanhas** para administradores e em **Divulgação** para contas diretas. A aba dentro de Publicidade abre a mesma rota `/ads/gorunners/`. Em **Administração RunnerHub** (Todas as contas), o administrador interno pode testar na conta definida em `adminPilotAccountId`, que deve estar ativa e constar da lista do piloto. O painel identifica a conta que recebe os pedidos. Sem essa configuração o acesso global exibe o status da integração. No piloto com inventário real, o acesso direto da conta exige o papel OWNER ou ADMIN. A integração nasce desativada. A página abre para contas diretas aprovadas com acesso à publicidade. Na conta selecionada, as operações de compra usam a permissão financeira do Business. Acesso delegado, workspace pendente e compras em simulação ou sessão de suporte ficam fora do piloto.

## Demonstração sem API

Em **GoRunners → Testar mapa e compra em demonstração** (`/ads/gorunners/demo.cfm`), usuários com acesso ao painel podem selecionar hexágonos ou carregar a área de exemplo, escolher datas, cotar, simular a reserva e aprovar um pagamento fictício. A demonstração usa o mesmo seletor de mapa da compra e calcula um valor ilustrativo de R$ 10 por hexágono por dia. As etapas ficam na memória da página. Recarregar inicia uma nova simulação. A demonstração não cria pedidos no banco, não chama os provedores comerciais e não altera o inventário do jogo.

## Preparação

1. Aplicar a [migração aditiva](../sql/2026-11-22_business_gorunners_zonas.sql) no PostgreSQL do Business. Ela cria a tabela de vendas, um índice por conta e permissões de leitura, inclusão e atualização para a role do datasource `runnerhub`.
2. Usar uma chave comercial com `catalog:read` e `orders:write`, no modo de cobrança `external`. Para o piloto privado no jogo oficial, configurar `allowLiveGameKey=true` com a origem `https://gorunners.roadrunners.run`. As reservas ocupam o inventário do jogo. A lista `pilotAccountIds` define as contas participantes. Uma lista vazia bloqueia as operações. Relatórios de pedidos usam o escopo adicional `reports:read`. Para editar preços, a chave do jogo e a lista `scopes` do Business precisam incluir `pricing:read` e `pricing:write`.
3. Cadastrar `https://business.roadrunners.run/api/gorunners/webhook.cfm` no GoRunners para os eventos de pedido. Na conta **sandbox do Pagar.me**, cadastrar `https://business.roadrunners.run/api/gorunners/webhook.cfm?provider=pagarme` para eventos de pedido e cobrança. O recebimento de eventos do jogo exige o segredo de assinatura. O checkout hospedado e a conferência de pagamento exigem a chave de sandbox do Pagar.me em `pagarmeTestKey`. No piloto privado, cotação, reserva e criação de pedido podem ser homologadas antes dessas duas configurações.
4. Copiar [gorunners.local.example.cfm](../../config/gorunners.local.example.cfm) para `config/gorunners.local.cfm` no servidor, preencher as credenciais e os IDs das contas piloto e ativar `enabled`. O arquivo local é ignorado pelo Git. A configuração é lida por requisição.
5. Acessar o painel com uma conta piloto. Escolher o período, localizar a cidade e marcar de 1 a 2.500 células no mapa. O término é exclusivo. O Business envia os IDs H3 selecionados em `hex_ids`. O GoRunners verifica conflitos e calcula o total. Reservar a área, informar marca e cliente e fechar o pedido. A tabela e a reserva têm a validade devolvida pela API.
6. Gerar a cobrança, pagar no sandbox e conferir separadamente o recebimento e a veiculação. Uma campanha com início futuro pode estar paga antes de entrar no ar. Verificar o relatório agregado e testar a expiração e a entrega duplicada dos webhooks. Confirmar que outra conta não consegue abrir o pedido pelo endereço direto.

## Contrato e recuperação

A implementação segue a [branch comercial do GoRunners](https://github.com/juan-silveira/GoRunners/tree/9b3045937ba295c28a9f723abe260fb62c247630/docs/commerce). O widget atual oferece zona e naming right e o pedido público não devolve `seller_id`. O painel de zonas usa diretamente `/quotes`, `/holds` e `/orders`. Ele fixa o produto `sponsor_zone` e envia uma referência aleatória `RHGR-` vinculada à conta. O ID remoto, o valor e a referência são conferidos no servidor. O Business guarda os dados operacionais da venda. Nome, documento e e-mail do cliente são enviados ao GoRunners no fechamento.

O webhook do GoRunners verifica HMAC-SHA256 sobre os bytes recebidos e confere os identificadores da entrega. Atualizações repetidas e antigas preservam o estado do pedido. O webhook do Pagar.me solicita nova consulta autenticada ao provedor. O Business confirma o pagamento no jogo somente após verificar a referência, a moeda BRL e o valor integral da cobrança paga. O botão **Conferir pagamento** repete a reconciliação quando um provedor fica indisponível. O saldo de créditos de publicidade não participa da compra.

Uma falha ambígua ao criar o link de checkout exige conferência da referência no Pagar.me. O painel evita emitir um segundo link para o mesmo pedido. Estornos, contestações e divergências de valor entram em conferência. O piloto não cancela campanhas pagas automaticamente nessas situações.

Os novos links do Pagar.me para zonas patrocinadas enviam `flow_settings.success_url` com a URL dos detalhes do pedido no Business. O destino exige sessão e acesso à conta do pedido. O webhook e a conferência de pagamento continuam responsáveis pela confirmação. O Pagar.me recebe a URL na criação do link, portanto a mudança não se aplica aos links já emitidos.

**Desativação.** Definir `enabled=false` bloqueia a compra e a recepção de novos eventos. Antes de encerrar um piloto com pagamentos pendentes, reconciliar os pedidos e conferir a fila de reentregas dos provedores. Preservar a tabela para histórico.

**Teste local.** A [suíte CFML](../tests/gorunners-zones.cfm) usa um [provedor simulado](../tests/GoRunnersZoneFake.cfc), a migração real e um PostgreSQL descartável. A configuração do runtime de teste fornece `runner_dba` apontando para essa base, as contas fictícias 21 e 22 e `request.gorunnersTestFixture=true`. O teste executa a compra dentro de uma transação revertida ao final.

## Publicação de 22/11/2026

Oito arquivos de runtime publicados em `business.roadrunners.run`. A compilação no Adobe ColdFusion cobriu sete templates/componentes e os oito hashes coincidiram com a versão local após o deploy. Backup e manifesto em `/var/backups/gorunners-zones-20261122-8uopcf20` no servidor do Business. Com o piloto desativado, a página redirecionou o visitante anônimo para o login, o JavaScript do mapa retornou HTTP 200 e o webhook recusou o POST com HTTP 503.

A tabela ainda estava ausente na consulta de produção após a tentativa pelo datasource, que bloqueia DDL. O operador ficou responsável por executar o SQL no schema `public`. A liberação das contas depende da verificação dessa migração e das credenciais de teste dos dois provedores.

A validação local cobriu doze cenários com CFML, PostgreSQL e respostas simuladas, além da assinatura de webhook, configuração sandbox e desenho do mapa em duas larguras (390 e 1280 px). A regressão dos serviços de pagamento de Ads passou. O teste estático antigo do painel de pagamentos ainda aponta a mesma divergência no padrão de acesso administrativo na versão anterior à entrega.

A atualização do menu lateral e da aba global foi publicada no mesmo dia. Os cinco templates passaram na compilação do Adobe ColdFusion. O backup está em `/var/backups/gorunners-menu-m7uzfwsd`. A navegação e as permissões passaram por 23 cenários locais. Em produção, o clique em **GoRunners** no menu lateral de uma conta abriu **Zonas patrocinadas GoRunners** com o status **Vendas em preparação**.

## Piloto privado em 03/12/2026

O Business confirmou o catálogo comercial do GoRunners e o produto `sponsor_zone` em BRL. O acesso **Administração RunnerHub** usa a conta **ArturRunner's** (ID 4) para os pedidos do piloto. Titulares e administradores da conta também têm acesso direto. No piloto, o menu **GoRunners** abre o mapa para contas com permissão de compra. A opção **Cotações e pedidos** abre a lista da conta. Selecionar outra conta em simulação mantém as compras bloqueadas.

A verificação em produção confirmou a tabela, o índice por conta e as permissões SELECT, INSERT e UPDATE do datasource. O checkout aguarda a chave de sandbox do Pagar.me e o webhook do jogo aguarda o segredo de assinatura. A demonstração permite testar o pagamento fictício nesse intervalo.

## Mapa comercial no Business

O seletor usa H3 de resolução 9 e exibe as fronteiras das células com Leaflet. O Business busca o inventário pelo servidor, com a sessão e as permissões da conta piloto. A chamada a `GET /inventory` envia o retângulo visível, o produto `sponsor_zone`, o primeiro dia, o fim exclusivo e `include_occupancy=1`. Por padrão, o filtro mostra o histórico completo de passagens da célula. A métrica de precificação `traffic` pode considerar outra janela. O preço diário vem do inventário e o total vem de `POST /quotes` para os IDs exatos.

A venda exibe células ocupadas mesmo quando têm zero passagens. Direitos e reservas de nome aparecem para intervalos que se cruzam com as datas escolhidas e permitem contratar patrocínio da zona. Uma zona viva ou uma reserva vigente de zona bloqueia a seleção enquanto o GoRunners a mantiver ocupada, inclusive para datas futuras. O Business só permite selecionar células confirmadas pelo inventário.

Na versão anterior da API, o Business só interpreta `traffic` como histórico quando o catálogo informa `captured_count` para a mesma versão da tabela de preços do inventário. Nesse formato, patrocínios e direitos de nome vêm do resumo consultado para as datas. Uma reserva cujo tipo o jogo ainda não informa aparece como indisponível. Quando o jogo envia o formato completo, o Business usa os intervalos e os tipos informados na própria resposta.

A biblioteca local `ads/gorunners/vendor/h3-js.umd.js` é a distribuição UMD 4.4.0 do pacote oficial `h3-js`, verificada pelo hash de integridade do pacote. Licença e atribuição acompanham o arquivo. A busca por cidade usa o arquivo estático `ads/gorunners/cidades.json`. Para atualizá-lo com a edição de localidades usada neste painel, executar `python3 _codex/scripts/gorunners_cidades.py Localidades_Brasil_gpkg.zip` com o [GeoPackage de localidades do IBGE](https://geoftp.ibge.gov.br/organizacao_do_territorio/estrutura_territorial/localidades/Localidades_do_Brasil/2022/Localidades_Brasil_gpkg.zip).

A busca do mapa sugere cidades, bairros, sedes distritais e regiões administrativas. Os resultados incluem município e UF para distinguir homônimos. O índice de localidades contém pontos de referência de 17.562 bairros, 5.038 sedes distritais e 33 regiões administrativas. A cobertura de bairros varia conforme o cadastro do IBGE. O script `_codex/scripts/gorunners_bairros.py` descreve as duas fontes e gera os quatro arquivos `locais-ibge-*.json`. A busca também aceita coordenadas e ID H3.

O seletor **Movimento no mapa** consulta passagens e corredores únicos no histórico completo, nos últimos 7, 30, 90, 180 ou 365 dias e por ano civil de São Paulo. O Business envia lotes de até 100 IDs H3 a `POST /analytics/areas/summary` com `catalog:read`. O acumulado de passagens usa o contador do território. As janelas móveis, os anos e os únicos vêm dos registros individuais do jogo. Contagens protegidas de corredores aparecem como **Menos de 5**. O intervalo da campanha continua determinando disponibilidade e cotação. A simulação usa dados de exemplo. Se o resumo estiver indisponível, o mapa identifica as métricas ausentes e conserva os dados de inventário confirmados.

Quando uma cotação falha, o editor mostra o erro junto à seleção, preservando o enquadramento e os hexágonos. A consulta bem-sucedida abre o resumo com o valor devolvido pelo jogo. No Adobe ColdFusion, um `INSERT` sem `RETURNING` pode terminar sem devolver uma query. O componente de vendas aceita essa resposta para confirmar a gravação da cotação.

A publicação do seletor em 03/12/2026 teve backup e manifesto em `/var/backups/business-gorunners-h3-pewg6y3y`. O runtime publicado retornou 35 células com dados no recorte de teste do Campeche. Na conta ArturRunner's, selecionar a célula central habilitou a consulta de preço. A verificação de produção terminou nessa etapa. A demonstração e o fluxo de pedido com pagamento simulado foram exercitados em ambiente isolado.

A atualização de histórico e ocupação de 03/12/2026 tem backup em `/var/backups/business-gorunners-historico-rtkqi2_j`. Após a publicação, o Business consultou uma zona patrocinada em Florianópolis nos períodos de 4 a 11 e de 11 a 18 de dezembro, com fim exclusivo. Cada consulta retornou 49 células, 185 passagens históricas e 19 células patrocinadas. O jogo ainda usava a resposta anterior, com a métrica `captured_count` confirmada no catálogo e a versão de preços 1 em ambas as respostas.


A atualização do editor e da cotação foi publicada em 03/12/2026. Os backups no host do Business são `/var/backups/business-gorunners-interface-xn7dwkbe` e `/var/backups/business-gorunners-interface-jyst8afo`. A compilação no Adobe ColdFusion e os hashes dos arquivos publicados foram verificados. O navegador mostrou 1 passagem histórica para `89a91b4602bffff`, com direito de nome de 10 a 17 de janeiro de 2027 e sem direito de nome de 17 a 24 de janeiro de 2027. O hexágono estava disponível para patrocínio nos dois períodos. A cotação real do segundo período foi de R$ 34,37. A reprodução da gravação usou rollback e terminou sem reserva ou cobrança.

A lista passou a permitir descartar cotações em aberto, liberar reservas no jogo e cancelar pedidos pendentes sem cobrança iniciada. Cada ação pede confirmação. Cotações descartadas e reservas liberadas saem da lista. Pedidos cancelados permanecem no histórico. O preenchimento verde das áreas com passagens tem 5% de opacidade. A publicação foi verificada no Business em 03/12/2026 e tem backup em `/var/backups/business-gorunners-pedidos-zsaqu2wp`.

## Preços das zonas patrocinadas

O administrador interno acessa **Plataforma → GoRunners → Preços** (`/administracao/gorunners/precos.cfm`) no contexto **Administração RunnerHub**. Com `catalog:read`, a tela mostra versão, diária, faixas de movimento e descontos vigentes. Com os dois escopos de preços, lê a configuração completa por `GET /pricing`. O administrador pode ajustar a diária base, os limites e multiplicadores das faixas de movimento existentes e o desconto por duração. Ao revisar, vê os valores vigentes e propostos antes de confirmar.

A tabela é global ao GoRunners. Quando o direito de nome usa o modo `traffic_tiers`, suas novas cotações também usam a tarifa das zonas. A confirmação envia `POST /pricing` com a configuração completa, preservando os campos dos outros produtos. O Business verifica se a versão revisada continua vigente antes de publicar e o GoRunners cria uma nova versão. O contrato atual não oferece escrita condicional por versão. Uma edição feita diretamente no jogo entre a última leitura e a publicação ainda pode concorrer com a edição do Business. Cotações já emitidas mantêm os valores originais.

Em 04/12/2026, o Business conferiu a versão 1 do catálogo com 4 faixas e diária base de R$ 5,00. A chave do piloto recebeu `403 insufficient_scope` ao ler `GET /pricing`. A revisão e publicação de uma configuração fictícia foram verificadas em memória no Adobe ColdFusion, sem gravar uma nova versão no GoRunners. O mapa consultou uma área de 141 hexágonos em mais de um lote. O hexágono `89a91b4602bffff` mostrou 1 passagem e menos de 5 corredores em 2025 e zero nas cinco janelas móveis. Backups da publicação: `/var/backups/business-gorunners-analytics-precos-076x2b_d` e `/var/backups/business-gorunners-analytics-precos-5fy5op22`.

Ainda em 04/12/2026, após a liberação pelo GoRunners, a chave do piloto recebeu HTTP 200 em `GET /pricing`. O Business habilitou `pricing:read` e `pricing:write` na configuração do piloto. Na tela administrativa de produção, a revisão mostrou a diária vigente de R$ 5,00 por hexágono e a proposta de R$ 6,00. Ao voltar à tabela, o painel exibiu a versão 1 e a diária de R$ 5,00. O teste terminou antes da publicação de uma nova versão. O backup da configuração está em `/var/backups/business-gorunners-price-scopes-gp6sdm60`.

## Gestão e checkout do Circuito Brasil Gigante — 04/12/2026

Com uma conta ativa selecionada, **GoRunners → Áreas da conta** (`/ads/gorunners/gestao.cfm`) reúne os pedidos da própria empresa. No mesmo menu, os perfis autorizados escolhem hexágonos, fazem cotações e acompanham as compras. **Plataforma → GoRunners → Zonas patrocinadas** (`/administracao/gorunners/zonas.cfm`) exige a administração global do Business. A aba **Vendas do Business** reúne pedidos de todas as contas, com patrocinador, conta, responsável pela cotação, valor, duração, datas de veiculação, número de hexágonos e situação. A aba **No mapa do jogo** lê a camada pública do GoRunners, agrupa os hexágonos por zona, mostra o logo informado pelo jogo e abre o mapa no local. Essa camada também inclui campanhas originadas fora do Business.

No contexto global, links antigos de gestão levam à administração e links de detalhes abrem a busca pela referência do pedido. A loja e suas operações de compra exigem uma conta participante selecionada e permissão financeira. A publicação da separação tem backup em `/var/backups/business-gorunners-areas-acessos-uq4mj50w`.

O sandbox aceita uma chave `sk_test_` em `pagarmeTestKey` ou no arquivo privado apontado por `pagarmeTestKeyFile`. A conta do Pagar.me compartilhada com Ads e Road Runners está em produção. A exceção para uma cobrança real depende de uma referência exata em `livePaymentReference`, da conta habilitada em `livePaymentAccountId` e do total de 500 centavos. O checkout de produção usa a credencial existente do Ads. A aplicação verifica a conta e o valor novamente na conciliação. Manter a referência e a conta configuradas até a conciliação do pedido.

Para o pedido preparado, `preparedZone` informa marca, logo HTTPS, H3, início e término exclusivo. A rota `/ads/gorunners/pedido-piloto.cfm` exige uma sessão de administrador do Business. A abertura da página apresenta a proposta. Ao confirmar, o servidor vincula o nome e o e-mail do perfil à compra, cota o hexágono, confere o preço, faz a reserva, registra o pedido no jogo e solicita o link. Reabrir o pedido recupera a mesma referência. O pagamento é feito pelo comprador no Pagar.me.

O piloto preparado em 04/12/2026 usa a conta Circuito Brasil Gigante (13), o hexágono `89a91b4602bffff` em Florianópolis e vigência durante 04/12/2026, com término exclusivo em 05/12/2026. O ícone oficial quadrado é servido pelo Business com permissão de leitura pelo mapa do GoRunners. A administração global passou a usar a conta 13 como padrão do piloto. A origem das imagens e o material oficial estão no [Manual da marca do Circuito Brasil Gigante](https://www.circuitobrasilgigante.com.br/marca/).

O pedido 145 foi registrado no GoRunners, e o Business obteve um único link de pagamento real de R$ 5,00. O pedido entrou na gestão do Circuito como aguardando pagamento. O webhook de Ads reconhece a referência preparada nos eventos de pagamento e consulta o comerciante para confirmar o recebimento antes de ativar o jogo. O botão **Conferir pagamento** do pedido usa a mesma conferência. Backups desta publicação no host do Business: `/var/backups/business-gorunners-circuito-5tdjgupr`, `/var/backups/business-gorunners-circuito-runtime-dghfl3c2` e `/var/backups/business-gorunners-circuito-evento-vpl1w6cc`.

## Checkout pela cotação e encerramento da veiculação

A [migração aditiva](../sql/2026-12-04_business_gorunners_payment_mode.sql) foi aplicada no PostgreSQL `runnerhub`. Ela guarda o modo de pagamento da cotação e deixa `sandbox` como padrão das vendas anteriores. A autorização específica do pedido 145 permanece na configuração. Os pedidos reais cobram os centavos gravados na cotação do jogo. A confirmação consulta o Pagar.me de produção e verifica referência, valor, moeda, estado e prazo antes de ativar a zona.

`liveCheckoutAccountIds=[13]` habilita novas cobranças pelo valor da cotação para titulares e administradores na sessão direta do Circuito Brasil Gigante. A abertura geral depende da homologação desse acesso. Depois dela, `liveCheckoutAllAccounts=true` habilita os perfis autorizados de todas as contas ativas. `liveCheckoutAcceptNewQuotes=false` pausa a emissão de novas cotações reais. Pedidos existentes continuam usando o modo gravado na compra.

O acesso **Circuito Brasil Gigante → Acesso direto** abre o menu da empresa mesmo quando o mesmo usuário administra a RunnerHub. O GoRunners usa o papel do vínculo com a empresa. Para consultar todas as contas ou editar preços, selecione **Administração RunnerHub**. O backup da publicação da correção de contexto está em `/var/backups/business-acesso-direto-jga8__p_`.

A rotina de conciliação de Ads também verifica pedidos reais abandonados. Ela libera a zona se o pedido ainda não tem link ou se o Pagar.me confirmou o fim do link e todas as tentativas estão encerradas sem pagamento. Pix ou cartão em processamento mantêm a reserva. Divergências e pagamentos tardios passam por conferência.

No detalhe de um pedido real pago, **Encerrar veiculação** pede confirmação antes de retirar a zona do mapa e liberar os hexágonos. O pedido e o pagamento ficam no histórico. A API comercial cancela a campanha de forma definitiva. Pausa reversível, retirada apenas do logo e troca por outra área de mesmo valor dependem de operações específicas na API do GoRunners.

Backups da publicação em `/var/backups/business-gorunners-checkout-tabela-9pts0_xf` e `/var/backups/business-gorunners-live-checkout-circuito-boqy5jy3`.

## Aparência da zona e logotipos cadastrados

O seletor mostra o logo do perfil público das contas que o usuário pode selecionar. Em **Dados da compra**, após reservar os hexágonos, o logo cadastrado vem preenchido e pode ser substituído por outro endereço HTTPS. A prévia combina a marca, o nome da zona, a cor de preenchimento e o logo. O site e os links de Instagram, Facebook, X, TikTok e YouTube são opcionais.

O Business envia esses dados em `sponsor` na criação do pedido. A cor segue o formato hexadecimal de seis dígitos. `#FAB120` e `#222222` são reservadas ao jogo. Os logos do cadastro vêm de `tb_conta_perfis_publicos` e os arquivos têm permissão de leitura cross-origin para o GoRunners. Opacidade e borda dependem de suporte no contrato comercial do jogo.

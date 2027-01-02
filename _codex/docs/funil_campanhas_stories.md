# Funil de campanhas de Stories

O menu Funil do Business e as telas do Todo Santo Dia levam ao [relatório da Missão Lua](https://business.roadrunners.run/portal/funil/campanhas/?campanha=missao-lua-2026). Apenas administradores no contexto real da plataforma podem consultar o painel. Sem o parâmetro `campanha`, a página seleciona a campanha mais recente. Atualizar refaz as consultas.

## Leitura do painel

- A base é o conjunto de contas que receberam o aviso no sino. O instantâneo em `story_campaign_recipients` preserva o denominador depois que os avisos expiram.
- Abrir é clicar no aviso individual. Marcar tudo como lido fica fora. Na Missão Lua, o envio foi em 01/01/2027 às 12h05 e a medição do Story começou às 13h08, no horário de Brasília. Para o intervalo anterior foram recuperados quatro cliques com resposta 302 no acesso individual e leitura da mesma notificação em até dez segundos. O histórico do Story é desconhecido nesse intervalo.
- A revisão de 01/01/2027 conferiu seis cliques individuais e recuperou um ausente no funil. Foram cruzados GET com o ID do aviso, resposta 302, leitura individual em até dois segundos, visita autenticada e chegada ao destino com resposta 200 no mesmo navegador em até cinco segundos. A conciliação inseriu apenas o evento de abertura ausente, sem inferir ações no Story ou alterar os avisos.
- O indicador **Acessaram o portal** conta cada destinatário com visita identificada em `crm_interno.access_daily` de produção após o envio ou com uma interação web registrada na campanha. A consulta usa o último acesso do dia e a hora de envio do próprio aviso em Brasília. Na ausência do aviso usa o início da campanha. Várias visitas da mesma conta valem uma. A abertura entre visitantes usa esse grupo como denominador e fica sem percentual quando não há visitas.
- Os registros diários do CRM têm cobertura parcial e retenção de 90 dias. Não se gravam cópias individuais dessas visitas no funil. Para campanhas mais antigas, as interações da campanha continuam contando, mas as visitas anteriores à janela podem deixar de aparecer. Ausência de registro não comprova inatividade. O aplicativo não integra esta métrica.
- Cada indicador conta uma vez cada destinatário da campanha. As ações no Story incluem acessos por qualquer entrada. A coluna de quem abriu o aviso mostra a interseção, sem atribuir a ação ao clique ou exigir uma ordem.
- A prévia conta ao carregar a imagem. A conversão é a união dos cliques em baixar ou compartilhar. A confirmação de compartilhamento indica que o dispositivo concluiu a chamada nativa. A gravação do arquivo e a publicação em rede social não são observáveis. Bloqueios de medição e falhas de rede podem reduzir as contagens.

## Visibilidade no sino

O painel mostra quantas contas abriram o menu do site e quantas tiveram o aviso visível. Cada linha tem o total e o subconjunto de quem ainda não clicou no aviso da campanha. Quem clicar depois sai da coluna sem clique. O clique pode ocorrer no aviso flutuante ou em menos de um segundo, então as contagens não formam uma sequência obrigatória.

O portal exige ao menos metade do item visível por um segundo contínuo com a aba em foco e o sino aberto. A medição indica exposição, sem comprovar leitura. O carregamento automático da lista, a marcação em lote e a exibição flutuante não produzem esses eventos.

Na Missão Lua a coleta começou em 01/01/2027 às 14h de Brasília. O histórico anterior é desconhecido. A cobertura entre visitantes sem clique usa os acessos identificados desde o início da coleta. Abas com código anterior, falhas de rede e preferências de privacidade podem limitar as medições.

Para instalar, aplique `_codex/sql/2027-01-01_story_campaign_bell.sql` em transação após a migração inicial. Publique o coletor da Road Runners e o relatório do Business. Novas campanhas recebem `bell_started_at` automaticamente e o envio é o limite inferior da contagem. Campanhas preexistentes começam com o campo nulo. Ative apenas as desejadas com a hora real de início, sem retroagir ao envio. As primeiras datas ficam em `story_campaign_recipients.bell_opened_at` e `bell_visible_at`. Em caso de reversão, mantenha os campos e os dados.

## Próxima campanha

1. A estrutura de banco é compartilhada. A migração inicial é `_codex/sql/2027-01-01_story_campaigns.sql`. Para cadastrar uma edição, use o modelo de `_codex/sql/2027-01-01_missao_lua_campaign.sql` com slug e link exclusivos, título, nome da peça e opção de sorteio. Use letras minúsculas, dígitos e hífens no slug, até 64 caracteres.
2. Registre a campanha e seus destinatários na transação do lote de avisos, antes que os links fiquem acessíveis. Para um lote já enviado, apenas consulte os avisos daquele link. Use um aviso por conta, com ID exclusivo e estável. Se houver lotes adicionais, repita a inclusão dos novos destinatários. O cadastro do relatório não dispara o sino.
3. No componente da Road Runners, informe `campaign` com o mesmo slug na variante do Story. Preencha `tracking_started_at` com o início efetivo da medição, em `timestamptz`. Enquanto estiver nulo, o registro de ações no Story fica inativo. O seletor do Business lê `story_campaigns` diretamente.
4. Verifique destinatários únicos, ausência de duplicidade nas ações e isolamento entre campanhas. Execute `node --test _codex/tests/story-campaigns.test.cjs` no Business com PGlite disponível e `node --test _codex/tests/story-campaign.test.mjs` na Road Runners. Os testes usam dados fictícios. Preserve os registros de medição em um eventual retorno à versão anterior do código.

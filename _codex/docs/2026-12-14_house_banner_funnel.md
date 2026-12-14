# Funil de banners institucionais

## Uso no Business

Em `/portal/banners/?view=house`, selecione um banner, um intervalo de 7, 30, 90 ou 120 dias e, se necessário, a data final. **Ver funil** abre o recorte detalhado só para administradores com acesso à revisão de campanhas. **Aplicar** continua consultando apenas os dados diários do gráfico.

O recorte aceita `banner` da lista HOUSE da própria conta, `periodo`, `ate` em formato ISO e `funil=1` por GET. As datas de início e fim são inclusivas no fuso de Brasília. A data final padrão é hoje. A janela de 120 dias pode abranger um intervalo maior que a retenção da audiência. Para reproduzir um estudo arquivado com horário de corte ao longo do dia, use o retrato original. A nova consulta considera o dia inteiro até onde houver dados, inclusive os recebidos após o horário do estudo.

## Leitura dos números

- O gráfico de dados brutos vem de `ads.daily_metrics`. O detalhamento usa recibos válidos de `ads.events` de uma conta e campanha HOUSE/BANNER. Cada clique bruto cai em uma única categoria entre interno, externo com sessão única e sem vínculo único. A impressão visível e o clique são recibos distintos.
- O vínculo exige a mesma campanha e entrega em produção. Qualquer sinal interno torna a entrega interna. Havendo mais de uma sessão, a entrega externa permanece sem vínculo único. Para o histórico, consideram-se `ad_render` e `ad_viewable`, inclusive na hora anterior ao início da janela. Para os cliques há também os eventos `content_open` de tipo `house_banner` com chaves `content_open:house_banner_click:<delivery_id>` e `content_open:house_banner_landing:<delivery_id>`. A audiência sem recibo nunca cria um clique.
- A chegada exige abertura posterior ao clique na mesma sessão e destino interno da entrega, sem parâmetros nem fragmento. Quando há sinal explícito de chegada, o identificador da página e o caminho devem coincidir. A ausência de sinal admite a verificação histórica por sessão e caminho.
- As etapas e ações são específicas do circuito LIVE! e exigem destino para a lista do circuito ou para a respectiva etapa. Uma visita a etapa pode ter sido registrada mesmo com lacuna na abertura da lista. Cópia bem-sucedida e saída para inscrição exigem a mesma sessão, página e prova depois do clique. Aceita-se até um segundo de inversão no recebimento dos eventos da mesma página.
- Um clique vinculado mede participação na jornada. A compra só pode ser confirmada pelo organizador. A união de cópias e saídas conta cada sessão uma vez. A mesma sessão pode aparecer em várias etapas, peças ou dias. Use sempre o total da campanha.
- `banner_traffic.cfm` lê diagnósticos agregados. A automação histórica já está dentro dos cliques sem vínculo único. Bloqueios preventivos ocorreram antes da contagem e ficam fora dos brutos. Dias sem arquivo podem ter zero bloqueios ou falta de monitoramento. Evite estimar o comportamento de quem não pôde ser vinculado.
- O resultado tem cache de três minutos e limite de consulta de 25 segundos. Falhas na consulta ou no diagnóstico não devem esconder os dados brutos.

## Verificações

- `python3 _codex/scripts/test_house_funnel.py` requer utilitários PostgreSQL disponíveis no PATH. Inicializa uma base temporária, em socket local sem TCP, e encerra o processo após o teste. Testa isolamento de conta e modelo, limites de data, cliques repetidos, ordem dos eventos, tráfego interno e ambíguo, confirmação de destino e deduplicação.
- `RUNNERHUB_OFFLINE_CFML_TESTS=1 box execute _codex/tests/banner-house-funnel.cfm` verifica os filtros e a apresentação com dados simulados. Execute também `_codex/tests/banner-dashboard.cfm` para o histórico da lista e `node --test _codex/tests/banner-*.test.js` para a interface. Os testes CFML locais usam apenas os modelos de visualização e os filtros. A consulta parametrizada é destinada ao Adobe ColdFusion 2025. O parser de parâmetros nomeados do Lucee 5.3 pode reescrever os casts PostgreSQL `::`.
- Após publicação, conferir que o SQL está inacessível por HTTP, que a lista HOUSE continua acessível aos administradores, que usuários sem permissão não recebem o conteúdo e que os totais do funil fecham com os brutos no mesmo período.

## Ordem de publicação e reversão

Primeiro instale a proteção de `portal/banners/queries/` e o arquivo `house_funnel.sql`. Depois publique os includes `banner_dashboard_helpers.cfm`, `banner_dashboard_backend.cfm`, `banner_traffic.cfm`, `banner_house_funnel_results.cfm` e `banner_house_funnel.cfm` em `portal/includes/`. Publique `portal/banners/home.cfm` por último. O histórico continua legível antes da ativação dos novos sinais de navegador. Para reverter, restaure a página original e os dois includes do gráfico a partir do backup e retire os arquivos novos somente após confirmar que nenhuma página os usa. A consulta é de leitura e dispensa migração no banco.

## Diagnóstico privado e conferência de produção

O leitor de diagnóstico exige perfil administrador, acesso à revisão, campanha escolhida na conta e funil disponível. Usa apenas datas ISO validadas, no máximo 120 dias. Não recebe caminhos do formulário.

- A rotina de banners HOUSE do RoadRunners consolida as requisições barradas por dia de Brasília em `/var/lib/runnerhub/house-banner-quality/prod/AAAA-MM-DD.json`. Os campos são campanha, peça e contadores por motivo. A pasta de DEV é independente. Só existe relatório diário quando há pelo menos uma requisição barrada no ambiente.
- O arquivo agregado privado `/var/lib/runnerhub/house-banner-quality/audited.json` tem o formato dia, campanha, peça e contagem. O levantamento de 14/12 identificou uma campanha e uma peça. A soma dos 13 dias com automação identificada foi 84. Os logs de acesso só estavam disponíveis desde 29/11 às 21h de Brasília. Não extrapolar a taxa a outras datas. Antes de agregar outra auditoria, verificar a origem, excluir repetições e confirmar que a parcela cabe no total diário sem vínculo.
- Um arquivo inválido ou inacessível não deve transformar o diagnóstico em zero. O leitor valida separadamente o bloco histórico e os contadores do filtro. Os totais de audiência não dependem desses arquivos.

Em 14/12/2026 a validação do Adobe ColdFusion de produção usou consulta em transação de leitura, 120 dias e fim em 14/12. Os 644 cliques do banner se repartem em 291 externos com uma única sessão associada, 15 internos e 338 sem vínculo único. Os 84 históricos já pertencem aos 338. Restam 254 sem classificação conclusiva. Foram 284 sessões, 252 chegadas à lista, 46 visitas a uma prova, 3 cópias, 7 saídas e 9 sessões com ao menos uma ação. Estes totais podem mudar com a atualização dos dados e a retenção da audiência.

Os testes de diagnóstico com arquivos isolados cobriram os três motivos de filtro, um intervalo parcial de dois dias, um documento diário malformado e um histórico inválido. Conferidos também o bloqueio HTTP do SQL, a ausência de relatório sem permissão e a apresentação em 390 e 1366 px.

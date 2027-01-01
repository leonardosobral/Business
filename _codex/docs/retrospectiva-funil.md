# Funil da Retrospectiva na Corrida

No Business, abra Funil → Retrospectiva na Corrida. O painel e a consulta em `portal/funil/retrospectiva/` exigem login, administração e contexto real da plataforma. Os resultados incluem apenas agregados.

O filtro **Ano do vídeo** abre em **2026**, inclusive em 2027. O painel e a consulta respeitam o ano informado no link. O período inicial cobre os últimos 30 dias de acessos em produção, sem internos. Selecione um intervalo de até 90 dias, ano do vídeo, ambiente e situação do selo na abertura. A opção DEV inclui internos por padrão. Os eventos seguem a retenção do inventário de audiência. Uma consulta sem eventos indica ausência de aberturas medidas com os filtros escolhidos. A instrumentação não recupera histórico de geração.

## Contagens

- O produtor autenticado do Road Runners envia 14 tipos de ação em `audience.events`, com família e tipo de conteúdo `retrospective`. A consulta comum de audiência exclui essa família para que uma abertura do modal não crie uma visita. Os relatórios de anúncios e de conteúdo continuam independentes.
- O identificador do visitante representa o atleta pseudonimizado por ambiente e edição. Cada abertura usa outro identificador. O contador de atletas é distinto em cada grupo, portanto não some dias nem grupos para obter o total.
- O dia do funil é o da abertura em São Paulo. A sequência do cliente ordena as ações. A consulta aceita até um minuto de inversão na entrega e atribui ações por até 24 horas. Sem abertura registrada, a ação não entra no funil.
- A primeira conclusão, falha ou interrupção após o início encerra uma tentativa. Uso do cache entrega o vídeo sem criar uma tentativa de geração. Aberturas sem vídeo ficam pendentes até fechar ou passar 30 minutos sem atividade.
- A taxa de conversão divide aberturas com clique em Baixar ou Compartilhar após o vídeo pronto por todas as aberturas. Os cartões contam cada clique. A interseção aparece como “Com os dois cliques”. A resolução do compartilhamento vem do sistema e não comprova publicação. O navegador não confirma o salvamento local.
- O código de erro é limitado a uma lista conhecida. Navegador, sistema e tipo de tela são estimativas. Perdas de rede, bloqueios de medição ou navegação podem reduzir a cobertura.

## Validação

Execute `node _codex/scripts/test-recap.mjs` com Node 22 e `@electric-sql/pglite` disponível. O teste usa uma base temporária em memória e executa o SQL do relatório com tentativas repetidas, cache, ações recebidas fora de ordem, fusos, filtros e ausência de dados. Nenhuma dependência nova é necessária no servidor. Verifique o filtro DEV com internos pelo fluxo real do modal. Ao publicar sobre uma versão diferente do funil geral, aplique apenas o link no cabeçalho da versão do servidor.

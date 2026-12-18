# Estatísticas de grupos e canais

[Estatísticas](https://business.roadrunners.run/administracao/chat/grupos-especiais/?aba=estatisticas&periodo=all) fica ao lado de Comunidades. O atalho de gráfico na lista abre o histórico da comunidade. A consulta tem os mesmos controles de acesso da administração, aceita filtros de data do envio, comunidade e medição e pagina 12 mensagens por vez. Os totais abrangem o recorte inteiro. O texto e a identidade dos leitores ficam fora do relatório. A ligação com o chat usa os IDs de comunidade e de mensagem.

## Métricas

- Cada visualização corresponde à primeira exposição de um participante a uma publicação do chat web. O relatório soma por publicação. Para uma mensagem com contagem instalada e nenhuma visita, exibe zero. O traço sinaliza que a medida não se aplica ou falta denominador.
- O público de uma publicação nova é o total de membros ativos, elegíveis, sem bloqueio e já admitidos, excluído o remetente. Os silenciados contam. A porcentagem de alcance divide a contagem pelo público. Os cortes de 1, 24, 48 e 168 horas são cumulativos e usam a hora do primeiro registro no servidor.
- O público anterior é uma reconstrução pelos vínculos ainda disponíveis. As leituras estimadas exigem o marcador do membro pelo menos no ID da mensagem e uma data de leitura a partir do envio. Isso elimina os marcadores iniciais sem leitura do canal oficial. A simples abertura pode avançar o marcador de várias mensagens.
- As reações atuais excluem as do remetente. A taxa de reação divide a quantidade pelo público. A taxa de cliques usa os cliques totais em links rastreados do canal divididos pelo alcance medido ou estimado. Ela pode superar 100%. Reações e cliques podem mudar depois do cálculo histórico.
- Avisos do sistema, publicações removidas e conversas privadas ficam fora da consulta. O painel de uso das conversas privadas permanece separado.

## Ativação

A migração do projeto RoadRunners fica em `_codex/sql/migrations/2026-12-17_chat_message_views.sql`. O operador do banco compartilhado deve executá-la por inteiro com o perfil runner_dba. Ela congela as estimativas em `tb_chat_grupo_mensagem_publico` e cria `tb_chat_grupo_mensagem_visualizacao`. O campo leituras_estimadas nulo identifica medição na tela. Uma estimativa zero continua sendo histórica. Novas execuções não recalculam as linhas existentes. Não alterar permissões do ColdFusion.

Antes da migração a consulta recalcula as estimativas e mostra o aviso de instalação pendente. O chat não carrega o script de coleta enquanto faltarem tabelas. Após a migração, recarregar o chat e conferir a aba, o desaparecimento do aviso, a quantidade de mensagens históricas e a presença de público na primeira publicação nova. A coleta respeita opt-out de audiência e Global Privacy Control. Os detalhes técnicos e limites ficam em `RoadRunners/_codex/docs/chat_message_views_20261217.md`.

## Publicação em 17 de dezembro

Os arquivos de produção do chat tinham diferenças em relação a DEV. Cada instalação preservou o código do próprio ambiente e alterou somente os pontos de integração da medição. Os diretórios abaixo contêm a relação dos arquivos, hashes e originais. Para reverter, comparar os hashes antes de restaurar os arquivos afetados e retirar somente os novos arquivos ainda idênticos aos publicados. Preservar as tabelas e seus registros.

- Business em `/var/backups/rr-chat-views-20261217-business.roadrunners.run-ejc95xin`
- DEV em `/var/backups/rr-chat-views-20261217-dev.roadrunners.run-w8c90dbc`
- Road Runners em `/var/backups/rr-chat-views-20261217-roadrunners.com.br-pchhaxwg`

Os testes executam a migração, os SQLs de envio e agregação em PostgreSQL local via PGlite e o coletor em Chrome com mensagens sintéticas. No Business, rodar `node --test _codex/tests/chat-community-*.test.cjs`. Para a API, rodar `SEO_TEST_MODULES="$PWD/_codex/tests/node_modules" node --test ../RoadRunners/_codex/tests/chat-group-views-api.test.cjs`. Com Playwright e Chrome disponíveis, usar `RR_CHAT_LAYOUT_BROWSER=1 node --test ../RoadRunners/_codex/tests/chat-views.test.cjs`.

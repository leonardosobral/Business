# Largada e kit em produção · 01/01/2027

Publicado junto com a [API 1.4.65](../../../RoadRunners/_codex/deploy/mobile-ux2027-1465/README.md) às 21h52 de Brasília. Consulte o [guia do formulário](2027-01-01_event_start_notice.md), o [SQL](../sql/2027-01-01_event_start_notice.sql) e o [recibo conjunto](../../../RoadRunners/_codex/deploy/mobile-ux2027-1465/receipt.json).

O backup privado `/root/rr-notices-1465-ekz5gbl2` registra os quatro arquivos anteriores do painel e os três novos. A migração criou as tabelas de estado e histórico, inicialmente vazias. A publicação preservou os demais fluxos e o bloqueio de Teams. O temporizador de reversão foi encerrado após confirmação pelo domínio público.

A verificação somente leitura usou o serviço publicado e o PostgreSQL para conferir as chaves do JSON, a leitura sem vínculo e as permissões da ação. O ColdFusion renderizou os estados de rascunho, confirmado, pendente, vencido e bloqueado com entradas sintéticas. O teste conferiu os controles de publicação e retirada e a presença da proteção CSRF.

Ainda falta homologar o ciclo autenticado na organização responsável. Em **Eventos → Percursos → Largada e kit**, use um comunicado oficial válido. Confira a ficha sem login, a renovação e a retirada. Teste a concorrência entre abas em uma edição de homologação. Antes de mudar a conta responsável por uma prova, retire avisos ativos da conta anterior. Nenhum comunicado real foi enviado na implantação.

# Selos do Help Desk e temporários do Sixcomm

## Help Desk

Quando um chamado não tinha mensagens, a lista de IDs podia conter uma posição vazia. O PostgreSQL retornava `22P02` ao converter o texto em um vetor de inteiros. Em `helpdesk/includes/HelpdeskWorkspace.cfc`, `userBadges` agora filtra os IDs positivos de 32 bits, elimina repetições e vincula os valores à consulta como inteiros. Uma lista sem IDs válidos retorna vazia sem consultar o banco.

Em 24/12/2026, foram validados os casos de vírgula intermediária e final, lista vazia, valores mistos e dois usuários válidos no ColdFusion de produção em aplicação isolada. A cópia anterior fica em `/var/backups/business-selos-2412-2pcmri99/helpdesk/includes/HelpdeskWorkspace.cfc`. O teste local está em `_codex/tests/helpdesk-workspace.test.cjs`.

## Importação Sixcomm

O Business agenda o job 14. O projeto Conteúdo executa a importação. O erro de criação de pasta ocorria antes do uso do diretório temporário alternativo. O cron já conseguia terminar usando essa alternativa.

Ao provisionar um servidor, disponibilizar `/var/www/conteudo.roadrunners.run/var` com proprietário `root:coldfusion`, modo `0750` e `.htaccess` com `Require all denied`. A subpasta `sixcomm` pertence a `coldfusion:coldfusion`, modo `0700`. Manter a raiz do site sem permissão de gravação pelo serviço.

Validar com `inc.sixcomm_temp_storage.createWorkingDirectory()` em contexto restrito e executar `cleanup` em `finally` somente para a pasta devolvida pelo teste. Conferir que a pasta foi criada em `var/sixcomm`, o acesso HTTP a um arquivo de prova retorna 403 e o diretório de trabalho é removido. Esse procedimento dispensa disparar a leitura de e-mails. Verificar a execução seguinte no histórico do cron e a ausência da falha no log do ColdFusion.

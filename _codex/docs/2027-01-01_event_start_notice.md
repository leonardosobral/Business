# Comunicados de largada e retirada de kit

## Onde editar

Em Eventos, abra a edição na conta responsável, selecione Percursos e expanda **Largada e kit** no cartão da distância. Salve primeiro qualquer mudança na data, no horário ou no site da prova. O formulário do comunicado é independente da edição do percurso.

- Use a URL HTTPS de um comunicado publicado no mesmo domínio do site oficial cadastrado em Dados. O painel confere o domínio sem buscar o conteúdo. A pessoa responsável pela publicação confirma a revisão da fonte.
- Em **Confirmada**, informe o horário local e o local de largada. Se houve mudança, indique o local anterior. O horário anterior vem do cadastro do percurso. O acesso opcional aceita links de local ou trajeto em www.google.com/maps.
- Para exibir a retirada, informe os três campos de kit. O horário de encerramento usa Brasília, e a retirada deixa de aparecer quando o prazo termina.
- Em **A confirmar**, só permanece a referência oficial com a data de revisão. O aviso não instrui o atleta a usar horário ou trajeto anterior.
- Ao publicar, a revisão vale no máximo sete dias. Para renová-la, confira os dados e publique novamente. Ao vencer, o aviso deixa de mostrar o acesso e os detalhes antigos. Para voltar a usar os dados cadastrados do percurso, escolha **Retirar comunicado** e confirme.

## Autorização e persistência

O Business exige a empresa selecionada, vínculo ativo com o evento e usuário ativo da conta com papel OWNER, ADMIN ou OPERADOR. A gestão delegada segue a autorização existente `events.manage`, assinada e revalidada na transação. Uma simulação administrativa ou uma conta com acesso apenas de leitura não concede permissão. O cadastro usa POST, CSRF vinculado à conta, usuário, edição, percurso e revisão, além do contexto assinado quando disponível.

A gravação utiliza o datasource `runner_dba`. O serviço confere o par evento e percurso e bloqueia as linhas de autorização e de cadastro. O resumo da versão inclui as datas, hora e site oficial. Alterações concorrentes requerem recarregar os dados. Um vínculo de outra conta não autoriza substituir o comunicado ativo. Antes de transferir a gestão do evento, retire o comunicado ativo da conta anterior. Uma revogação inesperada exige revisão administrativa da titularidade.

O documento público contém apenas os dados de logística. Conta, responsável e versão ficam separados. A atualização e a auditoria são atômicas. A retirada deixa a linha inativa, com documento vazio e histórico mantido. A API do Road Runners revalida o documento antes de entregá-lo aos atletas.

## Implantação e reversão

1. Validar a migração aditiva [2027-01-01_event_start_notice.sql](../sql/2027-01-01_event_start_notice.sql) no banco de destino. Ela cria as tabelas de estado e auditoria com o papel `runner_dba`, sem semear comunicados. Executá-la uma única vez.
2. Conferir a versão da leitura no Road Runners e a integração no Business. Instalar os componentes e formulários antes de ativar os pontos de entrada. Preservar cópia dos arquivos anteriores e comparar os hashes antes de publicar.
3. Conferir em conta de teste a publicação, o aviso pendente, a troca de percurso e a retirada. Testar também bloqueio de conta externa, leitura simples, contexto expirado e duas abas abertas na mesma revisão.
4. Numa reversão, retirar o acesso ao formulário e restaurar os arquivos do Business antes de retornar a API à leitura anterior. Preservar tabelas e auditoria. Não aplicar remoção de dados como parte de uma troca de código.

## Verificação local

Na raiz do Business, use JDK 17, Lucee com APIs servlet/JSP no classpath, Playwright e Chrome. Aponte `NOTICE_TEST_DIR` para uma pasta temporária privada da execução e `LUCEE_CP` para o classpath local.

```sh
java -cp "$LUCEE_CP" _codex/tests/event-start-notice/NoticeRender.java "$NOTICE_TEST_DIR" .
node _codex/tests/event-start-notice/browser.cjs "$NOTICE_TEST_DIR" .
```

O renderizador isola a aplicação, simula a URL, verifica o documento e testa cinco estados do formulário. O teste do navegador usa perfil descartável, CSS local, bloqueio das requisições da página e valida os temas claro e escuro nas larguras 320, 390, 768 e 1440. Remova a pasta temporária da execução após conferir as prévias.

Esta validação usa dados sintéticos. Ela não exercita login, gravação autenticada ou publicação em ambiente real.

# Atleta Colaborador

Em [Portal → Selos verificados → Atletas Colaboradores](https://business.roadrunners.run/portal/verificados/?aba=colaboradores), a lista inicial mostra quem já tem o selo amarelo. A busca aceita o nome, o @usuário ou o ID do perfil de qualquer atleta elegível, inclusive sem verificação. Também há um atalho nos detalhes de um atleta verificado.

Confira o nome e a identificação, escolha **Conceder selo** ou **Revogar selo** e confirme. O motivo é opcional, interno e limitado a 500 caracteres. O Road Runners pode levar até 30 segundos para atualizar o perfil.

## Regras de operação

- A página exige administrador em contexto real. Cada alteração usa POST e um token de sessão próprio da aba.
- A existência de uma linha com `badge='atleta_colaborador'` em `public.tb_paginas_badges` determina se o selo está ativo. A operação preserva pagamentos, verificação, privilégios e outros selos.
- A concessão exige uma página de atleta e conta ativas. Uma concessão existente pode ser revogada mesmo depois da desativação.
- O serviço bloqueia o perfil e confere o usuário, o ID da concessão e a última revisão. A alteração e a inclusão em `public.tb_usuarios_gestao_auditoria` ocorrem na mesma transação. As ações são `atleta_colaborador_conceder` e `atleta_colaborador_revogar`.
- A aba usa o esquema existente. A publicação não exige migração nem concede selos.

## Teste

Com `@electric-sql/pglite` disponível, rode `node --test _codex/tests/contributor-admin.test.cjs`. O teste usa apenas dados sintéticos para verificar o SQL do serviço, incluindo a reversão de uma alteração se a auditoria falhar.

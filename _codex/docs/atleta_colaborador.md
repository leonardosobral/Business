# Atleta Colaborador

O selo amarelo reconhece a colaboração de um atleta e é gratuito. Há dois caminhos para administrá-lo.

- Em [Administração → Usuários](https://business.roadrunners.run/administracao/usuarios/), abra a conta, entre em **Páginas** e expanda o perfil de atleta. O formulário do selo é independente da edição da página. Se ela tiver mais de um usuário vinculado, a alteração vale para o perfil inteiro.
- Em [Atletas Colaboradores](https://business.roadrunners.run/portal/verificados/?aba=colaboradores), a lista inicial mostra os selos ativos. Busque pelo nome, @usuário ou ID do perfil, inclusive para atletas sem verificação. Há também um atalho nos detalhes de um atleta verificado.

Confira o perfil, escolha **Conceder selo grátis** ou **Revogar selo**, informe o motivo interno de 5 a 500 caracteres, marque a confirmação e envie. O Road Runners pode levar até 30 segundos para atualizar o perfil.

Abra **Histórico do selo** em qualquer das duas telas para consultar as ações daquele perfil, da mais recente à mais antiga. A aba [Histórico](https://business.roadrunners.run/portal/verificados/?aba=colaboradores&historico=1) também permite localizar perfis que já perderam o selo. Cada registro mostra ação, data, hora, administrador, motivo e tela de origem quando disponível. Ações antigas sem justificativa aparecem com “Motivo não registrado”.

## Regras de operação

- As duas telas exigem administrador em sessão direta, sem simulação ou delegação. Cada alteração usa POST e o token de sessão da tela. Em Usuários, o serviço também verifica o vínculo da página com a conta ativa durante a operação.
- A existência de uma linha com `badge='atleta_colaborador'` em `public.tb_paginas_badges` determina se o selo está ativo. A operação preserva pagamentos, verificação, privilégios e outros selos.
- A concessão exige uma página de atleta e conta titular ativas. Em Atletas Colaboradores, uma concessão existente pode ser revogada mesmo depois da desativação.
- O serviço bloqueia o perfil e confere o usuário, o ID da concessão e a última revisão. A alteração e a inclusão em `public.tb_usuarios_gestao_auditoria` ocorrem na mesma transação. As ações são `atleta_colaborador_conceder` e `atleta_colaborador_revogar`.
- A aba usa o esquema existente. A publicação não exige migração nem concede selos.

## Teste

Com `@electric-sql/pglite` disponível, rode `node --test _codex/tests/contributor-admin.test.cjs`. Os testes usam dados sintéticos para verificar o SQL do serviço, incluindo perfis compartilhados, histórico, elegibilidade e reversão da alteração se a auditoria falhar.

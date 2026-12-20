# Concessão gratuita e revogação de Atleta Verificado

## Conceder uma cortesia

- Em [Administração → Usuários](https://business.roadrunners.run/administracao/usuarios/), abra a conta, escolha **Páginas** e expanda o perfil de atleta. No painel **Atleta Verificado**, use **Conceder selo grátis**. Se a página for compartilhada, a concessão vale para o perfil inteiro.
- Em [Atletas Verificados → Conceder selo grátis](https://business.roadrunners.run/portal/verificados/?aba=conceder), procure pelo nome, @usuário, e-mail ou ID. Esta busca inclui atletas que nunca tiveram o selo. Use **Selecionar atleta** e confira o perfil em **Origens do selo**. Para perfis que já aparecem nos relatórios, use **Ver origens**.

Informe um motivo de 5 a 1.000 caracteres, confirme o perfil e escolha **Confirmar concessão**. A cortesia dá direito à verificação sem vencimento e sem cobrança. Exige página e titular ativos, sem selo vigente nem pagamentos ou vínculos VIP pendentes. A tela de Usuários também exige uma conta vinculada ativa. A edição comum de um atleta preserva a verificação. Ao criar uma página de atleta, salve-a antes de conceder o selo.

O **Histórico de concessões e revogações** fica disponível nos dois locais. Ele registra data, hora, administrador, tela de origem e motivo. O histórico de classificações é separado. Alterar a classificação de um selo existente não concede nem revoga benefícios.

## Revogar

- Em [Administração → Usuários](https://business.roadrunners.run/administracao/usuarios/), abra a conta, escolha **Páginas** e expanda o perfil. No painel **Atleta Verificado**, use **Revogar selo**. O link **Ver origens do selo** abre os detalhes no Portal.
- Em [Atletas Verificados](https://business.roadrunners.run/portal/verificados/), procure o atleta, abra **Ver origens** e use **Revogar selo**.

O botão aparece para verificações permanentes elegíveis. Se houver algum impedimento, o painel informa o motivo do bloqueio. Informe a justificativa de 5 a 1.000 caracteres, confira o perfil, marque a confirmação e escolha **Confirmar revogação**. A alteração vale para o perfil inteiro, inclusive quando a página é compartilhada. A classificação da cortesia permanece disponível.

Em Usuários, o sistema confere o vínculo da página com a conta ativa antes de gravar e reabre a página com o histórico expandido. As duas telas mostram o mesmo registro. O histórico identifica a origem como **Usuários** ou **Atletas Verificados**. As revogações anteriores à inclusão do botão em Usuários mantêm a origem **Atletas Verificados**.

A aba [Revogados](https://business.roadrunners.run/portal/verificados/?filter_status=revoked) mostra os perfis que continuam inativos após uma revogação. Se o atleta voltar a receber o selo, o histórico permanece no detalhe, com responsável, data e motivo. O selo Atleta Colaborador é independente.

## Proteções

- Exige acesso administrativo em contexto real, POST com CSRF, confirmação explícita e motivo de 5 a 1.000 caracteres. A assinatura vincula a confirmação à sessão, ao administrador, ao perfil e à versão da concessão.
- A verificação das origens é repetida dentro da transação. A operação compartilha as travas de pagamentos e VIP (`742912`) e de classificação (`72623`), bloqueia o perfil e valida novamente o administrador. Um formulário desatualizado deve ser reaberto.
- Os períodos pagos vigentes ou agendados, VIP e upgrades válidos, pedidos em aberto ou em análise e vínculos VIP confirmados sem conciliação bloqueiam a operação. Um pagamento totalmente expirado, sem outro direito vigente ou pendência, permanece no histórico e permite a retirada de uma cortesia independente.
- Ao conceder, o serviço ativa `tb_paginas.verificado`, registra uma nova classificação `cortesia` por `rr_verified.classify_permanent_badge` e mantém as revisões anteriores. Não cria pedidos, pagamentos ou concessões legadas.
- Ao revogar, o serviço retira apenas a marca manual da página e, quando existe um legado ativo, registra a sua reclassificação em `rr_verified.legacy_reclassifications` com motivo explícito de revogação administrativa. Preserva a concessão original e as reclassificações anteriores. Para contar conciliações do Todo Santo Dia, consulte os respectivos pedidos. Nem toda reclassificação representa VIP.
- O serviço confere `rr_verified.profile_status` e registra `atleta_verificado_conceder` ou `atleta_verificado_revogar` em `public.tb_usuarios_gestao_auditoria` na mesma transação. Qualquer falha desfaz a operação. A publicação usa o esquema existente e não altera nenhuma conta por si só.

## Validação

Com `@electric-sql/pglite` disponível, execute `node --test _codex/tests/verified-revocation.test.cjs`. O teste usa as consultas do serviço com um banco em memória. Para verificar a interface em ambiente publicado, use somente consultas. Exercite a confirmação com dados sintéticos em ambiente isolado.

# Revogação de Atleta Verificado

Em [Portal → Verificados](https://business.roadrunners.run/portal/verificados/), procure o atleta e abra **Ver origens**. Para uma concessão permanente elegível, use **Revogar selo**, registre o motivo, confira o perfil e confirme. Essa ação é individual. A classificação da cortesia continua disponível para consulta.

A aba [Revogados](https://business.roadrunners.run/portal/verificados/?filter_status=revoked) mostra os perfis que continuam inativos após uma revogação. Se o atleta voltar a receber o selo, o histórico permanece no detalhe, com responsável, data e motivo. O selo Atleta Colaborador é independente.

## Proteções

- Exige acesso administrativo em contexto real, POST com CSRF, confirmação explícita e motivo de 5 a 1.000 caracteres. A assinatura vincula a confirmação à sessão, ao administrador, ao perfil e à versão da concessão.
- A verificação das origens é repetida dentro da transação. A operação compartilha as travas de pagamentos e VIP (`742912`) e de classificação (`72623`), bloqueia o perfil e valida novamente o administrador. Um formulário desatualizado deve ser reaberto.
- Os períodos pagos vigentes ou agendados, VIP e upgrades válidos, pedidos em aberto ou em análise e vínculos VIP confirmados sem conciliação bloqueiam a operação. Um pagamento totalmente expirado, sem outro direito vigente ou pendência, permanece no histórico e permite a retirada de uma cortesia independente.
- O serviço retira apenas a marca manual da página e, quando existe um legado ativo, registra a sua reclassificação em `rr_verified.legacy_reclassifications` com motivo explícito de revogação administrativa. Preserva a concessão original e as reclassificações anteriores. Para contar conciliações do Todo Santo Dia, consulte os respectivos pedidos. Nem toda reclassificação representa VIP.
- O serviço confere `rr_verified.profile_status` e registra `atleta_verificado_revogar` em `public.tb_usuarios_gestao_auditoria` na mesma transação. Qualquer falha desfaz a operação. A publicação usa o esquema existente e não altera nenhuma conta por si só.

## Validação

Com `@electric-sql/pglite` disponível, execute `node --test _codex/tests/verified-revocation.test.cjs`. O teste usa as consultas do serviço com um banco em memória. Para verificar a interface em ambiente publicado, use somente consultas. Exercite a confirmação com dados sintéticos em ambiente isolado.

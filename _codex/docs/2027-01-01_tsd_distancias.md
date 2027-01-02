# Revisão de distâncias da Missão Lua de 2026

O painel de desafios de 2026 e a aba **Revisão de distâncias** do Todo Santo Dia abrem `/desafios/todosantodia/2027/?tela=distancias`. A lista é restrita a administradores. Ela mostra corridas sinalizadas e aquelas com histórico de decisão. Na busca pelo nome do atleta ou pelo ID exato da atividade também aparecem outras corridas elegíveis. O link do Strava abre a atividade de origem.

| Situação | Distância usada na missão |
| --- | --- |
| Automática | 1 km se o Strava informar `flagged=true`. Nos demais casos vale a distância armazenada na Road Runners. |
| Em revisão | 1 km até nova decisão, mesmo se o sinalizador mudar. |
| Corrigida | Valor informado pelo administrador, com pelo menos 1 km e precisão de um metro. |
| Original liberada | Distância informada na origem, mesmo se sinalizada. Se o payload não contiver distância numérica, vale a distância armazenada. |

A combinação de ID da atividade e ID do atleta no Strava identifica a decisão. A nova sincronização pode atualizar a linha de origem ou recriá-la. Se a atividade continuar elegível, a revisão ou correção fica preservada. Nenhuma decisão restabelece uma atividade excluída do desafio pelas regras de elegibilidade.

Cada decisão acrescenta uma linha em `public.tsd_distancia_revisoes`, com data, justificativa e administrador da sessão. A revisão inicial importada tem administrador nulo. A versão anterior é única por atividade e atleta, de forma que duas decisões concorrentes sobre a mesma versão não se sobrescrevem. Uma nova decisão permite liberar a original ou voltar ao automático. A tela usa POST, CSRF e redirecionamento após sucesso.

## Instalação e reversão

1. Conferir a base `runnerhub` e a conexão de migração. Executar `_codex/sql/2027-01-01_tsd_distancias_indice.sql` fora de transação. Conferir `pg_index.indisvalid` antes de continuar.
2. Aplicar `_codex/sql/2027-01-01_tsd_distancias.sql` em uma transação. A estrutura é aditiva. O papel do portal lê apenas `public.tsd_distancia_ajustes`. As justificativas e os administradores permanecem privados.
3. Publicar o serviço e os includes antes da rota. Validar contagens, permissões e detalhe. O total da comunidade na Road Runners tem cache de até cinco minutos.
4. Para reverter, restaurar primeiro os consumidores anteriores nos dois projetos. Usar `_codex/sql/2027-01-01_tsd_distancias_reverter.sql` respeitando o comando concorrente fora de transação. A tabela de decisões fica preservada. Para reativar depois, reutilizar essa tabela e seus índices existentes, recriando apenas as visões, função, permissões e o índice parcial que foram retirados.

Executar `node --test _codex/tests/todosantodia-distancias.test.cjs` com `@electric-sql/pglite` disponível. O teste usa somente dados sintéticos.

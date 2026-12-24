from ops import *
p=B/'_codex/docs/2026-12-16_manutencao_estudo.md'
s=p.read_text().replace('Os demais controles usam BR e incluem cadastros cancelados ou inativos, salvo exceção explícita.', 'As nove consultas só consideram eventos com `ativo IS TRUE`. Os demais controles usam BR. Uma ficha ativa cancelada ou adiada com conclusão exige conferência na regra v04.')
s=s.replace('As nove consultas têm 63 regras, com 11 bloqueios em aberto, 28 de revisão, nove de cobertura e 15 zeradas na rodada de 16/12.',"""A rodada de ativos de 16/12 tem 63 regras, 10 com bloqueios em aberto. As execuções vigentes da primeira conferência com essa regra são 405, 396–402 e 404, por ordem de célula. O painel lê a base operacional ativa. Em 2026, são 12.512 fichas com 6.874.942 conclusões antes da conciliação.

A triagem da célula 480 é um diagnóstico auxiliar. Ela compara os dois lados, inclusive inativos, para não descontar duas vezes. As decisões da [célula 481](../sql/manutencao-2026/decisoes-duplicidades.sql) e a [conferência da 482](../sql/manutencao-2026/impacto-duplicidades.sql) correspondem às execuções 393 e 413. A 394 é a simulação anterior à regra dos ativos. Em 18 pares com 14.144 conclusões repetidas, 1.138 já saíram pelo status da ficha 48041. São 17 fichas adicionais com 13.006 conclusões. Restam 31 pares em revisão. As fontes geográficas, os critérios e as ações estão no [registro](../sql/manutencao-2026/registro.md).

### Histórico da primeira rodada, antes do filtro de ativos""")
s=s.replace('execução 378. A saída da célula 418, revisão 4, execução 379, conserva as demais séries e comparações da execução 353.', 'execução 411. A saída da célula 418, revisão 5, execução 412, conserva as demais séries e comparações históricas de setembro.')
s=s.replace('O nascimento operacional é consultado por ID do resultado da fato de 16/12 na execução, sem exportar datas individuais.', 'Nascimento e faixa são consultados na origem para o calendário ativo de 16/12, sem exportar datas individuais e sem as cópias da execução 393.')
for a,b in {'6.876.963':'6.861.936','5.011.289':'4.999.607','72,87%':'72,86%','5.832.167':'5.818.682','84,81%':'84,80%','820.878':'819.075','476.597':'476.752','568.016':'566.319','../sql/2026-12-16_anual_idades.sql':'../staging/manutencao-20261216/idades04.sql','../sql/2026-12-16_anual_saida_idades.sql':'../staging/manutencao-20261216/saida04.sql'}.items():
 s=s.replace(a,b)
p.write_text(s)
p=B/'_codex/docs/2026-12-16_estudo_anual.md'
s=p.read_text()
s=s.replace('## Fontes e conferência','''## Revisão com eventos ativos · 16/12

O calendário e os resultados do anual exigem `ativo IS TRUE` em 2025 e 2026. O recorte de 01/01 a 16/12 exclui os 34 inativos brasileiros de 2026 e 17 outras cópias ainda ativas. A execução 393 inclui também a cópia de Limeira, já inativa. As duas fichas de cada par permanecem na origem. A revisão não desativa ou apaga cadastros.

| Período | Cadastradas | Com coleta | Com conclusão | Conclusões |
|---|---:|---:|---:|---:|
| 2025 até 16/12 | 9.180 | 5.044 | 5.042 | 5.211.364 |
| 2026 até 16/12 | 12.495 | 8.008 | 7.960 | 6.861.936 |

A [conferência administrativa](https://business.roadrunners.run/estudo/anual/carga.cfm) compara os 24 meses das execuções 406 e 407. A primeira lê a origem ativa, a segunda concilia o calendário original com o cadastro atual e o mapa de duplicidades. Em 2025 a ficha 32324 deixou de existir na origem. Suas 1.302 conclusões explicam a diferença adicional aos dois inativos com 1.094 conclusões.

As execuções 408 e 410 restringem a primeira fato ao novo universo para conferir por prova os totais de conclusões, femininas e as pendências originais. As correções geográficas posteriores aparecem na manutenção até gerar a nova versão. O novo pareamento 409 considera 980 pares, com 1.761.545 e 1.785.361 conclusões. A distribuição etária 411 alimenta o rascunho 412. Os demais capítulos herdados de setembro ainda precisam de recálculo.

O [SQL da revisão física r2](../staging/anual-20261216-carga/2026-12-16_preparar_estudo_anual_r2.sql) está na célula 484 da seção 63. A execução no DataGrip e a troca dos leitores são etapas independentes. A página aguarda o recibo r2. Ao gerar a revisão, reavaliar os totais mensais se houve novas coletas, renovar os diagnósticos geográficos e conferir o mapa de pares. Para o fechamento de dezembro, usar o [procedimento atualizado](../staging/anual-20261216-carga/README.md#próxima-carga).

## Histórico da primeira carga, antes da regra de ativos''')
s=s.replace('A [conferência da carga](https://business.roadrunners.run/estudo/anual/carga.cfm) é administrativa. A página compara o controle mensal com o recibo e exibe os agregados congelados.', 'A primeira conferência mensal comparou os agregados com o recibo da carga inicial.')
p.write_text(s)

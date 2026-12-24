## Migração dos resumos de resultados · adiada em 17/12/2026

**Retomar pela auditoria, sem executar a migração.** A carga anual continua usando os resultados individuais. Este plano de manutenção do portal fica fora dos bloqueios de publicação do estudo. Não há prazo marcado.

**Ponto de partida.** Conferir as revisões vigentes do DBA e da célula 550. Preservar o congelamento 583. Repetir a conciliação de volumes por evento e comparar com 17/12. Começar pelas fichas [42856](https://business.roadrunners.run/eventos/?id_evento=42856) e [44156](https://business.roadrunners.run/eventos/?id_evento=44156), com registro de exclusão manual.

- 47 fichas divergentes em 2025 e 131 em 2026 até 17/12. Destas últimas, 86 tinham 31.714 conclusões na `tb_resultados_resumo_2025` sem detalhe. Investigar as fontes antes de remover ou recompor registros.
- Na versão nova, contar o total apenas com `sexo IS NULL`. O recorte por sexo já soma esse total. A antiga ainda fornece `concluintes_sub3` e atende diversos sites.

### Etapas pendentes

1. Atualizar a lista de diferenças e registrar uma causa ou encaminhamento por prova.
2. Conferir exclusão, reimportação e conciliação no Business e no RunnerHub. Testar falha e reversão sem deixar apenas um dos resumos atualizado.
3. Validar distâncias decimais, sub-3, tempos e percentis por modalidade e sexo. Ensaiar correções por lote e avaliar uma view de compatibilidade.
4. Comparar as saídas do BI, Stats, busca, API, OpenResults, Road Runners, LiveRunners e Brasil Gigante antes de trocar cada leitura.
5. Só avaliar a retirada da antiga com dependências verificadas, exceções justificadas, restauração testada e aprovação separada.

**Referência no projeto Business** — `_codex/docs/2026-12-17_plano_resumos.md` e pasta `_codex/docs/2026-12-17-resumos/` com o mapa, os CSVs e o SQL de auditoria. Manter em espera o arquivo `2026-12-17_corrigir_resumo_km.sql` até decidir a estratégia.

**Próximo registro** — data, responsável, execução, divergências restantes e decisão de continuidade.

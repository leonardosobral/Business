# Recuperação de resultados sem tempos da RaceZone

O job existente `racetag-pendentes.cfm` continua exigindo o POST assinado. Não há parâmetros para escolher um evento, informar outro domínio ou substituir a decisão do provedor. O modo `dryRun` só informa a seleção. O cron não muda a agenda nem cria outra tarefa.

## Seleção

A cada execução o cron pode importar no máximo uma prova. Quando a fila tem pendências, reserva uma oportunidade para o histórico se não houver registro de conferência nos últimos 14 minutos. Sem pendências pode consultar o histórico a cada execução. Escolhe primeiro as provas ainda não consultadas e depois a conferência mais antiga, com intervalo mínimo de seis horas por prova. O prazo do giro depende do número de eventos e dos horários efetivos do agendador.

Entram provas ativas, encerradas até hoje, com URL técnica, sem concluintes no resumo e com inscrições ou temporários. Somente observações vazias, “Sem Resultado” e “Importação” entram na seleção. Exclusões manuais, origens de teste e provas protegidas ficam fora. A checagem usa o registro `racezone_recovery` em `tb_log` e dispensa alteração de esquema.

Na fila, uma lista de inscritos sem tempos é avaliada antes de iniciar a importação. Enquanto a cronometragem estiver pendente, o envio continua pendente, sujeito ao intervalo de uma hora da fila. O cron não reabre falhas antigas, descartes ou vínculos sob decisão manual.

## Conferência

- A fonte cadastrada tem prioridade. Quando faltam tempos, são consultados o par conhecido e o MyCrono conforme a origem. Se a fonte principal é o MyCrono, só se usa um cronometrador identificado pelo cadastro ou por uma submissão vinculada. Domínios parceiros exigem confirmação da credencial da integração. Não se seguem redirecionamentos.
- A autorização atual deve ser booleana e verdadeira. O evento, o titular da cronometragem e a publicação devem ser identificáveis. Entre origens, os códigos dos percursos, nomes e distâncias também devem corresponder. O catálogo confirma datas e local. Recusas ou divergências interrompem a tentativa.
- Os números de peito da lista antiga precisam estar presentes sem repetição. A correspondência mínima de nome normalizado e sexo é de 85%. Só se ajustam distâncias com identidade confirmada ou correção coletiva comprovada na mesma modalidade. Uma categoria sem descrição não recebe uma faixa etária inferida.
- Resultados existentes com tempo, vínculo ou auditoria permanecem protegidos. Provas por voltas, modalidades infantis ou distâncias ambíguas ficam para conferência. Uma desistência identificada como DNF não entra na classificação.
- O importador utiliza os bloqueios e a transação do processador da fila. O lote só é confirmado se os tempos, situações, posições por sexo e modalidade, histórico e os dois resumos corresponderem à fonte. A recuperação não substitui o endereço do cronometrador pelo do espelho.

## Reprocessamento acima de 1.500 registros

Para recuperar uma prova sem tempos, o cron prepara blocos de até 500 inscritos antes de bloquear a prova. O limite do arquivo RaceTag continua em 100.000 registros e os limites de tamanho do transporte continuam em vigor. A primeira importação comum e a edição manual mantêm seus fluxos.

O cron consulta as listas completas de resultados e temporários até o tamanho do arquivo mais uma linha, o suficiente para rejeitar uma publicação parcial. Compara as duas listas com o mesmo índice por número de peito e confere quantas linhas temporárias foram substituídas. Depois do último bloco, chama uma vez cada rotina de geração e classificação. A gravação e a auditoria ficam na mesma transação.

A tentativa grande é adiada com `waiting` e `capacity_retry` se restarem menos de 30 segundos do orçamento de 90 segundos antes de iniciar, se houver espera por bloqueio no banco, 12 outras sessões ativas ou ocupação de pelo menos 80% das conexões na base. O limite de espera por bloqueio do lote é de um segundo. Os limites locais das rotinas de geração e classificação são de até 40 e 25 segundos, reduzidos conforme o tempo restante. Uma interrupção desfaz a transação. A próxima tentativa segue o intervalo normal da fila ou do histórico.

## Acompanhamento

A resposta do cron para a revisão histórica contém `recovery.eventId`, `status` e `reason`. Uma importação confirmada informa também `total` e `finish`. Não se gravam nomes de atletas no diagnóstico. `waiting` aguarda nova publicação ou restabelecimento da fonte. `review` indica evidência insuficiente ou conflito. `error` indica falha operacional. A revisão não cria uma segunda submissão.

A consulta abaixo recupera a última decisão por prova. Remova o filtro final para ver também os demais estados.

```sql
WITH ultima AS (
    SELECT DISTINCT ON (split_part(log_item_id, ',', 1))
        split_part(log_item_id, ',', 1) AS prova,
        split_part(log_item_id, ',', 2) AS estado,
        split_part(log_item_id, ',', 3) AS motivo,
        log_timestamp
    FROM public.tb_log
    WHERE site='RH' AND log_item='racezone_recovery'
      AND log_user='system/racetag-cron'
    ORDER BY split_part(log_item_id, ',', 1), id_log DESC
)
SELECT * FROM ultima WHERE estado='review' ORDER BY log_timestamp DESC;
```

Os testes de lote e de origens estão em `_codex/tests/racetag-recovery-*.cfm`. O executor `racetag-queue-engine.mjs` usa o transporte simulado. Nenhum teste deve chamar o endpoint real com IDs fornecidos pelo operador.

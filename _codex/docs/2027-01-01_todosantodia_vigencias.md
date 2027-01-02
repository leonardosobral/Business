# Vigência nos selos do Todo Santo Dia

Aplicar `_codex/sql/2027-01-01_todosantodia_vigencias.sql` após a migração `2027-01-01_tsd_vigencias.sql` da Road Runners. A rotina `public.atualiza_todosantodia()` continua processando as inscrições confirmadas e conserva os selos já concedidos. Cada dia de corrida ou de abono precisa pertencer a `public.tsd_vigencias.dias` da conta. O intervalo do recibo começa em `validFrom` e termina na véspera de `validUntil`. Uma renovação antecipada mantém o saldo anterior.

A rotina usa a vigência efetiva mesmo quando há um limite de teste autorizado na conta. O recibo financeiro permanece inalterado. A regressão do painel na Road Runners aceita o caminho desta rotina em `TSD_PROCEDURE_SQL` para testar a concessão de selos em banco isolado. Para reverter, restaurar a definição anterior da rotina antes de remover as visões.

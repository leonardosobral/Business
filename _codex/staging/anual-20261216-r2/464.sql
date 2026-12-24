-- Anual 2026. Mesmo formato e critérios do controle independente 460.
-- As duas edições e os totais por prova foram congelados na mesma transação da fato.
SELECT ano,extract(month FROM data_final)::int AS mes,make_date(ano,12,16) AS corte,
 count(*) AS cadastradas,count(*) FILTER(WHERE registros_coletados>0) AS coletadas,
 count(*) FILTER(WHERE concluintes>0) AS com_conclusoes,
 sum(coalesce(concluintes,0)) AS participacoes,sum(coalesce(feminino,0)) AS femininas,
 max(data_final) FILTER(WHERE concluintes>0) AS ultima_prova
FROM estudo.edicoes_2025_2026_20261216_r2
WHERE na_janela
GROUP BY ano,extract(month FROM data_final) ORDER BY ano,mes

-- Cobertura por ano e modalidade no calendário ativo. Coleta significa presença de resultado de qualquer situação.
WITH universos AS(SELECT 'Todas as modalidades' AS universo UNION ALL SELECT 'Rua/trail'),
cobertura AS(
 SELECT ano||' · até 16/12' AS escopo,ano,u.universo,make_date(ano,1,1)::text AS inicio,make_date(ano,12,17)::text AS fim_exclusivo,
 count(*) AS cadastradas,count(*) FILTER(WHERE registros_coletados>0) AS coletadas,count(*) FILTER(WHERE concluintes>0) AS com_concluintes,
 sum(registros_coletados) AS resultados_brutos,sum(concluintes) AS concluintes,
 count(*) FILTER(WHERE registros_coletados>0)*100.0/nullif(count(*),0) AS coleta_pct
 FROM estudo.edicoes_2025_2026_20261216_r2 c CROSS JOIN universos u
 WHERE c.na_janela AND (u.universo='Todas as modalidades' OR c.tipo_corrida IN('rua','trail'))
 GROUP BY ano,u.universo)
SELECT jsonb_build_object('coletado_em',current_timestamp,'cobertura',(SELECT jsonb_agg(to_jsonb(c) ORDER BY escopo,universo) FROM cobertura c)) AS payload

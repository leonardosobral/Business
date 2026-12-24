-- Conciliação 17/12 · Cobertura da coleta · derivada da célula 491, revisão 1.
-- Corte em 16/12. Calendário 505/506 e deduções 495 + 502. Complementos operacionais observados na execução.
WITH calendario_pr AS MATERIALIZED (
 SELECT (z->>0)::int AS id_evento,
 (z->>1)::text AS nome_evento,
 (z->>2)::date AS data_final,
 (z->>3)::int AS ano,
 (z->>4)::text AS cidade,
 (z->>5)::text AS estado,
 (z->>6)::text AS tipo_corrida,
 (z->>7)::int AS id_agrega_evento,
 (z->>8)::text AS tipo_agregacao,
 (z->>9)::boolean AS resultado_completo,
 (z->>10)::boolean AS ativo,
 (z->>11)::text AS ranking,
 (z->>12)::text AS cod_cidade,
 (z->>13)::boolean AS na_janela,
 (z->>14)::bigint AS registros_coletados,
 (z->>15)::bigint AS concluintes,
 (z->>16)::bigint AS feminino,
 (z->>17)::bigint AS origem_oficial,
 nullif(z->18,'null'::jsonb) AS percursos,
 (z->>19)::bigint AS processamentos_com_erro
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') b CROSS JOIN jsonb_array_elements(b->'itens') z
 WHERE ((r.id=505 AND r.cell_id=522 AND r.row_count=95) OR (r.id=506 AND r.cell_id=523 AND r.row_count=129)) AND c.version=r.cell_version AND r.sql_text=trim(c.content)
 AND NOT c.archived AND r.status='ok' AND NOT r.truncated AND r.frozen
),
-- Cobertura por ano e modalidade no calendário ativo. Coleta significa presença de resultado de qualquer situação.
universos AS(SELECT 'Todas as modalidades' AS universo UNION ALL SELECT 'Rua/trail'),
cobertura AS(
 SELECT ano||' · até 16/12' AS escopo,ano,u.universo,make_date(ano,1,1)::text AS inicio,make_date(ano,12,17)::text AS fim_exclusivo,
 count(*) AS cadastradas,count(*) FILTER(WHERE registros_coletados>0) AS coletadas,count(*) FILTER(WHERE concluintes>0) AS com_concluintes,
 sum(registros_coletados) AS resultados_brutos,sum(concluintes) AS concluintes,
 count(*) FILTER(WHERE registros_coletados>0)*100.0/nullif(count(*),0) AS coleta_pct
 FROM calendario_pr c CROSS JOIN universos u
 WHERE c.na_janela AND (u.universo='Todas as modalidades' OR c.tipo_corrida IN('rua','trail'))
 GROUP BY ano,u.universo)
SELECT jsonb_build_object('coletado_em',current_timestamp,'cobertura',(SELECT jsonb_agg(to_jsonb(c) ORDER BY escopo,universo) FROM cobertura c)) AS payload

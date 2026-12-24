-- Conciliação 17/12 · Calendário da carga · derivada da célula 464, revisão 3.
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
)
-- Anual 2026. Mesmo formato e critérios do controle independente 460.
-- Calendários 505 e 506. Conferir com 503 antes de usar.
SELECT ano,extract(month FROM data_final)::int AS mes,make_date(ano,12,16) AS corte,
 count(*) AS cadastradas,count(*) FILTER(WHERE registros_coletados>0) AS coletadas,
 count(*) FILTER(WHERE concluintes>0) AS com_conclusoes,
 sum(coalesce(concluintes,0)) AS participacoes,sum(coalesce(feminino,0)) AS femininas,
 max(data_final) FILTER(WHERE concluintes>0) AS ultima_prova
FROM calendario_pr
WHERE na_janela
GROUP BY ano,extract(month FROM data_final) ORDER BY ano,mes

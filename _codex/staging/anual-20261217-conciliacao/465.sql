-- Conciliação 17/12 · Conferência por prova · derivada da célula 465, revisão 3.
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
exclusoes17 AS MATERIALIZED (
 SELECT (v->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') v
 WHERE c.version=r.cell_version AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND NOT c.archived AND r.status='ok'
 AND ((r.id=495 AND c.id=511 AND v->>'decisao'='contar_uma_vez') OR (r.id=502 AND c.id=519 AND v->>'confere'='true'))
), locais17 AS (
 SELECT upper(estado) AS uf,upper(nome_cidade) AS cidade,min(id_localidade) AS chave17
 FROM public.tbbi_dim_localidade GROUP BY upper(estado),upper(nome_cidade)
), fato_pr AS NOT MATERIALIZED (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,r.pcd,r.homologado AS resultado_homologado,
 r.modalidade,r.data_nascimento,e.data_final AS data_evento, coalesce(l.chave17,0) AS id_localidade
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 LEFT JOIN locais17 l ON l.uf=upper(e.estado) AND l.cidade=upper(e.cidade)
 WHERE r.status_final=0 AND r.concluinte IS TRUE AND r.homologado IS TRUE
 AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo IS TRUE AND e.pais='BR'
 AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23
 AND NOT EXISTS (SELECT 1 FROM exclusoes17 d WHERE d.reserva=e.id_evento)
),
-- Anual 2026. Verificar chaves e tempos antes de montar recortes geográficos e de ritmo.
-- Sem filtros adicionais de modalidade, sexo ou distância. Localidade 0 é ausência
-- de correspondência com a dimensão BI. O evento pode ter cidade e UF no cadastro.
por_prova AS (
 SELECT id_evento,count(*) AS total,
 count(*) FILTER(WHERE id_localidade=0) AS sem_localidade,
 count(*) FILTER(WHERE tempo_total=TIME '00:00:00') AS tempo_zero,
 count(*) FILTER(WHERE sexo='F') AS femininas
 FROM fato_pr GROUP BY id_evento
), mapa AS (
 SELECT * FROM calendario_pr WHERE ano=2026 AND na_janela AND concluintes>0
), conferencia AS (
 SELECT coalesce(m.id_evento,p.id_evento) AS id_evento,p.total,
   CASE WHEN p.total IS DISTINCT FROM m.concluintes OR p.femininas IS DISTINCT FROM m.feminino THEN 1 ELSE 0 END AS divergencia,
   p.sem_localidade,p.tempo_zero,m.cidade,m.estado
 FROM por_prova p FULL JOIN mapa m USING(id_evento)
)
SELECT count(*) AS provas,sum(total) AS participacoes,sum(divergencia) AS divergencias,
 count(*) FILTER(WHERE sem_localidade>0) AS provas_sem_localidade,
 sum(sem_localidade) AS sem_localidade,
 sum(sem_localidade) FILTER(WHERE length(trim(cidade))>0 AND length(trim(estado))=2) AS com_cidade_uf,
 count(*) FILTER(WHERE tempo_zero>0) AS provas_tempo_zero,sum(tempo_zero) AS tempo_zero
FROM conferencia

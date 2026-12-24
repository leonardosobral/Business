-- Conciliação 17/12 · Desempenho nas maratonas · derivada da célula 490, revisão 1.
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
), fato_pr AS NOT MATERIALIZED (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,r.pcd,r.homologado AS resultado_homologado,
 r.modalidade,r.data_nascimento,e.data_final AS data_evento
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE r.status_final=0 AND r.concluinte IS TRUE AND r.homologado IS TRUE
 AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo IS TRUE AND e.pais='BR'
 AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23
 AND NOT EXISTS (SELECT 1 FROM exclusoes17 d WHERE d.reserva=e.id_evento)
),
-- 17/12 · somente ativos no Brasil. Cortes por data final de 01/01 a 16/12. Status 0, homologado e concluinte.
-- Modalidade complementada pelo ID do resultado. Floripa recebe a revisão oficial somente na montagem do estudo.
candidatos AS (
 SELECT e.id_evento,e.nome_evento,e.data_final,r.id_resultado,r.sexo,r.tempo_total,r.pcd,r.modalidade
 FROM fato_pr r JOIN calendario_pr e USING(id_evento)
 WHERE e.ano=2026 AND e.na_janela AND e.tipo_corrida='rua' AND (e.ranking IS NULL OR e.ranking<>'false')
 AND e.data_final>=DATE '2026-01-01' AND e.data_final<DATE '2026-12-17'
 AND r.resultado_homologado IS TRUE
 AND r.percurso BETWEEN 42 AND 42.2 AND r.tempo_total>TIME '00:00:00'
), classificados AS (
 SELECT *,coalesce(modalidade,'') ~* '(CADEIR|DEFICI|ANDANTE|HAND|BIKE|GUIA|(^|[^A-Z0-9])(PCD|ACD|DI|DV|DA|DMAI|DMS|CAD)([^A-Z0-9]|$))' AS modalidade_especial
 FROM candidatos
), base AS (
 SELECT * FROM classificados WHERE pcd IS FALSE AND NOT modalidade_especial
), totais AS (
 SELECT id_evento,nome_evento,data_final,count(*) AS concluintes,
 count(*) FILTER(WHERE sexo='F') AS feminino,count(*) FILTER(WHERE sexo='M') AS masculino,
 count(*) FILTER(WHERE sexo IS NULL OR sexo NOT IN('F','M')) AS outros_sexos,
 min(tempo_total)::text AS tempo_menor,
 to_char(round(avg(extract(epoch FROM tempo_total)))::double precision*INTERVAL '1 second','HH24:MI:SS') AS tempo_medio,
 to_char(round((percentile_cont(.5) WITHIN GROUP(ORDER BY extract(epoch FROM tempo_total)))::numeric)::double precision*INTERVAL '1 second','HH24:MI:SS') AS tempo_mediano,
 count(*) FILTER(WHERE tempo_total<TIME '04:00:00') AS sub4,
 count(*) FILTER(WHERE tempo_total<TIME '03:00:00') AS sub3,
 count(*) FILTER(WHERE tempo_total<TIME '02:30:00') AS sub2h30,
 count(*) FILTER(WHERE tempo_total<TIME '02:00:00') AS suspeitos_sub2
 FROM base GROUP BY id_evento,nome_evento,data_final
), ranking AS (
 SELECT *,row_number() OVER(ORDER BY concluintes DESC,id_evento) AS posicao FROM totais
), top AS (SELECT * FROM ranking WHERE posicao<=10),
ordenados AS (
 SELECT b.*,row_number() OVER(PARTITION BY b.id_evento ORDER BY b.tempo_total,b.id_resultado) AS ordem,
 count(*) OVER(PARTITION BY b.id_evento) AS denominador FROM base b JOIN top t ON t.id_evento=b.id_evento
), cortes AS(SELECT column1 AS grupo,column2 AS absoluto,column3 AS proporcao FROM(VALUES
 ('top10',10,0::numeric),('top100',100,0::numeric),('top5pct',0,.05),('top10pct',0,.10),('top50pct',0,.50))t),
g AS(SELECT o.*,c.grupo,least(denominador,CASE WHEN c.proporcao>0 THEN ceil(denominador*c.proporcao) ELSE c.absoluto END) AS limite FROM ordenados o CROSS JOIN cortes c),
selecoes AS (
 SELECT id_evento,nome_evento,data_final,grupo,max(denominador) AS denominador,max(limite) AS selecionados,
 count(*) FILTER(WHERE ordem<=limite) AS incluidos,
 to_char(round(avg(extract(epoch FROM tempo_total)) FILTER(WHERE ordem<=limite))::double precision*INTERVAL '1 second','HH24:MI:SS') AS tempo_medio,
 max(tempo_total) FILTER(WHERE ordem<=limite)::text AS tempo_limite
 FROM g GROUP BY id_evento,nome_evento,data_final,grupo
), empates AS (SELECT id_evento,tempo_total,count(*) AS empatados_no_limite FROM base GROUP BY id_evento,tempo_total),
auditoria AS (
 SELECT id_evento,nome_evento,count(*) AS candidatos,
 count(*) FILTER(WHERE pcd IS TRUE) AS flag_pcd,
 count(*) FILTER(WHERE pcd IS FALSE AND modalidade_especial) AS texto_com_flag_falsa,
 count(*) FILTER(WHERE pcd IS NULL) AS flag_ausente,
 count(*) FILTER(WHERE pcd IS FALSE AND NOT modalidade_especial) AS elegiveis
 FROM classificados GROUP BY id_evento,nome_evento
)
SELECT jsonb_build_object('ano',2026,'corte','2026-12-16','coletado_em',current_timestamp,
 'eventos', (SELECT count(*) FROM totais),'concluintes',(SELECT count(*) FROM base),
 'top10_soma',(SELECT sum(concluintes) FROM top),
 'top10',(SELECT jsonb_agg(to_jsonb(t) ORDER BY posicao) FROM top t),
 'grupos',(SELECT jsonb_agg(to_jsonb(s)||jsonb_build_object('empatados_no_limite',e.empatados_no_limite) ORDER BY s.id_evento,s.grupo) FROM selecoes s JOIN empates e ON e.id_evento=s.id_evento AND e.tempo_total::text=s.tempo_limite),
 'auditoria',(SELECT jsonb_agg(to_jsonb(a) ORDER BY id_evento) FROM auditoria a)) AS payload

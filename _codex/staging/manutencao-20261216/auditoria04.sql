-- Anual 2026. Verificar chaves e tempos antes de montar recortes geográficos e de ritmo.
-- Sem filtros adicionais de modalidade, sexo ou distância. Localidade 0 é ausência
-- de correspondência com a dimensão BI. O evento pode ter cidade e UF no cadastro.
-- Base de referência congelada em 16/12, conferida com o cadastro na execução.
-- O status precisa estar ativo no congelamento e na origem, antes de aplicar o mapa de duplicidades.
WITH reservas AS MATERIALIZED (
 SELECT (x->>'principal')::int AS principal,(x->>'reserva')::int AS id_evento,(x->>'retirar')::int AS retirar,
        (x->>'data_final')::date AS dia
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=393 AND r.cell_id=481 AND r.cell_version=1 AND c.version=r.cell_version AND r.sql_text=trim(c.content)
   AND NOT c.archived AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=49 AND x->>'decisao'='contar_uma_vez'
), validas AS MATERIALIZED (
 SELECT e.* FROM estudo.edicoes_2025_2026_20261216 e
 JOIN public.tb_evento_corridas v ON v.id_evento=e.id_evento AND v.ativo IS TRUE AND v.pais='BR' AND v.data_final=e.data_final
 WHERE e.ativo IS TRUE
), controle_ativo AS (
 SELECT count(*)=18 AND count(DISTINCT r.id_evento)=18 AND count(DISTINCT r.principal)=18
 AND sum(r.retirar)=14144 AND count(*) FILTER(WHERE p.concluintes=r.retirar AND c.concluintes=r.retirar
   AND p.data_final=r.dia AND c.data_final=r.dia AND p.ano=2026 AND c.ano=2026)=18 AS ok
 FROM reservas r LEFT JOIN validas p ON p.id_evento=r.principal
 LEFT JOIN estudo.edicoes_2025_2026_20261216 c ON c.id_evento=r.id_evento
), escopo AS MATERIALIZED (
 SELECT e.* FROM validas e
 WHERE (SELECT ok FROM controle_ativo)
 AND NOT EXISTS (SELECT 1 FROM reservas d WHERE d.id_evento=e.id_evento AND e.ano=2026)
), fato AS (
 SELECT f.* FROM estudo.fat_perfil_br_2026_20261216 f JOIN escopo e USING(id_evento)
 WHERE e.ano=2026 AND e.na_janela
), por_prova AS (
 SELECT id_evento,count(*) AS total,
 count(*) FILTER(WHERE id_localidade=0) AS sem_localidade,
 count(*) FILTER(WHERE tempo_total=TIME '00:00:00') AS tempo_zero,
 count(*) FILTER(WHERE sexo='F') AS femininas
 FROM fato GROUP BY id_evento
), mapa AS (
 SELECT * FROM escopo WHERE ano=2026 AND na_janela AND concluintes>0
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

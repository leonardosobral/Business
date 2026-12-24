-- Anual 2026 · Conferência por prova · carga física de 17/12 · corte em 16/12
-- 17/12 · Conferência após carga 515 e dedução da execução 502. Fechar contra 503 e 504.
WITH adicionais_pr AS MATERIALIZED (
 SELECT (x->>'manter')::int AS principal, (x->>'reserva')::int AS reserva,
        (x->>'iguais')::int AS n, (x->>'femininas')::int AS mulheres
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=3
 AND x->>'confere'='true' AND x->>'cenario_conclusoes'='6858431'
), valida_pr AS (
 SELECT count(*)=3 AND count(DISTINCT p.principal)=3 AND count(DISTINCT p.reserva)=3
   AND sum(p.n)=973 AND sum(p.mulheres)=547
   AND bool_and((p.principal=43452 AND p.reserva=48389 AND p.n=438)
       OR (p.principal=44174 AND p.reserva=50140 AND p.n=300)
       OR (p.principal=38726 AND p.reserva=50138 AND p.n=235)) AS ok
 FROM adicionais_pr p JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=p.principal
 JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=p.reserva
 WHERE a.na_janela AND b.na_janela AND a.ano=2026 AND b.ano=2026 AND a.ativo AND b.ativo
 AND a.data_final=b.data_final AND a.estado='PR' AND b.estado='PR'
 AND a.concluintes=p.n AND b.concluintes=p.n AND a.feminino=p.mulheres AND b.feminino=p.mulheres
 AND EXISTS (SELECT 1 FROM estudo.fat_perfil_br_2026_20261217_audit audit WHERE audit.snapshot_id='358537186:358537186:' AND audit.status='ready_for_review' AND audit.cutoff=DATE '2026-12-16'
      AND audit.quality->'duplicidades'->>'execucao'='495' AND audit.quality->>'eligible'='6859404')
), calendario_pr AS NOT MATERIALIZED (
 SELECT e.* FROM estudo.edicoes_2025_2026_20261217 e WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=e.id_evento)
), fato_pr AS NOT MATERIALIZED (
 SELECT f.* FROM estudo.fat_perfil_br_2026_20261217 f WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=f.id_evento)
)
, -- Anual 2026. Verificar chaves e tempos antes de montar recortes geográficos e de ritmo.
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

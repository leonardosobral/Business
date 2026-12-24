-- Anual 2026 · Base de comparação 2025 · carga física de 17/12 · corte em 16/12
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
-- Referência brasileira no mesmo corte até 16/12. Só a categoria F entra no comparativo de participação feminina.
SELECT jsonb_build_object('resultados',sum(concluintes),'ultima_data_evento',max(data_final) FILTER(WHERE concluintes>0),
 'recortes',jsonb_build_array(jsonb_build_object('indicador','sexo','categoria','F','total',sum(feminino),
 'denominador',sum(concluintes),'percentual',sum(feminino)*100.0/nullif(sum(concluintes),0)))) AS payload
FROM calendario_pr WHERE ano=2025 AND na_janela

-- Anual 2026 · Porte das provas · carga física de 17/12 · corte em 16/12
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
, -- Anual 2026 em revisão até 16/12. Derivada da célula 368.
-- Porte observado na captura, por evento (todas as distâncias juntas).
-- Não estima capacidade, inscrições vendidas ou captura completa.
periodos AS (SELECT column1 AS ano,column2 AS inicio,column3 AS fim FROM (VALUES(2025,DATE '2025-01-01',DATE '2025-12-16'),(2026,DATE '2026-01-01',DATE '2026-12-16'))t),
eventos AS MATERIALIZED (
 SELECT e.ano,e.id_evento,e.concluintes
 FROM calendario_pr e
 WHERE e.na_janela AND e.ativo IS TRUE AND e.tipo_corrida='rua' AND (e.ranking IS NULL OR e.ranking<>'false')
), por_prova AS MATERIALIZED (
 SELECT ano,id_evento,concluintes AS participacoes FROM eventos WHERE concluintes>0
), ordenadas AS (
 SELECT *,row_number() OVER(PARTITION BY ano ORDER BY participacoes,id_evento) AS posicao,
 row_number() OVER(PARTITION BY ano ORDER BY participacoes DESC,id_evento) AS maior,count(*) OVER(PARTITION BY ano) AS n FROM por_prova
), resumo AS (
 SELECT p.ano,p.inicio,p.fim,(SELECT count(*) FROM eventos e WHERE e.ano=p.ano) AS calendario,count(o.id_evento) AS provas,coalesce(sum(participacoes),0) AS participacoes,
 avg(participacoes)::text AS media,avg(participacoes) FILTER(WHERE posicao IN ((n+1)/2,(n+2)/2))::text AS mediana,
 count(*) FILTER(WHERE maior<=ceil(n*0.1)) AS maiores_provas,
 coalesce(sum(participacoes) FILTER(WHERE maior<=ceil(n*0.1)),0) AS maiores_participacoes,
 (sum(participacoes) FILTER(WHERE maior<=ceil(n*0.1))*100.0/nullif(sum(participacoes),0))::text AS concentracao
 FROM periodos p LEFT JOIN ordenadas o USING(ano) GROUP BY p.ano,p.inicio,p.fim
), limites AS (SELECT column1 AS ordem,column2 AS rotulo,column3 AS inferior,column4 AS superior FROM (VALUES
 (1,'1–99',1,99),(2,'100–499',100,499),(3,'500–999',500,999),(4,'1.000–4.999',1000,4999),(5,'5.000+',5000,NULL))t),
faixas AS (
 SELECT p.ano,l.ordem,l.rotulo,count(o.id_evento) AS provas,coalesce(sum(o.participacoes),0) AS participacoes,
 (count(o.id_evento)*100.0/nullif((SELECT provas FROM resumo r WHERE r.ano=p.ano),0))::text AS percentual_provas,
 (coalesce(sum(o.participacoes),0)*100.0/nullif((SELECT participacoes FROM resumo r WHERE r.ano=p.ano),0))::text AS percentual_participacoes
 FROM periodos p CROSS JOIN limites l LEFT JOIN por_prova o ON o.ano=p.ano AND o.participacoes>=l.inferior AND (l.superior IS NULL OR o.participacoes<=l.superior)
 GROUP BY p.ano,l.ordem,l.rotulo
)
SELECT jsonb_build_object('coletado_em',current_timestamp,
 'regra','Provas ativas BR/rua elegíveis ao ranking (nulo ou diferente de false), pela data final. Uma prova = id_evento; todas as modalidades somadas. Participações com status_final=0, homologado=true e concluinte=true; todas as idades, sem corte 14+, ausentes e faixas amplas continuam explicitamente desconhecidos. São linhas de conclusão registradas, não atletas únicos nem inscrições vendidas; captura parcial pode reduzir o porte observado. Somente provas com ao menos uma conclusão integram média, mediana e faixas. Top 10% usa ceil(0,1*n), ordem por volume decrescente e id_evento para desempate; os empatados no limite não são todos incluídos. Janelas de 01/01 a 16/12 nos dois anos. Alterações na coleta podem afetar a comparação.',
 'edicoes',(SELECT jsonb_object_agg(r.ano,jsonb_build_object('resumo',to_jsonb(r),'faixas',(SELECT jsonb_agg(to_jsonb(faixas)-'ano' ORDER BY ordem) FROM faixas WHERE ano=r.ano))) FROM resumo r)) AS payload

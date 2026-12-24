-- Anual 2026 · Gerações 2025 · carga física de 17/12 · corte em 16/12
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
, -- Versão de 17/12 · somente ativos no Brasil. Cortes por data final de 01/01 a 16/12. Status 0, homologado e concluinte.
-- Edições congeladas de 2025 e resultados operacionais conferidos pelo denominador.
-- Idade em 31/12. Prioridade para nascimento plausível. Quando uma faixa de categoria finita de 14+ cruza duas gerações, a idade central define a geração, com empate pela menor idade.
base AS (
 SELECT coalesce(r.sexo,'N/A') AS sexo,r.idade_range,
 2025-extract(year FROM r.data_nascimento)::integer AS idade_31dez,
 coalesce(r.data_nascimento<=e.data_final AND 2025-extract(year FROM r.data_nascimento)::integer BETWEEN 0 AND 120,false) AS nascimento_plausivel,
 CASE WHEN e.tipo_corrida='rua' AND r.percurso>0 THEN
 CASE WHEN r.percurso<6 THEN 'Até 5 km' WHEN r.percurso<11 THEN '6 a 10 km'
 WHEN r.percurso<30 THEN '11 a 29 km' ELSE '+30 km' END END AS distancia
 FROM public.tb_resultados r JOIN calendario_pr e USING(id_evento)
 WHERE e.ano=2025 AND e.na_janela AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2025-12-17'
 AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE 
), agrupados AS (
 SELECT sexo,idade_range,idade_31dez,nascimento_plausivel,distancia,count(*) AS n FROM base
 GROUP BY sexo,idade_range,idade_31dez,nascimento_plausivel,distancia
), normalizados AS (
 SELECT *,CASE WHEN nascimento_plausivel THEN int4range(idade_31dez,idade_31dez+1,'[)')
 WHEN idade_range IS NOT NULL AND idade_range<>'empty'::int4range
 AND lower(idade_range)>=0 AND lower(idade_range)<=120 AND (upper(idade_range) IS NULL OR upper(idade_range)<=121) THEN idade_range END AS faixa,
 CASE WHEN nascimento_plausivel THEN 'Nascimento plausível'
 WHEN idade_range IS NULL THEN 'Sem idade informada'
 WHEN idade_range<>'empty'::int4range AND lower(idade_range)>=0
 AND lower(idade_range)<=120 AND (upper(idade_range) IS NULL OR upper(idade_range)<=121) THEN 'Faixa da categoria'
 ELSE 'Dado inválido' END AS origem
 FROM agrupados
), faixas_idade AS (
 SELECT column1 AS ordem,column2 AS categoria,column3 AS faixa FROM (VALUES
 (0,'Menos de 14',int4range(0,14,'[)')),
 (1,'14–19',int4range(14,20,'[)')),(2,'20–24',int4range(20,25,'[)')),
 (3,'25–29',int4range(25,30,'[)')),(4,'30–34',int4range(30,35,'[)')),
 (5,'35–39',int4range(35,40,'[)')),(6,'40–44',int4range(40,45,'[)')),
 (7,'45–49',int4range(45,50,'[)')),(8,'50–54',int4range(50,55,'[)')),
 (9,'55–59',int4range(55,60,'[)')),(10,'60–64',int4range(60,65,'[)')),
 (11,'65–69',int4range(65,70,'[)')),(12,'70+',int4range(70,NULL,'[)'))) t
), faixas_geracao AS (
 SELECT column1 AS ordem,column2 AS categoria,column3 AS faixa FROM (VALUES
 (0,'Menos de 14',int4range(0,14,'[)')),
 (1,'Alfa',int4range(14,2025-2010+1,'[)')),
 (2,'Geração Z',int4range(2025-2010+1,2025-1997+1,'[)')),
 (3,'Millennials',int4range(2025-1997+1,2025-1981+1,'[)')),
 (4,'Geração X',int4range(2025-1981+1,2025-1965+1,'[)')),
 (5,'Boomers',int4range(2025-1965+1,2025-1946+1,'[)')),
 (6,'Anteriores a 1946',int4range(2025-1946+1,NULL,'[)'))) t
), classificados AS (
 SELECT n.*,
 coalesce((SELECT f.categoria FROM faixas_idade f WHERE n.faixa<@f.faixa),
 CASE WHEN origem='Sem idade informada' THEN 'Sem idade informada' ELSE 'Idade indeterminada' END) AS idade,
 coalesce((SELECT f.categoria FROM faixas_geracao f WHERE n.faixa<@f.faixa),
 CASE WHEN lower(n.faixa)>=14 AND upper(n.faixa) IS NOT NULL AND (SELECT count(*) FROM faixas_geracao f WHERE n.faixa && f.faixa)<=2 THEN (SELECT f.categoria FROM faixas_geracao f WHERE f.faixa @> floor((lower(n.faixa)+upper(n.faixa)-1)/2.0)::integer) END,
 CASE WHEN origem='Sem idade informada' THEN 'Sem idade informada' ELSE 'Geração indeterminada' END) AS geracao
 FROM normalizados n
),
sexos AS (SELECT 'geral' AS sexo UNION ALL SELECT 'F' UNION ALL SELECT 'M'),
idades AS (SELECT ordem,categoria FROM faixas_idade UNION ALL SELECT 13,'Idade indeterminada' UNION ALL SELECT 14,'Sem idade informada'),
geracoes AS (SELECT ordem,categoria FROM faixas_geracao UNION ALL SELECT 7,'Geração indeterminada' UNION ALL SELECT 8,'Sem idade informada'),
origens AS (SELECT 1 AS ordem,'Nascimento plausível' AS categoria UNION ALL SELECT 2,'Faixa da categoria' UNION ALL SELECT 3,'Sem idade informada' UNION ALL SELECT 4,'Dado inválido'),
distancias AS (SELECT 1 AS ordem,'Até 5 km' AS categoria UNION ALL SELECT 2,'6 a 10 km' UNION ALL SELECT 3,'11 a 29 km' UNION ALL SELECT 4,'+30 km'),
totais AS (SELECT s.sexo,sum(c.n) AS total FROM sexos s JOIN classificados c ON s.sexo='geral' OR s.sexo=c.sexo GROUP BY s.sexo),
idade_por_sexo AS (SELECT s.sexo,f.ordem,f.categoria,coalesce(sum(c.n),0) AS total FROM sexos s CROSS JOIN idades f LEFT JOIN classificados c ON c.idade=f.categoria AND (s.sexo='geral' OR s.sexo=c.sexo) GROUP BY s.sexo,f.ordem,f.categoria),
geracao_por_sexo AS (SELECT s.sexo,f.ordem,f.categoria,coalesce(sum(c.n),0) AS total FROM sexos s CROSS JOIN geracoes f LEFT JOIN classificados c ON c.geracao=f.categoria AND (s.sexo='geral' OR s.sexo=c.sexo) GROUP BY s.sexo,f.ordem,f.categoria),
origem_por_sexo AS (SELECT s.sexo,f.ordem,f.categoria,coalesce(sum(c.n),0) AS total FROM sexos s CROSS JOIN origens f LEFT JOIN classificados c ON c.origem=f.categoria AND (s.sexo='geral' OR s.sexo=c.sexo) GROUP BY s.sexo,f.ordem,f.categoria),
criterios AS (SELECT 'Nascimento individual' AS categoria UNION ALL SELECT 'Faixa contida numa geração' UNION ALL SELECT 'Faixa atribuída por proximidade' UNION ALL SELECT 'Indeterminada ou ausente'),
com_criterio AS (SELECT c.*,CASE WHEN nascimento_plausivel THEN 'Nascimento individual' WHEN EXISTS(SELECT 1 FROM faixas_geracao f WHERE c.faixa<@f.faixa) THEN 'Faixa contida numa geração' WHEN geracao NOT IN('Sem idade informada','Geração indeterminada','Menos de 14') THEN 'Faixa atribuída por proximidade' ELSE 'Indeterminada ou ausente' END AS criterio FROM classificados c),
criterio_por_sexo AS (SELECT s.sexo,f.categoria,coalesce(sum(c.n),0) AS total FROM sexos s CROSS JOIN criterios f LEFT JOIN com_criterio c ON c.criterio=f.categoria AND(s.sexo='geral' OR s.sexo=c.sexo) GROUP BY s.sexo,f.categoria),
cruzamento AS (SELECT g.ordem AS ordem_geracao,g.categoria AS geracao,d.ordem AS ordem_distancia,d.categoria AS distancia,coalesce(sum(c.n),0) AS total FROM geracoes g CROSS JOIN distancias d LEFT JOIN classificados c ON c.geracao=g.categoria AND c.distancia=d.categoria GROUP BY g.ordem,g.categoria,d.ordem,d.categoria),
medidas AS (
 SELECT 'idade' AS bloco,i.sexo,i.ordem,i.categoria,NULL::text AS distancia,i.total,t.total AS denominador FROM idade_por_sexo i JOIN totais t USING(sexo)
 UNION ALL SELECT 'geracao',g.sexo,g.ordem,g.categoria,NULL,g.total,t.total FROM geracao_por_sexo g JOIN totais t USING(sexo)
 UNION ALL SELECT 'criterio',g.sexo,0,g.categoria,NULL,g.total,t.total FROM criterio_por_sexo g JOIN totais t USING(sexo)
 UNION ALL SELECT 'origem',g.sexo,g.ordem,g.categoria,NULL,g.total,t.total FROM origem_por_sexo g JOIN totais t USING(sexo)
 UNION ALL SELECT 'geracao_na_distancia','geral',ordem_geracao,geracao,distancia,total,sum(total) OVER(PARTITION BY distancia) FROM cruzamento
 UNION ALL SELECT 'distancia_na_geracao','geral',ordem_distancia,geracao,distancia,total,sum(total) OVER(PARTITION BY geracao) FROM cruzamento
)
SELECT 2025 AS ano,*,total*100.0/nullif(denominador,0) AS percentual,current_timestamp AS coletado_em FROM medidas ORDER BY bloco,sexo,categoria,ordem

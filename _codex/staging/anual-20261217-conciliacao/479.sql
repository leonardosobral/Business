-- Conciliação 17/12 · Idades em décadas · derivada da célula 479, revisão 3.
-- Corte em 16/12. Calendário 505/506 e deduções 495 + 502. Complementos operacionais observados na execução.
WITH exclusoes17 AS MATERIALIZED (
 SELECT (v->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') v
 WHERE c.version=r.cell_version AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND NOT c.archived AND r.status='ok'
 AND ((r.id=495 AND c.id=511 AND v->>'decisao'='contar_uma_vez') OR (r.id=502 AND c.id=519 AND v->>'confere'='true'))
), sem_idade AS MATERIALIZED (
 SELECT (x->>'id_evento')::int AS id_evento,(x->>'conclusoes')::int AS qtd
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') l CROSS JOIN jsonb_array_elements(l->'itens') x
 WHERE r.id=496 AND r.cell_id=512 AND r.cell_version=c.version AND r.sql_text=c.content
   AND r.frozen AND NOT r.truncated AND NOT c.archived AND l->>'situacao' LIKE 'Idade desconhecida%'
), faixas AS MATERIALIZED (
 SELECT a.id_resultado,b.idade_range FROM public.tb_resultados a JOIN public.tb_resultados b
 ON a.num_peito=b.num_peito AND a.percurso=b.percurso AND a.tempo_total=b.tempo_total AND a.sexo=b.sexo
 AND upper(trim(a.nome))=upper(trim(b.nome))
 WHERE a.id_evento=49526 AND b.id_evento=59171 AND a.percurso=5 AND a.idade_range IS NULL
 AND a.homologado AND b.homologado AND a.concluinte AND b.concluinte AND a.status_final=0 AND b.status_final=0
), fato_pr AS NOT MATERIALIZED (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,r.pcd,r.homologado AS resultado_homologado,
 r.modalidade,r.data_nascimento,e.data_final AS data_evento, CASE WHEN s.id_evento IS NOT NULL AND r.data_nascimento IS NULL AND r.nome_categoria=r.sexo||'0015'
       THEN NULL::int4range ELSE coalesce(a.idade_range,r.idade_range) END AS idade_range
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 LEFT JOIN sem_idade s ON s.id_evento=e.id_evento LEFT JOIN faixas a ON a.id_resultado=r.id_resultado
 WHERE r.status_final=0 AND r.concluinte IS TRUE AND r.homologado IS TRUE
 AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo IS TRUE AND e.pais='BR'
 AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23
 AND NOT EXISTS (SELECT 1 FROM exclusoes17 d WHERE d.reserva=e.id_evento)
 AND (SELECT count(*) FROM sem_idade)=5 AND (SELECT sum(qtd) FROM sem_idade)=2108
 AND (SELECT count(*)=221 AND count(distinct id_resultado)=221 FROM faixas)
),
-- Brasil que Corre Provas · capítulo de idades do rascunho anual. Corte da carga em 16/12.
-- A fato já exige BR, status 0, homologado e concluinte. Um ID de resultado, uma participação.
-- Datas de nascimento vêm do cadastro operacional pelo ID do resultado no momento da execução.
-- Em 31/12 a idade é a diferença dos anos. Sem nascimento plausível, exigimos inclusão integral.
-- A leitura anterior separava até 13 e 14 a 19 e usava 5 anos de 20 a 69. A nova reúne até 19,
-- depois décadas até 69. Ambas fecham em 70+. Não redistribuir faixas ou inventar anos de nascimento.
-- Cada percentual considera a população completa do recorte, incluindo lacunas.
bruto AS (
 SELECT f.sexo,f.idade_range AS faixa,
   CASE WHEN f.data_nascimento<=f.data_evento AND 2026-extract(year FROM f.data_nascimento) BETWEEN 0 AND 120
        THEN 2026-extract(year FROM f.data_nascimento)::integer END AS idade,
   count(*) AS n
 FROM fato_pr f
 WHERE f.data_evento BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 GROUP BY 1,2,3
), normal AS (
 SELECT *, CASE WHEN idade IS NOT NULL THEN int4range(idade,idade+1,'[)')
     WHEN NOT isempty(faixa) AND lower(faixa) BETWEEN 0 AND 120 AND (upper(faixa) IS NULL OR upper(faixa)<=121) THEN faixa END AS intervalo
 FROM bruto
), decadas(ordem,rotulo,limite) AS (
 VALUES (1,'Até 19',int4range(0,20)), (2,'20–29',int4range(20,30)), (3,'30–39',int4range(30,40)),
 (4,'40–49',int4range(40,50)), (5,'50–59',int4range(50,60)), (6,'60–69',int4range(60,70)), (7,'70+',int4range(70,NULL))
), classificados AS MATERIALIZED (
 SELECT n.sexo,n.n,d.rotulo,
   CASE WHEN n.idade IS NOT NULL THEN 'Nascimento plausível'
        WHEN d.ordem IS NOT NULL THEN 'Faixa da categoria'
        WHEN n.faixa IS NULL THEN 'Sem idade informada'
        WHEN n.intervalo IS NULL THEN 'Faixa inválida' ELSE 'Faixa ampla' END AS origem,
   CASE WHEN d.ordem=7 THEN true WHEN d.ordem=1 THEN upper(n.intervalo)<=14 OR lower(n.intervalo)>=14
        WHEN d.ordem IS NOT NULL THEN lower(n.intervalo)/5=(upper(n.intervalo)-1)/5 ELSE false END AS cinco
 FROM normal n LEFT JOIN decadas d ON n.intervalo <@ d.limite
), indices AS (
 SELECT 'idades_' AS eixo, ordem,rotulo FROM decadas
 UNION ALL SELECT 'qualidade_idades_',1,'Nascimento plausível'
 UNION ALL SELECT 'qualidade_idades_',2,'Faixa da categoria'
 UNION ALL SELECT 'qualidade_idades_',3,'Faixa ampla'
 UNION ALL SELECT 'qualidade_idades_',4,'Sem idade informada'
 UNION ALL SELECT 'qualidade_idades_',5,'Faixa inválida'
 UNION ALL SELECT 'cobertura_idades_',1,'Faixas de 5 anos'
 UNION ALL SELECT 'cobertura_idades_',2,'Faixas de 10 anos'
), sexos(genero) AS (VALUES ('geral'),('F'),('M')), apuracao AS (
 SELECT i.eixo||s.genero AS serie,i.ordem,i.rotulo,
   coalesce(sum(c.n) FILTER(WHERE CASE i.eixo
      WHEN 'idades_' THEN c.rotulo=i.rotulo WHEN 'qualidade_idades_' THEN c.origem=i.rotulo
      ELSE CASE WHEN i.ordem=1 THEN c.cinco ELSE c.rotulo IS NOT NULL END END),0)::bigint AS contagem,
   sum(c.n)::bigint AS denominador
 FROM indices i CROSS JOIN sexos s
 JOIN classificados c ON s.genero='geral' OR s.genero=c.sexo
 GROUP BY 1,2,3
)
SELECT serie,ordem,rotulo,contagem,denominador,round(100.0*contagem/nullif(denominador,0),4) AS percentual,DATE '2026-12-16' AS corte
FROM apuracao ORDER BY serie,ordem

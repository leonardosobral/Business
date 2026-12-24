-- Brasil que Corre Provas · capítulo de idades do rascunho anual. Corte da carga em 16/12.
-- A fato já exige BR, status 0, homologado e concluinte. Um ID de resultado, uma participação.
-- Datas de nascimento vêm do cadastro operacional pelo ID do resultado no momento da execução.
-- Em 31/12 a idade é a diferença dos anos. Sem nascimento plausível, exigimos inclusão integral.
-- A leitura anterior separava até 13 e 14 a 19 e usava 5 anos de 20 a 69. A nova reúne até 19,
-- depois décadas até 69. Ambas fecham em 70+. Não redistribuir faixas ou inventar anos de nascimento.
-- Cada percentual considera a população completa do recorte, incluindo lacunas.
WITH bruto AS (
 SELECT f.sexo,f.idade_range AS faixa,
   CASE WHEN r.data_nascimento<=f.data_evento AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2026-extract(year FROM r.data_nascimento)::integer END AS idade,
   count(*) AS n
 FROM estudo.fat_perfil_br_2026_20261216_r2 f LEFT JOIN public.tb_resultados r USING(id_resultado)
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

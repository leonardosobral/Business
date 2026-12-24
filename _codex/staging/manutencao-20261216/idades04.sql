-- Brasil que Corre Provas · capítulo de idades do rascunho anual. Corte da carga em 16/12.
-- Origem operacional na execução. Requer ativo, BR, status 0, homologado e concluinte.
-- Idade em 31/12 ou categoria inteiramente contida na década. Não redistribuir intervalos.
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
), bruto AS (
 SELECT r.sexo,r.idade_range AS faixa,
   CASE WHEN r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2026-extract(year FROM r.data_nascimento)::integer END AS idade,
   count(*) AS n
 FROM escopo e JOIN public.tb_resultados r ON r.id_evento=e.id_evento
 WHERE e.ano=2026 AND e.na_janela AND r.status_final=0 AND r.concluinte AND r.homologado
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

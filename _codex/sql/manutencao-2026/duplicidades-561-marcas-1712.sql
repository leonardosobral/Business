-- Confronto de classificações por par · triagem 609 · 17/12/2026
-- Somente contagens agregadas. Cada chave pode ser usada no máximo uma vez em cada par.
-- Identidade estrita por nome, sexo, número de peito, percurso e tempo líquido positivo.
-- Mesmo resultado parcial não prova equivalência de duas listas completas. Conferir check-in e recusa.
WITH elenco AS MATERIALIZED (
 SELECT (z->>'id_a')::int AS a,(z->>'id_b')::int AS b,(z->>'dia')::date AS dia
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') x CROSS JOIN jsonb_array_elements(x->'itens') z
 WHERE n.id=609 AND n.cell_id=560 AND c.version=1 AND n.cell_version=c.version AND n.frozen AND NOT n.truncated
 AND NOT c.archived AND n.sql_text=trim(c.content) AND n.status='ok' AND n.row_count=15 AND left(x->>'prioridade',1) IN ('0','1','2','3','4','7')
), ids AS MATERIALIZED (SELECT a AS id FROM elenco UNION SELECT b FROM elenco),
dados AS MATERIALIZED (
 SELECT r.id_evento AS id,r.id_resultado,r.num_peito,r.percurso,upper(trim(r.nome)) AS nome,r.sexo,r.tempo_total AS tempo,
 r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AS concluinte
 FROM ids i JOIN public.tb_resultados r ON r.id_evento=i.id
), totais AS (
 SELECT i.id,count(r.id_resultado) AS linhas,count(*) FILTER(WHERE r.concluinte) AS fim,
 count(*) FILTER(WHERE r.concluinte AND r.tempo>TIME '00:00:00') AS validos
 FROM ids i LEFT JOIN dados r ON r.id=i.id GROUP BY i.id
), marcas AS MATERIALIZED (
 SELECT id,num_peito,percurso,nome,sexo,tempo,count(*) AS qtd FROM dados
 WHERE concluinte AND tempo>TIME '00:00:00' AND nullif(trim(num_peito::text),'') IS NOT NULL AND nullif(nome,'') IS NOT NULL
 GROUP BY 1,2,3,4,5,6
), iguais AS (
 SELECT p.a,p.b,sum(least(a.qtd,b.qtd))::int AS n
 FROM elenco p JOIN marcas a ON p.a=a.id JOIN marcas b ON p.b=b.id
 AND a.num_peito=b.num_peito AND a.percurso=b.percurso AND a.nome=b.nome AND a.sexo=b.sexo AND a.tempo=b.tempo GROUP BY p.a,p.b
), recusas AS (
 SELECT d.id,count(*) AS n FROM dados d JOIN public.tb_resultados_desvincular v USING(id_resultado) GROUP BY d.id
), checks AS (
 SELECT c.id_evento AS id,count(*) AS n FROM public.tb_evento_corridas_checkin c JOIN ids i ON i.id=c.id_evento GROUP BY c.id_evento
), grupo AS (
 SELECT p.dia,p.a,p.b,a.fim AS concluintes_a,b.fim AS concluintes_b,a.validos AS positivos_a,b.validos AS positivos_b,
 coalesce(i.n,0) AS iguais,coalesce(c.n,0) AS checkins_a,coalesce(d.n,0) AS checkins_b,coalesce(ra.n,0)+coalesce(rb.n,0) AS recusas,
 CASE WHEN a.linhas=0 OR b.linhas=0 THEN 'Cadastro'
 WHEN least(a.validos,b.validos)=0 THEN 'Sem tempos para comparar'
 WHEN i.n=a.validos AND i.n=b.validos THEN 'Positivos idênticos'
 WHEN i.n=least(a.validos,b.validos) THEN 'Uma lista contida na outra'
 WHEN i.n>0 THEN 'Coincidência parcial' ELSE 'Sem coincidência estrita' END AS diagnostico
 FROM elenco p JOIN totais a ON a.id=p.a JOIN totais b ON b.id=p.b LEFT JOIN iguais i ON i.a=p.a AND i.b=p.b
 LEFT JOIN checks c ON c.id=p.a LEFT JOIN checks d ON d.id=p.b LEFT JOIN recusas ra ON ra.id=p.a LEFT JOIN recusas rb ON rb.id=p.b
)
SELECT * FROM grupo ORDER BY iguais DESC,dia DESC,a,b

-- Revisão aprofundada · pares com 100 ou mais coincidências no levantamento de 17/12
-- Uma chave estrita liga apenas uma chegada de cada lado. As divergências de idade e PCD também exigem revisão.
WITH p(a,b) AS (VALUES (37822,41926),
(48761,59022),
(42669,45257),
(42016,42743),
(59929,59930),
(37693,43077),
(43694,47337),
(38276,38910),
(38242,41240),
(45048,48026),
(38855,59635),
(39435,46747),
(38194,44593),
(41711,48358),
(42335,52233),
(42369,49545)), r AS MATERIALIZED (
 SELECT t.id_evento AS id,t.id_resultado,t.num_peito,t.sexo,t.percurso,upper(trim(t.nome)) AS nome,t.tempo_total,t.idade_range,t.data_nascimento,t.pcd,t.nome_categoria,nullif(t.id_usuario,0) AS conta
 FROM public.tb_resultados t WHERE t.id_evento IN (37822,41926,48761,59022,42669,45257,42016,42743,59929,59930,37693,43077,43694,47337,38276,38910,38242,41240,45048,48026,38855,59635,39435,46747,38194,44593,41711,48358,42335,52233,42369,49545) AND t.tempo_total>TIME '00:00:00' AND t.homologado AND t.concluinte AND t.status_final=0
), nomes AS MATERIALIZED (
 SELECT r.*,p.a,p.b FROM r JOIN p ON r.id=p.a
 UNION ALL SELECT r.*,p.a,p.b FROM r JOIN p ON r.id=p.b
), pares AS MATERIALIZED (
 SELECT a,b, count(distinct coalesce(idade_range::text,'?'))>1 faixa,count(distinct coalesce(pcd::text,'?'))>1 pcd,
 count(distinct coalesce(data_nascimento::text,'?'))>1 nasc,count(distinct coalesce(nome_categoria,'?'))>1 cat,
 count(distinct coalesce(conta,0))>1 contas,count(distinct conta)>1 conflito
 FROM nomes WHERE nome<>'' AND num_peito IS NOT NULL AND sexo IS NOT NULL AND percurso IS NOT NULL
 GROUP BY a,b,nome,num_peito,sexo,percurso,tempo_total HAVING count(*)=2 AND count(distinct id)=2
), comuns AS (
 SELECT a,b,count(*) n,count(*) filter(where faixa) faixa,count(*) filter(where pcd) pcd,count(*) filter(where nasc) nascimento,
 count(*) filter(where cat) categoria,count(*) filter(where contas) contas_diferentes,count(*) filter(where conflito) conflito FROM pares GROUP BY a,b
), todos AS (
 SELECT id,count(*) AS n,count(*) FILTER(WHERE data_nascimento IS NOT NULL) nascidos,count(*) FILTER(WHERE idade_range IS NOT NULL) faixas FROM r GROUP BY id
)
SELECT c.*,a.n AS total_a,b.n AS total_b,a.nascidos AS nascidos_a,b.nascidos AS nascidos_b,a.faixas AS faixas_a,b.faixas AS faixas_b,
 ea.nome_evento AS nome_a,eb.nome_evento AS nome_b,ea.data_final AS dia,ea.cidade AS cidade_a,eb.cidade AS cidade_b,ea.estado AS uf,
 ea.data_processamento::date processado_a,eb.data_processamento::date processado_b,
 ea.id_localidade=eb.id_localidade AND ea.data_final=eb.data_final AND ea.estado=eb.estado AS local_e_dia,
 nullif(trim(ea.url_resultado),'')=nullif(trim(eb.url_resultado),'') AS mesma_fonte
FROM comuns c JOIN todos a ON c.a=a.id JOIN todos b ON c.b=b.id
 JOIN public.tb_evento_corridas ea ON ea.id_evento=c.a JOIN public.tb_evento_corridas eb ON eb.id_evento=c.b
ORDER BY c.n DESC,c.a,c.b

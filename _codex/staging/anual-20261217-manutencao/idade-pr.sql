-- 17/12 · Perfil por idade com as três cópias do Paraná descontadas · validação 502
-- 17/12 · Controle independente da idade no estudo antes de congelar a nova fato.
-- Mesmo corte da célula 479. Manter os resultados sem nascimento e sem faixa no denominador.
-- A 511 define as cópias. A 512 documenta os cinco casos em que o código não comprova idade.
-- A classificação complementar de Araraquara só vale para a chegada equivalente de 5 km.
WITH mapa AS MATERIALIZED (
 SELECT (x->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=495 AND r.cell_id=511 AND r.cell_version=c.version AND r.sql_text=c.content
   AND r.frozen AND NOT r.truncated AND NOT c.archived AND x->>'decisao'='contar_uma_vez'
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
)
, confirmacao_pr AS MATERIALIZED (
-- 17/12 · Conferência das cópias do Paraná · adicional à carga 515, após o controle 497
-- Referências 495, 497 e 499. Executar após rever a origem. A carga 515 não aplica este desconto.
-- Uma linha por prova. Os totais do período se repetem e não devem ser somados.
-- Se uma das provas mudar, deixar os totais do cenário em branco até nova decisão.
WITH bases AS MATERIALIZED (
 SELECT r.id,r.result FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 WHERE ((c.id=511 AND r.id=495) OR (c.id=513 AND r.id=497) OR (c.id=516 AND r.id=499))
 AND r.frozen AND r.status='ok' AND NOT r.truncated AND c.version=r.cell_version
 AND NOT c.archived AND r.sql_text=trim(c.content)
), decisoes AS (
 SELECT (x->>'principal')::int AS a,(x->>'reserva')::int AS b FROM bases CROSS JOIN jsonb_array_elements(result->'rows') x
 WHERE id=495 AND x->>'decisao'='contar_uma_vez'
), referencia AS (
 SELECT sum((x->>'participacoes')::int) AS total,sum((x->>'femininas')::int) AS femininas,
 sum((x->>'cadastradas')::int) AS cadastro,sum((x->>'coletadas')::int) AS coleta,
 sum((x->>'com_conclusoes')::int) AS com_conclusoes
 FROM bases CROSS JOIN jsonb_array_elements(result->'rows') x
 WHERE id=497 AND x->>'ano'='2026' AND x->>'corte'='2026-12-16' HAVING count(*)=12
), pares AS MATERIALIZED (
 SELECT (x->>'ea')::int AS a,(x->>'eb')::int AS b,(x->>'iguais')::int AS previsto,
 (x->>'invertidos_b')::int AS erros, (x->>'data_final')::date AS data, x->>'prova_a' AS prova
 FROM bases CROSS JOIN jsonb_array_elements(result->'rows') x
 WHERE id=499 AND x->>'estado'='PR' AND (
   (x->>'ea'='43452' AND x->>'eb'='48389') OR (x->>'ea'='44174' AND x->>'eb'='50140')
   OR (x->>'ea'='38726' AND x->>'eb'='50138'))
), selecionadas AS (SELECT a AS id_evento FROM pares UNION SELECT b FROM pares),
itens AS MATERIALIZED (
 SELECT r.id_evento,r.id_resultado,r.num_peito,r.percurso,upper(trim(r.nome)) AS pessoa,r.sexo,
        r.pcd,r.data_nascimento,r.idade_range,r.id_usuario,r.tempo_total,r.tempo_bruto,e.data_final,
        substring(lower(e.url_resultado) FROM '([^/?#]+[.]clax)([?#].*)?$') AS arquivo,lower(split_part(e.url_resultado,'/',3)) AS dominio
 FROM selecionadas JOIN public.tb_evento_corridas e USING(id_evento) JOIN public.tb_resultados r USING(id_evento)
 WHERE e.ativo AND e.pais='BR' AND e.estado='PR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 AND r.homologado AND r.status_final=0 AND r.concluinte
), volumes AS (SELECT id_evento,count(*) AS n FROM itens GROUP BY 1),
confronto AS (
 SELECT p.a,p.b,count(*) AS iguais,count(DISTINCT a.id_resultado) AS na,count(DISTINCT b.id_resultado) AS nb,
 count(*) FILTER(WHERE b.tempo_bruto<b.tempo_total) AS erros,count(*) FILTER(WHERE a.sexo='F') AS femininas
 FROM pares p JOIN itens a ON a.id_evento=p.a JOIN itens b ON b.id_evento=p.b AND a.data_final=p.data AND b.data_final=p.data
   AND a.arquivo=b.arquivo AND a.dominio=b.dominio AND a.dominio='feraesportes.com.br'
   AND a.pessoa=b.pessoa AND a.pessoa<>'' AND a.num_peito=b.num_peito AND a.num_peito>0
   AND a.sexo=b.sexo AND a.percurso=b.percurso AND a.percurso>0
   AND a.tempo_total=b.tempo_bruto AND a.tempo_total>time '00:00:00' AND a.tempo_total<=a.tempo_bruto
   AND a.pcd IS NOT DISTINCT FROM b.pcd AND a.idade_range IS NOT DISTINCT FROM b.idade_range
   AND a.data_nascimento IS NOT DISTINCT FROM b.data_nascimento AND (b.id_usuario IS NULL OR a.id_usuario=b.id_usuario)
 GROUP BY 1,2
), avaliacao AS (
 SELECT p.a AS manter,p.b AS reserva,p.prova,p.previsto,c.iguais,c.femininas,c.erros,
  coalesce(c.iguais=p.previsto AND c.erros=p.erros AND c.na=p.previsto AND c.nb=p.previsto
   AND va.n=p.previsto AND vb.n=p.previsto AND (SELECT count(*) FROM decisoes)=20
   AND NOT EXISTS (SELECT 1 FROM decisoes d WHERE p.a IN(d.a,d.b) OR p.b IN(d.a,d.b))
   AND NOT EXISTS (SELECT 1 FROM itens i JOIN public.tb_resultados_vinculo v USING(id_resultado) WHERE i.id_evento=p.b),false) AS confere
 FROM pares p LEFT JOIN confronto c USING(a,b)
 LEFT JOIN volumes va ON va.id_evento=p.a LEFT JOIN volumes vb ON vb.id_evento=p.b
), impacto AS (
 SELECT count(*) AS provas,sum(iguais) AS desconto,sum(femininas) AS desconto_f
 FROM avaliacao HAVING count(*)=3 AND bool_and(confere) AND sum(iguais)=973
)
SELECT a.*,r.total AS referencia_497,r.total-i.desconto AS cenario_conclusoes,r.femininas-i.desconto_f AS cenario_femininas,
 r.cadastro-i.provas AS cenario_cadastradas,r.coleta-i.provas AS cenario_coletadas,r.com_conclusoes-i.provas AS cenario_com_conclusoes
FROM avaliacao a CROSS JOIN referencia r LEFT JOIN impacto i ON true ORDER BY a.previsto DESC
), previsto_pr AS (
 SELECT x FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=r.cell_version AND c.version=1
 AND r.sql_text=trim(c.content) AND NOT c.archived AND r.status='ok' AND r.frozen AND NOT r.truncated
), ignorar_pr AS (
 SELECT a.reserva FROM confirmacao_pr a JOIN previsto_pr p ON p.x=to_jsonb(a)
 WHERE a.confere AND a.cenario_conclusoes=6858431
)
, bruto AS (
 SELECT r.sexo, CASE WHEN s.id_evento IS NOT NULL AND r.data_nascimento IS NULL AND r.nome_categoria=r.sexo||'0015'
         THEN NULL::int4range ELSE coalesce(a.idade_range,r.idade_range) END AS faixa,
   CASE WHEN r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2026-extract(year FROM r.data_nascimento)::integer END AS idade,
   count(*) AS n
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 LEFT JOIN sem_idade s ON s.id_evento=e.id_evento LEFT JOIN faixas a ON a.id_resultado=r.id_resultado
 WHERE e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo AND e.pais='BR'
 AND r.status_final=0 AND r.homologado AND r.concluinte AND NOT EXISTS(SELECT 1 FROM mapa m WHERE m.reserva=e.id_evento)
 AND (SELECT count(DISTINCT reserva) FROM ignorar_pr)=3 AND NOT EXISTS (SELECT 1 FROM ignorar_pr i WHERE i.reserva=e.id_evento)
 AND (SELECT count(*) FROM mapa)=20 AND (SELECT count(*) FROM sem_idade)=5 AND (SELECT sum(qtd) FROM sem_idade)=2108
 AND (SELECT count(*)=221 AND count(distinct id_resultado)=221 FROM faixas)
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

-- 18/12/2026 · i05 · Revalidar 234 faixas antes vazias em 13 provas, inclusive após futuras importações
-- NULL conserva a ausência de categoria etária. A data de nascimento, quando plausível, continua com prioridade.
-- 43967 usa o regulamento de Campo Grande. As outras idades explícitas são categorias de um ano.
-- Fontes, evidências e ressalvas na célula 478. Uma mudança de quantidade exige conferir a edição e as classificações.
WITH metas(id_evento,cat,n,faixa) AS (VALUES
(39801,'M0000',18,NULL::int4range),
(40885,'5M0000',2,NULL::int4range),
(40914,'M-1-1',4,NULL::int4range),
(42954,'F-1-1',4,NULL::int4range),
(43223,'F-1-1',1,NULL::int4range),
(43967,'30 A 30 ANOS MAS',41,'[30,40)'::int4range),
(44195,'F-1-1',13,NULL::int4range),
(44195,'M-1-1',16,NULL::int4range),
(44195,'X-1-1',20,NULL::int4range),
(44195,'XX-1-1',7,NULL::int4range),
(45011,'F5050',1,'[50,51)'::int4range),
(45582,'F1010',5,'[10,11)'::int4range),
(45582,'F1111',6,'[11,12)'::int4range),
(45582,'F1212',2,'[12,13)'::int4range),
(45582,'F1313',1,'[13,14)'::int4range),
(45582,'M1010',12,'[10,11)'::int4range),
(45582,'M1111',7,'[11,12)'::int4range),
(45582,'M1212',1,'[12,13)'::int4range),
(45582,'M1313',2,'[13,14)'::int4range),
(46744,'10F0000',3,NULL::int4range),
(46744,'10M0000',9,NULL::int4range),
(46744,'5F0000',7,NULL::int4range),
(46744,'5M0000',43,NULL::int4range),
(50321,'M1818',3,'[18,19)'::int4range),
(59129,'F-1-1',5,NULL::int4range),
(59146,'M-83-83',1,'[83,84)'::int4range)), t AS (SELECT g.id_evento,g.cat,g.faixa::text AS indicada,g.n, count(r.id_resultado) n_atual,
 count(*) FILTER(WHERE r.id_resultado IS NOT NULL AND isempty(r.idade_range)) AS vazias,
 count(*) FILTER(WHERE r.id_resultado IS NOT NULL AND r.idade_range IS NOT DISTINCT FROM g.faixa) AS conferem,
 count(*) FILTER(WHERE r.data_nascimento<=e.data_final AND 2026-extract(year from r.data_nascimento) between 0 and 120) nasc
 FROM metas g JOIN public.tb_evento_corridas e ON e.id_evento=g.id_evento AND e.pais='BR' AND e.ativo AND e.data_final between date '2026-01-01' and date '2026-12-16'
 LEFT JOIN public.tb_resultados r ON r.id_evento=g.id_evento AND r.nome_categoria=g.cat AND r.homologado AND r.concluinte AND r.status_final=0
 GROUP BY g.id_evento,g.cat,g.faixa,g.n)
 SELECT id_evento,cat AS categoria,indicada AS faixa_esperada,n AS esperadas,n_atual,vazias,conferem,nasc AS com_nascimento,
 n=n_atual AND n=conferem AND vazias=0 AS confere FROM t ORDER BY 1,2

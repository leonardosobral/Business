-- 18/12/2026 · Foz do Iguaçu · Reconciliação da ficha 48640 com a classificação do Sesc-PR
-- https://www.sescpr.com.br/maratona/resultados-2026/
-- Antes = ficha do portal na execução 762. As duplas representam equipes. Para contar pessoas nos 42 km usar somente a linha individual.
-- A coluna de desempenho aplica às marcas individuais dos 42 km os filtros de categoria especial da célula 490.
-- Os vínculos mostram a situação atual. Novos resgates e recusas depois da conferência podem mudar essas colunas.
WITH referencia (km,dupla,antes,sesc,duplicadas,f,m,mistas,especiais,minimo,maximo) AS (VALUES
 (5,false,803,812,8,531,273,0,8,'00:17:54','01:16:16'),
 (10,false,0,957,0,617,340,0,4,'00:34:58','04:39:36'),
 (42,false,163,326,1,80,245,0,13,'02:26:45','07:06:10'),
 (42,true,105,211,0,51,88,72,3,'02:31:16','07:00:53')
), base AS MATERIALIZED (
 SELECT r.id_resultado,r.percurso AS km,coalesce(r.modalidade,'') ~* '(REVEZ|DUPLA|QUARTETO|OCTETO|EQUIPE)' AS dupla,
        r.num_peito,r.sexo,r.tempo_total,r.tempo_bruto,r.id_usuario,r.pcd,r.pace,
        r.concluinte AND r.homologado AND r.status_final=0 AS valido,
        r.pcd IS FALSE AND coalesce(r.modalidade,'') !~* '(CADEIR|DEFICI|ANDANTE|HAND|BIKE|GUIA|(^|[^A-Z0-9])(PCD|ACD|DI|DV|DA|DMAI|DMS|CAD)([^A-Z0-9]|$))' AS geral,
        EXISTS (SELECT 1 FROM public.tb_resultados_desvincular d WHERE d.id_resultado=r.id_resultado) AS recusa
 FROM public.tb_resultados r WHERE r.id_evento=48640
), aferir AS (
 SELECT km,dupla,count(*) AS total,count(*) FILTER(WHERE sexo='F') AS fem,
        count(*) FILTER(WHERE sexo='M') AS masc,count(*) FILTER(WHERE sexo='X') AS misto,
        count(*) FILTER(WHERE pcd IS TRUE) AS especial,
        count(*) FILTER(WHERE geral AND NOT dupla AND km=42) AS desempenho,
        count(*) FILTER(WHERE id_usuario>0) AS vinculos,count(*) FILTER(WHERE recusa) AS recusas,
        count(*) FILTER(WHERE tempo_total IS NULL OR tempo_total<=TIME '00:00' OR tempo_bruto IS NULL
         OR tempo_bruto<tempo_total OR pace IS NULL OR pace<=TIME '00:00' OR (km=42 AND tempo_total<TIME '00:40')) AS alertas,
        min(tempo_total) AS menor,max(tempo_total) AS maior
 FROM base WHERE valido GROUP BY 1,2
), resumos AS (
 SELECT percurso AS km,coalesce(modalidade,'') ~* 'REVEZ' AS dupla,0 AS fonte,sum(concluintes) AS n
 FROM public.tb_resultados_resumo WHERE id_evento=48640 GROUP BY 1,2
 UNION ALL
 SELECT percurso,coalesce(modalidade,'') ~* 'REVEZ',CASE WHEN sexo IS NULL THEN 1 ELSE 2 END,sum(concluintes)
 FROM public.tb_resultados_resumo_2025 WHERE id_evento=48640 GROUP BY 1,2,3
), ficha AS (
 SELECT e.nome_evento,e.url_resultado,e.ativo AND e.pais='BR' AND e.tipo_corrida='rua'
 AND e.data_final=DATE '2026-09-27' AND (e.ranking IS NULL OR e.ranking<>'false')
 AND e.url_resultado='https://www.sescpr.com.br/maratona/resultados-2026/'
 AND (SELECT count(*)=4160 AND count(DISTINCT num_peito)=4160 AND count(*) FILTER(WHERE valido)=2297 FROM base)
 AND (SELECT count(DISTINCT percurso_evento)=3 FROM public.tb_evento_corridas_percursos
      WHERE id_evento=48640 AND percurso_evento IN (5,10,42) AND unidade_de_medida='km'
       AND data_percurso=DATE '2026-09-27' AND tipo_corrida='rua' AND percurso_bloqueado) AS ok
 FROM public.tb_evento_corridas e WHERE e.id_evento=48640
)
SELECT CASE WHEN r.dupla THEN '42 km em duplas' ELSE concat(r.km,' km individual') END AS grupo,
 r.antes,r.sesc AS linhas_sesc,r.duplicadas,r.sesc-r.duplicadas AS esperado,a.total,a.total-r.antes AS saldo,
 a.fem,a.masc,a.misto,a.especial,
 CASE WHEN r.km=42 AND NOT r.dupla THEN a.desempenho END AS desempenho_42_individual,
 a.menor::text AS menor_liquido,a.maior::text AS maior_liquido,a.alertas,a.vinculos,a.recusas,
 coalesce(e.ok AND a.total=r.sesc-r.duplicadas AND a.fem=r.f AND a.masc=r.m AND a.misto=r.mistas
 AND a.especial=r.especiais AND a.alertas=0 AND a.menor=r.minimo::time AND a.maior=r.maximo::time
 AND (r.km<>42 OR r.dupla OR a.desempenho=312)
 AND (SELECT count(DISTINCT s.fonte)=3 AND bool_and(s.n=a.total) FROM resumos s WHERE s.km=r.km AND s.dupla=r.dupla),false) AS confere,
 e.nome_evento,e.url_resultado
FROM referencia r LEFT JOIN aferir a USING(km,dupla) LEFT JOIN ficha e ON true
ORDER BY r.km,r.dupla

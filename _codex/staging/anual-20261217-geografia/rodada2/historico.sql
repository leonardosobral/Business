-- 17/12/2026 · Recoleta das quatro provas da execução 571 e situação no cadastro
-- Fila histórica fixa. Inclui a ficha inativa apenas para auditar sua exclusão.
-- A marca da fonte corresponde à posição de 17/12. A consulta conta dados atuais.
-- Usar tb_resultados.percurso em km para preservar as frações do percurso.
WITH auditadas(id_evento,localidade,decisao,esperadas,ressalva) AS (
 VALUES (49634,'Inativa','Sem confirmação de realização',0,'141 registros sem tempo preservados'),
 (59220,'Confirmada pela galeria e cronometragem','Corrida 5 km',121,'7 da caminhada, 1 abandono e 1 desclassificação fora do recorte'),
 (59878,'Inferida e aprovada','Solo 11,4 km',25,'53 trios e 9 registros sem classificação individual válida'),
 (46854,'Inferida e aprovada','Escolar parcial',94,'66 horários de chegada e 5 PCD sem distância confirmada. Não comparar os sexos.')
), ver AS (
 SELECT a.id_evento, count(r.id_evento) AS brutos,
 count(r.id_evento) FILTER (WHERE r.concluinte AND r.homologado AND r.status_final=0) AS concluintes,
 count(r.id_evento) FILTER (WHERE r.concluinte AND r.homologado AND r.status_final=0 AND r.sexo='F') AS feminino,
 count(r.id_evento) FILTER (WHERE r.concluinte AND r.homologado AND r.status_final=0 AND
 (r.tempo_total IS NULL OR r.tempo_total<=TIME '00:00:00' OR r.tempo_total>r.tempo_bruto OR p.id_evento IS NULL)) AS conferir,
 string_agg(DISTINCT r.percurso::text,', ' ORDER BY r.percurso::text) FILTER (WHERE r.concluinte AND r.homologado AND r.status_final=0) AS km
 FROM auditadas a LEFT JOIN public.tb_resultados r ON r.id_evento=a.id_evento
 LEFT JOIN public.tb_evento_corridas_percursos p ON r.id_evento=p.id_evento AND r.percurso=p.percurso_evento AND p.unidade_de_medida='km'
 GROUP BY a.id_evento
)
SELECT a.id_evento,e.nome_evento AS prova,e.data_final AS data,e.ativo,
 CASE WHEN e.ativo THEN e.cidade END AS cidade,CASE WHEN e.ativo THEN e.estado END AS uf,
 a.localidade,a.decisao,v.brutos,v.concluintes, v.feminino, v.km,
 CASE WHEN e.ativo AND e.pais='BR' THEN v.concluintes ELSE 0 END AS elegiveis,
 v.concluintes-a.esperadas AS variacao_desde_1712,v.conferir,
 CASE WHEN e.ativo IS NOT TRUE THEN 'Fora do estudo' WHEN b.id_localidade IS NULL THEN 'Conferir BI' ELSE 'Vinculado' END AS municipio,
 a.ressalva,'https://business.roadrunners.run/eventos/?id_evento='||a.id_evento AS ficha
FROM auditadas a JOIN ver v ON v.id_evento=a.id_evento LEFT JOIN public.tb_evento_corridas e ON e.id_evento=a.id_evento
LEFT JOIN public.tb_cidades c ON c.cod_cidade=e.cod_cidade AND c.id_localidade=e.id_localidade AND c.uf=e.estado AND upper(c.nome_cidade)=upper(e.cidade)
LEFT JOIN public.tbbi_dim_localidade b ON b.id_localidade=c.id_localidade AND b.estado=c.uf AND b.nome_cidade=c.nome_cidade AND b.nome_pais='Brasil'
ORDER BY a.id_evento

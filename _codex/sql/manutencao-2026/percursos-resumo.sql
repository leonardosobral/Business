-- 17/12/2026 · Conferir distâncias decimais nos dois resumos do portal
-- BR ativo em 2026. Um registro por prova. Origem individual, todas as modalidades.
-- O rótulo "revisar" inclui distância antiga, volumes divergentes ou modalidade renomeada.
-- O resumo por sexo usa só a linha geral. Uma mesma conclusão pode exigir revisão nos dois resumos.
WITH eventos AS MATERIALIZED (
 SELECT e.id_evento, e.nome_evento, e.data_final
 FROM public.tb_evento_corridas e
 WHERE e.ativo AND e.pais='BR'
 AND e.data_final BETWEEN DATE '2026-01-01' AND least(DATE '2026-12-31',(now() AT TIME ZONE 'America/Sao_Paulo')::date)
), detalhe AS MATERIALIZED (
 SELECT r.id_evento,r.modalidade,r.percurso,count(*) AS inscritos,
        count(*) FILTER(WHERE r.concluinte AND r.homologado AND r.status_final=0) AS conclusoes
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 GROUP BY r.id_evento,r.modalidade,r.percurso
), grupos AS (
 SELECT d.*,count(*) OVER(PARTITION BY id_evento,modalidade,round(percurso)) AS candidatos,
        min(percurso) OVER(PARTITION BY id_evento,round(percurso))<>max(percurso) OVER(PARTITION BY id_evento,round(percurso)) AS mistura
 FROM detalhe d
), geral AS (
 SELECT s.id_evento,s.modalidade,s.percurso,count(*) AS linhas,sum(s.inscritos) AS inscritos,sum(s.concluintes) AS concluintes
 FROM public.tb_resultados_resumo_2025 s JOIN eventos e USING(id_evento)
 WHERE s.sexo IS NULL GROUP BY 1,2,3
), conferir AS (
 SELECT d.*,
 CASE WHEN a.inscritos=d.inscritos AND a.concluintes=d.conclusoes THEN 'exato'
      WHEN a.id_evento IS NULL AND d.candidatos=1 AND b.inscritos=d.inscritos AND b.concluintes=d.conclusoes THEN 'arredondado'
      ELSE 'revisar' END AS resumo,
 CASE WHEN g.linhas=1 AND g.inscritos=d.inscritos AND g.concluintes=d.conclusoes THEN 0 ELSE 1 END AS revisar_2025
 FROM grupos d
 LEFT JOIN public.tb_resultados_resumo a ON a.id_evento=d.id_evento AND a.modalidade=d.modalidade AND a.percurso=d.percurso
 LEFT JOIN public.tb_resultados_resumo b ON b.id_evento=d.id_evento AND b.modalidade=d.modalidade AND b.percurso=round(d.percurso)
 LEFT JOIN geral g ON g.id_evento=d.id_evento AND g.modalidade=d.modalidade AND g.percurso=d.percurso
 WHERE d.percurso<>round(d.percurso)
)
SELECT e.id_evento,e.nome_evento AS prova,e.data_final,
 count(*) AS grupos,sum(c.conclusoes) AS conclusoes,
 count(*) FILTER(WHERE c.resumo='exato') AS exatos,
 count(*) FILTER(WHERE c.resumo='arredondado') AS arredondados,
 count(*) FILTER(WHERE c.resumo='revisar') AS revisar,
 sum(c.revisar_2025) AS revisar_resumo_2025,
 bool_or(c.mistura) AS mistura_se_arredondar,
 string_agg(DISTINCT c.percurso::text,', ' ORDER BY c.percurso::text) AS km,
 string_agg(concat(c.modalidade,' (',c.percurso,' km) · ',c.conclusoes), ' | ' ORDER BY c.percurso,c.modalidade)
    FILTER(WHERE c.resumo='revisar' OR c.revisar_2025>0) AS modalidades_para_conferir
FROM conferir c JOIN eventos e USING(id_evento)
GROUP BY e.id_evento,e.nome_evento,e.data_final
ORDER BY revisar DESC,revisar_resumo_2025 DESC,arredondados DESC,conclusoes DESC,e.id_evento

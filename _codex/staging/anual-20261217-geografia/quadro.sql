-- Manutenção de 2026 · Provas sem município confirmado · realização e coleta
-- Atualize a fila com esta consulta. Abra a ficha para consultar a URL completa e os links adicionais.
-- A flag de resultado completo não garante que exista uma chegada válida.
WITH municipios AS (
 SELECT upper(nome_cidade) AS nome,estado,count(*) AS n,min(id_localidade) AS id_bi
 FROM public.tbbi_dim_localidade WHERE nome_pais='Brasil' GROUP BY 1,2
), fila AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.data_final,e.cidade,e.estado,e.id_localidade,e.cod_cidade,
 e.resultado_completo,e.url_inscricao,e.url_resultado,e.url_regulamento,e.url_hotsite,e.urls_inscricao_adicionais
 FROM public.tb_evento_corridas e
 LEFT JOIN municipios m ON m.estado=upper(e.estado) AND m.nome=upper(e.cidade)
 LEFT JOIN public.tb_cidades t ON t.id_localidade=e.id_localidade AND t.uf=e.estado AND t.cod_cidade=e.cod_cidade
 WHERE e.ativo IS TRUE AND e.pais='BR'
 AND e.data_final BETWEEN DATE '2026-01-01' AND least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31')
 AND (m.n IS DISTINCT FROM 1 OR m.id_bi IS DISTINCT FROM e.id_localidade OR t.id_localidade IS NULL)
), tempos AS (
 SELECT f.id_evento,count(*) AS linhas,
 count(*) FILTER (WHERE r.tempo_total>TIME '00:00:00' OR r.tempo_bruto>TIME '00:00:00') AS com_tempo,
 count(*) FILTER (WHERE r.concluinte IS TRUE AND r.homologado IS TRUE AND r.status_final=0) AS conclusoes
 FROM fila f JOIN public.tb_resultados r ON r.id_evento=f.id_evento GROUP BY 1
)
SELECT f.id_evento,f.nome_evento AS prova,f.data_final AS data,f.cidade,f.estado AS uf,
 coalesce(nullif(split_part(trim(f.url_inscricao),'?',1),''),'Sem link') AS inscricao,
 coalesce(t.linhas,0) AS linhas_rr,coalesce(t.com_tempo,0) AS com_tempo,coalesce(t.conclusoes,0) AS conclusoes,
 CASE WHEN t.conclusoes>0 THEN 'Priorizar cidade e UF'
      WHEN t.com_tempo>0 THEN 'Conferir critérios e homologação'
      WHEN t.linhas>0 THEN 'Sem tempos. Buscar classificação final'
      WHEN nullif(trim(f.url_resultado),'') IS NOT NULL THEN 'Abrir cronometragem e conferir coleta'
      ELSE 'Confirmar realização com a organização' END AS conferir,
 'https://business.roadrunners.run/eventos/?id_evento='||f.id_evento AS ficha,
 nullif(split_part(trim(f.url_resultado),'?',1),'') AS cronometragem,
 nullif(split_part(trim(f.url_regulamento),'?',1),'') AS regulamento,
 nullif(split_part(trim(f.url_hotsite),'?',1),'') AS site,
 coalesce(f.urls_inscricao_adicionais::text,'[]') NOT IN ('','[]','{}','null') AS ver_inscricoes_adicionais,
 f.resultado_completo AS marcado_completo,f.id_localidade,f.cod_cidade
FROM fila f LEFT JOIN tempos t USING(id_evento)
ORDER BY conclusoes DESC,f.data_final DESC,f.id_evento

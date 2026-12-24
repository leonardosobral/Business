-- Auditoria de conciliação por evento ativo no Brasil. Datas pela ficha, sem deduplicar grupos.
-- A coluna de fila considera os demais filtros SQL do crawler para o ano atual.
WITH eventos AS MATERIALIZED (
 SELECT evt.id_evento,evt.data_final,evt.nome_evento,evt.cidade,evt.estado,evt.resultado_completo,
  (evt.data_final>=date_trunc('year',current_date) AND COALESCE(trim(evt.url_resultado), '') <> ''
          AND COALESCE(trim(evt.obs_resultado), '') = ''
          AND lower(trim(evt.url_resultado)) NOT LIKE '%.clax%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%resultados.racezone.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%o2corre.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%recebedigital.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%drive%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%eventos.rsfproeventos.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%sportbro.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%supercrono.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%trichipcronometragem.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%brasilcorrida.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%estounessa.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%corre77.com.br%'
          AND lower(trim(evt.url_resultado)) NOT LIKE '%incentivoesporte.com.br%') AS passa_filtros
 FROM public.tb_evento_corridas evt WHERE evt.ativo AND evt.pais='BR' AND evt.data_final >= DATE '2025-01-01'
 AND evt.data_final<=least(current_date,DATE '2026-12-31')
), antiga AS (
 SELECT a.id_evento, sum(a.concluintes) AS c FROM public.tb_resultados_resumo a GROUP BY 1
), nova AS (
 SELECT b.id_evento, sum(b.concluintes) FILTER(WHERE b.sexo IS NULL) AS c,sum(b.concluintes) FILTER(WHERE b.sexo IS NOT NULL) AS sexos FROM public.tb_resultados_resumo_2025 b GROUP BY 1
), real AS (
 SELECT r.id_evento, count(*) AS qtd, count(*) FILTER(WHERE r.concluinte AND r.homologado AND r.status_final=0) AS c
 FROM public.tb_resultados r JOIN eventos e USING(id_evento) GROUP BY 1
), verificar AS (
 SELECT e.id_evento, e.data_final, e.nome_evento, e.cidade, e.estado, e.resultado_completo,coalesce(r.qtd,0) AS linhas,
   r.c AS detalhe,a.c AS antiga,b.c AS nova,b.sexos AS nova_sexos,
   CASE WHEN r.qtd IS NULL AND b.c IS NOT NULL AND e.passa_filtros THEN true ELSE false END AS fila_bloqueada_pelo_resumo,
   CASE WHEN r.qtd IS NULL THEN 'Resumo sem detalhe'
        WHEN a.id_evento IS NULL AND b.id_evento IS NULL THEN 'Sem ambos os resumos'
        WHEN a.id_evento IS NULL THEN 'Sem antigo'
        WHEN b.id_evento IS NULL THEN 'Sem novo'
        WHEN a.c=r.c AND b.c=r.c AND b.sexos=r.c THEN 'Confere'
        WHEN a.c=r.c THEN 'So antigo confere'
        WHEN b.c=r.c THEN 'So novo confere'
        ELSE 'Nenhum confere' END AS situacao
 FROM eventos e LEFT JOIN antiga a USING(id_evento) LEFT JOIN nova b USING(id_evento) LEFT JOIN real r USING(id_evento)
 WHERE a.id_evento IS NOT NULL OR b.id_evento IS NOT NULL OR r.qtd IS NOT NULL
)
SELECT * FROM verificar ORDER BY data_final DESC,id_evento;

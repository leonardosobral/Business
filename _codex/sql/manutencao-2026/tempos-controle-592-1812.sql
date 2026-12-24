-- 18/12/2026 · r01 · 86 marcações zeradas de 15 fichas, antes e depois da conferência
-- Cruzar a fila de 17/12 com a carga de 16/12 e o estado atual dos mesmos resultados.
-- A célula 472 também verifica outros eventos. Aqui, confere indica conciliação da fila, não aprovação das pendências.
-- A 554 documenta as duas fichas já fora do recorte da 418 v16 (execução 733).
WITH fila AS MATERIALIZED (
 SELECT (x->>'id_evento')::int AS id_evento,x->>'prova' AS prova,(x->>'zerados')::int AS antes,
        x->>'pista_em_1712' AS motivo,x->>'fonte' AS fonte
 FROM estudo.notebook_runs h JOIN estudo.notebook_cells c ON c.id=h.cell_id
 CROSS JOIN jsonb_array_elements(h.result->'rows') x
 WHERE h.id=588 AND c.id=553 AND c.notebook_id=70 AND c.version=1 AND c.version=h.cell_version
 AND NOT c.archived AND trim(c.content)=h.sql_text AND h.frozen AND h.status='ok' AND NOT h.truncated AND h.row_count=15
), grupo AS (
 SELECT v.id_evento,count(*) AS originais,count(DISTINCT r.id_resultado) AS localizados,
        count(*) FILTER(WHERE r.tempo_total IS NULL AND r.pace IS NULL AND r.concluinte IS FALSE
          AND r.status_final=CASE WHEN v.id_evento=38672 THEN 2 ELSE 4 END
          AND r.classificacao_total IS NULL AND r.classificacao_sexo IS NULL
          AND r.classificacao_categoria IS NULL AND r.classificacao_pais IS NULL
          AND r.tempo_f1_categoria IS NULL AND r.tempo_f1_sexo IS NULL) AS corrigidos,
        count(*) FILTER(WHERE r.tempo_total=TIME '00:00' AND r.status_final=0 AND r.concluinte AND r.homologado) AS pendentes
 FROM fila v JOIN estudo.fat_perfil_br_2026_20261217 f ON f.id_evento=v.id_evento AND f.tempo_total=TIME '00:00'
 LEFT JOIN public.tb_resultados r ON r.id_resultado=f.id_resultado AND r.id_evento=f.id_evento
 GROUP BY v.id_evento
), atual AS (
 SELECT v.id_evento,count(r.id_resultado) AS zeros_hoje
 FROM fila v JOIN public.tb_evento_corridas e ON e.id_evento=v.id_evento AND e.ativo AND e.pais='BR'
 AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 LEFT JOIN public.tb_resultados r ON r.id_evento=v.id_evento AND r.status_final=0 AND r.concluinte AND r.homologado AND r.tempo_total=TIME '00:00'
 GROUP BY v.id_evento
)
SELECT v.id_evento,v.prova,v.antes,g.corrigidos,g.pendentes,a.zeros_hoje,
 CASE WHEN v.id_evento IN (44367,42896) THEN 0 ELSE g.corrigidos END AS descontar_da_733,
 CASE WHEN v.id_evento IN (44367,42896) THEN 0 ELSE g.pendentes END AS pendentes_sem_duplicidade,
 v.motivo,
 CASE WHEN v.id_evento IN (44291,44787,44367) THEN 'Sem tempo. NC na fonte secundária. Confirmar com a SportTimer.'
      WHEN v.id_evento=38672 THEN 'Desclassificação confirmada.'
      WHEN v.id_evento=47109 THEN 'Sem tempo. Aguardar classificação final dos dois registros em análise.'
      WHEN v.id_evento=42896 THEN 'Mesma marcação da 38689. Não contar duas vezes.'
      WHEN v.id_evento=50452 THEN 'Separar duas caminhadas. Rever 18min19s brutos nos 10 km.'
      WHEN v.id_evento=45042 THEN 'Caminhada. Conferir modalidade.'
      WHEN v.id_evento IN (41673,43799) THEN 'Checar classificação. Não substituir líquido por bruto.'
      ELSE 'Solicitar revisão das marcações de largada e chegada.' END AS revisao,
 coalesce(g.originais=v.antes AND g.localizados=v.antes AND g.corrigidos+g.pendentes=v.antes
 AND g.corrigidos=CASE WHEN v.id_evento IN (44291,44787,44367,38672,47109) THEN v.antes ELSE 0 END
 AND a.zeros_hoje=g.pendentes AND (SELECT count(*) FROM fila)=15,false) AS confere,v.fonte
FROM fila v LEFT JOIN grupo g USING(id_evento) LEFT JOIN atual a USING(id_evento)
ORDER BY pendentes_sem_duplicidade DESC,v.id_evento

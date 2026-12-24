-- 18/12/2026 · R01 · Evidência e impacto dos tempos zerados, por ficha. Classificação oficial preservada.
-- O rascunho desconta a ficha 42896 pelo controle 589. Conferir a fila da 472 sempre que mudar a carga.
-- Positivos mede a perda bruta de outras marcas ao retirar a prova inteira. Inclui eventuais caminhadas.
WITH evidencia(id_evento,subsegundo,invertida,caminhada,corrida,evidencia,proximo,fonte) AS (VALUES
 (38689,1,0,0,0,'3 km em 0,585 s brutos e líquidos. Mesma marca de 42896.','Conferir os tapetes com a Rio Crono. Contar a ocorrência uma vez.','https://riocrono.com.br/resultados/data/6RTPED/results.json'),
 (42896,1,0,0,0,'Cópia da mesma marca de 38689. A ficha já está fora do rascunho.','Manter a decisão da célula 554. Não deduzir novamente.','https://riocrono.com.br/resultados/data/6RTPED/results.json'),
 (41616,3,0,0,0,'5 km em 0,141 s, 0,485 s e 0,574 s. Sem parciais na fonte.','Solicitar à SportsChrono as leituras de largada e chegada.','https://resultados.racetag.com.br/sportschrono/data/64Q7HZ/results.json'),
 (44554,0,1,0,0,'5 km. Chegada 32,759 s antes da largada individual.','Conferir horários com a Supera Chip Crono.','https://resultados.racetag.com.br/superachipcrono/data/2EJH47/results.json'),
 (48326,0,1,0,0,'1,6 km. Chegada 6min12,752s antes da largada. Bruto zerado.','Solicitar a sequência de passagens à Guará Crono.','https://www.guaracrono.com.br/resultados/racetag/data/1M3FQRV/results.json'),
 (48352,0,1,0,0,'1 km. Chegada 7min12,669s antes da largada.','Solicitar a sequência de passagens à Guará Crono.','https://www.guaracrono.com.br/resultados/racetag/data/1HDQB9Y/results.json'),
 (45042,0,0,1,0,'Caminhada feminina com 17min27s brutos. Na ficha, 155 caminhadas e 245 corridas aparecem como 5 km.','Separar as caminhadas no estudo após decisão editorial.','https://esportecorrida.com.br/v3/resultado_.php?evt=2801'),
 (50452,0,0,2,1,'Dois brutos na caminhada de 5 km, 18min37s e 18min41s. Nos 10 km, bruto de 18min19s. A fonte extraoficial mostra 87 caminhadas e 64 corridas nos 5 km.','Confirmar a marca e o percurso de 10 km com Apuração de Tempos. Rever as modalidades e a ausência dos 18 km.','https://www.apuracaodetempos.com.br/Resultados/vincienergis/Resultados.html'),
 (41673,0,0,0,1,'5 km com 22min15s brutos, sem líquido positivo. A ChipTiming indica resultado válido.','Pedir a leitura líquida à cronometragem. Preservar a posição publicada.','https://resultado.chiptiming.com.br/resultados/2026/frequenciafitness'),
 (43799,0,0,0,1,'5 km PCD com 16min43s brutos. A O2 mostra líquido e ritmo zerados.','Conferir o líquido com a O2. Manter o mesmo critério de tempo para todas as categorias.','https://www.o2corre.com.br/resultado/40258/?modalidade=PCD%205K')
), fila AS (
 SELECT (j->>'id_evento')::int AS id_evento,(j->>'afetados')::int AS alertas
 FROM estudo.notebook_runs n CROSS JOIN jsonb_array_elements(n.result->'rows') l CROSS JOIN jsonb_array_elements(l->'itens') j
 WHERE n.id=765 AND n.cell_id=472 AND n.status='ok' AND n.frozen AND NOT n.truncated AND l->>'codigo'='r01'
), desconsiderada AS (
 SELECT (x->>'reserva')::int AS id_evento FROM estudo.notebook_runs n CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=589 AND n.cell_id=554 AND n.status='ok' AND n.frozen AND NOT n.truncated AND x->>'confere'='true'
), por_prova AS (
 SELECT e.id_evento,e.nome_evento AS prova,e.data_final AS dia,e.homologado AS homologacao_evento,e.ranking,
 count(*) FILTER(WHERE r.tempo_total=TIME '00:00') AS zerados,
 count(*) FILTER(WHERE r.tempo_total>TIME '00:00') AS positivos,
 count(*) FILTER(WHERE r.tempo_total=TIME '00:00' AND r.id_usuario>0) AS vinculados_zerados,
 count(*) FILTER(WHERE r.tempo_total=TIME '00:00' AND 1 IN(r.classificacao_total,r.classificacao_sexo,r.classificacao_categoria)) AS com_primeira_posicao
 FROM public.tb_evento_corridas e JOIN public.tb_resultados r USING(id_evento) JOIN evidencia v USING(id_evento)
 WHERE e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 AND r.homologado AND r.concluinte AND r.status_final=0 GROUP BY e.id_evento
)
SELECT v.id_evento,p.prova,p.dia,p.zerados,d.id_evento IS NOT NULL AS copia,
 CASE WHEN d.id_evento IS NULL THEN p.zerados ELSE 0 END AS pendentes_unicos,
 CASE WHEN d.id_evento IS NULL THEN p.positivos ELSE 0 END AS positivos_se_retirar,
 v.subsegundo,v.invertida,v.caminhada,v.corrida,p.vinculados_zerados,p.com_primeira_posicao,
 p.homologacao_evento,p.ranking,v.evidencia,v.proximo,v.fonte,
 coalesce(p.zerados=f.alertas AND f.alertas=v.subsegundo+v.invertida+v.caminhada+v.corrida
 AND (d.id_evento IS NOT NULL)=(v.id_evento=42896) AND (SELECT sum(alertas) FROM fila)=14,false) AS confere
FROM evidencia v LEFT JOIN fila f USING(id_evento) LEFT JOIN por_prova p USING(id_evento) LEFT JOIN desconsiderada d USING(id_evento)
ORDER BY pendentes_unicos DESC,v.id_evento

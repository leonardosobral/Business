WITH chave AS MATERIALIZED (
 SELECT id_evento,num_peito,tempo_total,percurso,sexo
 FROM public.tb_resultados
 WHERE id_evento IN (49860,59151,37766,59909,33084,37644,46229)
 AND status_final=0 AND homologado AND concluinte AND num_peito>0 AND tempo_total>TIME '00:00:00' AND percurso>0
 GROUP BY 1,2,3,4,5 HAVING count(*)=1
), comparacao AS (
 SELECT a.id_evento AS evento,b.id_evento AS outro, count(*) AS coincidem
 FROM chave a JOIN chave b USING (num_peito,tempo_total,percurso,sexo)
 WHERE (a.id_evento,b.id_evento) IN ((49860,59151),(37766,59909),(33084,37644),(37644,46229))
 GROUP BY 1,2
)
SELECT jsonb_build_object('totais',(SELECT jsonb_object_agg(id_evento,n) FROM (SELECT id_evento,count(*) AS n FROM chave GROUP BY 1)t),'coincidencias',(SELECT jsonb_agg(t) FROM comparacao t),'limites',(SELECT jsonb_agg(t) FROM (SELECT nome_categoria,idade_range::text,count(*) AS n FROM public.tb_resultados WHERE id_evento=36711 GROUP BY 1,2 ORDER BY n DESC LIMIT 8)t))::text AS payload

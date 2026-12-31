-- Chave primária sequencial atribuída em ordem de id_resultado, que também é conferido.
-- Detecta substituições que não alteram as somas do calendário.
WITH par AS (
 SELECT coalesce(a.data_evento,b.data_evento) AS dia,
        a.id_resultado IS DISTINCT FROM b.id_resultado AS identidade,
        (a.id_evento,a.data_evento,a.percurso,a.tempo_total,a.sexo,a.pcd,a.resultado_homologado,a.evento_homologado) IS DISTINCT FROM
        (b.id_evento,b.data_evento,b.percurso,b.tempo_total,b.sexo,b.pcd,b.resultado_homologado,b.evento_homologado) AS resultado,
        (a.idade_range,a.id_geracao,a.id_cbat_categoria,a.id_faixa) IS DISTINCT FROM
        (b.idade_range,b.id_geracao,b.id_cbat_categoria,b.id_faixa) AS faixa,
        (a.id_localidade,a.id_organizador,a.id_cronometrador,a.id_data) IS DISTINCT FROM
        (b.id_localidade,b.id_organizador,b.id_cronometrador,b.id_data) AS chaves,
        (a.id_usuario,a.id_atleta_strava) IS DISTINCT FROM (b.id_usuario,b.id_atleta_strava) AS vinculo
 FROM estudo.fat_perfil_br_2026_20261223 a FULL JOIN estudo.fat_perfil_br_2026_20261227 b USING(id_fat_perfil_br_2026)
)
SELECT extract(month FROM dia)::int AS mes,count(*) n,count(*) filter(where identidade) outras_linhas,
 count(*)filter(where resultado) resultados, count(*)filter(where faixa) faixas,
 count(*)filter(where chaves) dimensoes, count(*)filter(where vinculo) vinculos
FROM par GROUP BY 1 ORDER BY 1

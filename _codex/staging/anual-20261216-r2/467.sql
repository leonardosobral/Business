-- Anual 2026. Fila interna de revisão por prova. Não descartar as conclusões.
-- Uma prova pode estar nas duas listas. Nenhuma alteração no cadastro.
WITH pendencias AS (
 SELECT id_evento,count(*) FILTER (WHERE id_localidade=0) AS sem_localidade,
        count(*) FILTER (WHERE tempo_total=TIME '00:00:00') AS tempo_zero
 FROM estudo.fat_perfil_br_2026_20261216_r2
 WHERE id_localidade=0 OR tempo_total=TIME '00:00:00'
 GROUP BY id_evento
)
SELECT p.id_evento,e.nome_evento,e.data_final,e.cidade,e.estado,e.cod_cidade,
       e.concluintes,p.sem_localidade,p.tempo_zero
FROM pendencias p JOIN estudo.edicoes_2025_2026_20261216_r2 e USING(id_evento)
WHERE e.ano=2026 AND e.na_janela
ORDER BY p.sem_localidade DESC,p.tempo_zero DESC,p.id_evento

-- Anual 2026. Verificar chaves e tempos antes de montar recortes geográficos e de ritmo.
-- Sem filtros adicionais de modalidade, sexo ou distância. Localidade 0 é ausência
-- de correspondência com a dimensão BI. O evento pode ter cidade e UF no cadastro.
WITH por_prova AS (
 SELECT id_evento,count(*) AS total,
 count(*) FILTER(WHERE id_localidade=0) AS sem_localidade,
 count(*) FILTER(WHERE tempo_total=TIME '00:00:00') AS tempo_zero,
 count(*) FILTER(WHERE sexo='F') AS femininas
 FROM estudo.fat_perfil_br_2026_20261216_r2 GROUP BY id_evento
), mapa AS (
 SELECT * FROM estudo.edicoes_2025_2026_20261216_r2 WHERE ano=2026 AND na_janela AND concluintes>0
), conferencia AS (
 SELECT coalesce(m.id_evento,p.id_evento) AS id_evento,p.total,
   CASE WHEN p.total IS DISTINCT FROM m.concluintes OR p.femininas IS DISTINCT FROM m.feminino THEN 1 ELSE 0 END AS divergencia,
   p.sem_localidade,p.tempo_zero,m.cidade,m.estado
 FROM por_prova p FULL JOIN mapa m USING(id_evento)
)
SELECT count(*) AS provas,sum(total) AS participacoes,sum(divergencia) AS divergencias,
 count(*) FILTER(WHERE sem_localidade>0) AS provas_sem_localidade,
 sum(sem_localidade) AS sem_localidade,
 sum(sem_localidade) FILTER(WHERE length(trim(cidade))>0 AND length(trim(estado))=2) AS com_cidade_uf,
 count(*) FILTER(WHERE tempo_zero>0) AS provas_tempo_zero,sum(tempo_zero) AS tempo_zero
FROM conferencia

-- Complemento · i06 · Última idade da categoria por prova | Brasil 2026
-- Mesmo recorte da célula 473. Ativos antes da conciliação de cópias. Inclui todas as distâncias da edição.
-- Cada linha é um lote de até 60 combinações de prova e rótulo. Somar as colunas de volume, sem duplicar lotes.
-- Exemplo de leitura de [36,41). Inclui 36 a 40. Se o regulamento incluir 41, a faixa seria [36,42).
-- O nascimento plausível prevalece. Conferir limites, faixas vizinhas, distância e regulamento antes de corrigir.
-- A coluna outras_divergencias conta idades em 31/12 abaixo do mínimo ou acima do máximo escrito.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS corte
), eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.cod_cidade,e.id_localidade,e.data_final,e.data_inicial,
        e.tipo_corrida,e.ativo,e.status_evento,e.organizador,e.tag,e.url_resultado,e.url_inscricao,e.url_hotsite,
        e.valor_inscricao,e.resultado_completo,e.id_agrega_evento
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte
), medidas AS (
 SELECT r.id_evento,trim(coalesce(r.nome_categoria,'')) AS categoria,r.idade_range AS faixa,
   count(*) AS n,
   count(*) FILTER(WHERE r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) AS nascimento_ok,
   count(*) FILTER(WHERE r.data_nascimento>e.data_final OR 2026-extract(year FROM r.data_nascimento) NOT BETWEEN 0 AND 120) AS nascimento_ruim,
   count(*) FILTER(WHERE r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
     AND NOT isempty(r.idade_range) AND NOT (r.idade_range @> (2026-extract(year FROM r.data_nascimento))::integer)) AS conflito,
   count(*) FILTER(WHERE r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
      AND 2026-extract(year FROM r.data_nascimento)=upper(r.idade_range)) AS ultimo
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE
 GROUP BY 1,2,3
), leitura AS MATERIALIZED (
 SELECT m.*,regexp_match(upper(categoria),'^(?:[MF][ -]?)?([0-9]{2})[ /-]?([0-9]{2})$') AS limites
 FROM medidas m
), rotulos AS MATERIALIZED (
 SELECT l.*,(limites[1])::int AS minimo,(limites[2])::int AS maximo,
  coalesce((limites[1])::int BETWEEN 0 AND (limites[2])::int AND (limites[2])::int-(limites[1])::int BETWEEN 1 AND 90,false) AS explicita
 FROM leitura l
), alertas AS MATERIALIZED (
 SELECT r.*,e.nome_evento,e.data_final,
        row_number() OVER (PARTITION BY minimo,maximo ORDER BY ultimo DESC,n DESC,r.id_evento,categoria) AS ordem
 FROM rotulos r JOIN eventos e USING(id_evento)
 WHERE explicita AND lower(faixa)=minimo AND upper(faixa)=maximo
), lotes AS (
 SELECT minimo,maximo,1+(ordem-1)/60 AS lote,count(*) AS grupos,
   sum(n) AS alertas, sum(nascimento_ok) AS com_nascimento, sum(n-nascimento_ok) AS sem_nascimento,
   sum(ultimo) AS na_ultima_idade,sum(conflito-ultimo) AS outras_divergencias,
   jsonb_agg(jsonb_build_object('id_evento',id_evento,'prova',nome_evento,'data',data_final,
   'categoria',categoria,'total',n,'nascimento_valido',nascimento_ok,'na_ultima_idade',ultimo,
   'outras_divergencias',conflito-ultimo) ORDER BY ordem) AS itens
 FROM alertas GROUP BY minimo,maximo,1+(ordem-1)/60
)
SELECT j.corte,l.minimo,l.maximo,l.lote,l.grupos,l.alertas,l.com_nascimento,l.sem_nascimento,
       l.na_ultima_idade,l.outras_divergencias,int4range(l.minimo,l.maximo,'[)')::text AS gravada,
       int4range(l.minimo,l.maximo+1,'[)')::text AS se_inclusiva,l.itens
FROM lotes l CROSS JOIN janela j
ORDER BY l.na_ultima_idade DESC,l.alertas DESC,l.minimo,l.maximo,l.lote

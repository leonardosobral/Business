-- 06 · Fila de categorias para o DBA | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- Reagrupa alertas de idade, não somar aos demais. Propostas apenas para rótulos simples, sujeitos à conferência. Não infere idade.
-- Cada regra tem o total integral repetido em todos os lotes. Não somar as regras.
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
     AND NOT isempty(r.idade_range) AND NOT (r.idade_range @> (2026-extract(year FROM r.data_nascimento))::integer)) AS conflito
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
), agrupado AS (
 SELECT coalesce(nullif(categoria,''),'[sem categoria]') AS categoria,faixa,explicita,minimo,maximo,
        count(distinct id_evento) AS provas,sum(n) AS volume,sum(n-nascimento_ok) AS desconhecidos,
        (array_agg(id_evento ORDER BY n DESC,id_evento))[1] AS id_evento,
        string_agg(id_evento::text,', ' ORDER BY id_evento) AS eventos
 FROM rotulos
 WHERE faixa IS NULL OR isempty(faixa) OR lower(faixa)<0 OR lower(faixa)>120 OR upper(faixa)>121 OR upper(faixa)<=0 OR (lower_inf(faixa) AND upper_inf(faixa))
    OR (explicita AND (lower(faixa) IS DISTINCT FROM minimo OR upper(faixa) IS DISTINCT FROM maximo+1))
 GROUP BY 1,2,3,4,5
), base AS MATERIALIZED (
 SELECT row_number() OVER() AS chave,*,CASE WHEN explicita THEN int4range(minimo,maximo+1,'[)')::text END AS proposta FROM agrupado
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('c01','Categorias sem faixa, agrupadas pelo texto','COBERTURA','Conferir os rótulos de maior impacto. A linha aponta à prova com mais ocorrências e lista os demais IDs.'),
    ('c02','Categorias com faixa a revisar, agrupadas pelo texto','REVISÃO','Revisar faixa atual e proposta inclusiva por categoria. Conferir os regulamentos antes de qualquer ajuste.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'c01' THEN CASE WHEN b.faixa IS NULL THEN b.volume END
      WHEN 'c02' THEN CASE WHEN b.faixa IS NOT NULL THEN b.volume END
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, f.n AS peso, jsonb_build_object('categoria',b.categoria,'faixa_atual',b.faixa::text,'proposta',b.proposta,'provas',b.provas,'sem_nascimento',b.desconhecidos,'id_evento',b.id_evento,'todos_ids',b.eventos,'afetados',f.n) AS item,
        row_number() OVER(PARTITION BY f.codigo ORDER BY f.n DESC NULLS LAST,b.categoria,b.faixa) AS pos
 FROM base b JOIN ocorrencias f ON b.chave=f.ref WHERE f.n>0
), lotes AS (
 SELECT codigo, 1+(pos-1)/80 AS lote, sum(n) AS qtd,sum(peso) AS peso,
        jsonb_agg(item ORDER BY pos) AS itens
 FROM fila GROUP BY codigo,1+(pos-1)/80
)
SELECT r.codigo,r.regra,r.nivel,'resultados' AS unidade,
       coalesce(sum(l.qtd) OVER(PARTITION BY r.codigo),0)::bigint AS total,
       sum(l.peso) OVER(PARTITION BY r.codigo)::bigint AS impacto,
       r.acao,j.corte,coalesce(l.lote,1) AS lote,coalesce(l.itens,'[]'::jsonb) AS itens
FROM regras r CROSS JOIN janela j LEFT JOIN lotes l USING(codigo)
ORDER BY r.codigo,l.lote

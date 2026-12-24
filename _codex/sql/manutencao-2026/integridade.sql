-- 09 · Integridade e repetição de resultados | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- Peito positivo, mesma distância e tempo válido. Somente quantidades por prova. Uma linha extra por repetição, sem identificar o corredor.
-- Cada regra tem o total integral repetido em todos os lotes. Não somar as regras.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS corte
), eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.cod_cidade,e.id_localidade,e.data_final,e.data_inicial,
        e.tipo_corrida,e.ativo,e.status_evento,e.organizador,e.tag,e.url_resultado,e.url_inscricao,e.url_hotsite,
        e.valor_inscricao,e.resultado_completo,e.id_agrega_evento
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte
), chegadas AS (
 SELECT r.id_evento,r.num_peito,r.percurso,r.tempo_total,r.sexo,count(*) AS n
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE GROUP BY 1,2,3,4,5
), revisao AS (
 SELECT id_evento,sum(n) AS conclusoes,
    sum(n-1) FILTER(WHERE num_peito>0 AND tempo_total>TIME '00:00:00' AND percurso>0 AND n>1) AS repeticoes
 FROM chegadas GROUP BY 1
), resumo AS (
 SELECT count(*) AS eventos,count(*) FILTER(WHERE r.conclusoes>0) AS com_conclusoes,coalesce(sum(r.conclusoes),0) AS total
 FROM eventos e LEFT JOIN revisao r USING(id_evento)
), base AS MATERIALIZED (
 SELECT e.id_evento AS chave,e.id_evento,e.nome_evento,e.data_final,r.conclusoes,r.repeticoes,
   false AS sem_base FROM eventos e JOIN revisao r USING(id_evento)
 UNION ALL
 SELECT -1,NULL,'Sem calendário ou resultados para o corte',NULL,total,0,true
 FROM resumo WHERE eventos=0 OR com_conclusoes=0 OR total=0
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('z01','Base vazia no período','BLOQUEIO','Interromper e verificar a fonte de eventos e de resultados antes de interpretar qualquer zero.'),
    ('z02','Mesmo peito, percurso, tempo e sexo','REVISÃO','Conferir por prova se os resultados são repetidos ou de equipes. Não excluir pelo número de peito isolado.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'z01' THEN CASE WHEN b.sem_base THEN 1 ELSE 0 END
      WHEN 'z02' THEN CASE WHEN b.repeticoes>0 THEN 1 ELSE 0 END
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, b.conclusoes AS peso, jsonb_build_object('id_evento',b.id_evento,'prova',b.nome_evento,'data',b.data_final,'linhas_excedentes',b.repeticoes,'conclusoes',b.conclusoes) AS item,
        row_number() OVER(PARTITION BY f.codigo ORDER BY b.conclusoes DESC NULLS LAST,b.id_evento) AS pos
 FROM base b JOIN ocorrencias f ON b.chave=f.ref WHERE f.n>0
), lotes AS (
 SELECT codigo, 1+(pos-1)/80 AS lote, sum(n) AS qtd,sum(peso) AS peso,
        jsonb_agg(item ORDER BY pos) AS itens
 FROM fila GROUP BY codigo,1+(pos-1)/80
)
SELECT r.codigo,r.regra,r.nivel,'provas' AS unidade,
       coalesce(sum(l.qtd) OVER(PARTITION BY r.codigo),0)::bigint AS total,
       sum(l.peso) OVER(PARTITION BY r.codigo)::bigint AS impacto,
       r.acao,j.corte,coalesce(l.lote,1) AS lote,coalesce(l.itens,'[]'::jsonb) AS itens
FROM regras r CROSS JOIN janela j LEFT JOIN lotes l USING(codigo)
ORDER BY r.codigo,l.lote

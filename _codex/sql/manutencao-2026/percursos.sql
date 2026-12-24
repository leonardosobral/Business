-- 07 · Percursos, distâncias e maratonas | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- Em provas, impacto indica todas as conclusões do evento. O detalhe informa a quantidade afetada por distância. Conferir a seção de maratonas.
-- Cada regra tem o total integral repetido em todos os lotes. Não somar as regras.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS corte
), eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.cod_cidade,e.id_localidade,e.data_final,e.data_inicial,
        e.tipo_corrida,e.ativo,e.status_evento,e.organizador,e.tag,e.url_resultado,e.url_inscricao,e.url_hotsite,
        e.valor_inscricao,e.resultado_completo,e.id_agrega_evento
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte
), percursos AS (
 SELECT p.id_evento,bool_or(p.tipo_corrida='rua' AND lower(trim(p.unidade_de_medida))='km' AND p.percurso_evento BETWEEN 42 AND 42.2) AS maratona,
   bool_or(coalesce(p.percurso_evento,0)<=0 OR (lower(trim(p.unidade_de_medida))='km' AND p.percurso_evento>1000)) AS revisar,
   string_agg(DISTINCT concat(p.percurso_evento,' ',p.unidade_de_medida),', ') AS distancias
 FROM public.tb_evento_corridas_percursos p JOIN eventos e USING(id_evento) GROUP BY p.id_evento
), dist AS (
 SELECT r.id_evento,r.percurso,count(*) AS total,
   count(*) FILTER(WHERE r.tempo_total>TIME '00:00:00' AND
     (extract(epoch FROM r.tempo_total)<r.percurso*120 OR extract(epoch FROM r.tempo_total)>r.percurso*1800)) AS ritmo
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE GROUP BY 1,2
), contagem AS (
 SELECT id_evento,sum(total) AS conclusoes,
   sum(total) FILTER(WHERE coalesce(percurso,0)<=0) AS sem_km,
   sum(total) FILTER(WHERE percurso BETWEEN 42 AND 42.2) AS maratonistas,
   sum(total) FILTER(WHERE percurso>=43) AS longa,
   sum(ritmo) FILTER(WHERE percurso BETWEEN 1 AND 42.2) AS ritmo,
   string_agg(coalesce(percurso::text,'?'),', ' ORDER BY percurso) AS resultados
 FROM dist GROUP BY id_evento
), base AS MATERIALIZED (
 SELECT e.*,e.id_evento AS chave,p.maratona,p.revisar,p.distancias,c.resultados,c.sem_km,c.ritmo,
        coalesce(c.conclusoes,0) AS conclusoes,coalesce(c.maratonistas,0) AS maratonistas,c.longa
 FROM eventos e LEFT JOIN percursos p USING(id_evento) LEFT JOIN contagem c USING(id_evento)
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('d01','Conclusões sem distância positiva','BLOQUEIO','Revisar unidade e coluna da distância. O total do panorama permanece íntegro.'),
    ('d02','42–42,2 km de rua sem percurso correspondente','BLOQUEIO','Confirmar rua individual, modalidade e homologação. Pode ser revezamento, trail ou erro de distância.'),
    ('d03','Percurso de maratona sem conclusões de 42 km','REVISÃO','Checar se houve 42 km, se o resultado foi carregado e se a distância foi lida corretamente.'),
    ('d04','Resultados de rua com 43 km ou mais','REVISÃO','Validar unidade, ultramaratona e distância no regulamento.'),
    ('d05','Distância de cadastro nula, zerada ou acima de 1.000 km','REVISÃO','Conferir unidade e possíveis dígitos concatenados.'),
    ('d06','Ritmo extremo em 1 a 42,2 km de rua','REVISÃO','Abaixo de 2 ou acima de 30 min/km. Investigar a prova, sem excluir automaticamente.'),
    ('d07','Resultados em prova sem percurso cadastrado','REVISÃO','Comparar o cadastro com o regulamento e a classificação.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'd01' THEN CASE WHEN b.sem_km>0 THEN 1 ELSE 0 END
      WHEN 'd02' THEN CASE WHEN b.tipo_corrida='rua' AND b.maratonistas>0 AND b.maratona IS NOT TRUE THEN 1 ELSE 0 END
      WHEN 'd03' THEN CASE WHEN b.tipo_corrida='rua' AND b.maratona AND b.maratonistas=0 AND b.ativo AND coalesce(lower(b.status_evento),'') NOT IN ('cancelado','adiado') THEN 1 ELSE 0 END
      WHEN 'd04' THEN CASE WHEN b.tipo_corrida='rua' AND b.longa>0 THEN 1 ELSE 0 END
      WHEN 'd05' THEN CASE WHEN b.revisar THEN 1 ELSE 0 END
      WHEN 'd06' THEN CASE WHEN b.tipo_corrida='rua' AND b.ritmo>0 THEN 1 ELSE 0 END
      WHEN 'd07' THEN CASE WHEN b.conclusoes>0 AND b.distancias IS NULL THEN 1 ELSE 0 END
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, b.conclusoes AS peso, jsonb_build_object('id_evento',b.id_evento,'prova',b.nome_evento,'data',b.data_final,'cadastro',b.distancias,'km_resultados',b.resultados,'sem_km',b.sem_km,'conclusoes_42',b.maratonistas,'longas',b.longa,'ritmo_extremo',b.ritmo,'conclusoes',b.conclusoes) AS item,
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

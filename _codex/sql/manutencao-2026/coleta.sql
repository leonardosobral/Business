-- 08 · Coleta, vínculos e duplicidades | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- Links comparados sem expor parâmetros. Fila sem coleta restrita aos ativos não cancelados nem adiados. Coleta bruta e conclusões são conjuntos distintos.
-- Cada regra tem o total integral repetido em todos os lotes. Não somar as regras.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS corte
), eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.cod_cidade,e.id_localidade,e.data_final,e.data_inicial,
        e.tipo_corrida,e.ativo,e.status_evento,e.organizador,e.tag,e.url_resultado,e.url_inscricao,e.url_hotsite,
        e.valor_inscricao,e.resultado_completo,e.id_agrega_evento
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte
), volumes AS (
 SELECT r.id_evento,count(*) AS brutos,count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS conclusoes
 FROM public.tb_resultados r JOIN eventos e USING(id_evento) GROUP BY r.id_evento
), servicos AS (
 SELECT f.id_evento,count(DISTINCT f.id_fornecedor) AS cronos FROM public.tb_evento_corridas_fornecedores f
 WHERE f.id_fornecedor_tipo=2 GROUP BY f.id_evento
), processamento AS (
 SELECT DISTINCT ON (p.id_evento) p.id_evento,p.erro_execucao
 FROM public.tb_resultados_processa p JOIN eventos e USING(id_evento)
 ORDER BY p.id_evento,p.data_processamento_inicial DESC NULLS LAST,p.data_processamento_final DESC NULLS LAST,p.erro_execucao DESC NULLS LAST
), base AS MATERIALIZED (
 SELECT e.*,e.id_evento AS chave,coalesce(v.conclusoes,0) AS conclusoes,coalesce(v.brutos,0) AS coletados,
    p.erro_execucao,s.cronos,a.tipo_agregacao,
    e.ativo IS TRUE AND coalesce(lower(trim(e.status_evento)),'') NOT IN ('cancelado','adiado') AS previsto,
    count(*) OVER(PARTITION BY nullif(trim(e.url_resultado),'')) AS links,
    count(*) OVER(PARTITION BY e.id_agrega_evento) AS agregados,
    count(*) OVER(PARTITION BY e.data_final,upper(trim(e.estado)),upper(trim(e.cidade)),upper(trim(e.nome_evento))) AS repetidos
 FROM eventos e LEFT JOIN volumes v USING(id_evento)
 LEFT JOIN processamento p USING(id_evento) LEFT JOIN servicos s USING(id_evento)
 LEFT JOIN public.tb_agrega_eventos a ON a.id_agrega_evento=e.id_agrega_evento
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('v01','Mesmo nome, data, cidade e UF','REVISÃO','Conferir IDs e se as edições são distintas. Não somar calendários duplicados.'),
    ('v02','Link de resultado compartilhado','REVISÃO','Comparar o destino e as distâncias. Um cronometrista pode usar o mesmo link para mais de uma prova.'),
    ('v03','Mais de uma edição no mesmo agrupador','REVISÃO','Conferir vínculos no Business. Não selecionar pares ambíguos.'),
    ('v04','Cancelada ou adiada com conclusões','REVISÃO','Revisar data, status e origem da classificação.'),
    ('v05','Último processamento com erro','REVISÃO','Revisar o último processamento e a completude antes de importar novamente.'),
    ('v06','Há coleta, mas nenhuma conclusão válida','REVISÃO','Checar homologação, status e se a coleta contém apenas inscritos.'),
    ('v07','Link disponível sem coleta','COBERTURA','Conferir a classificação e priorizar a coleta.'),
    ('v08','Sem coleta e sem link de resultado','COBERTURA','Pesquisar a realização e a cronometragem. Não presumir que a prova aconteceu.'),
    ('v09','Vários fornecedores de cronometragem','REVISÃO','Confirmar o fornecedor correto antes de usar a classificação.'),
    ('v10','Resultado marcado como incompleto','REVISÃO','Conferir no site oficial se há baterias ou distâncias pendentes.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'v01' THEN CASE WHEN b.repetidos>1 THEN 1 ELSE 0 END
      WHEN 'v02' THEN CASE WHEN nullif(trim(b.url_resultado),'') IS NOT NULL AND trim(b.url_resultado)<>'https://www.tfsports.com.br/resultados/' AND b.links>1 THEN 1 ELSE 0 END
      WHEN 'v03' THEN CASE WHEN b.id_agrega_evento>0 AND coalesce(lower(b.tipo_agregacao),'')<>'circuito' AND b.agregados>1 THEN 1 ELSE 0 END
      WHEN 'v04' THEN CASE WHEN b.conclusoes>0 AND lower(trim(b.status_evento)) IN ('cancelado','adiado') THEN 1 ELSE 0 END
      WHEN 'v05' THEN CASE WHEN b.erro_execucao THEN 1 ELSE 0 END
      WHEN 'v06' THEN CASE WHEN b.coletados>0 AND b.conclusoes=0 THEN 1 ELSE 0 END
      WHEN 'v07' THEN CASE WHEN b.previsto AND b.coletados=0 AND nullif(trim(b.url_resultado),'') IS NOT NULL THEN 1 ELSE 0 END
      WHEN 'v08' THEN CASE WHEN b.previsto AND b.coletados=0 AND nullif(trim(b.url_resultado),'') IS NULL THEN 1 ELSE 0 END
      WHEN 'v09' THEN CASE WHEN b.cronos>1 THEN 1 ELSE 0 END
      WHEN 'v10' THEN CASE WHEN b.conclusoes>0 AND b.resultado_completo IS FALSE THEN 1 ELSE 0 END
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, b.conclusoes AS peso, jsonb_build_object('id_evento',b.id_evento,'prova',b.nome_evento,'data',b.data_final,'cidade',b.cidade,'uf',b.estado,'coletados',b.coletados,'agrupador',b.id_agrega_evento,'status',b.status_evento,'cronos',b.cronos,'conclusoes',b.conclusoes) AS item,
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

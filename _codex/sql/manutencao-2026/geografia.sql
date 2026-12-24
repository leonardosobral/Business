-- 02 · Cidade, UF e chaves da carga | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- A carga usa cidade e UF, sem remover acentos. A sugestão só aparece para uma chave normalizada única dentro da UF.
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
), locais AS (
 SELECT upper(estado) AS uf,upper(nome_cidade) AS cidade,min(id_localidade) AS id_bi,count(*) AS qtd
 FROM public.tbbi_dim_localidade WHERE nome_pais='Brasil' GROUP BY 1,2
), sugestoes AS (
 SELECT upper(estado) AS uf,regexp_replace(translate(upper(nome_cidade),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ','AAAAAEEEEIIIIOOOOOUUUUCN'),'[^A-Z0-9]+','','g') AS municipio,
        min(id_localidade) AS ref, min(nome_cidade) AS nome
 FROM public.tbbi_dim_localidade WHERE nome_pais='Brasil' GROUP BY 1,2 HAVING count(*)=1
), base AS MATERIALIZED (
 SELECT e.*,e.id_evento AS chave,coalesce(v.conclusoes,0) AS conclusoes,l.id_bi,l.qtd,
   ci.id_localidade AS cod_ref, ci.uf AS cod_uf, ci.nome_cidade AS cod_nome,
   li.nome_cidade AS local_nome,li.uf AS local_uf,li.cod_cidade AS local_cod,
   su.nome AS sugestao,su.ref AS candidato
 FROM eventos e LEFT JOIN volumes v USING(id_evento)
 LEFT JOIN locais l ON l.uf=upper(e.estado) AND l.cidade=upper(e.cidade)
 LEFT JOIN public.tb_cidades ci ON ci.cod_cidade=e.cod_cidade
 LEFT JOIN public.tb_cidades li ON li.id_localidade=e.id_localidade
 LEFT JOIN sugestoes su ON su.uf=upper(trim(e.estado)) AND su.municipio=regexp_replace(translate(upper(e.cidade),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ','AAAAAEEEEIIIIOOOOOUUUUCN'),'[^A-Z0-9]+','','g')
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('g01','Sem cidade no Brasil','BLOQUEIO','Consultar o regulamento ou o endereço de largada. Confirmar município e UF.'),
    ('g02','UF ausente ou inválida','BLOQUEIO','Conferir UF com endereço e município.'),
    ('g03','Localidade sem correspondência única na carga','BLOQUEIO','Usar a sugestão por cidade e UF como pista. Conferir grafia e dimensão BI.'),
    ('g04','Localidade do cadastro ausente','REVISÃO','Conferir a chave com a cidade e a UF, inclusive em eventos sem resultados.'),
    ('g05','ID de localidade ou município em conflito','BLOQUEIO','Confrontar chaves do evento, UF e dimensão. Não escolher entre cidades homônimas pelo nome.'),
    ('g06','Município sem código IBGE','COBERTURA','Checar o código sugerido pelo vínculo existente. A carga BI usa nome e UF.'),
    ('g07','Cidade preenchida fora do BI, sem conclusões','REVISÃO','Corrigir cadastro antes de nova coleta.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'g01' THEN CASE WHEN nullif(trim(b.cidade),'') IS NULL THEN 1 ELSE 0 END
      WHEN 'g02' THEN CASE WHEN coalesce(b.estado,'') NOT IN ('AC','AL','AP','AM','BA','CE','DF','ES','GO','MA','MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN','RS','RO','RR','SC','SP','SE','TO') THEN 1 ELSE 0 END
      WHEN 'g03' THEN CASE WHEN b.conclusoes>0 AND coalesce(b.qtd,0)<>1 THEN 1 ELSE 0 END
      WHEN 'g04' THEN CASE WHEN coalesce(b.id_localidade,0)=0 THEN 1 ELSE 0 END
      WHEN 'g05' THEN CASE WHEN (coalesce(b.id_localidade,0)<>0 AND (b.local_nome IS NULL OR b.local_uf IS DISTINCT FROM upper(trim(b.estado)) OR (b.id_bi IS NOT NULL AND b.id_localidade<>b.id_bi)))
       OR (coalesce(b.cod_cidade,0)<>0 AND (b.cod_ref IS NULL OR b.cod_uf IS DISTINCT FROM upper(trim(b.estado)) OR b.cod_ref<>coalesce(b.id_bi,b.candidato,nullif(b.id_localidade,0)))) THEN 1 ELSE 0 END
      WHEN 'g06' THEN CASE WHEN coalesce(b.cod_cidade,0)=0 THEN 1 ELSE 0 END
      WHEN 'g07' THEN CASE WHEN b.conclusoes=0 AND nullif(trim(b.cidade),'') IS NOT NULL AND coalesce(b.qtd,0)<>1 THEN 1 ELSE 0 END
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, b.conclusoes AS peso, CASE WHEN f.codigo='g06' THEN jsonb_build_object('id_evento',b.id_evento,'cidade',b.cidade,'uf',b.estado,'ibge_por_id',b.local_cod,'conclusoes',b.conclusoes) ELSE jsonb_build_object('id_evento',b.id_evento,'prova',b.nome_evento,'data',b.data_final,'cidade',b.cidade,'uf',b.estado,'localidade',b.id_localidade,'cod_cidade',b.cod_cidade,'cidade_por_id',b.local_nome,'uf_por_id',b.local_uf,'cidade_por_codigo',b.cod_nome,'uf_por_codigo',b.cod_uf,'id_bi',b.id_bi,'sugestao',b.sugestao,'id_candidato',b.candidato,'ibge_por_id',b.local_cod,'conclusoes',b.conclusoes) END AS item,
        row_number() OVER(PARTITION BY f.codigo ORDER BY b.conclusoes DESC NULLS LAST,b.id_evento) AS pos
 FROM base b JOIN ocorrencias f ON b.chave=f.ref WHERE f.n>0
), lotes AS (
 SELECT codigo, 1+(pos-1)/80 AS lote, sum(n) AS qtd,sum(peso) AS peso,
        jsonb_agg(item ORDER BY pos) AS itens
 FROM fila GROUP BY codigo,1+(pos-1)/80
), cobertura AS (
 SELECT count(*)::bigint AS universo,
        count(*) FILTER (WHERE nullif(trim(cidade),'') IS NOT NULL)::bigint AS g01,
        count(*) FILTER (WHERE estado IN ('AC','AL','AP','AM','BA','CE','DF','ES','GO','MA','MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN','RS','RO','RR','SC','SP','SE','TO'))::bigint AS g02
 FROM base
)
SELECT r.codigo,r.regra,r.nivel,'provas' AS unidade,
       coalesce(sum(l.qtd) OVER(PARTITION BY r.codigo),0)::bigint AS total,
       sum(l.peso) OVER(PARTITION BY r.codigo)::bigint AS impacto,
       c.universo, CASE r.codigo WHEN 'g01' THEN c.g01 WHEN 'g02' THEN c.g02 END AS atendidos,
       r.acao,j.corte,coalesce(l.lote,1) AS lote,coalesce(l.itens,'[]'::jsonb) AS itens
FROM regras r CROSS JOIN janela j CROSS JOIN cobertura c LEFT JOIN lotes l USING(codigo)
ORDER BY r.codigo,l.lote

-- 03 · Organizadores e nomes de referência | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- Inteligência de mercado interna. Sem uso editorial ou bloqueio de publicação. Vínculo por nome_original. Fornecedor tipo 1 é evidência auxiliar.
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
), originais AS (
 SELECT nome_original,min(nome_padrao) AS padrao, count(*) AS registros,
   count(distinct nullif(trim(nome_padrao),'')) AS padroes
 FROM public.tbbi_dim_organizacao_2026 GROUP BY nome_original
), mapa AS (
 SELECT regexp_replace(translate(upper(nome),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ','AAAAAEEEEIIIIOOOOOUUUUCN'),'[^A-Z0-9]+','','g') AS k,count(DISTINCT nome_padrao) AS n,min(nome_padrao) AS sugestao
 FROM (SELECT nome_original AS nome,nome_padrao FROM public.tbbi_dim_organizacao_2026
       UNION SELECT nome_padrao,nome_padrao FROM public.tbbi_dim_organizacao_2026) m
 WHERE nullif(trim(nome_padrao),'') IS NOT NULL GROUP BY 1
), fornecedores AS (
 SELECT ef.id_evento,count(DISTINCT ef.id_fornecedor) AS parceiros,
   string_agg(DISTINCT f.nome_fornecedor,' / ' ORDER BY f.nome_fornecedor) AS nomes
 FROM public.tb_evento_corridas_fornecedores ef LEFT JOIN public.tb_fornecedores f USING(id_fornecedor)
 WHERE ef.id_fornecedor_tipo=1 GROUP BY ef.id_evento
), origem AS MATERIALIZED (
 SELECT e.*,e.id_evento AS chave,coalesce(v.conclusoes,0) AS conclusoes,
   o.padrao,o.padroes,o.registros,f.nomes,f.parceiros,regexp_replace(translate(upper(e.organizador),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ','AAAAAEEEEIIIIOOOOOUUUUCN'),'[^A-Z0-9]+','','g') AS k
 FROM eventos e LEFT JOIN volumes v USING(id_evento)
 LEFT JOIN originais o ON o.nome_original=e.organizador
 LEFT JOIN fornecedores f ON f.id_evento=e.id_evento
), base AS MATERIALIZED (
 SELECT o.*,m.n,CASE WHEN m.n=1 AND length(o.k)>=3 THEN m.sugestao END AS sugestao,
   nullif(trim(o.organizador),'') IS NULL AS vazio,
   coalesce(o.k,'') IN ('','NAOINFORMADO','NAOCADASTRADO','DUVIDAS','NA','SEMINFORMACAO','ORGANIZADOR','AINFORMAR') AS generico,
   count(*) OVER(PARTITION BY o.k) AS ocorrencias
 FROM origem o LEFT JOIN mapa m ON m.k=o.k
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('o01','Organizador em branco','COBERTURA','Checar o fornecedor formal, regulamento e site oficial. Separar organizador de cronometragem e venda.'),
    ('o02','Texto genérico no organizador','COBERTURA','Buscar o responsável real pelo evento e a fonte.'),
    ('o03','Organizador preenchido sem vínculo exato no BI','COBERTURA','Cadastrar o nome original na dimensão após confirmar a entidade. A sugestão ignora caixa, acentos e pontuação.'),
    ('o04','Mapeamento ambíguo ou sem nome padrão','REVISÃO','Revisar a dimensão com o DBA. Uma chave original deve resolver um registro.'),
    ('o05','Mais de um padrão para a grafia normalizada','REVISÃO','Distinguir homônimos, empresas diferentes e grafias variantes com o site e o regulamento.'),
    ('o06','Mais de um fornecedor de organização','REVISÃO','Verificar se existe coorganização, sem excluir parceiros válidos.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'o01' THEN CASE WHEN b.vazio THEN 1 ELSE 0 END
      WHEN 'o02' THEN CASE WHEN NOT b.vazio AND b.generico THEN 1 ELSE 0 END
      WHEN 'o03' THEN CASE WHEN NOT b.vazio AND b.registros IS NULL THEN 1 ELSE 0 END
      WHEN 'o04' THEN CASE WHEN b.registros IS NOT NULL AND (b.padroes<>1 OR b.registros<>1) THEN 1 ELSE 0 END
      WHEN 'o05' THEN CASE WHEN NOT b.generico AND b.n>1 THEN 1 ELSE 0 END
      WHEN 'o06' THEN CASE WHEN b.parceiros>1 THEN 1 ELSE 0 END
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, b.conclusoes AS peso, jsonb_build_object('id_evento',b.id_evento,'prova',b.nome_evento,'data',b.data_final,'cidade',b.cidade,'uf',b.estado,'organizador',b.organizador,'padrao_bi',b.padrao,'sugestao',b.sugestao,'fornecedor',b.nomes,'provas_mesma_grafia',CASE WHEN NOT b.generico THEN b.ocorrencias END,'conclusoes',b.conclusoes) AS item,
        row_number() OVER(PARTITION BY f.codigo ORDER BY b.conclusoes DESC NULLS LAST,b.id_evento) AS pos
 FROM base b JOIN ocorrencias f ON b.chave=f.ref WHERE f.n>0
), lotes AS (
 SELECT codigo, 1+(pos-1)/80 AS lote, sum(n) AS qtd,sum(peso) AS peso,
        jsonb_agg(item ORDER BY pos) AS itens
 FROM fila GROUP BY codigo,1+(pos-1)/80
), cobertura AS (
 SELECT count(*)::bigint AS universo,
        count(*) FILTER (WHERE NOT vazio)::bigint AS o01,
        count(*) FILTER (WHERE NOT vazio AND NOT generico AND registros=1 AND padroes=1)::bigint AS o03
 FROM base
)
SELECT r.codigo,r.regra,r.nivel,'provas' AS unidade,
       coalesce(sum(l.qtd) OVER(PARTITION BY r.codigo),0)::bigint AS total,
       sum(l.peso) OVER(PARTITION BY r.codigo)::bigint AS impacto,
       c.universo, CASE r.codigo WHEN 'o01' THEN c.o01 WHEN 'o03' THEN c.o03 END AS atendidos,
       r.acao,j.corte,coalesce(l.lote,1) AS lote,coalesce(l.itens,'[]'::jsonb) AS itens
FROM regras r CROSS JOIN janela j CROSS JOIN cobertura c LEFT JOIN lotes l USING(codigo)
ORDER BY r.codigo,l.lote

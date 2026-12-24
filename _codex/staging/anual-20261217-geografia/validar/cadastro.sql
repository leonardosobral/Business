-- 01 · País, datas e calendário | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- País verificado antes de BR. Sem as duas datas, revisar ativos de qualquer ano. Preços são apenas cobertura do campo.
-- Cada regra tem o total integral repetido em todos os lotes. Não somar as regras.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS corte
), base AS MATERIALIZED (
 SELECT e.id_evento AS chave,e.id_evento,e.nome_evento,e.pais,e.estado,e.cidade,e.data_inicial,e.data_final,e.tag,
   e.tipo_corrida,e.status_evento,e.ativo,e.valor_inscricao,
   CASE WHEN e.pais='BR' THEN true ELSE false END AS brasileira,
   EXISTS(SELECT 1 FROM public.tb_paises_iso3166 p WHERE p.cod_alpha2=e.pais) AS pais_iso,
   count(*) OVER(PARTITION BY lower(trim(e.tag))) AS tags,
   NULL::bigint AS conclusoes
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND (coalesce(e.data_final,e.data_inicial) BETWEEN j.inicio AND j.corte
    OR (e.data_final IS NULL AND e.data_inicial IS NULL))
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('a01','País ausente','BLOQUEIO','Confirmar o país pelo regulamento antes de incluir no Brasil.'),
    ('a02','Cód. de país fora do padrão','BLOQUEIO','Conferir código ISO e país real. Não presumir Brasil.'),
    ('a03','Data ausente ou invertida','BLOQUEIO','Consultar calendário oficial e verificar o ano de encerramento.'),
    ('a04','Nome do evento ausente','BLOQUEIO','Conferir o nome oficial e a edição.'),
    ('a05','Tag ausente, repetida ou com espaços','REVISÃO','Conferir a página do evento e as possíveis duplicidades antes de mudar uma URL.'),
    ('a06','Tipo de corrida fora do padrão','REVISÃO','Checar tipo, modalidade e percurso.'),
    ('a07','Nome sugere treino, trail ou triatlo','REVISÃO','Validar regulamento e superfície. Pode ser uma marca ou evento misto.'),
    ('a08','Preço nulo, zero ou simbólico em prova ativa','COBERTURA','Buscar lote geral. Distinguir gratuidade, desconto e cadastro ausente.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'a01' THEN CASE WHEN nullif(trim(b.pais),'') IS NULL THEN 1 ELSE 0 END
      WHEN 'a02' THEN CASE WHEN nullif(trim(b.pais),'') IS NOT NULL AND (NOT b.pais_iso OR b.pais !~ '^[A-Z]{2}$') THEN 1 ELSE 0 END
      WHEN 'a03' THEN CASE WHEN (b.brasileira OR NOT b.pais_iso) AND (b.data_inicial IS NULL OR b.data_final IS NULL OR b.data_inicial>b.data_final) THEN 1 ELSE 0 END
      WHEN 'a04' THEN CASE WHEN b.brasileira AND nullif(trim(b.nome_evento),'') IS NULL THEN 1 ELSE 0 END
      WHEN 'a05' THEN CASE WHEN b.brasileira AND (nullif(trim(b.tag),'') IS NULL OR b.tag ~ '[[:space:]]' OR b.tags>1) THEN 1 ELSE 0 END
      WHEN 'a06' THEN CASE WHEN b.brasileira AND coalesce(b.tipo_corrida,'') NOT IN ('rua','trail','triatlo','treino') THEN 1 ELSE 0 END
      WHEN 'a07' THEN CASE WHEN b.brasileira AND ((b.nome_evento ~* '\m(treino|treinão|treinao)\M' AND b.tipo_corrida IS DISTINCT FROM 'treino')
       OR (b.nome_evento ~* '\m(trail|trilha)\M' AND b.tipo_corrida IS DISTINCT FROM 'trail')
       OR (b.nome_evento ~* '\m(triathlon|triatlo)\M' AND b.tipo_corrida IS DISTINCT FROM 'triatlo')) THEN 1 ELSE 0 END
      WHEN 'a08' THEN CASE WHEN b.brasileira AND b.ativo AND coalesce(lower(b.status_evento),'') NOT IN ('cancelado','adiado') AND coalesce(b.valor_inscricao,0)<=0.01 THEN 1 ELSE 0 END
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, b.conclusoes AS peso, jsonb_build_object('id_evento',b.id_evento,'prova',b.nome_evento,'data',b.data_final,'inicio',b.data_inicial,'pais',b.pais,'cidade',b.cidade,'uf',b.estado,'tipo',b.tipo_corrida,'tag',b.tag,'valor',b.valor_inscricao,'status',b.status_evento) AS item,
        row_number() OVER(PARTITION BY f.codigo ORDER BY b.conclusoes DESC NULLS LAST,b.id_evento) AS pos
 FROM base b JOIN ocorrencias f ON b.chave=f.ref WHERE f.n>0
), lotes AS (
 SELECT codigo, 1+(pos-1)/80 AS lote, sum(n) AS qtd,sum(peso) AS peso,
        jsonb_agg(item ORDER BY pos) AS itens
 FROM fila GROUP BY codigo,1+(pos-1)/80
), cobertura AS (
 SELECT count(*)::bigint AS universo,
        count(*) FILTER (WHERE nullif(trim(pais),'') IS NOT NULL)::bigint AS a01
 FROM base
)
SELECT r.codigo,r.regra,r.nivel,'provas' AS unidade,
       coalesce(sum(l.qtd) OVER(PARTITION BY r.codigo),0)::bigint AS total,
       sum(l.peso) OVER(PARTITION BY r.codigo)::bigint AS impacto,
       c.universo, CASE r.codigo WHEN 'a01' THEN c.a01 END AS atendidos,
       r.acao,j.corte,coalesce(l.lote,1) AS lote,coalesce(l.itens,'[]'::jsonb) AS itens
FROM regras r CROSS JOIN janela j CROSS JOIN cobertura c LEFT JOIN lotes l USING(codigo)
ORDER BY r.codigo,l.lote

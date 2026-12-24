-- 05 · Faixa da categoria e idade em 31/12 | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- As regras se sobrepõem. Nascimento plausível em 31/12 tem prioridade. Só aceitar faixa integral. Até 19, décadas de 20 a 69 e 70+. Referência anterior separa menores de 14 e 14–19, depois quinquênios até 69 e 70+.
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
), amplitude AS (
 SELECT *, lower(faixa) AS li, upper(faixa)-1 AS ls,
   NOT isempty(faixa) AND lower(faixa) BETWEEN 0 AND 120 AND (upper(faixa) IS NULL OR upper(faixa)<=121) AS ok
 FROM rotulos
), grupos AS (
 SELECT id_evento,sum(n) AS concluintes,
  sum(n-nascimento_ok) FILTER(WHERE (ok AND (li>=70 OR ls<20 OR (li>=20 AND ls<70 AND li/10=ls/10))) IS NOT TRUE) AS sem_decada,
  sum(n-nascimento_ok) FILTER(WHERE (ok AND (li>=70 OR ls<14 OR (li>=14 AND ls<20) OR (li>=20 AND ls<70 AND li/5=ls/5))) IS NOT TRUE) AS sem_cinco,
  sum(n) FILTER(WHERE faixa IS NULL) AS sem_faixa,
  sum(nascimento_ok) FILTER(WHERE faixa IS NULL) AS sem_faixa_com_nascimento,
  sum(n-nascimento_ok) FILTER(WHERE faixa IS NULL AND NOT explicita) AS indeterminada,
  sum(n) FILTER(WHERE faixa IS NULL AND explicita) AS recuperavel,
  sum(n) FILTER(WHERE faixa IS NOT NULL AND (isempty(faixa) OR lower(faixa)<0 OR lower(faixa)>120 OR upper(faixa)>121 OR upper(faixa)<=0 OR (lower_inf(faixa) AND upper_inf(faixa)))) AS invalida,
  sum(n) FILTER(WHERE explicita AND lower(faixa)=minimo AND upper(faixa)=maximo) AS teto,
  sum(n) FILTER(WHERE explicita AND faixa IS NOT NULL AND (lower(faixa) IS DISTINCT FROM minimo OR upper(faixa) IS DISTINCT FROM maximo+1)
          AND (lower(faixa) IS DISTINCT FROM minimo OR upper(faixa) IS DISTINCT FROM maximo)) AS faixa_divergente,
  sum(nascimento_ruim) AS data_invalida,sum(conflito) AS conflitos
 FROM amplitude GROUP BY id_evento
), base AS MATERIALIZED (
 SELECT g.*,e.id_evento AS chave,e.data_final,e.nome_evento FROM grupos g JOIN eventos e USING(id_evento)
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('i01','Todos os resultados sem faixa da categoria','COBERTURA','Acompanhar a cobertura bruta. Ver recortes abaixo e categorias na lista específica.'),
    ('i02','Sem faixa, com nascimento plausível','COBERTURA','A idade em 31/12 é utilizável para gerações. Não inventar a categoria original.'),
    ('i03','Sem faixa nem nascimento utilizável, sem rótulo simples','REVISÃO','Buscar a classificação por categoria com a cronometragem. Se não houver, documentar a limitação.'),
    ('i04','Rótulo numérico simples sem faixa','BLOQUEIO','Conferir no regulamento se os dois números indicam idades inclusivas. Ver fila de rótulos.'),
    ('i05','Faixa vazia ou incompatível com 0–120 anos','BLOQUEIO','Revisar importação e limites. Uma categoria aberta pode ser legítima.'),
    ('i06','Possível perda do último ano da faixa','BLOQUEIO','Uma faixa de 40 a 44 inclusive precisa de [40,45). Conferir rótulos e regulamento.'),
    ('i07','Outros conflitos do rótulo com a faixa','REVISÃO','Conferir regra da categoria e mapeamento do DBA.'),
    ('i08','Nascimento futuro ou idade fora de 0–120','REVISÃO','Conferir dia, mês, ano e datas padrão da importação.'),
    ('i09','Idade em 31/12 fora da categoria','REVISÃO','Verificar se o organizador usou idade no dia da prova ou no ano.'),
    ('i10','Sem classificação nas faixas de dez anos','COBERTURA','Priorizar estas provas na recoleta. Buscar idade ou categoria específica, mantendo o que não for demonstrável na base.'),
    ('i11','Sem classificação nas faixas de cinco anos','COBERTURA','Comparar com a cobertura por década. A mesma prova pode ter categorias válidas de dez anos.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'i01' THEN b.sem_faixa
      WHEN 'i02' THEN b.sem_faixa_com_nascimento
      WHEN 'i03' THEN b.indeterminada
      WHEN 'i04' THEN b.recuperavel
      WHEN 'i05' THEN b.invalida
      WHEN 'i06' THEN b.teto
      WHEN 'i07' THEN b.faixa_divergente
      WHEN 'i08' THEN b.data_invalida
      WHEN 'i09' THEN b.conflitos
      WHEN 'i10' THEN b.sem_decada
      WHEN 'i11' THEN b.sem_cinco
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, f.n AS peso, jsonb_build_object('id_evento',b.id_evento,'prova',b.nome_evento,'data',b.data_final,'conclusoes',b.concluintes,'percentual',round(100*f.n/b.concluintes,2),'afetados',f.n) || CASE WHEN f.codigo='i10' THEN jsonb_build_object('sem_idade_ou_faixa',coalesce(b.sem_faixa,0)-coalesce(b.sem_faixa_com_nascimento,0),'fora_de_dez',coalesce(b.sem_decada,0),'ganho_por_decada',coalesce(b.sem_cinco,0)-coalesce(b.sem_decada,0)) ELSE '{}'::jsonb END AS item,
        row_number() OVER(PARTITION BY f.codigo ORDER BY f.n DESC NULLS LAST,b.id_evento) AS pos
 FROM base b JOIN ocorrencias f ON b.chave=f.ref WHERE f.n>0
), lotes AS (
 SELECT codigo, 1+(pos-1)/80 AS lote, sum(n) AS qtd,sum(peso) AS peso,
        jsonb_agg(item ORDER BY pos) AS itens
 FROM fila GROUP BY codigo,1+(pos-1)/80
), cobertura AS (
 SELECT coalesce(sum(concluintes),0)::bigint AS universo,
        coalesce(sum(concluintes-coalesce(sem_faixa,0)),0)::bigint AS i01,
        coalesce(sum(concluintes-coalesce(sem_decada,0)),0)::bigint AS i10,
        coalesce(sum(concluintes-coalesce(sem_cinco,0)),0)::bigint AS i11
 FROM base
)
SELECT r.codigo,r.regra,r.nivel,'resultados' AS unidade,
       coalesce(sum(l.qtd) OVER(PARTITION BY r.codigo),0)::bigint AS total,
       sum(l.peso) OVER(PARTITION BY r.codigo)::bigint AS impacto,
       c.universo, CASE r.codigo WHEN 'i01' THEN c.i01 WHEN 'i10' THEN c.i10 WHEN 'i11' THEN c.i11 END AS atendidos,
       r.acao,j.corte,coalesce(l.lote,1) AS lote,coalesce(l.itens,'[]'::jsonb) AS itens
FROM regras r CROSS JOIN janela j CROSS JOIN cobertura c LEFT JOIN lotes l USING(codigo)
ORDER BY r.codigo,l.lote

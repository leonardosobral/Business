-- 27/12/2026 · Alterações de cadastros e sinais de qualidade nas provas do período
-- Comparar 23/12 com 27/12. Para reutilizar, revisar as versões, os cortes e o último dia de consulta na origem.
-- Domingo é parcial. Os alertas das provas que mudaram de agrupador podem ser anteriores ao novo vínculo.
-- Verificar nas fontes. Cada sinal é independente e pode coincidir com outro na mesma linha.
-- Alterações entre calendários físicos, incluindo a extensão até 26/12 nos dois anos.
-- A 2025 já guardava os dados do ano todo. Só na_janela define o universo comparável.
-- 23 a 27/12 de 2026 também consultam a origem, inclusive o domingo parcial, fora da edição.
-- Classificação individual usada só para contar sinais, sem dados pessoais na saída.
WITH anterior AS (
 SELECT * FROM estudo.edicoes_2025_2026_20261223 WHERE na_janela
), nova AS (
 SELECT * FROM estudo.edicoes_2025_2026_20261227 WHERE na_janela
), dif AS (
 SELECT coalesce(a.id_evento,n.id_evento) id_evento,
        coalesce(n.data_final,a.data_final) AS dia_base,
        coalesce(n.nome_evento,a.nome_evento) AS nome_base,
        coalesce(a.concluintes,0) AS de,coalesce(n.concluintes,0) AS para,
        CASE WHEN n.id_evento IS NULL THEN 'saiu'
             WHEN a.id_evento IS NULL AND n.data_final>make_date(n.ano,12,22) THEN 'extensao'
             WHEN a.id_evento IS NULL THEN 'entrou'
             WHEN (a.registros_coletados,a.concluintes,a.percursos,a.feminino,a.origem_oficial)
                    IS DISTINCT FROM (n.registros_coletados,n.concluintes,n.percursos,n.feminino,n.origem_oficial) THEN 'resultados'
             WHEN (to_jsonb(a)-'id_agrega_evento'-'tipo_agregacao')=(to_jsonb(n)-'id_agrega_evento'-'tipo_agregacao') THEN 'vinculo'
             ELSE 'cadastro' END AS motivo,
        a.id_agrega_evento IS DISTINCT FROM n.id_agrega_evento AND n.id_evento IS NOT NULL AND a.id_evento IS NOT NULL AS novo_vinculo
 FROM anterior a FULL JOIN nova n USING(id_evento)
 WHERE to_jsonb(a) IS DISTINCT FROM to_jsonb(n)
), ids AS (
 SELECT id_evento FROM dif UNION
 SELECT id_evento FROM public.tb_evento_corridas
 WHERE ativo AND pais='BR' AND data_final BETWEEN DATE '2026-12-23' AND DATE '2026-12-27'
), bi AS (
 SELECT upper(estado) uf,upper(nome_cidade) cidade,min(id_localidade) ref,count(*) n
 FROM public.tbbi_dim_localidade WHERE nome_pais='Brasil' GROUP BY 1,2
), ev AS MATERIALIZED (
 SELECT i.id_evento,coalesce(e.nome_evento,d.nome_base) prova,coalesce(e.data_final,d.dia_base) dia,
        e.cidade,e.estado,e.tipo_corrida,coalesce(d.motivo,CASE WHEN e.data_final=DATE '2026-12-27' THEN 'domingo' ELSE 'origem' END) motivo,
        d.de,d.para,d.novo_vinculo,
        e.id_localidade,li.nome_cidade AS municipio_por_id,li.uf AS uf_por_id,
        (e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2025-01-01' AND DATE '2026-12-27') IS TRUE AS vigente,
        nullif(trim(e.url_resultado),'') IS NOT NULL AS link,
        e.resultado_completo AS completo,
        CASE WHEN nullif(trim(e.cidade),'') IS NULL THEN 'sem cidade'
             WHEN coalesce(e.estado,'') NOT IN ('AC','AL','AP','AM','BA','CE','DF','ES','GO','MA','MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN','RS','RO','RR','SC','SP','SE','TO') THEN 'UF'
             WHEN b.n IS DISTINCT FROM 1 THEN 'BI'
             WHEN coalesce(e.id_localidade,0)=0 THEN 'sem id'
             WHEN e.id_localidade<>b.ref OR (coalesce(e.cod_cidade,0)<>0 AND c.id_localidade IS DISTINCT FROM b.ref) THEN 'conflito' END AS geo
 FROM ids i LEFT JOIN dif d USING(id_evento) LEFT JOIN public.tb_evento_corridas e USING(id_evento)
 LEFT JOIN bi b ON b.uf=upper(e.estado) AND b.cidade=upper(e.cidade)
 LEFT JOIN public.tb_cidades li ON li.id_localidade=e.id_localidade
 LEFT JOIN public.tb_cidades c ON c.cod_cidade=e.cod_cidade
), km AS MATERIALIZED (
 SELECT p.id_evento,array_agg(DISTINCT p.percurso_evento ORDER BY p.percurso_evento) FILTER(WHERE lower(trim(p.unidade_de_medida))='km' AND p.percurso_evento>0) kms
 FROM public.tb_evento_corridas_percursos p JOIN ev USING(id_evento)
 GROUP BY p.id_evento
), origem AS MATERIALIZED (
 SELECT e.id_evento,e.tipo_corrida,r.percurso,r.sexo,r.tempo_total,r.tempo_bruto,
        r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AS elegivel,
        r.idade_range faixa,
        r.data_nascimento IS NOT NULL AS tem_nascimento,
        CASE WHEN r.data_nascimento<=e.dia AND extract(year FROM e.dia)-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
             THEN (extract(year FROM e.dia)-extract(year FROM r.data_nascimento))::int END AS idade,
        upper(trim(coalesce(r.nome_categoria,''))) AS categoria,
        CASE WHEN concat_ws(' ',r.modalidade,r.nome_categoria) ~* '\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M' THEN 'grupo'
             WHEN r.nome ~* '\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M' THEN 'nome' END AS r09
 FROM ev e JOIN public.tb_resultados r ON r.id_evento=e.id_evento WHERE e.vigente
), rotulos AS MATERIALIZED (
 SELECT categoria,regexp_match(categoria,'^(?:[MF][ -]?)?([0-9]{2})[ /-]?([0-9]{2})$') limites,
        CASE WHEN categoria ~ '[0-9]' THEN public.extrair_faixa_etaria(categoria)::int4range END AS proposta
 FROM (SELECT DISTINCT categoria FROM origem WHERE elegivel) t
), classificados AS MATERIALIZED (
 SELECT o.*,l.proposta,
        CASE WHEN (l.limites[2])::int-(l.limites[1])::int BETWEEN 1 AND 90 THEN int4range((l.limites[1])::int,(l.limites[2])::int,'[]') END AS explicita,
        (NOT isempty(o.faixa) AND lower(o.faixa) BETWEEN 0 AND 120 AND (upper(o.faixa) IS NULL OR upper(o.faixa)<=121)) IS TRUE AS faixa_ok,
        k.kms
 FROM origem o LEFT JOIN rotulos l USING(categoria) LEFT JOIN km k USING(id_evento)
 WHERE o.elegivel
), res AS (
 SELECT id_evento,count(*) AS validos,
        count(*) FILTER(WHERE tempo_total IS NULL OR tempo_total=TIME '00:00:00') AS sem_tempo,
        count(*) FILTER(WHERE tempo_bruto>TIME '00:00:00' AND tempo_total>tempo_bruto) AS invertido,
        count(*) FILTER(WHERE coalesce(sexo,'') NOT IN ('F','M')) AS sexo_fora_fm,
        count(*) FILTER(WHERE r09='grupo') AS r09_grupo,
        count(*) FILTER(WHERE r09='nome') AS r09_so_nome,
        count(*) FILTER(WHERE coalesce(percurso,0)<=0) AS sem_km,
        count(*) FILTER(WHERE percurso>0 AND NOT EXISTS (
          SELECT 1 FROM unnest(kms) x WHERE x=percurso OR (x BETWEEN 21 AND 21.1 AND percurso BETWEEN 21 AND 21.1)
                   OR (x BETWEEN 42 AND 42.2 AND percurso BETWEEN 42 AND 42.2)
        )) AS km_fora_cadastro,
        array_agg(DISTINCT percurso ORDER BY percurso) AS distancias,
        count(*) FILTER(WHERE tipo_corrida='rua' AND percurso BETWEEN 1 AND 42.2 AND tempo_total>TIME '00:00:00'
            AND extract(epoch FROM tempo_total) NOT BETWEEN percurso*120 AND percurso*1800) AS ritmo_extremo,
        count(*) FILTER(WHERE tem_nascimento AND idade IS NULL) AS nascimento_invalido,
        count(*) FILTER(WHERE NOT faixa_ok AND idade IS NULL) AS sem_idade_ou_faixa,
        count(*) FILTER(WHERE faixa IS NULL) AS faixa_nula,
        count(*) FILTER(WHERE faixa IS NOT NULL AND NOT faixa_ok) AS faixa_invalida,
        count(*) FILTER(WHERE idade IS NOT NULL AND faixa_ok AND NOT (faixa @> idade)) AS conflito_idade,
        count(*) FILTER(WHERE explicita IS NOT NULL AND explicita IS DISTINCT FROM faixa) AS faixa_explicita_divergente,
        count(*) FILTER(WHERE proposta IS NOT NULL AND proposta IS DISTINCT FROM faixa) AS divergencia_funcao,
        count(*) FILTER(WHERE NOT faixa_ok AND categoria ~ '(?:[0-9]{2}[ /–—-]*(?:A|AT[EÉ])?[ /–—-]*[0-9]{2}|[0-9]{2} *\+|AT[EÉ] *[0-9]{2})') AS sinal_faixa_sem_valor,
        (array_agg(DISTINCT categoria ORDER BY categoria) FILTER(WHERE categoria ~ '^[MF0-9 /+–—-]{3,15}$' AND
            (proposta IS DISTINCT FROM faixa OR (NOT faixa_ok AND categoria ~ '[0-9]{2}[^0-9]*[0-9]{2}'))))[1:5] AS exemplos
 FROM classificados GROUP BY 1
), bruto AS (
 SELECT id_evento,count(*) bruto FROM origem GROUP BY 1
)
SELECT e.dia,e.motivo,e.id_evento,e.prova,e.cidade,e.estado,e.geo,e.id_localidade,e.municipio_por_id,e.uf_por_id,e.tipo_corrida,e.link,e.completo,e.de,e.para,e.novo_vinculo,e.vigente,coalesce(b.bruto,0) coletados,coalesce(r.validos,0) elegiveis, k.kms cadastro_km,
       to_jsonb(r)-'id_evento'-'validos' AS indicadores
FROM ev e LEFT JOIN bruto b USING(id_evento) LEFT JOIN km k USING(id_evento) LEFT JOIN res r USING(id_evento)
ORDER BY e.dia DESC,e.id_evento
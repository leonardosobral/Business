-- Conciliação 17/12 · Cidades · derivada da célula 492, revisão 1.
-- Corte em 16/12. Calendário 505/506 e deduções 495 + 502. Complementos operacionais observados na execução.
WITH calendario_pr AS MATERIALIZED (
 SELECT (z->>0)::int AS id_evento,
 (z->>1)::text AS nome_evento,
 (z->>2)::date AS data_final,
 (z->>3)::int AS ano,
 (z->>4)::text AS cidade,
 (z->>5)::text AS estado,
 (z->>6)::text AS tipo_corrida,
 (z->>7)::int AS id_agrega_evento,
 (z->>8)::text AS tipo_agregacao,
 (z->>9)::boolean AS resultado_completo,
 (z->>10)::boolean AS ativo,
 (z->>11)::text AS ranking,
 (z->>12)::text AS cod_cidade,
 (z->>13)::boolean AS na_janela,
 (z->>14)::bigint AS registros_coletados,
 (z->>15)::bigint AS concluintes,
 (z->>16)::bigint AS feminino,
 (z->>17)::bigint AS origem_oficial,
 nullif(z->18,'null'::jsonb) AS percursos,
 (z->>19)::bigint AS processamentos_com_erro
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') b CROSS JOIN jsonb_array_elements(b->'itens') z
 WHERE ((r.id=505 AND r.cell_id=522 AND r.row_count=95) OR (r.id=506 AND r.cell_id=523 AND r.row_count=129)) AND c.version=r.cell_version AND r.sql_text=trim(c.content)
 AND NOT c.archived AND r.status='ok' AND NOT r.truncated AND r.frozen
),
-- Anual 2026 em revisão até 16/12. Derivada da célula 359.
eventos AS(SELECT id_evento,extract(year FROM data_final)::integer AS ano,cod_cidade,upper(btrim(estado)) AS uf,translate(upper(regexp_replace(btrim(cidade),'\s+',' ','g')),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ','AAAAAEEEEIIIIOOOOOUUUUC') AS nome FROM calendario_pr
 WHERE ativo IS TRUE AND na_janela AND concluintes>0
), contagens AS (
 SELECT e.id_evento,d.concluintes AS n
 FROM eventos e JOIN calendario_pr d USING(id_evento)
), cidades AS(SELECT cod_cidade,min(nome_cidade) AS rotulo,max(upper(btrim(uf))) AS uf,max(translate(upper(regexp_replace(btrim(nome_cidade),'\s+',' ','g')),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ','AAAAAEEEEIIIIOOOOOUUUUC')) AS nome,count(*) AS linhas FROM public.tb_cidades GROUP BY cod_cidade),
chaves AS(SELECT nome,uf,count(*) AS candidatos,min(cod_cidade) AS codigo FROM cidades GROUP BY nome,uf),
mapa AS(SELECT e.*,r.n,c.rotulo,k.codigo,CASE WHEN coalesce(k.candidatos,0)=0 THEN 'Cidade/UF sem correspondência' WHEN k.candidatos<>1 OR c.linhas<>1 THEN 'Cidade/UF ambígua' WHEN e.cod_cidade>0 AND e.cod_cidade<>k.codigo THEN 'Código diverge da cidade/UF' ELSE 'Cidade/UF validada' END AS qualidade FROM eventos e JOIN contagens r USING(id_evento) LEFT JOIN chaves k ON k.nome=e.nome AND k.uf=e.uf LEFT JOIN cidades c ON k.candidatos=1 AND c.cod_cidade=k.codigo),
bases AS(SELECT ano,sum(n) AS denominador,count(*) AS eventos FROM mapa GROUP BY ano),
agregado AS(SELECT ano,codigo,nome,uf,rotulo,sum(n) AS total,count(*) AS eventos FROM mapa WHERE qualidade='Cidade/UF validada' GROUP BY ano,codigo,nome,uf,rotulo),
ranqueado AS(SELECT a.*,b.denominador,row_number() OVER(PARTITION BY a.ano ORDER BY total DESC,nome,uf) AS ordem FROM agregado a JOIN bases b USING(ano)),
fixas AS(SELECT column1 AS nome,column2 AS uf FROM(VALUES('SAO PAULO','SP'),('RIO DE JANEIRO','RJ'),('BELO HORIZONTE','MG'),('BRASILIA','DF'),('CURITIBA','PR'),('SALVADOR','BA'),('FORTALEZA','CE'),('PORTO ALEGRE','RS'),('BELEM','PA'),('RECIFE','PE'),('FLORIANOPOLIS','SC'),('GOIANIA','GO'),('JOAO PESSOA','PB'),('SANTOS','SP')) t),
qualidade AS(SELECT ano,qualidade,sum(n) AS total,count(*) AS eventos FROM mapa GROUP BY ano,qualidade)
SELECT 'cidades' AS bloco,to_jsonb(r)||jsonb_build_object('percentual',r.total*100.0/nullif(r.denominador,0)) AS dados FROM ranqueado r WHERE ordem<=14 OR(ano=2025 AND EXISTS(SELECT 1 FROM fixas f WHERE f.nome=r.nome AND f.uf=r.uf))
UNION ALL SELECT 'qualidade',to_jsonb(q) FROM qualidade q
UNION ALL SELECT 'integridade',to_jsonb(b)||jsonb_build_object('validas',(SELECT sum(a.total) FROM agregado a WHERE a.ano=b.ano),'cidades_validas',(SELECT count(*) FROM agregado a WHERE a.ano=b.ano),'resultados_antes_do_mapa',(SELECT sum(r.n) FROM contagens r JOIN eventos e USING(id_evento) WHERE e.ano=b.ano)) FROM bases b

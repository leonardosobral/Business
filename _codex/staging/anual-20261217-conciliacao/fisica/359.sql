-- Anual 2026 · Cidades · carga física de 17/12 · corte em 16/12
-- 17/12 · Conferência após carga 515 e dedução da execução 502. Fechar contra 503 e 504.
WITH adicionais_pr AS MATERIALIZED (
 SELECT (x->>'manter')::int AS principal, (x->>'reserva')::int AS reserva,
        (x->>'iguais')::int AS n, (x->>'femininas')::int AS mulheres
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=3
 AND x->>'confere'='true' AND x->>'cenario_conclusoes'='6858431'
), valida_pr AS (
 SELECT count(*)=3 AND count(DISTINCT p.principal)=3 AND count(DISTINCT p.reserva)=3
   AND sum(p.n)=973 AND sum(p.mulheres)=547
   AND bool_and((p.principal=43452 AND p.reserva=48389 AND p.n=438)
       OR (p.principal=44174 AND p.reserva=50140 AND p.n=300)
       OR (p.principal=38726 AND p.reserva=50138 AND p.n=235)) AS ok
 FROM adicionais_pr p JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=p.principal
 JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=p.reserva
 WHERE a.na_janela AND b.na_janela AND a.ano=2026 AND b.ano=2026 AND a.ativo AND b.ativo
 AND a.data_final=b.data_final AND a.estado='PR' AND b.estado='PR'
 AND a.concluintes=p.n AND b.concluintes=p.n AND a.feminino=p.mulheres AND b.feminino=p.mulheres
 AND EXISTS (SELECT 1 FROM estudo.fat_perfil_br_2026_20261217_audit audit WHERE audit.snapshot_id='358537186:358537186:' AND audit.status='ready_for_review' AND audit.cutoff=DATE '2026-12-16'
      AND audit.quality->'duplicidades'->>'execucao'='495' AND audit.quality->>'eligible'='6859404')
), calendario_pr AS NOT MATERIALIZED (
 SELECT e.* FROM estudo.edicoes_2025_2026_20261217 e WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=e.id_evento)
), fato_pr AS NOT MATERIALIZED (
 SELECT f.* FROM estudo.fat_perfil_br_2026_20261217 f WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=f.id_evento)
)
, -- Anual 2026 em revisão até 16/12. Derivada da célula 359.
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

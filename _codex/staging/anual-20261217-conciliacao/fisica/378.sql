-- Anual 2026 · Capitais e interior · carga física de 17/12 · corte em 16/12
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
, -- Anual 2026 em revisão até 16/12. Derivada da célula 378.
eventos AS (
 SELECT id_evento,extract(year FROM data_final)::integer AS ano,cod_cidade,
 upper(btrim(estado)) AS uf,
 translate(upper(regexp_replace(btrim(cidade),'\s+',' ','g')),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ','AAAAAEEEEIIIIOOOOOUUUUC') AS nome
 FROM calendario_pr
 WHERE ativo IS TRUE AND na_janela AND concluintes>0 AND upper(tipo_corrida)='RUA'
), contagens AS (
 SELECT e.id_evento,d.concluintes AS n
 FROM eventos e JOIN calendario_pr d USING(id_evento)
), cidades AS (
 SELECT c.cod_cidade,c.id_localidade,upper(btrim(c.uf)) AS uf,
 translate(upper(regexp_replace(btrim(c.nome_cidade),'\s+',' ','g')),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ','AAAAAEEEEIIIIOOOOOUUUUC') AS nome
 FROM public.tb_cidades c
), chaves AS (
 SELECT nome,uf,count(*) AS candidatos,min(cod_cidade) AS codigo FROM cidades GROUP BY nome,uf
), locais AS (
 SELECT id_localidade,count(*) AS candidatos,max(upper(btrim(estado))) AS uf,
 max(translate(upper(regexp_replace(btrim(nome_cidade),'\s+',' ','g')),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ','AAAAAEEEEIIIIOOOOOUUUUC')) AS nome,
 bool_and(capital) AS capital,count(capital) AS tem_capital
 FROM public.tbbi_dim_localidade GROUP BY id_localidade
), ufs AS (
 SELECT upper(btrim(uf)) AS uf,CASE WHEN count(DISTINCT regiao)=1 THEN max(regiao) END AS regiao
 FROM public.tb_uf GROUP BY upper(btrim(uf))
), mapa AS (
 SELECT e.*,r.n,u.regiao,l.capital,
 CASE WHEN coalesce(k.candidatos,0)=0 THEN 'Cidade/UF sem correspondência'
 WHEN k.candidatos<>1 THEN 'Cidade/UF ambígua'
 WHEN e.cod_cidade>0 AND e.cod_cidade<>k.codigo THEN 'Código diverge da cidade/UF'
 WHEN coalesce(l.candidatos,0)<>1 OR l.tem_capital<>1 OR l.uf IS NULL OR l.nome IS NULL THEN 'Dimensão ausente ou ambígua'
 WHEN l.uf<>e.uf OR l.nome<>e.nome THEN 'Dimensão diverge da cidade/UF'
 WHEN u.regiao IS NULL THEN 'UF sem região'
 WHEN e.cod_cidade>0 THEN 'Código e cidade/UF validados'
 ELSE 'Cidade/UF única; evento sem código' END AS qualidade
 FROM eventos e JOIN contagens r USING(id_evento)
 LEFT JOIN chaves k ON k.nome=e.nome AND k.uf=e.uf
 LEFT JOIN cidades c ON k.candidatos=1 AND c.cod_cidade=k.codigo
 LEFT JOIN locais l ON l.id_localidade=c.id_localidade
 LEFT JOIN ufs u ON u.uf=e.uf
), base AS (
 SELECT *,CASE WHEN qualidade IN('Código e cidade/UF validados','Cidade/UF única; evento sem código')
 THEN CASE WHEN capital THEN 'Capital' ELSE 'Interior' END ELSE 'Não classificada' END AS tipo
 FROM mapa
), geo AS (
 SELECT ano,coalesce(regiao,'Não classificada') AS regiao,tipo,sum(n) AS total FROM base GROUP BY ano,regiao,tipo
 UNION ALL SELECT ano,'Brasil',tipo,sum(n) FROM base GROUP BY ano,tipo
), qualidade AS (
 SELECT ano,qualidade,count(*) AS eventos,sum(n) AS participacoes FROM base GROUP BY ano,qualidade
), resultado AS (
 SELECT *,sum(total) OVER(PARTITION BY ano,regiao) AS denominador,
 total*100.0/nullif(sum(total) OVER(PARTITION BY ano,regiao),0) AS percentual
 FROM geo
)
SELECT 'geografia' AS bloco,to_jsonb(r) AS dados FROM resultado r
UNION ALL SELECT 'qualidade',to_jsonb(q) FROM qualidade q
UNION ALL SELECT 'pendencias',jsonb_build_object('ano',ano,'evento',id_evento,'cidade',nome,'uf',uf,'codigo',cod_cidade,'participacoes',n,'motivo',qualidade) FROM base WHERE tipo='Não classificada'
UNION ALL SELECT 'integridade',jsonb_build_object('ano',e.ano,'eventos',count(*),'participacoes',sum(c.n)) FROM contagens c JOIN eventos e USING(id_evento) GROUP BY e.ano

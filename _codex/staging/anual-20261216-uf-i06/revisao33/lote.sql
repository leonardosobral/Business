WITH pedidos(chave,rev,gid,ver) AS (VALUES
 (40066,'351267782',6514,6),
(42684,'345964729',4851,3),
(44232,'298874017',7699,2),
(44234,'309320849',5103,3),
(44944,'345966384',7686,3),
(45326,'351411069',6482,6),
(45351,'317312022',5334,3),
(45910,'305213733',4597,9),
(46508,'351125740',6464,6),
(46549,'324661220',5204,3),
(46576,'305287933',4801,3),
(46642,'292748249',3390,2),
(47016,'345957436',5707,6),
(47253,'296395624',2886,2),
(47448,'317315662',5285,3),
(48003,'292175038',3717,2),
(48027,'292175038',3693,2),
(48034,'292175038',3686,2),
(48118,'346499829',5982,6),
(48131,'345958120',5267,3),
(48213,'292175038',3358,2),
(48660,'292175038',3306,2),
(48676,'292175038',3567,2),
(48759,'346376231',5955,6),
(48877,'356093544',6586,6),
(48913,'295993110',2962,2),
(49334,'309947119',7518,3),
(49342,'299321031',7510,3),
(49362,'299275858',7493,3),
(49477,'355954956',6568,6),
(49484,'355927964',6562,5),
(49504,'351812111',6347,6),
(49558,'304920680',4645,9)
 ), fila AS MATERIALIZED (
 SELECT (i->>'id_evento')::int AS id_evento, i->>'cidade' AS orig, i->>'sugestao' AS nova, i->>'uf' AS uf,
 (i->>'id_candidato')::int AS id_l, (i->>'conclusoes')::int AS n, (i->>'ibge_por_id')::int AS ibge,
 i->>'prova' AS titulo, (i->>'data')::date AS dia
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') w CROSS JOIN jsonb_array_elements(w->'itens') i
 WHERE r.id=462 AND r.cell_id=470 AND c.version=r.cell_version AND c.version=3 AND r.frozen AND r.status='ok'
 AND NOT c.archived AND NOT r.truncated AND r.sql_text=trim(c.content)
 AND md5(c.content)='dd56a33b3fbbda3640b9bbbfee6d62cc' AND w->>'codigo'='g03'
 AND i->>'localidade'=i->>'id_candidato' AND i->>'cidade_por_id'=i->>'sugestao' AND i->>'uf_por_id'=i->>'uf'
 AND r.id=(SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=470)
 ), mun AS MATERIALIZED (
 SELECT c.*,count(*) OVER(PARTITION BY c.id_localidade) AS ids,
        count(*) OVER(PARTITION BY c.uf,upper(unaccent(trim(c.nome_cidade)))) AS nomes
 FROM public.tb_cidades c
), loc AS MATERIALIZED (
 SELECT d.*,count(*) OVER(PARTITION BY upper(trim(d.estado)),public.get_tag(d.nome_cidade)) AS tags,
        count(*) OVER(PARTITION BY upper(trim(d.estado)),upper(unaccent(trim(d.nome_cidade)))) AS nomes
 FROM public.tbbi_dim_localidade d
), depara AS MATERIALIZED (
 SELECT c.id_localidade,c.uf,c.nome_cidade,c.cod_cidade, (c.cod_cidade BETWEEN 1000000 AND 9999999 AND l.nome_pais='Brasil' AND c.ids=1 AND c.nomes=1 AND l.tags=1 AND l.nomes=1 AND c.nome_cidade=l.nome_cidade AND c.uf=l.estado) AS unico FROM mun c JOIN loc l
 ON c.id_localidade=l.id_localidade
), 
 lote AS MATERIALIZED (
 SELECT e.id_evento,e.xmin::text AS rev,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,e.nome_evento,e.data_final,
 d.nome_cidade AS nova_cidade,d.cod_cidade AS codigo,e.id_localidade AS local_novo,e.pais AS novo_pais,e.estado AS nova_uf,
 a.n AS conclusoes,g.id AS geoid,g.proposal_revision AS geo_rev,md5(coalesce(e.localizacoes::text,'')) AS hloc,
 md5((to_jsonb(e)-ARRAY['cidade','cod_cidade','nome_evento_full_text'])::text) AS restante
 FROM fila a JOIN pedidos p ON p.chave=a.id_evento JOIN public.tb_evento_corridas e ON e.id_evento=p.chave AND e.xmin::text=p.rev
 JOIN depara d ON d.id_localidade=e.id_localidade AND d.uf=e.estado AND d.unico AND d.nome_cidade=a.nova AND d.cod_cidade=a.ibge
 JOIN public.tb_evento_geocoding g ON g.id_evento=e.id_evento AND g.id=p.gid AND g.proposal_revision=p.ver
 WHERE e.ativo AND e.pais='BR' AND e.estado=a.uf AND e.cidade=a.orig AND e.cod_cidade IS NULL AND e.id_localidade=a.id_l
 AND e.nome_evento=a.titulo AND e.data_final=a.dia AND d.nome_cidade<>e.cidade
 AND regexp_replace(upper(unaccent(e.cidade)),'[^A-Z0-9]','','g')=regexp_replace(upper(unaccent(d.nome_cidade)),'[^A-Z0-9]','','g')
 AND e.latitude IS NULL AND e.longitude IS NULL AND nullif(trim(e.coordenadas),'') IS NULL
 AND g.status='city_suggestion' AND g.lease_until IS NULL AND g.lease_token IS NULL
 AND NOT EXISTS(SELECT FROM public.tb_evento_geocoding gg WHERE gg.id_evento=e.id_evento AND (gg.id>g.id OR gg.lease_until IS NOT NULL OR gg.status='running'))
 AND NOT EXISTS(SELECT FROM jsonb_array_elements(g.decision->'targets') f WHERE f->>'status'='needs_review')
 AND NOT EXISTS(SELECT FROM jsonb_array_elements(g.decision->'enrichment'->'fields') f WHERE f->>'status'='needs_review')
 AND EXISTS (SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)
 )
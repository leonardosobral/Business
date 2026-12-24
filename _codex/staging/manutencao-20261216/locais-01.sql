WITH alertas AS MATERIALIZED (
 SELECT (i->>'id_evento')::int AS id_evento, bool_or(x->>'codigo' IN ('g03','g07')) AS grafia,
        max((i->>'conclusoes')::integer) AS conclusoes
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells k ON k.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x CROSS JOIN jsonb_array_elements(x->'itens')i
 WHERE r.id=375 AND r.frozen AND r.cell_id=470 AND k.version=r.cell_version AND md5(k.content)='41cf8918f5cc872b3b96302c3ff70c09'
 AND x->>'codigo' IN ('g03','g06','g07') GROUP BY 1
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
), vivos AS MATERIALIZED (
 SELECT e.id_evento,e.xmin::text AS rev,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,c.nome_cidade,c.cod_cidade AS ibge
 FROM public.tb_evento_corridas e JOIN depara c ON c.id_localidade=e.id_localidade AND c.uf=e.estado AND c.unico
 WHERE e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 AND e.id_localidade>0 AND (coalesce(e.cod_cidade,0)=0 OR e.cod_cidade=c.cod_cidade)
 AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento)
 AND coalesce(e.localizacoes,'{}'::jsonb)='{}'::jsonb AND e.id_evento NOT IN(49860,37766)
), plan AS MATERIALIZED (
 SELECT e.id_evento,e.rev,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,
        CASE WHEN a.grafia THEN e.nome_cidade ELSE e.cidade END AS nova_cidade,e.ibge AS codigo,
        e.pais AS novo_pais,e.estado AS nova_uf,e.id_localidade AS local_novo,a.conclusoes,
        CASE WHEN a.grafia THEN 'grafia' ELSE 'codigo' END AS tipo
 FROM alertas a JOIN vivos e USING(id_evento)
 WHERE ((a.grafia AND upper(e.cidade)<>upper(e.nome_cidade) AND upper(unaccent(trim(e.cidade)))=upper(unaccent(e.nome_cidade))) OR (NOT a.grafia AND upper(e.cidade)=upper(e.nome_cidade) AND coalesce(e.cod_cidade,0)=0))

 UNION ALL
 SELECT e.id_evento,e.xmin::text,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,
        c.nome_cidade,c.cod_cidade,e.pais,e.estado,c.id_localidade,a.conclusoes,'fonte'
 FROM (VALUES
 (44752,'NIGHT S A','','SP',DATE '2026-07-04',3547809),
 (50387,'CORRIDA 14º BPM','SAJ','BA',DATE '2026-05-31',2928703),
 (50392,'Night Run – SAJ','SAJ','BA',DATE '2026-04-25',2928703),
 (51993,'DESAFIO DOS FORTES - EDIÇÃO 21KM','Gragoatá - Niterói','RJ',DATE '2026-11-29',3303302)
 ) AS f(id_evento,nome,anterior,uf,dia,ibge)
 JOIN public.tb_evento_corridas e ON e.id_evento=f.id_evento AND e.nome_evento=f.nome AND e.cidade=f.anterior AND e.estado=f.uf AND e.data_final=f.dia
 JOIN alertas a ON a.id_evento=e.id_evento AND a.grafia
 JOIN depara c ON c.unico AND c.cod_cidade=f.ibge AND c.uf=e.estado
 WHERE e.pais='BR' AND (e.id_evento<>44752 OR e.url_resultado LIKE 'https://www.cronoserv.com.br/resultado/night-s-a,260135%') AND e.cod_cidade IS NULL AND e.id_localidade IS NULL AND coalesce(e.localizacoes,'{}'::jsonb)='{}'::jsonb
 AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento)
 UNION ALL
 SELECT e.id_evento,e.xmin::text,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,
        e.cidade,e.cod_cidade,'UY',e.estado,e.id_localidade,0,'pais'
 FROM public.tb_evento_corridas e
 WHERE e.id_evento=52196 AND e.cidade='Montevidéu' AND e.pais='UR' AND e.estado='UR'
 AND e.nome_evento='Maratón Montevideo 2026' AND e.cod_cidade IS NULL AND e.id_localidade IS NULL
 AND coalesce(e.localizacoes,'{}'::jsonb)='{}'::jsonb AND e.data_final=DATE '2026-04-10'
 AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento)
 AND EXISTS (SELECT FROM public.tb_paises_iso3166 WHERE cod_alpha2='UY' AND nome_pais='Uruguay')
 AND EXISTS (SELECT FROM estudo.notebook_runs r JOIN estudo.notebook_cells n ON r.cell_id=n.id AND r.cell_version=n.version
 CROSS JOIN jsonb_array_elements(r.result->'rows') x CROSS JOIN jsonb_array_elements(x->'itens') i WHERE n.id=469 AND r.id=374 AND r.frozen AND md5(n.content)='26db42c80c5d7d8407e3bc7e70608892' AND x->>'codigo'='a02' AND i->>'id_evento'='52196')
)

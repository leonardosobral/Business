WITH alvos AS MATERIALIZED ( SELECT (i->>'id_evento')::integer AS id_evento,(i->>'conclusoes')::integer AS n FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows')x CROSS JOIN jsonb_array_elements(x->'itens')i WHERE r.id=376 AND r.frozen AND r.cell_id=471 AND EXISTS (SELECT FROM estudo.notebook_cells c WHERE c.id=471 AND c.version=r.cell_version AND NOT c.archived AND md5(c.content)='58c6312889781f81705be676cd80f8e3') AND x->>'codigo'='o03'), om AS MATERIALIZED (SELECT upper(trim(nome_original)) k,min(nome_original) AS nome, min(nome_padrao) AS padrao FROM public.tbbi_dim_organizacao_2026 WHERE id_organizacao>0 GROUP BY 1 HAVING count(*)=1 AND min(length(trim(nome_original)))>=6 AND min(nome_padrao)<>''), base AS MATERIALIZED (SELECT e.organizador,om.nome,om.padrao,e.id_evento,a.n FROM alvos a JOIN public.tb_evento_corridas e USING(id_evento) JOIN om ON om.k=upper(trim(e.organizador)) WHERE om.nome<>e.organizador) 
, fornec AS MATERIALIZED (
 SELECT ef.id_evento,min(f.nome_fornecedor) AS nome,min(f.id_fornecedor) AS fornecedor,count(*) AS qtd
 FROM public.tb_evento_corridas_fornecedores ef JOIN public.tb_fornecedores f USING(id_fornecedor)
 WHERE ef.id_fornecedor_tipo=1 GROUP BY 1
), nomes AS MATERIALIZED (
 SELECT DISTINCT b.nome FROM base b WHERE upper(unaccent(b.nome))=upper(unaccent(b.padrao)) 
 AND upper(unaccent(trim(b.nome))) NOT IN ('NAO INFORMADO','NAO CADASTRADO','DUVIDAS','NA','SEM INFORMACAO','ORGANIZADOR','A INFORMAR') AND b.nome ~ '[a-zA-ZÀ-ú] [a-zA-ZÀ-ú]' AND b.nome !~* '(chip|temp[o]|crono|prefeitura|municipio|município|secretaria|pcd|geral|federacao|associa|governo|cidade|inscri|ticket|corrida de rua|atletismo|clube|shopping|escola|igreja|sem nome|indefinido)'
), gatilho AS MATERIALIZED (
 SELECT n.nome,count(f.id_fornecedor) AS qtd,min(f.id_fornecedor) AS fornecedor
 FROM nomes n LEFT JOIN public.tb_fornecedores f
 ON to_tsvector(unaccent(f.nome_fornecedor)) @@ plainto_tsquery('portuguese',unaccent(trim(n.nome))) GROUP BY n.nome
), lote AS MATERIALIZED (
 SELECT e.id_evento,e.xmin::text AS rev,e.organizador,b.nome AS novo, f.fornecedor,b.n
 FROM base b JOIN public.tb_evento_corridas e USING(id_evento) JOIN gatilho g ON g.nome=b.nome
 LEFT JOIN fornec f ON f.id_evento=e.id_evento
 WHERE e.pais='BR' AND e.data_final BETWEEN '2026-01-01' AND '2026-12-16'
 AND e.organizador=b.organizador AND upper(trim(e.organizador))=upper(trim(b.nome))
 AND ((g.qtd=0 AND f.qtd IS NULL) OR (g.qtd=1 AND f.qtd=1 AND g.fornecedor=f.fornecedor AND upper(trim(f.nome))=upper(trim(b.nome))))
)

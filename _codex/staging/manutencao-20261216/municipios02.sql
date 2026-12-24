WITH casos AS MATERIALIZED (
 SELECT * FROM (VALUES
 (47355,46042,900,DATE '2026-09-06','RJ','Rio de Janeiro',3067,3304557,3011,3300704),
 (42422,43005,714,DATE '2026-05-24','SC','Águas de Chapecó',4141,4200507,4202,4204202),
 (39936,38294,276,DATE '2026-03-08','RJ','',NULL,NULL,3067,3304557),
 (42335,52233,235,DATE '2026-08-22','MT','Barra do Garças',5028,5101803,5105,5106653),
 (45269,43055,223,DATE '2026-07-19','CE','Fortaleza',789,2304400,822,2306900)
 ) f(id_evento,par,n,dia,uf,cidade,local_anterior,cod_anterior,local_novo,ibge)
), provas AS MATERIALIZED (
 SELECT f.* FROM casos f JOIN public.tb_evento_corridas p ON p.id_evento=f.par AND p.pais='BR' AND p.estado=f.uf AND p.data_final=f.dia AND p.id_localidade=f.local_novo AND p.cod_cidade=f.ibge
 WHERE EXISTS (SELECT FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id AND c.version=r.cell_version
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=386 AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.cell_id=480 AND md5(c.content)='6b6ab163712f11b22149dd52682cdf3b'
 AND (x->>'evento_a')::int=least(f.id_evento,f.par) AND (x->>'evento_b')::int=greatest(f.id_evento,f.par)
 AND (x->>'coincidencias')::int=f.n AND (x->>'total_a')::int=f.n AND (x->>'total_b')::int=f.n)
 AND f.n=(SELECT count(*) FROM public.tb_resultados a JOIN public.tb_resultados b USING(num_peito,percurso,tempo_total,sexo)
 WHERE a.id_evento=f.id_evento AND b.id_evento=f.par AND upper(trim(a.nome))=upper(trim(b.nome)) AND nullif(trim(a.nome),'') IS NOT NULL
 AND a.homologado AND a.concluinte AND a.status_final=0 AND b.homologado AND b.concluinte AND b.status_final=0)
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
), lote AS MATERIALIZED (
 SELECT e.id_evento,e.xmin::text AS rev,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,
        c.nome_cidade AS nova_cidade,c.cod_cidade AS codigo,e.pais AS novo_pais,e.estado AS nova_uf,c.id_localidade AS local_novo,
        f.n AS conclusoes,'fonte'::text AS tipo
 FROM provas f JOIN public.tb_evento_corridas e ON e.id_evento=f.id_evento AND e.data_final=f.dia AND e.estado=f.uf AND e.cidade=f.cidade
 AND e.id_localidade IS NOT DISTINCT FROM f.local_anterior AND e.cod_cidade IS NOT DISTINCT FROM f.cod_anterior
 JOIN depara c ON c.unico AND c.cod_cidade=f.ibge AND c.uf=e.estado AND c.id_localidade=f.local_novo
 WHERE e.pais='BR' AND coalesce(e.localizacoes,'{}'::jsonb)='{}'::jsonb AND coalesce(trim(e.endereco),'')=CASE WHEN f.id_evento=39936 THEN 'Rio de Janeiro' ELSE '' END
 AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento)
)

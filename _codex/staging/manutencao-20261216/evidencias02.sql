WITH pares AS MATERIALIZED (SELECT (x->>'evento_a')::int a,(x->>'evento_b')::int b,(x->>'total_a')::int na,(x->>'total_b')::int nb,(x->>'coincidencias')::int AS n FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows')x WHERE r.id=386 AND r.frozen AND r.cell_id=480 AND r.status='ok' AND NOT r.truncated),ids AS MATERIALIZED (SELECT a id_evento FROM pares UNION SELECT b FROM pares) 
, insumos AS MATERIALIZED (
 SELECT r.id_evento, r.id_resultado,r.tempo_bruto,r.tempo_total,r.percurso,r.sexo,r.num_peito,
 r.idade_range, r.data_nascimento,r.nome_categoria,r.pcd, r.id_usuario, r.origem_resultado, r.nome,
 (r.status_final=0 AND r.concluinte AND r.homologado) AS ok
 FROM ids i JOIN public.tb_resultados r USING (id_evento)
), dados AS MATERIALIZED (
 SELECT p.a,p.b,i.id_evento,e.homologado AS h, e.ranking AS rank, e.ativo AS atv,e.tipo_corrida AS tipo, e.id_agrega_evento AS ag,
 CASE WHEN nullif(trim(e.organizador),'') IS NOT NULL THEN 1 ELSE 0 END AS org,
 (SELECT count(*) FROM public.tb_evento_corridas_fornecedores f WHERE f.id_evento=e.id_evento AND f.id_fornecedor_tipo=2) AS cron,
 (SELECT count(*) FROM public.tb_agregadores_eventos g WHERE g.id_evento=e.id_evento) AS circuitos,
 (SELECT string_agg(DISTINCT concat(t.percurso_evento,t.unidade_de_medida),',') FROM public.tb_evento_corridas_percursos t WHERE t.id_evento=e.id_evento) AS km,
 i.n,i.nv,i.usuarios,i.fn,i.fx,i.cat,i.pcd,i.oficiais, e.resultado_completo AS completa,
 e.data_inicial, e.data_final, e.cidade,e.estado, e.info_duplicado IS NOT NULL AS flag,e.status_evento,
 (nullif(trim(e.url_inscricao),'') IS NOT NULL)::int+(nullif(trim(e.url_regulamento),'') IS NOT NULL)::int+(nullif(trim(e.url_hotsite),'') IS NOT NULL)::int AS fontes
 FROM (SELECT id_evento,count(*) AS n,count(*) FILTER(WHERE ok) AS nv,count(nullif(id_usuario,0)) AS usuarios,count(data_nascimento) AS fn,count(idade_range) AS fx,count(nullif(trim(nome_categoria),'')) AS cat,count(*) FILTER(WHERE pcd) AS pcd, count(*) FILTER(WHERE origem_resultado='oficial') AS oficiais FROM insumos GROUP BY 1)i JOIN public.tb_evento_corridas e USING(id_evento)
 JOIN pares p ON i.id_evento IN (p.a,p.b)
), dif AS (
 SELECT p.a,p.b,count(*) FILTER(WHERE u.tempo_bruto IS DISTINCT FROM v.tempo_bruto) AS tempo,
 count(*) FILTER(WHERE u.data_nascimento IS DISTINCT FROM v.data_nascimento) AS nascimento,
 count(*) FILTER(WHERE u.idade_range IS DISTINCT FROM v.idade_range) AS faixa,
 count(*) FILTER(WHERE u.nome_categoria IS DISTINCT FROM v.nome_categoria) AS cat,
 count(*) FILTER(WHERE u.pcd IS DISTINCT FROM v.pcd) AS pcd,
 count(*) FILTER(WHERE nullif(u.id_usuario,0) IS DISTINCT FROM nullif(v.id_usuario,0)) AS conta
 FROM pares p JOIN public.tb_resultados u ON u.id_evento=p.a JOIN public.tb_resultados v ON v.id_evento=p.b AND u.num_peito=v.num_peito AND u.percurso=v.percurso AND u.sexo=v.sexo AND u.tempo_total=v.tempo_total AND upper(trim(u.nome))=upper(trim(v.nome))
 WHERE u.status_final=0 AND u.homologado AND u.concluinte AND v.status_final=0 AND v.homologado AND v.concluinte
 GROUP BY 1,2
)
SELECT jsonb_build_object('itens',jsonb_agg(jsonb_build_object('a',to_jsonb(e),'b',to_jsonb(f),'d',to_jsonb(d),'total',p.n) ORDER BY p.n DESC))::text AS payload FROM pares p JOIN dados e ON e.id_evento=p.a JOIN dados f ON f.id_evento=p.b JOIN dif d ON d.a=p.a

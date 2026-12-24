-- Contagem única na edição anual · sete classificações idênticas de 2026 · 17/12
-- Controles 609, 618, 619 e 620. Decisão específica para a carga física de 17/12.
-- Validar cada par e cada chave, sem imputar nascimento, mover conta ou reativar vínculo desfeito.
WITH escolhas(principal,reserva,dia,total,fem,criterio) AS (VALUES
(43694,47337,'2026-09-05',1265,652,'Percursos e 1.221 nascimentos disponíveis'),
(38276,38910,'2026-03-22',1196,578,'Percurso de 11 km cadastrado'),
(38855,59635,'2026-05-17',467,251,'Percursos e nome da etapa de Iguatu'),
(39435,46747,'2026-05-31',326,140,'Agregador 1136 e percursos'),
(38194,44593,'2026-01-18',302,137,'Agregador 227'),
(42335,52233,'2026-08-22',235,120,'Inscrição da prova na UFMT'),
(49545,42369,'2026-11-08',192,101,'192 nascimentos disponíveis e edição no título')
), papel AS MATERIALIZED (
 SELECT principal,reserva,dia::date AS dia,total,fem,principal AS id FROM escolhas
 UNION ALL SELECT principal,reserva,dia::date AS dia,total,fem,reserva AS id FROM escolhas
), base AS MATERIALIZED (
 SELECT id_evento,id_resultado,sexo,percurso,tempo_total,idade_range,pcd FROM estudo.fat_perfil_br_2026_20261217
 WHERE id_evento IN (43694,47337,38276,38910,38855,59635,39435,46747,38194,44593,42335,52233,49545,42369)
), nomes AS MATERIALIZED (
 SELECT id_evento,id_resultado,num_peito,upper(trim(nome)) AS nome,tempo_total,sexo,percurso,homologado,concluinte,status_final
 FROM public.tb_resultados WHERE id_evento IN (43694,47337,38276,38910,38855,59635,39435,46747,38194,44593,42335,52233,49545,42369)
), chaves AS (
 SELECT p.principal,f.percurso,f.tempo_total,f.sexo,n.num_peito,n.nome,count(*) AS linhas,count(DISTINCT f.id_evento) AS fichas,
 count(DISTINCT coalesce(f.idade_range::text,'?')) AS faixas,count(DISTINCT coalesce(f.pcd::text,'?')) AS grupos,
 count(*) FILTER(WHERE f.sexo='F') AS nf,
 count(*) FILTER(WHERE f.tempo_total>TIME '00:00:00' AND n.tempo_total=f.tempo_total AND n.sexo=f.sexo AND n.percurso=f.percurso
 AND n.nome<>'' AND trim(n.num_peito::text)<>'' AND n.homologado AND n.concluinte AND n.status_final=0) AS validos
 FROM base f JOIN papel p ON p.id=f.id_evento LEFT JOIN nomes n ON f.id_resultado=n.id_resultado AND f.id_evento=n.id_evento
 GROUP BY 1,2,3,4,5,6
), somas AS (
 SELECT principal,count(*) AS chaves,sum(nf) AS femininas,
 count(*) FILTER(WHERE linhas=2 AND fichas=2 AND validos=2 AND grupos=1 AND faixas=1) AS iguais
 FROM chaves GROUP BY principal
), revisao AS (
 SELECT (x->>'a')::int AS a, (x->>'b')::int AS b,(x->>'n')::int AS iguais
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=620 AND n.cell_id=563 AND n.cell_version=1 AND n.frozen AND NOT n.truncated AND n.status='ok' AND c.version=1 AND NOT c.archived
 AND n.sql_text=trim(c.content) AND n.row_count=16 AND x->>'n'=x->>'total_a' AND x->>'n'=x->>'total_b' AND x->>'conflito'='0' AND x->>'local_e_dia'='true'
)
SELECT p.principal,p.reserva,p.dia,a.cidade,a.estado,a.nome_evento,p.total AS retirar,p.fem AS femininas,p.criterio,
 s.iguais,p.total=s.chaves AND p.total=s.iguais AND s.femininas=2*p.fem AND r.iguais=p.total AND a.na_janela AND b.na_janela AND a.ativo AND b.ativo
 AND a.concluintes=p.total AND b.concluintes=p.total AND a.feminino=p.fem AND b.feminino=p.fem AND a.percursos=b.percursos
 AND a.data_final=p.dia::date AND b.data_final=p.dia::date AND a.estado=b.estado AND a.tipo_corrida=b.tipo_corrida AND a.tipo_corrida='rua'
 AND (a.cod_cidade=b.cod_cidade OR upper(a.cidade)=upper(b.cidade)) AND b.id_agrega_evento IS NULL
 AND NOT EXISTS(SELECT 1 FROM public.tb_evento_duplicidade_descartes d WHERE least(d.id_evento_a,d.id_evento_b)=r.a AND greatest(d.id_evento_a,d.id_evento_b)=r.b) AS confere
FROM escolhas p JOIN somas s USING(principal) JOIN revisao r ON r.a=least(p.principal,p.reserva) AND r.b=greatest(p.principal,p.reserva)
JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=p.principal
JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=p.reserva
ORDER BY p.dia,p.principal

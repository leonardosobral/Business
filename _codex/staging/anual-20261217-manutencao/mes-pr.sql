-- 17/12 · Calendário com as três cópias do Paraná descontadas · validação 502
-- 17/12 · Auditoria da nova carga · 01/01 a 16/12 nos dois anos. Somente provas ativas.
-- Reservas de 2026 descontadas após o filtro de atividade. Coleta exige ao menos uma linha.
WITH reservas AS MATERIALIZED (
 SELECT (x->>'principal')::int AS principal,(x->>'reserva')::int AS id_evento,(x->>'retirar')::int AS retirar,
        (x->>'data_final')::date AS dia
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=495 AND r.cell_id=511 AND r.cell_version=1 AND c.version=r.cell_version AND r.sql_text=trim(c.content)
   AND NOT c.archived AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=51 AND x->>'decisao'='contar_uma_vez'
)
, confirmacao_pr AS MATERIALIZED (
-- 17/12 · Conferência das cópias do Paraná · adicional à carga 515, após o controle 497
-- Referências 495, 497 e 499. Executar após rever a origem. A carga 515 não aplica este desconto.
-- Uma linha por prova. Os totais do período se repetem e não devem ser somados.
-- Se uma das provas mudar, deixar os totais do cenário em branco até nova decisão.
WITH bases AS MATERIALIZED (
 SELECT r.id,r.result FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 WHERE ((c.id=511 AND r.id=495) OR (c.id=513 AND r.id=497) OR (c.id=516 AND r.id=499))
 AND r.frozen AND r.status='ok' AND NOT r.truncated AND c.version=r.cell_version
 AND NOT c.archived AND r.sql_text=trim(c.content)
), decisoes AS (
 SELECT (x->>'principal')::int AS a,(x->>'reserva')::int AS b FROM bases CROSS JOIN jsonb_array_elements(result->'rows') x
 WHERE id=495 AND x->>'decisao'='contar_uma_vez'
), referencia AS (
 SELECT sum((x->>'participacoes')::int) AS total,sum((x->>'femininas')::int) AS femininas,
 sum((x->>'cadastradas')::int) AS cadastro,sum((x->>'coletadas')::int) AS coleta,
 sum((x->>'com_conclusoes')::int) AS com_conclusoes
 FROM bases CROSS JOIN jsonb_array_elements(result->'rows') x
 WHERE id=497 AND x->>'ano'='2026' AND x->>'corte'='2026-12-16' HAVING count(*)=12
), pares AS MATERIALIZED (
 SELECT (x->>'ea')::int AS a,(x->>'eb')::int AS b,(x->>'iguais')::int AS previsto,
 (x->>'invertidos_b')::int AS erros, (x->>'data_final')::date AS data, x->>'prova_a' AS prova
 FROM bases CROSS JOIN jsonb_array_elements(result->'rows') x
 WHERE id=499 AND x->>'estado'='PR' AND (
   (x->>'ea'='43452' AND x->>'eb'='48389') OR (x->>'ea'='44174' AND x->>'eb'='50140')
   OR (x->>'ea'='38726' AND x->>'eb'='50138'))
), selecionadas AS (SELECT a AS id_evento FROM pares UNION SELECT b FROM pares),
itens AS MATERIALIZED (
 SELECT r.id_evento,r.id_resultado,r.num_peito,r.percurso,upper(trim(r.nome)) AS pessoa,r.sexo,
        r.pcd,r.data_nascimento,r.idade_range,r.id_usuario,r.tempo_total,r.tempo_bruto,e.data_final,
        substring(lower(e.url_resultado) FROM '([^/?#]+[.]clax)([?#].*)?$') AS arquivo,lower(split_part(e.url_resultado,'/',3)) AS dominio
 FROM selecionadas JOIN public.tb_evento_corridas e USING(id_evento) JOIN public.tb_resultados r USING(id_evento)
 WHERE e.ativo AND e.pais='BR' AND e.estado='PR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 AND r.homologado AND r.status_final=0 AND r.concluinte
), volumes AS (SELECT id_evento,count(*) AS n FROM itens GROUP BY 1),
confronto AS (
 SELECT p.a,p.b,count(*) AS iguais,count(DISTINCT a.id_resultado) AS na,count(DISTINCT b.id_resultado) AS nb,
 count(*) FILTER(WHERE b.tempo_bruto<b.tempo_total) AS erros,count(*) FILTER(WHERE a.sexo='F') AS femininas
 FROM pares p JOIN itens a ON a.id_evento=p.a JOIN itens b ON b.id_evento=p.b AND a.data_final=p.data AND b.data_final=p.data
   AND a.arquivo=b.arquivo AND a.dominio=b.dominio AND a.dominio='feraesportes.com.br'
   AND a.pessoa=b.pessoa AND a.pessoa<>'' AND a.num_peito=b.num_peito AND a.num_peito>0
   AND a.sexo=b.sexo AND a.percurso=b.percurso AND a.percurso>0
   AND a.tempo_total=b.tempo_bruto AND a.tempo_total>time '00:00:00' AND a.tempo_total<=a.tempo_bruto
   AND a.pcd IS NOT DISTINCT FROM b.pcd AND a.idade_range IS NOT DISTINCT FROM b.idade_range
   AND a.data_nascimento IS NOT DISTINCT FROM b.data_nascimento AND (b.id_usuario IS NULL OR a.id_usuario=b.id_usuario)
 GROUP BY 1,2
), avaliacao AS (
 SELECT p.a AS manter,p.b AS reserva,p.prova,p.previsto,c.iguais,c.femininas,c.erros,
  coalesce(c.iguais=p.previsto AND c.erros=p.erros AND c.na=p.previsto AND c.nb=p.previsto
   AND va.n=p.previsto AND vb.n=p.previsto AND (SELECT count(*) FROM decisoes)=20
   AND NOT EXISTS (SELECT 1 FROM decisoes d WHERE p.a IN(d.a,d.b) OR p.b IN(d.a,d.b))
   AND NOT EXISTS (SELECT 1 FROM itens i JOIN public.tb_resultados_vinculo v USING(id_resultado) WHERE i.id_evento=p.b),false) AS confere
 FROM pares p LEFT JOIN confronto c USING(a,b)
 LEFT JOIN volumes va ON va.id_evento=p.a LEFT JOIN volumes vb ON vb.id_evento=p.b
), impacto AS (
 SELECT count(*) AS provas,sum(iguais) AS desconto,sum(femininas) AS desconto_f
 FROM avaliacao HAVING count(*)=3 AND bool_and(confere) AND sum(iguais)=973
)
SELECT a.*,r.total AS referencia_497,r.total-i.desconto AS cenario_conclusoes,r.femininas-i.desconto_f AS cenario_femininas,
 r.cadastro-i.provas AS cenario_cadastradas,r.coleta-i.provas AS cenario_coletadas,r.com_conclusoes-i.provas AS cenario_com_conclusoes
FROM avaliacao a CROSS JOIN referencia r LEFT JOIN impacto i ON true ORDER BY a.previsto DESC
), previsto_pr AS (
 SELECT x FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=r.cell_version AND c.version=1
 AND r.sql_text=trim(c.content) AND NOT c.archived AND r.status='ok' AND r.frozen AND NOT r.truncated
), ignorar_pr AS (
 SELECT a.reserva FROM confirmacao_pr a JOIN previsto_pr p ON p.x=to_jsonb(a)
 WHERE a.confere AND a.cenario_conclusoes=6858431
)
, cadastro AS MATERIALIZED (
 SELECT id_evento,data_final,extract(year FROM data_final)::int AS ano,extract(month FROM data_final)::int AS mes
 FROM public.tb_evento_corridas
 WHERE ativo IS TRUE AND pais='BR' AND ((data_final >= DATE '2025-01-01' AND data_final < DATE '2025-12-17')
                   OR (data_final >= DATE '2026-01-01' AND data_final < DATE '2026-12-17'))
), calendario AS MATERIALIZED (
 SELECT e.* FROM cadastro e WHERE (SELECT count(*)=20 AND sum(retirar)=14899 FROM reservas)
 AND (SELECT count(DISTINCT reserva) FROM ignorar_pr)=3 AND NOT EXISTS (SELECT 1 FROM ignorar_pr i WHERE e.id_evento=i.reserva AND e.ano=2026)
 AND NOT EXISTS (SELECT 1 FROM reservas d WHERE d.id_evento=e.id_evento AND e.ano=2026)
), por_evento AS (
 SELECT e.ano,e.mes,e.id_evento,e.data_final,count(r.id_resultado) AS brutos,
        count(r.id_resultado) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS conclusoes,
        count(r.id_resultado) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.sexo='F') AS femininas
 FROM calendario e LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento
 GROUP BY e.ano,e.mes,e.id_evento,e.data_final
)
SELECT ano,mes,make_date(ano,12,16) AS corte,count(*) AS cadastradas,
 count(*) FILTER(WHERE brutos>0) AS coletadas,count(*) FILTER(WHERE conclusoes>0) AS com_conclusoes,
 sum(conclusoes) AS participacoes,sum(femininas) AS femininas,
 max(data_final) FILTER(WHERE conclusoes>0) AS ultima_prova
FROM por_evento GROUP BY ano,mes ORDER BY ano,mes

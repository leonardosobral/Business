-- Conciliação 17/12 · Preço resumido · derivada da célula 497, revisão 1.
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
-- Anual 2026 em revisão até 16/12. Derivada da célula 366.
-- 2026: preço resumido, uma prova = um id_evento. Sem consultas de resultados.
-- Calendário anual BR/rua ativo, ranking nulo ou diferente de false, data_final.
-- Não certifica realização, categoria geral, preço efetivamente pago ou taxas.
eventos AS MATERIALIZED (
 SELECT d.id_evento,d.nome_evento,d.data_final,e.valor_inscricao,e.precos
 FROM calendario_pr d LEFT JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE d.ativo IS TRUE AND d.na_janela AND d.ano=2026 AND d.tipo_corrida='rua'
 AND (d.ranking IS NULL OR d.ranking<>'false')
), opcoes AS (
 SELECT e.id_evento,min(CASE WHEN jsonb_typeof(t.value->'valor')='number' THEN (t.value->>'valor')::numeric END) FILTER (WHERE coalesce(t.value->>'moeda','BRL')='BRL' AND CASE WHEN jsonb_typeof(t.value->'valor')='number' THEN (t.value->>'valor')::numeric>0 ELSE false END) AS menor_json
 FROM eventos e CROSS JOIN LATERAL jsonb_array_elements(CASE WHEN jsonb_typeof(e.precos)='array' THEN e.precos ELSE '[]'::jsonb END)t
 GROUP BY e.id_evento
), pagas AS (
 SELECT id_evento,valor_inscricao,row_number() OVER (ORDER BY valor_inscricao,id_evento) AS posicao,count(*) OVER () AS n
 FROM eventos WHERE valor_inscricao>0.01
), resumo AS (
 SELECT count(*) AS calendario,count(valor_inscricao) AS informadas,count(*) FILTER(WHERE valor_inscricao IS NULL) AS ausentes,
 count(*) FILTER(WHERE valor_inscricao=0.01) AS simbolicas,count(*) FILTER(WHERE valor_inscricao=0) AS zeradas,count(*) FILTER(WHERE valor_inscricao<0) AS negativas,
 (SELECT count(*) FROM pagas) AS analisadas,
 (SELECT avg(valor_inscricao)::text FROM pagas) AS media,
 (SELECT avg(valor_inscricao)::text FROM pagas WHERE posicao IN ((n+1)/2,(n+2)/2)) AS mediana,
 (count(valor_inscricao)*100.0/nullif(count(*),0))::text AS cobertura,
 (count(*) FILTER(WHERE valor_inscricao IS NULL)*100.0/nullif(count(*),0))::text AS ausencia,
 count(*) FILTER(WHERE o.menor_json IS NOT NULL AND e.valor_inscricao IS NOT NULL AND o.menor_json<>e.valor_inscricao) AS divergencias_json
 FROM eventos e LEFT JOIN opcoes o USING(id_evento)
), limites AS (SELECT column1 AS ordem,column2 AS rotulo,column3 AS inferior,column4 AS superior FROM (VALUES
 (1,'Até R$ 50',0.01::numeric,50::numeric),
 (2,'Acima de R$ 50 até R$ 100',50,100),
 (3,'Acima de R$ 100 até R$ 150',100,150),
 (4,'Acima de R$ 150 até R$ 200',150,200),
 (5,'Acima de R$ 200',200,NULL))t
), faixas AS (
 SELECT l.ordem,l.rotulo,count(p.id_evento) AS contagem,(count(p.id_evento)*100.0/nullif((SELECT analisadas FROM resumo),0))::text AS percentual
 FROM limites l LEFT JOIN pagas p ON p.valor_inscricao>l.inferior AND (l.superior IS NULL OR p.valor_inscricao<=l.superior)
 GROUP BY l.ordem,l.rotulo
)
SELECT jsonb_build_object('ano',2026,'inicio','2026-01-01','fim','2026-12-16','coletado_em',current_timestamp,
 'regra','Calendário anual BR/rua ativo; ranking nulo ou diferente de false; data_final em 2026, somente até 16/12. Uma prova = id_evento. Campo valor_inscricao, descrito como menor valor positivo publicado; pode refletir lotes, kits, distâncias ou descontos restritos. Não equivale ao preço geral ou ao gasto efetivo; taxas adicionais não somadas. Média e mediana não ponderadas, valores acima de R$ 0,01; simbólicos, zeros, negativos e ausentes fora da amostra paga. Não identifica automaticamente PCD ou gratuidade. Cadastro não certifica realização; amostra não representa o mercado. Corte anual de preços não altera o corte de resultados até 16/12.',
 'resumo',(SELECT to_jsonb(resumo) FROM resumo),
 'faixas',(SELECT jsonb_agg(to_jsonb(faixas) ORDER BY ordem) FROM faixas)) AS payload

-- Conciliação 17/12 · Porte das provas · derivada da célula 499, revisão 1.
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
-- Anual 2026 em revisão até 16/12. Derivada da célula 368.
-- Porte observado na captura, por evento (todas as distâncias juntas).
-- Não estima capacidade, inscrições vendidas ou captura completa.
periodos AS (SELECT column1 AS ano,column2 AS inicio,column3 AS fim FROM (VALUES(2025,DATE '2025-01-01',DATE '2025-12-16'),(2026,DATE '2026-01-01',DATE '2026-12-16'))t),
eventos AS MATERIALIZED (
 SELECT e.ano,e.id_evento,e.concluintes
 FROM calendario_pr e
 WHERE e.na_janela AND e.ativo IS TRUE AND e.tipo_corrida='rua' AND (e.ranking IS NULL OR e.ranking<>'false')
), por_prova AS MATERIALIZED (
 SELECT ano,id_evento,concluintes AS participacoes FROM eventos WHERE concluintes>0
), ordenadas AS (
 SELECT *,row_number() OVER(PARTITION BY ano ORDER BY participacoes,id_evento) AS posicao,
 row_number() OVER(PARTITION BY ano ORDER BY participacoes DESC,id_evento) AS maior,count(*) OVER(PARTITION BY ano) AS n FROM por_prova
), resumo AS (
 SELECT p.ano,p.inicio,p.fim,(SELECT count(*) FROM eventos e WHERE e.ano=p.ano) AS calendario,count(o.id_evento) AS provas,coalesce(sum(participacoes),0) AS participacoes,
 avg(participacoes)::text AS media,avg(participacoes) FILTER(WHERE posicao IN ((n+1)/2,(n+2)/2))::text AS mediana,
 count(*) FILTER(WHERE maior<=ceil(n*0.1)) AS maiores_provas,
 coalesce(sum(participacoes) FILTER(WHERE maior<=ceil(n*0.1)),0) AS maiores_participacoes,
 (sum(participacoes) FILTER(WHERE maior<=ceil(n*0.1))*100.0/nullif(sum(participacoes),0))::text AS concentracao
 FROM periodos p LEFT JOIN ordenadas o USING(ano) GROUP BY p.ano,p.inicio,p.fim
), limites AS (SELECT column1 AS ordem,column2 AS rotulo,column3 AS inferior,column4 AS superior FROM (VALUES
 (1,'1–99',1,99),(2,'100–499',100,499),(3,'500–999',500,999),(4,'1.000–4.999',1000,4999),(5,'5.000+',5000,NULL))t),
faixas AS (
 SELECT p.ano,l.ordem,l.rotulo,count(o.id_evento) AS provas,coalesce(sum(o.participacoes),0) AS participacoes,
 (count(o.id_evento)*100.0/nullif((SELECT provas FROM resumo r WHERE r.ano=p.ano),0))::text AS percentual_provas,
 (coalesce(sum(o.participacoes),0)*100.0/nullif((SELECT participacoes FROM resumo r WHERE r.ano=p.ano),0))::text AS percentual_participacoes
 FROM periodos p CROSS JOIN limites l LEFT JOIN por_prova o ON o.ano=p.ano AND o.participacoes>=l.inferior AND (l.superior IS NULL OR o.participacoes<=l.superior)
 GROUP BY p.ano,l.ordem,l.rotulo
)
SELECT jsonb_build_object('coletado_em',current_timestamp,
 'regra','Provas ativas BR/rua elegíveis ao ranking (nulo ou diferente de false), pela data final. Uma prova = id_evento; todas as modalidades somadas. Participações com status_final=0, homologado=true e concluinte=true; todas as idades, sem corte 14+, ausentes e faixas amplas continuam explicitamente desconhecidos. São linhas de conclusão registradas, não atletas únicos nem inscrições vendidas; captura parcial pode reduzir o porte observado. Somente provas com ao menos uma conclusão integram média, mediana e faixas. Top 10% usa ceil(0,1*n), ordem por volume decrescente e id_evento para desempate; os empatados no limite não são todos incluídos. Janelas de 01/01 a 16/12 nos dois anos. Alterações na coleta podem afetar a comparação.',
 'edicoes',(SELECT jsonb_object_agg(r.ano,jsonb_build_object('resumo',to_jsonb(r),'faixas',(SELECT jsonb_agg(to_jsonb(faixas)-'ano' ORDER BY ordem) FROM faixas WHERE ano=r.ano))) FROM resumo r)) AS payload

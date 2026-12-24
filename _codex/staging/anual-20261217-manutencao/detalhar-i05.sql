-- 17/12 · Revisão I05 · categorias com intervalo vazio em cada prova da execução 489
-- Conferência na origem. A coluna leitura_funcao é diagnóstico. Nunca aplicar em massa.
-- Só há indicação de faixa à direita para rótulos de idade explícitos das provas conferidas.
-- Para 43967 conferir o regulamento no lugar de interpretar literalmente 30 a 30.
WITH alvo AS MATERIALIZED (
 SELECT (it->>'id_evento')::int AS id_evento,(it->>'afetados')::int AS previsto
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x CROSS JOIN jsonb_array_elements(x->'itens') it
 WHERE r.id=489 AND c.id=473 AND r.frozen AND r.status='ok' AND NOT r.truncated AND c.version=r.cell_version
 AND r.sql_text=trim(c.content) AND NOT c.archived AND x->>'codigo'='i05'
), v AS (
 SELECT a.id_evento,e.nome_evento,e.url_resultado,a.previsto,trim(r.nome_categoria) AS rotulo,
        r.idade_range::text AS gravado,count(*) AS n,
        count(*) FILTER(WHERE r.data_nascimento<=e.data_final AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) AS com_nascimento
 FROM alvo a JOIN public.tb_evento_corridas e USING(id_evento) JOIN public.tb_resultados r USING(id_evento)
 WHERE e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 AND r.homologado AND r.concluinte AND r.status_final=0 AND r.idade_range IS NOT NULL
 AND (isempty(r.idade_range) OR lower(r.idade_range)<0 OR lower(r.idade_range)>120 OR upper(r.idade_range)>121
      OR upper(r.idade_range)<=0 OR (lower_inf(r.idade_range) AND upper_inf(r.idade_range)))
 GROUP BY 1,2,3,4,5,6
), classificada AS (
 SELECT *,public.extrair_faixa_etaria(rotulo) AS leitura_funcao,
 CASE WHEN sum(n) OVER(PARTITION BY id_evento)<>previsto OR gravado<>'empty' THEN 'Revisar lote'
 WHEN rotulo ~ '^[0-9]{0,2}[MF]0000$' THEN 'Marcador sem idade'
 WHEN rotulo ~ '^[MFX]{1,2}-1-1$' AND com_nascimento=n THEN 'Marcador com nascimento'
 WHEN id_evento IN (50222,50233) AND rotulo='6 - 6 a 9 anos' THEN 'Categoria de 6 a 9 anos'
 WHEN id_evento=45582 AND rotulo ~ '^[MF](1010|1111|1212|1313)$' THEN 'Idade única em prova infantil'
 WHEN id_evento=43967 AND rotulo='30 A 30 ANOS MAS' THEN 'Conferir 30 a 39 no regulamento'
 ELSE 'Conferir rótulo isolado' END AS acao
 FROM v
)
SELECT id_evento,nome_evento,rotulo,gravado,n,com_nascimento,leitura_funcao,acao,
 CASE WHEN acao IN ('Categoria de 6 a 9 anos','Idade única em prova infantil') THEN leitura_funcao END AS faixa_candidata,
 url_resultado
FROM classificada ORDER BY acao,id_evento,rotulo

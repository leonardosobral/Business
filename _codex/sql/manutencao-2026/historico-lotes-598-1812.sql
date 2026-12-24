-- Histórico em lotes · município, IBGE, organizador e idade por prova · 16 e 17/12/2026
-- Cada item é uma prova. Compare apenas as execuções indicadas em cada lote. Uma mesma ficha pode passar por várias rodadas.
-- Em idade, quantidade é a redução de alertas I06. No cadastro, a unidade é ficha. Organizadores são internos.
-- Para consultar uma só prova, filtre por id_evento em detalhe. Não use esse histórico como lista para reaplicar ajustes.
WITH refs(execucao,celula,linhas) AS (VALUES
 (375,470,154),(382,470,49),(376,471,133),(387,471,131),(462,470,42),(466,470,42),
 (486,470,42),(563,470,7),(477,508,401),(481,508,157)
), fontes AS MATERIALIZED (
 SELECT f.*,r.result FROM refs f JOIN estudo.notebook_runs r ON r.id=f.execucao AND r.cell_id=f.celula
 JOIN estudo.notebook_cells c ON c.id=r.cell_id AND c.notebook_id=70
 WHERE r.status='ok' AND r.frozen AND NOT r.truncated AND r.row_count=f.linhas AND jsonb_array_length(r.result->'rows')=f.linhas
), base AS MATERIALIZED (
 SELECT execucao AS k,x->>'codigo' AS regra,(j->>'id_evento')::int AS id_evento,j->>'prova' AS prova,
 CASE WHEN celula=508 THEN (j->>'total')::int ELSE 1 END AS qtd
 FROM fontes CROSS JOIN jsonb_array_elements(result->'rows') x CROSS JOIN jsonb_array_elements(x->'itens') j
 WHERE celula=508 OR celula=471 AND x->>'codigo'='o03'
 OR execucao IN (375,382) AND x->>'codigo' IN ('g03','g06','g07')
 OR execucao IN (462,466,486,563) AND x->>'codigo'='g06'
), variacao AS (
 SELECT id_evento,max(prova) AS prova,
 bool_or(k=375 AND regra IN ('g03','g07')) AND NOT bool_or(k=382 AND regra IN ('g03','g07')) AS cidade,
 bool_or(k=375 AND regra='g06') AND NOT bool_or(k=382 AND regra='g06') AS ibge,
 bool_or(k=376) AND NOT bool_or(k=387) AS organizador,
 bool_or(k=462) AND NOT bool_or(k=466) AS municipio,
 bool_or(k=486) AND NOT bool_or(k=563) AS vinculo,
 sum(CASE WHEN k=477 THEN qtd WHEN k=481 THEN -qtd ELSE 0 END) AS idades
 FROM base GROUP BY id_evento
), mudancas AS (
 SELECT id_evento,prova,470 AS celula,375 AS anterior,382 AS posterior,1 AS quantidade,
 CASE WHEN id_evento IN (44752,50387,50392,51993) THEN 'Município conferido em fonte'
      WHEN cidade THEN 'Grafia do município' ELSE 'Código IBGE' END AS tema,ibge AS incluiu_ibge
 FROM variacao WHERE cidade OR ibge
 UNION ALL
 SELECT id_evento,prova,471,376,387,1,'Organizador · interno',NULL FROM variacao WHERE organizador
 UNION ALL
 SELECT id_evento,prova,470,462,466,1,'Município pelo ID',NULL FROM variacao WHERE municipio
 UNION ALL
 SELECT id_evento,prova,470,486,563,1,
 CASE WHEN id_evento=47128 THEN 'País · Venezuela'
 WHEN id_evento IN (36464,36470,36479,36560,37137,37644,37869,38352,39550,42746,42842,43488,44911,45853,45856,46018,46024,46320,46582,46604,46619,46644,46698,46740,47128,47565,47879,48171,48459,48525,48737,48739,48778,48798,48881,48897,48920,48986,49078,49109,49121,49203,49230,49243,49274,49367,49383,49494,49544,49644,49778,49876,49877,50140,50278,50369,50423,50792,50861,50938,50950,51087,51116,51177,51179,51239,51241,51606,51952,59304,59312,59557,59907) THEN 'Vínculo municipal'
 ELSE 'Código IBGE' END,NULL FROM variacao WHERE vinculo
 UNION ALL
 SELECT id_evento,prova,508,477,481,idades,'Última idade da categoria',NULL FROM variacao WHERE idades>0
), detalhe AS (
 SELECT m.*,coalesce(nullif(m.prova,''),e.nome_evento) AS nome,
 row_number() OVER (PARTITION BY posterior,tema ORDER BY m.id_evento) AS pos
 FROM mudancas m LEFT JOIN public.tb_evento_corridas e USING(id_evento)
)
SELECT CASE WHEN posterior=563 THEN DATE '2026-12-17' ELSE DATE '2026-12-16' END AS registrado,
 celula,anterior,posterior,tema,1+(pos-1)/50 AS lote,count(*) AS fichas,sum(quantidade) AS quantidade,
 jsonb_agg(jsonb_build_object('id_evento',id_evento,'prova',nome,'quantidade',quantidade,'incluiu_ibge',incluiu_ibge) ORDER BY id_evento) AS itens,
 coalesce(bool_and(id_evento>0 AND coalesce(nome,'')<>'' AND quantidade>0) AND
 (SELECT count(*) FROM fontes)=(SELECT count(*) FROM refs),false) AS confere
FROM detalhe GROUP BY celula,anterior,posterior,tema,1+(pos-1)/50
ORDER BY posterior DESC,tema,lote

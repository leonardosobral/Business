-- 27/12/2026 · Corte anual até 26/12 · Contagem única com o vínculo 6131 e a justificativa de cada prova
-- Manutenção de 27/12 · Contagem única no estudo de 2026 | revisão da triagem 845
-- A lista é deliberada. Uma nova coincidência nunca entra sozinha.
-- Conferir as duas fichas inteiras. Só publicar contagens, sem nomes de atletas nem números de peito.
-- Não atualizar o portal, os vínculos de conta, o BI de origem ou as versões anteriores.
WITH referencia AS MATERIALIZED (
 SELECT (x->>'evento_a')::int AS evento_a,(x->>'evento_b')::int AS evento_b,
        (x->>'total_a')::int AS previsto_a,(x->>'total_b')::int AS previsto_b,
        (x->>'coincidencias')::int AS previstas,(x->>'data_final')::date AS dia,
        x->>'estado' AS uf,x->>'prova_a' AS prova_a,x->>'prova_b' AS prova_b
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=845 AND r.cell_id=608 AND r.cell_version=1 AND r.frozen AND NOT r.truncated
   AND r.status='ok' AND r.row_count=57 AND c.version=r.cell_version AND r.sql_text=trim(c.content)
   AND c.notebook_id=70 AND NOT c.archived
), escolha(manter,separar,localidade,criterio) AS (
 VALUES
 (45955,47353,3637,'Santos. Mesma classificação. Preservar o cadastro com percurso e conta'),
 (49526,59171,3128,'Araraquara. Preservar cadastro e conta. Usar categoria da chegada equivalente em 59171'),
 (38904,40339,893,'Cadastro com referência externa'),
 (49056,59274,1009,'Organizador e percursos'),
 (47111,47112,476,'Equivalentes nos campos do estudo. Desempate pelo menor ID'),
 (38983,48041,3396,'Cadastro ativo com percursos'),
 (44967,43753,2622,'Vínculo entre edições'),
 (46042,47355,3011,'Largada, organizador e vínculo entre edições'),
 (32659,38000,4331,'Mesmo resultado. Preservar a conta em 32659. A 38000 liga a edição de 2027 no portal'),
 (41589,41763,78,'Percursos cadastrados'),
 (42422,43005,4202,'Município conferido e organizador preenchido'),
 (48744,59650,3115,'Organizador, percursos e vínculo entre edições'),
 (51101,59035,1528,'Organizador e percursos'),
 (41666,42218,4634,'Percursos cadastrados'),
 (38977,39780,4386,'Preserva as contas vinculadas'),
 (38294,39936,3067,'Largada e organizador'),
 (49283,49387,5247,'Equivalentes nos campos do estudo. Desempate pelo menor ID'),
 (43055,45269,822,'Largada, organizador e percursos'),
 (48363,42267,1370,'Vínculo entre edições'),
 (48512,48173,4407,'Organizador e percurso')
), lados AS (
 SELECT evento_a AS id_evento FROM referencia UNION ALL SELECT evento_b FROM referencia
), ids AS MATERIALIZED (
 SELECT id_evento,count(*) AS usos FROM lados GROUP BY 1
), itens AS MATERIALIZED (
 SELECT t.id_evento,t.id_resultado,t.num_peito,t.percurso,t.sexo,t.tempo_total,t.tempo_bruto,
        upper(trim(t.nome)) AS nome,t.data_nascimento,t.idade_range,t.nome_categoria,t.pcd,
        nullif(t.id_usuario,0) AS conta,t.origem_resultado='oficial' AS oficial,
        t.status_final=0 AND t.homologado AND t.concluinte AS valido
 FROM ids i JOIN public.tb_resultados t USING(id_evento)
), totais AS (
 SELECT t.id_evento,count(*) AS registros,count(*) FILTER(WHERE valido) AS concluintes,
        count(*) FILTER(WHERE valido AND sexo='F') AS feminino
 FROM itens t GROUP BY 1
), protegidos AS MATERIALIZED (
 SELECT DISTINCT i.id_evento FROM itens i JOIN public.tb_resultados_vinculo v USING(id_resultado)
 UNION SELECT g.id_evento FROM public.tb_agregadores_eventos g JOIN ids i USING(id_evento)
), comparacao AS MATERIALIZED (
 SELECT p.evento_a,p.evento_b,
   count(*) AS iguais,count(DISTINCT a.id_resultado) AS unicos_a,count(DISTINCT b.id_resultado) AS unicos_b,
   count(*) FILTER(WHERE a.id_evento=49526 AND b.id_evento=59171 AND a.percurso=5
      AND a.oficial AND b.oficial AND a.pcd IS NOT DISTINCT FROM b.pcd
      AND a.idade_range IS NULL AND a.nome_categoria=a.sexo||'099'
      AND a.data_nascimento IS NULL AND b.data_nascimento IS NULL
      AND b.nome_categoria ~ '^[MF][0-9]{4}$' AND left(b.nome_categoria,1)=b.sexo
      AND b.idade_range IS NOT NULL AND NOT isempty(b.idade_range)
      AND (b.idade_range=public.extrair_faixa_etaria(b.nome_categoria)::int4range
        OR (b.nome_categoria='M0015' AND b.idade_range=int4range(0,15,'[)')))) AS detalhe,
   count(*) FILTER(WHERE a.tempo_bruto IS DISTINCT FROM b.tempo_bruto) AS bruto,
   count(*) FILTER(WHERE a.data_nascimento IS DISTINCT FROM b.data_nascimento) AS nascimento,
   count(*) FILTER(WHERE a.idade_range IS DISTINCT FROM b.idade_range OR a.nome_categoria IS DISTINCT FROM b.nome_categoria
                         OR a.pcd IS DISTINCT FROM b.pcd) AS categoria,
   count(*) FILTER(WHERE a.conta IS DISTINCT FROM b.conta AND a.conta IS NOT NULL) AS exclusiva_a,
   count(*) FILTER(WHERE a.conta IS DISTINCT FROM b.conta AND b.conta IS NOT NULL) AS exclusiva_b,
   count(*) FILTER(WHERE a.oficial IS TRUE AND b.oficial IS NOT TRUE) AS oficial_a,
   count(*) FILTER(WHERE b.oficial IS TRUE AND a.oficial IS NOT TRUE) AS oficial_b
 FROM referencia p JOIN itens a ON a.id_evento=p.evento_a
 JOIN itens b ON b.id_evento=p.evento_b AND a.num_peito=b.num_peito AND a.percurso=b.percurso
   AND a.tempo_total=b.tempo_total AND a.sexo=b.sexo AND a.nome=b.nome
 WHERE a.valido AND b.valido AND a.num_peito>0 AND a.percurso>0 AND a.tempo_total>TIME '00:00:00'
   AND a.sexo IN ('F','M') AND a.nome<>''
 GROUP BY 1,2
), aval AS (
 SELECT p.evento_a,p.evento_b,p.dia AS data_final,p.uf,a.id_localidade AS local_a,b.id_localidade AS local_b,
        p.prova_a,p.prova_b,ta.concluintes AS total_a,tb.concluintes AS total_b,
        coalesce(c.iguais,0) AS iguais,c.bruto,c.nascimento,c.categoria,c.exclusiva_a,c.exclusiva_b,
        e.manter,e.separar,e.criterio,ta.feminino,
        CASE
         WHEN a.id_evento IS NULL OR b.id_evento IS NULL OR ia.usos<>1 OR ib.usos<>1
           OR a.data_final IS DISTINCT FROM p.dia OR b.data_final IS DISTINCT FROM p.dia
           OR a.estado IS DISTINCT FROM p.uf OR b.estado IS DISTINCT FROM p.uf
           OR a.nome_evento IS DISTINCT FROM p.prova_a OR b.nome_evento IS DISTINCT FROM p.prova_b
           OR a.pais IS DISTINCT FROM 'BR' OR b.pais IS DISTINCT FROM 'BR'
           OR ta.concluintes IS DISTINCT FROM p.previsto_a OR tb.concluintes IS DISTINCT FROM p.previsto_b
          THEN 'Cadastro ou volume mudou desde a triagem'
         WHEN p.previsto_a<>p.previstas OR p.previsto_b<>p.previstas THEN 'Sobreposição parcial'
         WHEN c.iguais IS DISTINCT FROM p.previstas OR c.iguais<=0 OR c.unicos_a<>c.iguais OR c.unicos_b<>c.iguais THEN 'Conferir identificação e tempo líquido'
         WHEN a.id_localidade IS NULL OR a.id_localidade<=0 OR a.id_localidade IS DISTINCT FROM b.id_localidade
           OR upper(trim(a.cidade)) IS DISTINCT FROM upper(trim(b.cidade)) OR nullif(trim(a.cidade),'') IS NULL
           OR NOT EXISTS (SELECT 1 FROM public.tb_cidades m WHERE m.id_localidade=a.id_localidade
                          AND upper(trim(m.nome_cidade))=upper(trim(a.cidade)) AND m.uf=a.estado
                          AND (a.cod_cidade IS NULL OR a.cod_cidade=m.cod_cidade)
                          AND (b.cod_cidade IS NULL OR b.cod_cidade=m.cod_cidade))
           OR (e.localidade IS DISTINCT FROM a.id_localidade AND e.manter IS NOT NULL)
          THEN 'Conferir município de largada'
         WHEN c.nascimento>0 THEN 'Nascimento divergente ou ausente em um dos lados'
         WHEN c.bruto>0 THEN 'Conferir tempo bruto'
         WHEN p.evento_a=45955 AND (p.evento_b<>47353 OR p.dia<>DATE '2026-09-06' OR c.iguais<>534
           OR a.url_resultado IS DISTINCT FROM 'https://www.apuracaodetempos.com.br/Resultados/1corridadapadroeira/Resultados.html'
           OR replace(b.url_resultado,'http://','https://') IS DISTINCT FROM a.url_resultado) THEN 'Rever a fonte de Santos'
         WHEN p.evento_a=49526 AND (p.evento_b<>59171 OR p.dia<>DATE '2026-11-28'
           OR c.categoria<>221 OR c.detalhe<>221 OR c.iguais<>221
           OR b.url_resultado IS DISTINCT FROM 'https://resultado.chiptiming.com.br/resultados/2026/desafiofit2026')
           THEN 'Rever a origem das faixas em Araraquara'
         WHEN c.categoria>0 AND NOT (p.evento_a=49526 AND p.evento_b=59171 AND c.detalhe=221) THEN 'Conferir categoria, faixa e PCD'
         WHEN (c.exclusiva_a>0 AND (e.manter IS NULL OR e.manter<>p.evento_a))
           OR (c.exclusiva_b>0 AND (e.manter IS NULL OR e.manter<>p.evento_b)) THEN 'Vínculo de conta exclusivo'
         WHEN e.manter IS NULL THEN 'Sem decisão individual'
         WHEN a.data_inicial IS DISTINCT FROM b.data_inicial OR a.tipo_corrida IS DISTINCT FROM b.tipo_corrida
           OR a.status_evento IS DISTINCT FROM b.status_evento OR a.homologado IS DISTINCT FROM b.homologado
           OR a.ranking IS DISTINCT FROM b.ranking OR a.info_duplicado IS NOT NULL OR b.info_duplicado IS NOT NULL
           OR a.resultado_completo IS NOT TRUE OR b.resultado_completo IS NOT TRUE OR ta.registros<>tb.registros
           OR (e.separar=p.evento_a AND (a.id_agrega_evento IS NOT NULL OR c.oficial_a>0 OR b.ativo IS NOT TRUE))
           OR (e.separar=p.evento_b AND ((b.id_agrega_evento IS NOT NULL AND NOT (
               e.manter=32659 AND e.separar=38000 AND b.id_agrega_evento=6131 AND a.id_agrega_evento IS NULL
               AND p.dia=DATE '2026-03-15' AND c.iguais=837 AND c.exclusiva_b=0
               AND NOT EXISTS (SELECT 1 FROM public.tb_evento_corridas o WHERE o.id_agrega_evento=6131
                   AND o.id_evento<>38000 AND o.ativo AND o.data_final BETWEEN DATE '2025-01-01' AND DATE '2026-12-31')
           )) OR c.oficial_b>0 OR a.ativo IS NOT TRUE))
           OR EXISTS (SELECT 1 FROM public.tb_evento_corridas_fornecedores f WHERE f.id_evento=e.separar AND f.id_fornecedor_tipo=2)
           OR EXISTS (SELECT 1 FROM public.tb_evento_corridas o WHERE o.id_evento=e.separar AND nullif(trim(o.organizador),'') IS NOT NULL)
           OR EXISTS (SELECT 1 FROM protegidos v WHERE v.id_evento=e.separar)
           OR EXISTS (SELECT 1 FROM public.tb_evento_duplicidade_descartes d
                      WHERE least(d.id_evento_a,d.id_evento_b)=p.evento_a AND greatest(d.id_evento_a,d.id_evento_b)=p.evento_b)
          THEN 'Rever situação do evento, vínculo ou origem'
        END AS pendencia
 FROM referencia p JOIN ids ia ON ia.id_evento=p.evento_a JOIN ids ib ON ib.id_evento=p.evento_b
 LEFT JOIN escolha e ON least(e.manter,e.separar)=p.evento_a AND greatest(e.manter,e.separar)=p.evento_b
 LEFT JOIN public.tb_evento_corridas a ON a.id_evento=p.evento_a
 LEFT JOIN public.tb_evento_corridas b ON b.id_evento=p.evento_b
 LEFT JOIN totais ta ON ta.id_evento=p.evento_a LEFT JOIN totais tb ON tb.id_evento=p.evento_b
 LEFT JOIN comparacao c USING(evento_a,evento_b)
)
SELECT evento_a,evento_b,data_final,uf,
   CASE WHEN pendencia IS NULL THEN 'contar_uma_vez' ELSE 'revisar' END AS decisao,
   CASE WHEN pendencia IS NULL THEN manter END AS principal,
   CASE WHEN pendencia IS NULL THEN separar END AS reserva,
   CASE WHEN pendencia IS NULL THEN iguais ELSE 0 END AS retirar,
   CASE WHEN pendencia IS NULL THEN feminino ELSE 0 END AS feminino_reserva,
   coalesce(pendencia,criterio) AS motivo,
   total_a,total_b,iguais,bruto,nascimento,categoria,exclusiva_a,exclusiva_b,local_a,local_b,prova_a,prova_b
FROM aval ORDER BY retirar DESC,iguais DESC,evento_a,evento_b
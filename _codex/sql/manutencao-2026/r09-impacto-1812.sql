-- R09 · Impacto por prova e conferência da cronometragem · 18/12/2026
-- Fotografias de 18/12 (R09 #781) e 16/12 (leitor interno #733). Diagnóstico sem alterações.
-- Referências manuais do dia 18/12 no registro da seção. Rever as fontes após nova coleta.
-- O campo nome serve apenas como filtro. Sem exibir nome de atleta, número de peito ou identificador de resultado.
-- O cenário da prova inteira inclui as conclusões com e sem alerta. Não somar os cenários.
-- Recorte do anual conforme célula 574 v1.
-- Anual 2026 · 49 pares de cadastro · controle 665 · corte de 16/12 · origem 568
WITH adicionais_pr AS MATERIALIZED (
 SELECT (x->>'manter')::int AS principal, (x->>'reserva')::int AS reserva,
        (x->>'iguais')::int AS n, (x->>'femininas')::int AS mulheres
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=3
 AND x->>'confere'='true' AND x->>'cenario_conclusoes'='6858431'
), valida_pr AS (
 SELECT count(*)=3 AND count(DISTINCT p.principal)=3 AND count(DISTINCT p.reserva)=3
   AND sum(p.n)=973 AND sum(p.mulheres)=547
   AND bool_and((p.principal=43452 AND p.reserva=48389 AND p.n=438)
       OR (p.principal=44174 AND p.reserva=50140 AND p.n=300)
       OR (p.principal=38726 AND p.reserva=50138 AND p.n=235)) AS ok
 FROM adicionais_pr p JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=p.principal
 JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=p.reserva
 WHERE a.na_janela AND b.na_janela AND a.ano=2026 AND b.ano=2026 AND a.ativo AND b.ativo
 AND a.data_final=b.data_final AND a.estado='PR' AND b.estado='PR'
 AND a.concluintes=p.n AND b.concluintes=p.n AND a.feminino=p.mulheres AND b.feminino=p.mulheres
 AND EXISTS (SELECT 1 FROM estudo.fat_perfil_br_2026_20261217_audit audit WHERE audit.snapshot_id='358537186:358537186:' AND audit.status='ready_for_review' AND audit.cutoff=DATE '2026-12-16'
      AND audit.quality->'duplicidades'->>'execucao'='495' AND audit.quality->>'eligible'='6859404')
), duplas_rj_go AS MATERIALIZED (
 SELECT (x->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=(x->>'principal')::int
 JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=(x->>'reserva')::int
 WHERE r.id=589 AND r.cell_id=554 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=2
 AND x->>'confere'='true' AND a.na_janela AND b.na_janela AND a.ano=2026 AND b.ano=2026 AND a.ativo AND b.ativo
 AND a.data_final=b.data_final AND a.concluintes=(x->>'principal_n')::int AND b.concluintes=(x->>'retirar')::int
 AND b.feminino=(x->>'femininas')::int AND
 ((a.id_evento=38689 AND b.id_evento=42896 AND b.concluintes=6694) OR
  (a.id_evento=44956 AND b.id_evento=44367 AND b.concluintes=164))
), sete_adicionais AS MATERIALIZED (
 SELECT (x->>'reserva')::int AS reserva
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=621 AND n.cell_id=564 AND n.row_count=7 AND n.cell_version=1 AND c.version=1 AND NOT c.archived
 AND n.frozen AND n.status='ok' AND NOT n.truncated AND n.sql_text=trim(c.content)
 AND x->>'confere'='true' AND (x->>'reserva')::int IN (47337,38910,59635,46747,44593,52233,42369)
), quinze AS MATERIALIZED (
 SELECT (x->>'principal')::int AS principal,(x->>'reserva')::int AS reserva,
        (x->>'retirar')::int AS retirar,(x->>'femininas')::int AS femininas
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=642 AND n.cell_id=566 AND c.version=1 AND c.version=n.cell_version AND NOT c.archived
 AND n.frozen AND n.status='ok' AND NOT n.truncated AND n.row_count=15 AND n.sql_text=trim(c.content)
 AND x->>'confere'='true' AND (x->>'reserva')::int IN (37822,48761,45257,42016,59929,43077,38242,45048,48358,59039,43754,41756,37816,59639,59638)
), valida_quinze AS (
 SELECT count(DISTINCT reserva)=15 AND count(DISTINCT principal)=15 AND sum(retirar)=30588 AND sum(femininas)=16825 AS ok FROM quinze
), decisoes49 AS MATERIALIZED (
 SELECT (x->>'pos')::int AS pos,(x->>'cadastros')::int AS cadastros,(x->>'retirar')::int AS retirar,(x->>'femininas')::int AS femininas
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=665 AND n.cell_id=572 AND c.version=1 AND c.version=n.cell_version AND NOT c.archived
 AND n.frozen AND n.status='ok' AND NOT n.truncated AND n.row_count=49 AND n.sql_text=trim(c.content)
 AND x->>'confere'='true'
), valida49 AS (
 SELECT count(DISTINCT pos)=49 AND sum(cadastros)=41 AND sum(retirar)=2534 AND sum(femininas)=1198 AS ok FROM decisoes49
), calendario_pr AS NOT MATERIALIZED (
 SELECT e.id_evento,
 CASE WHEN e.id_evento=42036 THEN 'Circuito das Estações 2026 - Inverno - João Pessoa' WHEN e.id_evento=41602 THEN '41ª Corrida Otaviano Ferreira'
 WHEN e.id_evento=46526 THEN '2ª Edição Corrida Farmelhor' ELSE e.nome_evento END AS nome_evento,
 e.data_final,
 e.ano,
 e.cidade,
 e.estado,
 e.tipo_corrida,
 CASE WHEN e.id_evento=40167 THEN 718 WHEN e.id_evento=42036 THEN 1751 ELSE e.id_agrega_evento END AS id_agrega_evento,
 CASE WHEN e.id_evento IN (42036,40167) THEN 'corrida' ELSE e.tipo_agregacao END AS tipo_agregacao,
 CASE WHEN e.id_evento IN (41597,41602) THEN false ELSE e.resultado_completo END AS resultado_completo,
 e.ativo,
 e.ranking,
 e.cod_cidade,
 e.na_janela,
 CASE e.id_evento WHEN 41597 THEN 222 WHEN 41602 THEN 3958 ELSE e.registros_coletados END AS registros_coletados,
 CASE e.id_evento WHEN 59022 THEN 5587 WHEN 41711 THEN 232 WHEN 42036 THEN 2585 WHEN 39334 THEN 732 WHEN 41602 THEN 1307 WHEN 41597 THEN 222 ELSE e.concluintes END AS concluintes,
 CASE e.id_evento WHEN 59022 THEN 3097 WHEN 41711 THEN 130 WHEN 42036 THEN 1369 WHEN 39334 THEN 394 WHEN 41602 THEN 727 WHEN 41597 THEN 99 ELSE e.feminino END AS feminino,
 CASE e.id_evento WHEN 59022 THEN 5587 WHEN 41711 THEN 232 WHEN 42036 THEN 2585 WHEN 39334 THEN 732 WHEN 41602 THEN 1307 WHEN 41597 THEN 222 ELSE e.origem_oficial END AS origem_oficial,
 CASE e.id_evento WHEN 59022 THEN '[{"percurso":5,"concluintes":4171},{"percurso":10,"concluintes":927},{"percurso":21.097,"concluintes":489}]'::jsonb WHEN 41711 THEN '[{"percurso":3,"concluintes":80},{"percurso":6,"concluintes":152}]'::jsonb WHEN 42036 THEN '[{"percurso":5,"concluintes":2020},{"percurso":10,"concluintes":565}]'::jsonb WHEN 39334 THEN '[{"percurso":3,"concluintes":16},{"percurso":5,"concluintes":716}]'::jsonb WHEN 41602 THEN '[{"percurso":1,"concluintes":5},{"percurso":1.5,"concluintes":2},{"percurso":3,"concluintes":212},{"percurso":5,"concluintes":723},{"percurso":10,"concluintes":365}]'::jsonb WHEN 41597 THEN '[{"percurso":5,"concluintes":222}]'::jsonb ELSE e.percursos END AS percursos,
 CASE WHEN e.id_evento=41602 THEN 2 WHEN e.id_evento=41597 THEN 0 ELSE e.processamentos_com_erro END AS processamentos_com_erro FROM estudo.edicoes_2025_2026_20261217 e WHERE (SELECT ok FROM valida_pr)
 AND EXISTS (
  SELECT 1 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
  CROSS JOIN jsonb_array_elements(n.result->'rows') x
  WHERE n.id=608 AND n.cell_id=559 AND n.cell_version=1 AND c.version=n.cell_version
  AND NOT c.archived AND n.frozen AND n.status='ok' AND NOT n.truncated AND n.sql_text=trim(c.content)
  AND x->>'manter'='50576' AND x->>'reserva'='59916' AND x->>'confere'='true' AND x->>'retirar_calendario'='1'
  AND EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20261217 z WHERE z.id_evento=59916 AND z.registros_coletados=0 AND z.ano=2026 AND z.na_janela)
 )
 AND (SELECT ok FROM valida49) AND e.id_evento NOT IN (47964,52000,59917,49491,59652,46971,59153,59211,59267,47444,40624,59068,50915,46030,46061,47451,51616,49243,50749,48499,42611,59649,43811,39551,47534,42565,47078,45601,43958,44726,39431,42119,41601,39096,41752,41582,36765,39487,29332,37328,37020)
 AND e.id_evento<>59916
 AND (SELECT count(DISTINCT reserva) FROM duplas_rj_go)=2
 AND NOT EXISTS (SELECT 1 FROM duplas_rj_go d WHERE d.reserva=e.id_evento)
 AND (SELECT count(DISTINCT reserva) FROM sete_adicionais)=7
 AND NOT EXISTS (SELECT 1 FROM sete_adicionais d WHERE d.reserva=e.id_evento)
 AND (SELECT ok FROM valida_quinze) AND e.id_evento NOT IN (37822,48761,45257,42016,59929,43077,38242,45048,48358,59039,43754,41756,37816,59639,59638)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=e.id_evento)
), fato_pr AS NOT MATERIALIZED (
 SELECT f.id_evento AS evento_origem,CASE f.id_evento WHEN 41601 THEN 41602 WHEN 39096 THEN 41597 ELSE f.id_evento END AS id_evento,
 CASE WHEN f.id_evento=39096 THEN 3049 ELSE f.id_localidade END AS id_localidade,
 f.id_resultado,f.data_evento,f.percurso,f.sexo,f.tempo_total,f.idade_range,f.id_usuario,f.pcd,f.resultado_homologado,f.evento_homologado
 FROM estudo.fat_perfil_br_2026_20261217 f WHERE (SELECT ok FROM valida_pr) AND (SELECT ok FROM valida49)
 AND f.id_evento NOT IN (46030,42119,41752,36765,37020)
 AND (f.id_evento<>41601 OR (f.percurso=10 AND f.tempo_total<TIME '05:00'))
 AND (f.id_evento<>41602 OR (f.percurso<>10 AND f.tempo_total<TIME '05:00'))
 AND (SELECT count(DISTINCT reserva) FROM duplas_rj_go)=2
 AND NOT EXISTS (SELECT 1 FROM duplas_rj_go d WHERE d.reserva=f.id_evento)
 AND (SELECT count(DISTINCT reserva) FROM sete_adicionais)=7
 AND NOT EXISTS (SELECT 1 FROM sete_adicionais d WHERE d.reserva=f.id_evento)
 AND (SELECT ok FROM valida_quinze) AND f.id_evento NOT IN (37822,48761,45257,42016,59929,43077,38242,45048,48358,59039,43754,41756,37816,59639,59638)
 AND f.id_resultado NOT IN (34360467,30011134,30011143,30011145,30011174,30011178,30011186,30011219,30011221,30011225,30011245,30011253,30011270,30011278,30011287,31185818,31185881,31185888,31186095,31186121,31186145,31186199,31186277,31186353,31186354,31186436,31186479,31186493,31186559,31186596,31186602,31186662,31186709,31186711,31186723,31186726,31186727,31186813,31186836,31186842,31186863,31186950,31186969,31186999,31187003,31187017,31187145,31187157,31187226,31187288,31187323,31187324,31187339,31187386,31187393,31187406,31187417,31187502,31187526,31187539,31187602,31187788,31187870,28147746)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=f.id_evento)
)
, fila AS MATERIALIZED (
 SELECT (j->>'id_evento')::int id_evento,j->>'prova' prova,j->>'data' data,
 (j->>'afetados')::int alertas,(j->>'conclusoes')::int total_origem
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x CROSS JOIN jsonb_array_elements(x->'itens') j
 WHERE r.id=781 AND r.cell_id=472 AND r.cell_version=3 AND c.version=3 AND r.sql_text=trim(c.content)
 AND NOT c.archived AND r.frozen AND NOT r.truncated AND r.status='ok' AND x->>'codigo'='r09'
 AND x->>'total'='1048' AND x->>'corte'='2026-12-18'
), anual AS (
 SELECT (r.result->'rows'->0->'payload'->'totais_atuais'->>'resultados')::bigint total
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 WHERE r.id=733 AND r.cell_id=418 AND r.cell_version=16 AND c.version=16 AND r.sql_text=trim(c.content)
 AND NOT c.archived AND r.frozen AND NOT r.truncated AND r.status='ok'
), candidatos AS MATERIALIZED (
 SELECT r.id_evento,r.id_resultado,
 upper((regexp_match(concat_ws(' ',r.modalidade,r.nome_categoria),'\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M','i'))[1]) rotulo,
 upper((regexp_match(r.nome,'\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M','i'))[1]) pelo_nome
 FROM public.tb_resultados r JOIN fila q ON q.id_evento=r.id_evento
 WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND (concat_ws(' ',r.modalidade,r.nome_categoria) ~* '\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M' OR r.nome ~* '\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M')
), por_prova AS (
 SELECT v.id_evento,count(*) registros,count(DISTINCT v.id_resultado) distintos,
 count(v.rotulo) modalidade_categoria,count(*) FILTER(WHERE v.rotulo IS NULL AND v.pelo_nome IS NOT NULL) so_nome,
 count(*) FILTER(WHERE coalesce(v.rotulo,v.pelo_nome)='DSQ') dsq,
 count(*) FILTER(WHERE coalesce(v.rotulo,v.pelo_nome)='DQ') dq,
 count(*) FILTER(WHERE coalesce(v.rotulo,v.pelo_nome) LIKE 'DESCLASSIFICAD%') desclassificado,
 count(*) FILTER(WHERE coalesce(v.rotulo,v.pelo_nome)='DNS') dns,
 count(*) FILTER(WHERE coalesce(v.rotulo,v.pelo_nome)='DNF') dnf,
 count(*) FILTER(WHERE coalesce(v.rotulo,v.pelo_nome)='OTL') otl,
 count(f.id_resultado) no_estudo,count(*) FILTER (WHERE f.id_resultado IS NULL) fora
 FROM candidatos v LEFT JOIN fato_pr f ON f.evento_origem=v.id_evento AND f.id_resultado=v.id_resultado
 GROUP BY v.id_evento
), -- Conferência externa de 18/12. Mesmas provas conforme célula 590 v1, congelamento 729.
-- Marcadores na fonte referem-se apenas a modalidade e categoria. Os 38 novos estão em uma fila separada.
-- A checagem de contagens não detecta substituições individuais. Revalidar a fonte ao trocar a coleta.
fonte(evento,n1,n2,n3,n4,n5,n6,n7,base,marcador_original,pareada,nota) AS (VALUES
 (48682,198,0,0,0,0,0,0,1618,198,false,'BR Live · 198 DSQ na categoria, sendo 178 nos 3 km e 20 nos 6 km.'),
 (49952,0,118,0,4,0,0,0,1184,122,false,'Cronometragem · 112 ausência em ponto de controle, 6 percurso incompleto, 4 DNS.'),
 (43661,113,0,0,0,0,0,0,1574,113,false,'113 DSQ. Em 7 dos 5 km, a fonte informa largada encerrada e os tempos divergem em 5h32min40s.'),
 (50585,0,0,72,0,0,0,0,2464,72,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (49962,0,54,0,4,0,0,0,456,58,false,'Cronometragem · 54 percurso incompleto, 4 DNS.'),
 (38852,0,45,0,0,0,0,0,1780,45,false,'Cronometragem · 44 percurso incompleto, 1 ajuda externa.'),
 (59167,0,0,41,0,0,0,0,3863,41,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (59535,0,0,34,0,0,0,0,2579,34,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (44617,0,0,33,0,0,0,0,655,33,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (44565,0,16,0,2,11,0,0,869,29,false,'Cronometragem · 14 percurso incompleto, 11 DNF, 2 conduta antidesportiva, 2 DNS.'),
 (40364,28,0,0,0,0,0,0,788,28,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (37894,25,0,0,0,0,0,0,1077,25,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (50602,0,0,24,0,0,0,0,3258,23,true,'BR Live · 23 de 24 com marcador. Um aparece em Comunidade 5 km.'),
 (44568,0,23,0,0,0,0,0,1107,23,false,'Cronometragem · 21 percurso incompleto, 1 uso indevido de peitoral, 1 DQ.'),
 (44997,21,0,0,0,0,0,0,730,21,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (49959,0,10,0,4,0,0,0,409,14,false,'Cronometragem · 6 percurso incompleto, 4 DNS, 2 uso indevido de peitoral, 2 conduta antidesportiva.'),
 (44569,0,11,0,1,0,0,0,573,12,false,'Cronometragem · 10 percurso incompleto, 1 uso indevido de peitoral, 1 DNS.'),
 (43470,11,0,0,0,0,0,0,484,11,true,'Marcador e tempo encontrados na lista da cronometragem.'),
 (49960,0,5,0,1,5,0,0,323,11,false,'Cronometragem · 5 DNF, 4 percurso incompleto, 1 troca de inscrição, 1 DNS.'),
 (49964,0,10,0,1,0,0,0,562,11,false,'Cronometragem · 7 uso indevido de peitoral, 3 percurso incompleto, 1 DNS.'),
 (49950,0,7,0,2,0,0,0,388,9,false,'Cronometragem · 3 uso indevido de peitoral, 3 percurso incompleto, 2 DNS, 1 troca de inscrição.'),
 (42820,0,0,8,0,0,0,0,457,8,true,'Marcador e tempo encontrados na lista da cronometragem.'),
 (49955,0,5,0,3,0,0,0,538,8,false,'Cronometragem · 3 percurso incompleto, 3 DNS, 2 uso indevido de peitoral.'),
 (59850,0,0,8,0,0,0,0,269,8,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (59895,0,0,7,0,0,0,0,86,7,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (38237,6,0,0,0,0,0,0,391,6,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (43723,6,0,0,0,0,0,0,147,6,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (50590,0,0,6,0,0,0,0,435,6,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (39464,4,0,0,0,0,0,0,191,4,true,'Marcador e tempo encontrados na lista da cronometragem.'),
 (50723,0,4,0,0,0,0,0,201,4,false,'Cronometragem · 3 percurso incompleto, 1 troca de inscrição.'),
 (44620,0,0,3,0,0,0,0,560,3,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (49961,0,0,0,3,0,0,0,103,3,false,'Cronometragem · 3 DNS.'),
 (49963,0,3,0,0,0,0,0,152,3,false,'Cronometragem · 2 percurso incompleto, 1 troca de inscrição.'),
 (49965,0,3,0,0,0,0,0,349,3,false,'Cronometragem · 3 percurso incompleto.'),
 (44561,0,2,0,0,0,0,0,1305,2,true,'Cronometragem · 1 percurso incompleto, 1 troca de inscrição.'),
 (59430,0,2,0,0,0,0,0,220,0,false,'G&B · 2 classificados sem DQ nos PDFs. Preservar e revisar a importação.'),
 (42223,0,0,1,0,0,0,0,197,1,false,'Marcador e tempo encontrados na lista da cronometragem.'),
 (47571,0,0,0,1,0,0,0,626,1,false,'Cronometragem · 1 DNS.'),
 (49956,0,1,0,0,0,0,0,191,1,false,'Cronometragem · 1 percurso incompleto.'),
 (49056,0,10,0,0,0,0,10,1696,0,false,'Texto também na fonte. Confirmar o significado no campo de nome.'),
 (59274,0,10,0,0,0,0,10,0,0,false,'Cópia da ficha 49056. O anual já desconsidera estes 10.'),
 (38672,4,0,0,0,0,0,4,413,0,false,'4 DSQ na classificação. A base anual tem 413 conclusões e a origem atual tem 412.'),
 (40224,0,2,0,0,0,0,2,446,0,false,'O link cadastrado é de inscrição. Conferir a classificação.'),
 (49059,0,0,2,0,0,0,2,1160,0,false,'Só no nome. Verificar a situação oficial antes de qualquer decisão.'),
 (50211,0,2,0,0,0,0,2,626,0,false,'Só no nome. Verificar a situação oficial antes de qualquer decisão.'),
 (37815,0,1,0,0,0,0,1,4924,0,true,'Só no nome. Verificar a situação oficial antes de qualquer decisão.'),
 (40781,0,1,0,0,0,0,1,1572,0,false,'Só no nome. Verificar a situação oficial antes de qualquer decisão.'),
 (41605,0,0,1,0,0,0,1,954,0,false,'Texto também na fonte. Confirmar o significado no campo de nome.'),
 (43224,0,1,0,0,0,0,1,567,0,false,'Só no nome. Verificar a situação oficial antes de qualquer decisão.'),
 (43343,1,0,0,0,0,0,1,615,0,false,'Texto também na fonte. Confirmar o significado no campo de nome.'),
 (46535,0,0,1,0,0,0,1,887,0,true,'Texto também na fonte. Confirmar o significado no campo de nome.'),
 (47053,0,0,1,0,0,0,1,930,0,false,'Só no nome. Verificar a situação oficial antes de qualquer decisão.'),
 (50730,0,1,0,0,0,0,1,10327,0,false,'DQ dentro do nome na fonte. Pode ser uma abreviação.')
), revisao AS (
 SELECT q.id_evento,q.prova,q.data,e.cidade,e.estado AS uf,q.alertas,q.total_origem,
 p.modalidade_categoria,p.so_nome,p.dsq,p.dq,p.desclassificado,p.dns,p.dnf,p.otl,p.no_estudo,p.fora,
 coalesce(k.concluintes,0) prova_inteira,
 round(100.0*p.no_estudo/nullif(k.concluintes,0),2) percentual_na_prova,
 a.total AS base_anual,round(100.0*p.no_estudo/a.total,6) percentual_no_anual,
 CASE WHEN q.id_evento=59430 THEN 'https://www.gebesportes.com/resultados-corrida-gammon-ufla-2026' ELSE e.url_resultado END AS referencia,
 coalesce(p.registros=q.alertas AND p.distintos=q.alertas AND a.total=6814468 AND
 p.no_estudo=CASE WHEN q.id_evento=59274 THEN 0 ELSE q.alertas END AND
 (p.no_estudo=0 OR k.concluintes>=p.no_estudo),false) AS confere
 FROM fila q CROSS JOIN anual a JOIN public.tb_evento_corridas e ON e.id_evento=q.id_evento
 LEFT JOIN por_prova p ON p.id_evento=q.id_evento
 LEFT JOIN calendario_pr k ON k.id_evento=q.id_evento AND k.ano=2026 AND k.na_janela
)
SELECT r.id_evento,r.prova,r.data,r.cidade,r.uf,r.alertas,r.modalidade_categoria,r.so_nome,
 r.no_estudo,r.fora,r.prova_inteira,r.percentual_na_prova,r.prova_inteira-r.no_estudo AS sem_alerta,
 r.dsq,r.dq,r.desclassificado,r.dns,r.dnf,r.otl,r.base_anual,r.percentual_no_anual,r.total_origem,
 CASE WHEN coalesce(r.confere AND r.dsq=s.n1 AND r.dq=s.n2 AND r.desclassificado=s.n3
 AND r.dns=s.n4 AND r.dnf=s.n5 AND r.otl=s.n6 AND r.so_nome=s.n7 AND r.prova_inteira=s.base,false) THEN s.pareada END AS nos_991_pares,
 CASE WHEN coalesce(r.confere AND r.dsq=s.n1 AND r.dq=s.n2 AND r.desclassificado=s.n3
 AND r.dns=s.n4 AND r.dnf=s.n5 AND r.otl=s.n6 AND r.so_nome=s.n7 AND r.prova_inteira=s.base,false) AND r.modalidade_categoria>0 THEN s.marcador_original END AS marcador_original_na_fonte,
 CASE WHEN coalesce(r.confere AND r.dsq=s.n1 AND r.dq=s.n2 AND r.desclassificado=s.n3
 AND r.dns=s.n4 AND r.dnf=s.n5 AND r.otl=s.n6 AND r.so_nome=s.n7 AND r.prova_inteira=s.base,false) THEN s.nota ELSE 'Contagens divergentes. Rever a evidência de 18/12.' END AS conferencia_1812,
 r.referencia,coalesce(r.confere AND r.dsq=s.n1 AND r.dq=s.n2 AND r.desclassificado=s.n3
 AND r.dns=s.n4 AND r.dnf=s.n5 AND r.otl=s.n6 AND r.so_nome=s.n7 AND r.prova_inteira=s.base,false) AS confere
FROM revisao r LEFT JOIN fonte s ON s.evento=r.id_evento
ORDER BY r.modalidade_categoria DESC,r.so_nome DESC,r.id_evento

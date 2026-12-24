-- R09 · 18/12 · Controle 783 da célula 600. Retirar somente os 1.007 IDs aprovados da carga de 17/12.
-- Preservar as provas, a contagem de coletas e a classificação oficial. Na próxima carga revalidar as chaves.
-- Consultas de 17/12. O controle 727 restitui apenas Água de agosto, sem somar a medalha virtual de setembro.
-- Conferências de 2025, controle 715 após o 703. Só no rascunho. Sem alterar o portal.
-- Recoletas de 2025 · aplicar o controle 703 após a revisão 689 e somente na carga de 17/12.
-- Referência de 2025 · 139 pares · controle 689 de 17/12. Nenhuma edição da base pública.
-- Anual 2026 · 49 pares de cadastro · controle 665 · corte de 16/12 · origem 567
WITH corte_r09 AS MATERIALIZED (
 SELECT (x->>'id_evento')::int AS id_evento,(x->>'excluir')::int AS retirar,(x->>'fem')::int AS mulheres,
 (x->>'oficiais')::int AS oficiais,x->'por_percurso' AS km
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=783 AND n.cell_id=600 AND n.cell_version=1 AND c.version=1 AND NOT c.archived
 AND n.status='ok' AND n.frozen AND NOT n.truncated AND n.row_count=38 AND n.sql_text=trim(c.content)
 AND x->>'confere'='true'
), valida_r09 AS (
 SELECT count(DISTINCT id_evento)=38 AND sum(retirar)=1007 AND sum(mulheres)=637 AND sum(oficiais)=1007 AS ok FROM corte_r09
), adicionais_pr AS MATERIALIZED (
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
), anterior139 AS NOT MATERIALIZED (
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
 CASE e.id_evento WHEN 59022 THEN 5587 WHEN 41711 THEN 232 WHEN 42036 THEN 2585 WHEN 39334 THEN 732 WHEN 41602 THEN 1307 WHEN 41597 THEN 222 ELSE e.concluintes-coalesce(r09.retirar,0) END AS concluintes,
 CASE e.id_evento WHEN 59022 THEN 3097 WHEN 41711 THEN 130 WHEN 42036 THEN 1369 WHEN 39334 THEN 394 WHEN 41602 THEN 727 WHEN 41597 THEN 99 ELSE e.feminino-coalesce(r09.mulheres,0) END AS feminino,
 CASE e.id_evento WHEN 59022 THEN 5587 WHEN 41711 THEN 232 WHEN 42036 THEN 2585 WHEN 39334 THEN 732 WHEN 41602 THEN 1307 WHEN 41597 THEN 222 ELSE e.origem_oficial-coalesce(r09.oficiais,0) END AS origem_oficial,
 CASE e.id_evento WHEN 59022 THEN '[{"percurso":5,"concluintes":4171},{"percurso":10,"concluintes":927},{"percurso":21.097,"concluintes":489}]'::jsonb WHEN 41711 THEN '[{"percurso":3,"concluintes":80},{"percurso":6,"concluintes":152}]'::jsonb WHEN 42036 THEN '[{"percurso":5,"concluintes":2020},{"percurso":10,"concluintes":565}]'::jsonb WHEN 39334 THEN '[{"percurso":3,"concluintes":16},{"percurso":5,"concluintes":716}]'::jsonb WHEN 41602 THEN '[{"percurso":1,"concluintes":5},{"percurso":1.5,"concluintes":2},{"percurso":3,"concluintes":212},{"percurso":5,"concluintes":723},{"percurso":10,"concluintes":365}]'::jsonb WHEN 41597 THEN '[{"percurso":5,"concluintes":222}]'::jsonb ELSE CASE WHEN r09.id_evento IS NULL THEN e.percursos ELSE (
    SELECT jsonb_agg(jsonb_build_object('percurso',d->'percurso','concluintes',(d->>'concluintes')::int-coalesce((u->>'n')::int,0))
     ORDER BY cast(d->>'percurso' AS numeric))
    FROM jsonb_array_elements(e.percursos)d LEFT JOIN jsonb_array_elements(r09.km)u ON (d->>'percurso')::numeric=(u->>'km')::numeric
    WHERE (d->>'concluintes')::int>coalesce((u->>'n')::int,0)
 ) END END AS percursos,
 CASE WHEN e.id_evento=41602 THEN 2 WHEN e.id_evento=41597 THEN 0 ELSE e.processamentos_com_erro END AS processamentos_com_erro FROM estudo.edicoes_2025_2026_20261217 e LEFT JOIN corte_r09 r09 ON e.id_evento=r09.id_evento AND e.ano=2026 WHERE (SELECT ok FROM valida_r09) AND (SELECT ok FROM valida_pr)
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
 AND (SELECT ok FROM valida_r09)
 AND f.id_resultado NOT IN (24729154,24729200,24729244,24729255,24729292,24729351,24729389,24729427,24729522,24729587,24729632,24729651,24729671,24729673,24729681,24729697,24729706,24729746,24729758,24729810,24729857,24729858,24729859,24729860,24729861,25387250,25387451,25387523,25387583,25387592,25387640,29774437,29774645,29774905,29774941,29774993,29775200,29775326,29775410,29775422,29775470,29775496,29775503,29775504,29775512,29775518,29775528,29775533,29775539,29775547,29775577,29775581,29775591,29775604,29775631,29775638,29775643,29775650,29775651,29775653,29775656,29775668,29775670,29775676,29775677,29775685,29775691,29775699,29775701,29775710,29775714,29775718,29775723,29775727,29775750,29775778,25284962,25285071,25285072,25285109,27365497,27365506,27365535,27365616,27365618,27365621,27365692,27365694,27365702,27365705,27365745,27365757,27365759,27365779,27365780,27365786,27365809,27365831,27365859,27365869,27365871,27365891,27365907,27365944,27365945,27365948,27365998,27365999,26379738,33476303,33476316,33476455,33476528,33476550,33476608,33476614,33476615,28315607,28315630,28315764,28315768,28315769,28315770,28315771,28315772,28315773,28315774,28315775,33647891,33647896,33647898,33647899,33647900,33647901,33647903,33647904,33647905,33647906,33647907,33647908,33647909,33647910,33648203,33648230,33648262,33648283,33648285,33648286,33648287,33648300,33648314,33648322,33648430,33648460,33648467,33648483,33648491,33648501,33648521,33648551,33648552,33648559,33648562,33648566,33648583,33648593,33648601,33648602,33648603,33648606,33648616,33648625,33648628,33648640,33648642,33648667,33648681,33648685,33648689,33648698,33648716,33648730,33648739,33648748,33648795,33648807,33648834,33648842,33648846,33648848,33648852,33648871,33648874,33648885,33648920,33648934,33648935,33648953,33648970,33648977,33648991,33649005,33649006,33649009,33649016,33649021,33649026,33649039,33649065,33649074,33649090,33649096,33649100,33649112,33649113,33649173,33649176,33649203,33649206,33649209,33649210,33649220,33649225,33649232,33649237,33649263,33649277,33649294,33649322,33649345,33649386,33649407,33649408,33649437,33649458,33649459,33649460,33649461,33649462,33649463,33649464,29522073,29522092,29522095,29522099,29522115,29522131,32388737,32389471,30987176,30987258,30987295,30987402,30987404,30987423,30987435,30987470,30987522,30987610,30987640,30987651,30987692,30987694,30987724,30987738,30987740,30987751,30987789,30987831,30987877,30987907,30987911,30987984,30987991,30987995,30987997,30988000,30988005,30153191,30153193,30153367,30153609,30153635,30153860,30153894,30153895,30153908,30153909,30153910,30153929,30153931,30153953,30153964,30153997,30154008,30154084,30154097,30154102,30154110,30154131,30154133,30143110,30143111,30143149,30143172,30143211,30143216,30143272,30143346,30143353,30143398,30143445,30143474,32752913,32752915,32752916,32752919,32752931,32752932,32752941,32752950,32752952,32752959,32752965,32752967,32752968,32752969,32752972,32752983,32752985,32752986,32752987,32752989,32752990,32752992,32752995,32752996,32752997,32752998,32752999,32753000,32753001,32753002,32753003,32753004,32753005,32751892,32751926,32751954,33839812,33839831,33839832,33839875,33839876,33839927,33839977,33839986,33840001,33840007,33840020,33840021,33840028,33840039,33840064,33840076,33840078,33840094,33840108,33840119,33840123,30163059,30731476,30731523,30731532,30731581,30731583,30731625,30731641,30731645,30731657,30731662,30731663,30731676,30731678,30731679,30731684,30731687,30731714,30731719,30731726,30731730,30731735,30731741,30731775,30731808,30731814,30731831,30731835,30731841,30731842,30731848,30731858,30731861,30731865,30731901,30731904,30731911,30731921,30731938,30731948,30731949,30731958,30731961,30731986,30731995,30731999,30732004,30732016,30732027,30732041,30732054,30732065,30732073,30732080,30732087,30732091,30732113,30732124,30732127,30732154,30732163,30732166,30732168,30732183,30732193,30732195,30732207,30732211,30732217,30732222,30732243,30732261,30732262,30732264,30732266,30732272,30732300,30732306,30732308,30732309,30732316,30732321,30732322,30732326,30732328,30732329,30732330,30732331,30732332,30732333,30732335,30732336,30732340,30732359,30732360,30732366,30732368,30732369,30732370,30732375,30732376,30732380,30732381,30732399,30732404,30732410,30732411,30732414,30732415,30732419,30732426,30732427,30732428,30732432,30732434,30732435,30732436,30732440,30732441,30732442,30732449,30732450,30732452,30732453,30732454,30732455,30732456,30732457,30732459,30732461,30732462,30732465,30732469,30732470,30732472,30732473,30732474,30732475,30732477,30732483,30732485,30732486,30732487,30732490,30732495,30732498,30732500,30732502,30732512,30732517,30732518,30732524,30732528,30732533,30732535,30732539,30732543,30732544,30732547,30732549,30732562,30732564,30732566,30732571,30732572,30732577,30732587,30732588,30732593,30732597,30732599,30732605,30732606,30732607,30732610,30732612,30732616,30732619,30732622,30732625,30732626,30732645,30732655,30732661,30732664,30732669,30732676,30732681,30732686,30732689,30732691,30732698,30732712,30732720,30732721,30732726,30732763,30732805,30732809,36264609,36264637,36264755,36264756,36264820,36264877,36264884,36264898,36264920,35575074,35575099,35575112,35575152,35575164,35575170,35575175,35575186,35575205,35575215,35575224,35575225,35575234,35575236,35575265,35575274,35575308,35575329,35575335,35575342,35575351,35575358,35575374,35575382,35575387,35575400,35575409,35575419,35575440,35575448,35575453,35575462,35575474,35575484,35575486,35575498,35575501,35575507,35575511,35575513,35575518,35575519,35575530,35575543,35575547,35575558,35575559,35575566,35575569,35575582,35575594,35575602,35575626,35575631,35575633,35575650,35575658,35575661,35575665,35575667,35575675,35575684,35575690,35575697,35575698,35575701,35575704,35575705,35575709,35575725,35575761,35575764,35575768,35575769,35575776,35575778,35575784,35575805,35575816,35575823,35575825,35575827,35575829,35575837,35575840,35575848,35575871,35575873,35575877,35575893,35575900,35575930,35575933,35575947,35575949,35575956,35575957,35575958,35575980,35576013,35576029,35576035,35576039,35576041,35576042,35576043,35576052,35576054,35576055,35576091,35576096,35576100,35576110,35576127,35576128,35576140,35576145,35576151,35576169,35576200,35576201,35576202,33850287,33850490,33850491,33850509,33850521,33850542,33850552,33850557,33850677,33485828,33485882,33485908,33485993,33486022,33486057,33486065,33486069,33486078,33486090,33486164,33486185,33486207,33486229,33486453,33486522,33486523,33486532,33486533,33486536,33486544,33486545,33486567,33486585,33486592,33486735,33486736,33486737,33486899,33486905,33486932,33486933,33486934,33486937,33486938,33486956,33486957,33486961,33486962,33486986,33486999,33487000,33487002,33487011,33487018,33487020,33487040,33487041,33487047,33487050,33487052,33487055,33487057,33487078,33487094,33487096,33487109,33487111,33487131,33487132,33487133,33487134,33487135,33487136,33487141,33487147,33487148,33487149,33487158,33487160,33487168,33487180,33487181,33487182,33487183,33487184,33487188,33487189,33487196,33487245,33487249,33487252,33487258,33487269,33487270,33487271,32402156,32402167,32402186,32085412,32085434,32085463,32085517,32085562,32085567,32085571,32085652,32085738,32085778,32085810,31939663,31939664,31939675,34664108,34664142,34664162,34664167,34664186,34664208,34664230,34664242,34664247,34664250,34664277,34664278,34664292,34664325,34664343,34664416,34664428,34664452,34664464,34664478,34664483,34664497,34664513,34664516,34664521,34664535,34664544,34664575,34664579,34664582,34664593,34664596,34664605,34664632,34664637,34664645,34664650,34664669,34664678,34664681,34664686,34664809,34664812,34664813,34664823,34664829,34664870,34664895,34664914,34664916,34664944,34664956,34664964,34665027,34665030,34665047,34665049,34665057,34665069,34665158,34665220,34665224,34665229,34665232,34665244,34665246,34665251,34665258,34665260,34665261,34665262,34665264,33852228,33852253,33852298,33852401,33852423,33852445,33495383,33495386,33495389,33495429,33495492,33495506,33495542,33495560,33495562,33495623,33495689,33495694,33495698,33495713,33495714,33495736,33495761,33495766,33495767,33495772,33495777,33495779,33495781,32091632,32091690,32091721,32091727,34676592,34676597,34676611,34676695,34676699,34676701,34676704,34676707,34676719,34676720,34676722,34676736,34676747,34676752,34676753,34676754,34676756,34676757,34676758,34676759,34676762,34676768,34676769,34676770,34676771,34676772,34676773,34676774,34676775,34676776,34676777,34676778,34676779,34676780,34676781,34676782,34676783,34676784,34676785,34676786,34676787,35593282,35594055,35594074,35594075,35594076,35594099,35594101,35594104,35594108,35594109,35594111,35594125,35594128,35594129,35594132,35594135,35594136,35594141,35594142,35594144,35594147,35594148,35594149,35594150,35594151,35594152,35594153,35594154,35594155,35594156,35594157,35594158,35594159,35594160,36275505,36275507,36275508,36275509,36275510,36275511,36275512,36275513,36279205,36279207,36279222,36279223,36279228,36279236,36279253)
 AND f.id_resultado NOT IN (34360467,30011134,30011143,30011145,30011174,30011178,30011186,30011219,30011221,30011225,30011245,30011253,30011270,30011278,30011287,31185818,31185881,31185888,31186095,31186121,31186145,31186199,31186277,31186353,31186354,31186436,31186479,31186493,31186559,31186596,31186602,31186662,31186709,31186711,31186723,31186726,31186727,31186813,31186836,31186842,31186863,31186950,31186969,31186999,31187003,31187017,31187145,31187157,31187226,31187288,31187323,31187324,31187339,31187386,31187393,31187406,31187417,31187502,31187526,31187539,31187602,31187788,31187870,28147746)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=f.id_evento)
), rev139 AS MATERIALIZED (
 SELECT (d->>'pos')::int AS pos, (d->>'reserva')::int AS reserva,(d->>'retirar')::int AS retirar,
 (d->>'femininas')::int AS fem,(d->>'na_janela')::boolean AS no_corte
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON r.cell_id=c.id
 CROSS JOIN jsonb_array_elements(r.result->'rows') d
 WHERE r.id=689 AND c.id=578 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=139 AND d->>'confere'='true'
), valida139 AS (
 SELECT count(DISTINCT pos)=139 AND count(DISTINCT nullif(reserva,0))=122 AND sum(retirar)=70763
 AND sum(retirar) FILTER (WHERE no_corte)=70383 AND sum(fem) FILTER (WHERE no_corte)=37234 AS ok FROM rev139
), antes_coleta AS NOT MATERIALIZED (
 -- Somente nos indicadores. Dividir a classificação de Anápolis pelas inscrições de 5 e 21 km.
 -- A lista de 36387 foi atribuída à 33980. O arquivo de 32727 é de Tubarão. O de Vitória é de 2024.
 -- A 31898 usa o município confirmado de largada da 29973 e mantém o vínculo original.
 SELECT z.id_evento,CASE z.id_evento WHEN 31898 THEN 'Circuito das Estações 2025 - Inverno - Cabedelo'
 WHEN 35157 THEN 'III Corre Igarapé' ELSE z.nome_evento END AS nome_evento,
 z.data_final,z.ano,CASE WHEN z.id_evento=31898 THEN 'Cabedelo' ELSE z.cidade END AS cidade,z.estado,z.tipo_corrida,
 CASE z.id_evento WHEN 36522 THEN 942 WHEN 30807 THEN 268 WHEN 28116 THEN 1372 ELSE z.id_agrega_evento END AS id_agrega_evento,
 CASE WHEN z.id_evento IN(36522,30807,28116) THEN 'corrida' ELSE z.tipo_agregacao END AS tipo_agregacao,
 CASE WHEN z.id_evento IN(36387,32727,31772) THEN false ELSE z.resultado_completo END AS resultado_completo,
 z.ativo,z.ranking,CASE WHEN z.id_evento=31898 THEN 2503209 ELSE z.cod_cidade END AS cod_cidade,z.na_janela,
 CASE WHEN z.id_evento IN(36387,32727) THEN 0 WHEN z.id_evento=33980 THEN 521 WHEN z.id_evento=36141 THEN 1288 WHEN z.id_evento=36569 THEN 6350 ELSE z.registros_coletados END AS registros_coletados,
 CASE WHEN z.id_evento IN(36387,32727) THEN NULL WHEN z.id_evento=33980 THEN 521 WHEN z.id_evento=36141 THEN 1006 WHEN z.id_evento=36569 THEN 4048 ELSE z.concluintes END AS concluintes,
 CASE WHEN z.id_evento IN(36387,32727) THEN NULL WHEN z.id_evento=33980 THEN 308 WHEN z.id_evento=36141 THEN 290 WHEN z.id_evento=36569 THEN 2125 ELSE z.feminino END AS feminino,
 CASE WHEN z.id_evento IN(36387,32727) THEN NULL WHEN z.id_evento=33980 THEN 521 WHEN z.id_evento=36141 THEN 1006 WHEN z.id_evento=36569 THEN 4048 ELSE z.origem_oficial END AS origem_oficial,
 CASE WHEN z.id_evento IN(36387,32727) THEN NULL WHEN z.id_evento=33980 THEN '[{"percurso":5,"concluintes":521}]'::jsonb
 WHEN z.id_evento=36141 THEN '[{"percurso":21,"concluintes":1006}]'::jsonb
 WHEN z.id_evento=36569 THEN '[{"percurso":5,"concluintes":4048}]'::jsonb ELSE z.percursos END AS percursos,
 z.processamentos_com_erro
 FROM anterior139 z WHERE (SELECT ok FROM valida139) AND NOT EXISTS(SELECT 1 FROM rev139 y WHERE y.reserva=z.id_evento)
), novas AS MATERIALIZED (
 SELECT (d->>'id_evento')::int id_evento,(d->>'brutos')::int brutos,(d->>'concluintes')::int n,(d->>'mulheres')::int f,
 nullif(d->'percursos','null'::jsonb) AS percursos,(d->>'acrescimo')::int dn,(d->>'acrescimo_feminino')::int df
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON r.cell_id=c.id CROSS JOIN jsonb_array_elements(r.result->'rows') d
 WHERE r.id=703 AND c.id=582 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=6 AND d->>'confere'='true'
), valida_coleta AS (
 SELECT count(DISTINCT z.id_evento)=6 AND sum(y.dn)=3237 AND sum(y.df)=1337 AND
 count(*) FILTER(WHERE y.n=coalesce(z.concluintes,0)+y.dn AND y.f=coalesce(z.feminino,0)+y.df)=6 AS ok
 FROM novas y JOIN antes_coleta z USING(id_evento) WHERE z.ano=2025 AND z.na_janela
), antes15 AS NOT MATERIALIZED (
 SELECT z.id_evento,z.nome_evento,z.data_final,z.ano,z.cidade,z.estado,z.tipo_corrida,z.id_agrega_evento,z.tipo_agregacao,
 CASE WHEN y.id_evento IS NOT NULL THEN y.n>0 ELSE z.resultado_completo END AS resultado_completo,
 z.ativo,z.ranking,z.cod_cidade,z.na_janela,coalesce(y.brutos,z.registros_coletados) AS registros_coletados,
 CASE WHEN y.id_evento IS NOT NULL THEN nullif(y.n,0) ELSE z.concluintes END AS concluintes,
 CASE WHEN y.id_evento IS NOT NULL THEN nullif(y.f,0) ELSE z.feminino END AS feminino,
 CASE WHEN y.id_evento IS NOT NULL THEN nullif(y.n,0) ELSE z.origem_oficial END AS origem_oficial,
 CASE WHEN y.id_evento IS NOT NULL THEN y.percursos ELSE z.percursos END AS percursos,z.processamentos_com_erro
 FROM antes_coleta z LEFT JOIN novas y USING(id_evento) WHERE (SELECT ok FROM valida_coleta)
), conferencia15 AS MATERIALIZED (
 SELECT (j->>'id_evento')::int id_evento,(j->>'dia')::date dia,(j->>'antes')::int antes,(j->>'concluintes')::int n,
 (j->>'mulheres')::int f,(j->>'acrescimo')::int dn,(j->>'acrescimo_feminino')::int df,(j->>'nova_coleta')::int nc,
 j->'percursos' percursos,j->'perfil' perfil
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id CROSS JOIN jsonb_array_elements(r.result->'rows') j
 WHERE r.id=715 AND c.id=585 AND c.notebook_id=70 AND r.cell_version=1 AND c.version=r.cell_version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=15 AND j->>'confere'='true'
), valida15 AS (
 SELECT count(DISTINCT z.id_evento)=15 AND sum(t.dn)=871 AND sum(t.df)=418 AND sum(t.nc)=2
 AND count(*) FILTER(WHERE z.data_final=t.dia AND coalesce(z.concluintes,0)=t.antes AND t.antes+t.dn=t.n
 AND coalesce(z.feminino,0)+t.df=t.f AND (t.n>0 AND z.registros_coletados=0)::int=t.nc)=15 AS ok
 FROM conferencia15 t JOIN antes15 z USING(id_evento) WHERE z.ano=2025 AND z.na_janela
), antes_fontes AS NOT MATERIALIZED (
 SELECT z.id_evento,z.nome_evento,z.data_final,z.ano,z.cidade,z.estado,z.tipo_corrida,z.id_agrega_evento,z.tipo_agregacao,
 z.resultado_completo,z.ativo,z.ranking,z.cod_cidade,z.na_janela,
 CASE WHEN t.n>0 THEN greatest(t.n,z.registros_coletados) ELSE z.registros_coletados END AS registros_coletados,
 CASE WHEN t.n>0 THEN t.n ELSE z.concluintes END AS concluintes,
 CASE WHEN t.n>0 THEN t.f ELSE z.feminino END AS feminino,
 CASE WHEN t.n>0 AND t.id_evento<>36844 THEN t.n WHEN t.id_evento=36844 THEN NULL ELSE z.origem_oficial END AS origem_oficial,
 CASE WHEN t.n>0 THEN t.percursos ELSE z.percursos END AS percursos,z.processamentos_com_erro
 FROM antes15 z LEFT JOIN conferencia15 t USING(id_evento) WHERE (SELECT ok FROM valida15)
), fontes5 AS MATERIALIZED (
 SELECT (x->>'id_evento')::int AS id_evento,(x->>'dia')::date AS dia,(x->>'novos_cadastros')::int AS novos
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=727 AND c.id=588 AND c.notebook_id=70 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=5
 AND x->>'confere'='true' AND (x->>'linhas')::int=0
), valida5 AS (
 SELECT count(DISTINCT f.id_evento)=5 AND sum(f.novos)=1
 AND count(*) FILTER(WHERE f.novos=1 AND f.id_evento=33615 AND f.dia=DATE '2025-08-24' AND z.id_evento IS NULL)=1
 AND count(*) FILTER(WHERE f.novos=0 AND z.data_final=f.dia AND z.registros_coletados=0)=4 AS ok
 FROM fontes5 f LEFT JOIN antes_fontes z USING(id_evento)
), calendario_pr AS NOT MATERIALIZED (
 SELECT z.* FROM antes_fontes z WHERE (SELECT ok FROM valida5)
 UNION ALL
 SELECT z.id_evento,z.nome_evento,f.dia,z.ano,z.cidade,z.estado,z.tipo_corrida,z.id_agrega_evento,z.tipo_agregacao,
 z.resultado_completo,z.ativo,z.ranking,z.cod_cidade,z.na_janela,z.registros_coletados,z.concluintes,z.feminino,z.origem_oficial,
 z.percursos,z.processamentos_com_erro
 FROM anterior139 z JOIN fontes5 f USING(id_evento) WHERE (SELECT ok FROM valida5) AND f.novos=1
 AND z.ano=2025 AND z.ativo AND z.na_janela AND z.data_final=DATE '2025-09-28' AND z.registros_coletados=0
)
, -- Anual 2026 em revisão até 16/12. Derivada da célula 368.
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

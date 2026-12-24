-- 17/12 · 49 pares de cadastro de 2026 · decisões sobre a fila 663
-- A contagem é exclusiva do estudo. Nenhuma conta, resultado, inscrição, recusa ou check-in muda de ficha no portal.
-- Nos arquivos de Capim Grosso, manter os 10 km da 41601 e os demais percursos da 41602 com duração válida.
-- Na 39096, os resultados são da 41597 de Nova Iguaçu. A prova 41677 do MUSAL é independente.
WITH mapa(pos,a,b,dia,principal,reserva,decisao,na,nb,ca,cb,cadastros,coletas,elegiveis,retirar,femininas,preco,fonte,criterio) AS (VALUES
 (1,47727,47964,'2026-12-13',47727,47964,'Cadastro',294,0,294,0,1,0,0,0,0,47964,'https://app.assessocor.online/evento/corrida-rustica-rota-do-manancial/924','Rota do Manancial. Mesma corrida em Piraquara, 10 km. Manter a cronometragem e aproveitar o preço da inscrição.'),
 (2,52000,59924,'2026-12-13',59924,52000,'Cadastro',0,139,0,152,1,0,0,0,0,52000,'https://www.sportflow.com.br/event/corrida-solidaria','Solidária. Clutch Sports, 5 km em Américo Brasiliense. Usar o preço da ficha de inscrição.'),
 (3,59602,59917,'2026-12-13',59602,59917,'Cadastro',413,0,474,0,1,0,0,0,0,0,'https://phbcrono.com.br/resultados/g-live.html?f=eventos/2026/CORRIDA-DO-MARINHEIRO/CORRIDA-DO-MARINHEIRO.clax','Marinheiro. O mesmo resultado da PHB Crono consta nas duas fichas.'),
 (4,49491,59652,'2026-12-08',0,0,'Adiada',0,0,0,0,2,0,0,0,0,0,'https://ufopa.edu.br/ufopa/comunica/noticias/bem-viver-em-movimento-ufopa-divulga-nova-data-da-8a-corrida/','A Ufopa informou nova data de 24/01/2027 em Santarém. Retirar os dois cadastros do recorte de 2026.'),
 (5,50155,59582,'2026-12-06',0,0,'Separadas',0,0,0,0,0,0,0,0,0,0,'https://mi.minhasinscricoes.com.br/Evento/ChevroletKidsRun2026','Chevrolet Kids com inscrição e percursos infantis próprios. Preservar a Chevrolet Run adulta.'),
 (6,46971,49308,'2026-11-29',49308,46971,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://runff.com.br/evento/448','Oktober Fast e Oktober Run. A mesma inscrição 88127 menciona os dois títulos. Manter a ficha da nova data.'),
 (7,51254,59153,'2026-11-29',51254,59153,'Cadastro',1505,0,1890,0,1,0,0,0,0,0,'https://old.agitoesportes.com.br/racetagpro/#/corrida-da-primavera-etapa-final','Primavera de Lucas do Rio Verde. Mesma etapa final e mesmo resultado.'),
 (8,51549,59211,'2026-11-29',51549,59211,'Cadastro',278,0,688,0,1,0,0,0,0,0,'https://correnterunning.com.br/resultados/racetag/#/corrida-da-f-2026','Corrida da Fé. Mesmo resultado, data e cidade. Manter a ficha com percursos.'),
 (9,46526,59267,'2026-11-28',46526,59267,'Cadastro',503,0,555,0,1,0,0,0,0,0,'https://www.ingresso84.com.br/eventos/resultados','Farmelhor. Mesma classificação de Nova Cruz. A fonte identifica a segunda edição.'),
 (10,40183,47444,'2026-11-22',40183,47444,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://site.ticketsports.com.br/Inscricao/categoria.aspx?__idEvento=86493&origem=novo-site&lang=en-US','Santana Bora Correr. Mesma inscrição 86493 e percurso em Castanhal.'),
 (11,40624,45380,'2026-11-22',45380,40624,'Cadastro',0,384,0,384,1,0,0,0,0,0,'https://chiprun.com.br/evento/1a-corrida-da-policia-federal-em-ponta-grossa-pr/','Polícia Federal. Mesmo evento, inscrição, endereço e distâncias de 5 e 10 km.'),
 (12,49884,59068,'2026-11-22',49884,59068,'Cadastro',116,0,150,150,1,1,0,0,0,0,'https://resultados.racetag.com.br/mycrono/#/rotary-run-2026-hidrolandia','Rotary Run Hidrolândia. Mesma corrida RaceTag 1GN5I3D. A segunda importação tem 150 linhas e nenhuma conclusão válida.'),
 (13,41856,50915,'2026-11-20',41856,50915,'Cadastro',303,0,303,0,1,0,0,0,0,0,'https://www.topchip.com.br/iii-corrida-uema-sul','UEMASUL. Mesma inscrição da TopChip e local de largada em Imperatriz.'),
 (14,46030,59126,'2026-11-15',59126,46030,'Classificação',165,572,165,707,1,1,1,165,57,46030,'https://resultados.racetag.com.br/racems/data/1GL5ZE9/results.json','Bombeiros. A lista parcial tem 165 números de peito presentes nos 572 classificados. Preservar preços da Kmais e a classificação RaceTag.'),
 (15,46061,51273,'2026-11-15',51273,46061,'Cadastro',0,178,0,178,1,0,0,0,0,46061,'https://sporttimer.com.br/site/relatorio_resultado.php?ev=2787','Ari City Run. Sétima edição em Ariquemes, 5 km. Aproveitar preços da inscrição.'),
 (16,47451,51616,'2026-11-15',0,0,'Adiada',0,0,0,0,2,0,0,0,0,0,'https://runnersbrasil.com/agro-power-run-em-indaiatuba-e-transferida-para-2027/','Agro Power Run Indaiatuba foi transferida de 15/11 para 2027, sem nova data confirmada. Retirar ambas de 2026.'),
 (17,51107,51600,'2026-11-15',0,0,'Separadas',163,14,250,35,0,0,0,0,0,0,'https://amm.diariomunicipal.org/publicacao/1938233/','Semeador. Há 163 chegadas de 7 km e 14 infantis em 800 m e 1.500 m, sem sobreposição de números ou nomes.'),
 (18,44462,49243,'2026-11-08',44462,49243,'Cadastro',220,0,220,0,1,0,0,0,0,49243,'https://www.portaldascorridas.com.br/event-details/jacap-run-2026','Jacap Run. O portal de inscrição aponta para a mesma lista de classificação de Cachoeira Paulista.'),
 (19,45584,50749,'2026-11-01',45584,50749,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://www.cronoserv.com.br/evento/3759?tab=result','Rogers Fast Run. Mesmo resultado da Cronoserv em Suzano. Manter o agregador 942.'),
 (20,45006,48499,'2026-10-31',45006,48499,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://fpbesportes.com.br/dark-run','Dark Run no CERET. Mesma data e percursos de 4 e 8 km.'),
 (21,39979,45548,'2026-10-18',0,0,'Pendente',0,596,0,596,0,0,0,0,0,0,'https://www.sympla.com.br/evento/8a-corrida-e-caminhada-unidos-contra-o-cancer/3490552','Ouro Branco. O mesmo link reúne adultos e crianças. O cadastro 39979 tem marcação KIDS e a ficha 45548 concentra os resultados adultos. Preservar os dois por cautela.'),
 (22,49040,49127,'2026-10-12',0,0,'Separadas',0,335,0,335,0,0,0,0,0,0,'https://sporttimer.com.br/site/eventosel.php?ev=2555','Mercadão Run. Infantil de 1 km com inscrição própria, distinta dos 5 e 10 km.'),
 (23,42611,47700,'2026-10-11',47700,42611,'Cadastro',0,210,0,210,1,0,0,0,0,0,'https://esportecorrida.com.br/v3/resultado_.php?evt=2830','Toca Raul. Mesma largada no Barreiro em Belo Horizonte e mesmos percursos de 2 e 5 km.'),
 (24,42746,59649,'2026-10-11',42746,59649,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://doity.com.br/corre-feira-nova--ano-2','Corre Feira Nova ano 2. Mesmo evento de 11/10 na Praça de Eventos em Feira Nova.'),
 (25,43811,59647,'2026-09-27',59647,43811,'Cadastro',0,207,0,207,1,0,0,0,0,0,'https://resultados.eventosesportes.com.br/#/pink-run-2026','Pink Run. As duas fichas de Bom Conselho apontam para a mesma classificação.'),
 (26,39551,59646,'2026-09-20',59646,39551,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://esportecorrida.com.br/v3/resultado_.php?evt=2299','OAB Pimenta Bueno. O link de inscrição da segunda edição aponta para o evento 2299.'),
 (27,47534,48073,'2026-09-18',48073,47534,'Cadastro',0,166,0,166,1,0,0,0,0,47534,'https://resultado.chiptiming.com.br/resultados/2026/setembro-amarelo-goianapolis','Setembro Amarelo em Goianápolis. Mesma inscrição. Preservar a tabela de preços.'),
 (28,40355,42565,'2026-08-30',40355,42565,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://www.portaldascorridas.com.br/event-details/7-corrida-de-rua-unisal-2026','Unisal Lorena. Mesma sétima edição, 3 e 5 km. O link por si só não confirma a coleta.'),
 (29,44344,47078,'2026-08-30',44344,47078,'Cadastro',73,0,95,0,1,0,0,0,0,0,'https://cronoactive.com.br/resultados/eventos/2026/corrida/ctrun.clax','CT Run. As duas URLs referenciam o arquivo de apuração ctrun.clax.'),
 (30,45601,46770,'2026-08-08',46770,45601,'Cadastro',0,188,0,198,1,0,0,0,0,45601,'https://resultados.racezone.com.br/clutchesportes/#/amrico-night-run-2-circuito-da-sade','Américo Night Run. Mesmo segundo Circuito da Saúde. Preservar o preço da inscrição.'),
 (31,43106,43958,'2026-07-26',43106,43958,'Cadastro',644,0,644,0,1,0,0,0,0,0,'http://www.apuracaodetempos.com.br/Resultados/1corridaarrastaperun/Resultados.html','Arrastapé. Mesma corrida e largada no Parque da Cidade em Itupeva.'),
 (32,44375,44726,'2026-07-04',44375,44726,'Cadastro',72,0,72,0,1,0,0,0,0,0,'https://siamigbioenergia.com.br/1a-corrida-e-caminhada-da-crv-industrial-reune-atletas-de-toda-a-regiao-e-celebra-esporte-saude-e-integracao-em-capinopolis/','A classificação 2389 é a mesma. A fonte da CRV confirma Capinópolis, não Canápolis.'),
 (33,39431,40172,'2026-06-28',40172,39431,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://site.ticketsports.com.br/Inscricao/categoria.aspx?__idEvento=85297&origem=novo-site&lang=en-US','Circuito pela Vida. Mesma inscrição e largada em Cabo Frio na etapa Junho Vermelho.'),
 (34,42499,42500,'2026-06-28',0,0,'Separadas',0,0,0,0,0,0,0,0,0,0,'https://www.kmaisclube.com.br/eventos/corrida-do-agro-edicao-pantanal-tech-ms-2026/LsccNedcE3aRrDfcRUYK','Pantanal Tech. A prova Kids possui inscrição própria.'),
 (35,43607,43608,'2026-06-14',0,0,'Separadas',920,0,920,0,0,0,0,0,0,0,'https://running.faminas.edu.br/regulamentos/Regulamento%20FAMINAS%20Running%20Kids%202026.pdf','Faminas. A edição infantil tem regulamento próprio em Muriaé.'),
 (36,41016,41017,'2026-05-24',0,0,'Separadas',1109,0,1109,0,0,0,0,0,0,0,'https://resultados.cronochip.com.br/corrida/1104','Catedral. Inscrições infantil e adulta separadas em Governador Valadares.'),
 (37,42060,42119,'2026-05-09',42060,42119,'Classificação',460,469,460,576,1,1,1,469,227,0,'https://resultados.racetag.com.br/mycrono/data/G74EEQ/results.json','Consumidor. Mesmo identificador G74EEQ. A versão com 469 inclui nove desclassificações com tempo.'),
 (38,41601,41602,'2026-05-03',41602,41601,'Percursos',595,1036,1970,1988,1,1,1,324,172,0,'https://corridaotavianoferreira.com.br/wp-content/uploads/2026/04/Regulamento-Otaviano-2026-ATUALIZADO-4.pdf','Otaviano Ferreira. Usar os 10 km da 41601 e os demais percursos da 41602. Descontar 319 horários de relógio e cinco repetições entre listas. Manter 1.307 chegadas na mesma edição.'),
 (39,39096,41677,'2026-05-01',41597,39096,'Município',222,3169,222,3169,1,0,0,0,0,0,'https://corrida.wtennis.com.br/corrida-do-trabalhador-nova-iguacu/','Trabalhador. As 222 chegadas de 39096 pertencem a Nova Iguaçu, ficha 41597. Preservar as 3.169 do MUSAL no Rio em 41677. Contar dois eventos, sem descartar conclusões.'),
 (40,32452,41752,'2026-04-26',32452,41752,'Classificação',891,894,891,1011,1,1,1,894,425,0,'https://resultados.racetag.com.br/mycrono/data/1JG88OL/results.json','Conde. Mesma corrida 1JG88OL. Descontar a cópia que inclui três abandonos. Manter agregador 1228.'),
 (41,36684,41582,'2026-04-26',36684,41582,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://chiprun.com.br/evento/th3-2026/','TH3. Mesmo link de resultados em Matinhos. Rever modalidade no fechamento.'),
 (42,38881,38882,'2026-04-26',0,0,'Separadas',0,0,0,0,0,0,0,0,0,0,'https://www.sympla.com.br/evento/corrida-do-ipe/3276528?algoliaID=fa522a2e01cdcdae562888f3a6fb6746','Ipê. A inscrição infantil de 400 metros é independente.'),
 (43,36765,39475,'2026-04-12',39475,36765,'Classificação',393,366,500,366,1,1,1,393,154,0,'https://resultados.racetag.com.br/mycrono/data/161M4RV/results.json','Alecrim. Mesmo resultado 161M4RV. A ficha com 393 inclui 26 desclassificações e uma ausência com tempo.'),
 (44,39129,40342,'2026-03-29',0,0,'Separadas',0,2082,0,2272,0,0,0,0,0,0,'https://site.ticketsports.com.br/Inscricao/categoria.aspx?__idEvento=85742&origem=novo-site&lang=pt-BR','Dragão. A inscrição infantil é separada da corrida principal.'),
 (45,39487,40282,'2026-03-29',40282,39487,'Cadastro',0,0,0,0,1,0,0,0,0,0,'https://site.ticketsports.com.br/Inscricao/categoria.aspx?__idEvento=86089&origem=novo-site&lang=en-US','Music Run. Mesmo evento 86089 de São Paulo. A inscrição confirma a terceira edição.'),
 (46,29332,40167,'2026-03-22',40167,29332,'Cadastro',0,150,0,150,1,0,0,0,0,0,'https://resultado.chiptiming.com.br/resultados/2026/greenxrace2026','Green X Race. Mesma classificação da ChipTiming. Conservar agregador 718. Verificar modalidade de obstáculos no fechamento.'),
 (47,37328,40050,'2026-03-22',40050,37328,'Cadastro',0,6902,0,9120,1,0,0,0,0,0,'https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/74899/a25a6d27a76b4831bdfc2372a1238027639003605663627307.pdf','Inclusão DF. A menção a 21/03 no título alude à conscientização. A largada foi em 22/03.'),
 (48,36560,39279,'2026-03-15',0,0,'Pendente',0,0,0,0,0,0,0,0,0,0,'https://incentivoesporte.com.br/#/evento/5-cross-duathlon---lokos-do-pedal-2026','Lokos do Pedal. Divergência de quinta e sexta edição, sem classificação na carga. Conferir com o organizador antes de deduzir.'),
 (49,36284,37020,'2026-02-08',36284,37020,'Classificação',288,289,288,362,1,1,1,289,163,0,'https://www.supercrono.com.br/resultados/result/data/1Y0OOVA/results.json','Videira Wine Run. Mesmo evento 1Y0OOVA. A ficha com 289 inclui uma desclassificação com tempo.')
), fila AS MATERIALIZED (
 SELECT (d->>'id_evento')::int AS a,(d->>'id_b')::int AS b
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') d
 WHERE r.id=663 AND c.id=571 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.sql_text=trim(c.content)
 AND d->>'prioridade'='2' AND d->>'duas_na_carga_2026'='true'
), ids AS (SELECT a AS id,pos FROM mapa UNION ALL SELECT b,pos FROM mapa),
 op AS MATERIALIZED (
 SELECT z.pos,r.id_evento AS id,r.id_resultado,r.id_usuario,r.homologado AND r.concluinte AND r.status_final=0 AS ok,
        r.tempo_total AS t,r.percurso AS km,r.sexo,r.num_peito,upper(trim(r.nome)) AS nome
 FROM public.tb_resultados r JOIN ids z ON r.id_evento=z.id
), fato AS MATERIALIZED (
 SELECT f.id_resultado,f.id_evento AS id,f.id_usuario,f.tempo_total AS t,f.percurso AS km,f.sexo,
 CASE WHEN f.id_evento=41601 THEN f.percurso<>10 OR f.tempo_total>=TIME '05:00'
      WHEN f.id_evento=41602 THEN f.percurso=10 OR f.tempo_total>=TIME '05:00'
      WHEN f.id_evento=39096 THEN false ELSE f.id_evento=m.reserva END AS remover
 FROM estudo.fat_perfil_br_2026_20261217 f JOIN ids z ON f.id_evento=z.id JOIN mapa m USING(pos)
 WHERE f.id_evento IN (47727,47964,52000,59924,59602,59917,49491,59652,50155,59582,46971,49308,51254,59153,51549,59211,46526,59267,40183,47444,40624,45380,49884,59068,41856,50915,46030,59126,46061,51273,47451,51616,51107,51600,44462,49243,45584,50749,45006,48499,39979,45548,49040,49127,42611,47700,42746,59649,43811,59647,39551,59646,47534,48073,40355,42565,44344,47078,45601,46770,43106,43958,44375,44726,39431,40172,42499,42500,43607,43608,41016,41017,42060,42119,41601,41602,39096,41677,32452,41752,36684,41582,38881,38882,36765,39475,39129,40342,39487,40282,29332,40167,37328,40050,36560,39279,36284,37020)
), balanco AS (
 SELECT z.pos,count(*) FILTER(WHERE o.id_usuario>0) AS vinculos,
 count(*) FILTER(WHERE o.id_usuario>0 AND f.remover) AS vinculados_fora,
 count(*) FILTER(WHERE f.remover) AS n,count(*) FILTER(WHERE f.remover AND f.sexo='F') AS fem,
 count(*) FILTER(WHERE (o.ok IS TRUE)<>(f.id_resultado IS NOT NULL) OR (o.ok AND
  (o.t IS DISTINCT FROM f.t OR o.km IS DISTINCT FROM f.km OR o.sexo IS DISTINCT FROM f.sexo OR nullif(o.id_usuario,0) IS DISTINCT FROM nullif(f.id_usuario,0)))) AS dif
 FROM op o FULL JOIN fato f USING(id,id_resultado) JOIN ids z ON z.id=coalesce(o.id,f.id) GROUP BY z.pos
), checks AS (SELECT z.pos,count(*) AS n FROM ids z JOIN public.tb_evento_corridas_checkin u ON u.id_evento=z.id GROUP BY 1),
 recusas AS (SELECT o.pos,count(*) AS n FROM op o JOIN public.tb_resultados_desvincular u USING(id_resultado) GROUP BY 1),
 pareia AS (
 SELECT m.pos,count(*) AS comuns,count(*) FILTER(WHERE x.nome=y.nome AND x.sexo=y.sexo AND x.km=y.km AND abs(extract(epoch FROM x.t-y.t))<1) AS iguais,
 count(*) FILTER(WHERE x.nome=y.nome OR abs(extract(epoch FROM x.t-y.t))<1) AS mesmos
 FROM mapa m JOIN op x ON x.id=m.a AND x.ok JOIN op y ON y.id=m.b AND y.ok AND y.num_peito=x.num_peito GROUP BY m.pos
)
SELECT m.pos,m.a,m.b,x.nome_evento AS prova_a,y.nome_evento AS prova_b,m.dia,m.decisao,m.principal,m.reserva,m.preco,
 m.na,m.nb,m.cadastros,m.coletas,m.elegiveis,m.retirar,m.femininas,m.na+m.nb-m.retirar AS manter,
 coalesce(b.vinculos,0) AS vinculos,coalesce(b.vinculados_fora,0) AS vinculados_fora,
 coalesce(k.n,0) AS checkins,coalesce(d.n,0) AS recusas,coalesce(p.comuns,0) AS comuns,coalesce(p.iguais,0) AS corrobora_tempo,
 m.fonte,m.criterio,
 (x.ativo AND y.ativo AND x.na_janela AND y.na_janela AND x.ano=2026 AND y.ano=2026 AND x.data_final=y.data_final AND x.data_final=m.dia::date
 AND coalesce(x.concluintes,0)=m.na AND coalesce(y.concluintes,0)=m.nb AND x.registros_coletados=m.ca AND y.registros_coletados=m.cb
 AND coalesce(b.n,0)=m.retirar AND coalesce(b.fem,0)=m.femininas AND coalesce(b.dif,0)=0
 AND CASE WHEN m.pos=14 THEN p.comuns=165 AND p.mesmos=165
 WHEN m.pos IN(37,40,43,49) THEN p.iguais=m.na+m.nb-m.retirar
 WHEN m.pos=39 THEN EXISTS(SELECT 1 FROM estudo.edicoes_2025_2026_20261217 t WHERE t.id_evento=41597 AND t.ativo AND t.na_janela AND t.data_final=x.data_final AND t.cod_cidade=3303500 AND t.registros_coletados=0 AND coalesce(t.concluintes,0)=0)
 WHEN m.pos=38 THEN (SELECT count(*) FROM fato WHERE id IN(41601,41602) AND t>=TIME '05:00')=319
 ELSE true END) AS confere
FROM mapa m JOIN fila f ON f.a=m.a AND f.b=m.b
JOIN estudo.edicoes_2025_2026_20261217 x ON x.id_evento=m.a
JOIN estudo.edicoes_2025_2026_20261217 y ON y.id_evento=m.b
LEFT JOIN balanco b ON b.pos=m.pos LEFT JOIN checks k ON k.pos=m.pos LEFT JOIN recusas d ON d.pos=m.pos
LEFT JOIN pareia p ON p.pos=m.pos ORDER BY m.pos

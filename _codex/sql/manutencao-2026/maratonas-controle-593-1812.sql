-- 18/12/2026 · d02 · 19 fichas com resultados de 42 a 42,2 km. Conferência por prova após saneamento
-- 746 é a fila anterior. A célula 475 verifica a base toda. Aqui confere valida as decisões deste lote.
-- O desempenho usa o recorte da 490 com filtro de equipes e cadastro de rua. Não certificar aferição.
-- Não projetar as decisões de uma edição em outro ano. Rever a situação da ficha de Foz depois da recoleta.
WITH origem AS MATERIALIZED (
 SELECT (j->>'id_evento')::int AS id_evento,(j->>'conclusoes_42')::int AS n42,
 (j->>'conclusoes')::int AS volume, j->>'cadastro' AS antes
 FROM estudo.notebook_runs h JOIN estudo.notebook_cells c ON c.id=h.cell_id
 CROSS JOIN jsonb_array_elements(h.result->'rows') x CROSS JOIN jsonb_array_elements((x->>'itens')::jsonb) j
 WHERE h.id=746 AND c.id=475 AND c.notebook_id=70 AND h.cell_version=2 AND h.frozen AND h.status='ok'
 AND NOT h.truncated AND x->>'codigo'='d02' AND (x->>'total')::int=19
), decisao(id_evento,grupo,classes,esporte,ini,fim,previstos,observacao,fonte,complemento) AS (VALUES
(34834,'Trilha ou misto','10km,42km,80km','trail','2026-09-05','2026-09-05',3,'A classificação da edição traz 42 e 80 km. Preservados os 10 km do regulamento anterior. Conferir se houve largada nessa distância.','https://esportecorrida.com.br/v3/resultado_.php?evt=2759','https://jorgeultra.blogspot.com/2026/09/competicao-n-603-13-edicao-do.html'),
(34839,'Trilha ou misto','5km,10km,21km,42km,100km,160km,230km','trail','2026-05-01','2026-05-03',7,'Terreno misto. Ultras no dia 1º. As provas de 5, 10, 21 e 42 km ocorreram em 03/05.','https://5dultramarathon.com/edicoes','https://somostrail.run/provas-de-trail-maio-2026-brasil/'),
(35906,'Rua','5km,42.2km','rua','2026-01-31','2026-02-01',2,'Fest de 5 km na areia em 31/01 e maratona no asfalto em 01/02. Os 78 solos conferem. Separar 83 duplas e 85 quartetos. Investigar também 53 linhas de quarteto em 42,4 km.','https://tiquet.com.br/visualizar/documento/432/','https://apcrono.com.br/maratona-rota-do-sol-nascente-2026/'),
(38070,'Trilha ou misto','7km,14km,21km,42km','trail','2026-05-16','2026-05-17',4,'Sábado 16/05 com 14 e 42 km. Domingo 17/05 com 7 e 21 km. Não confundir com o desafio de dois dias.','https://inscricoes.ultramacho.com.br/events/312-ultramacho-senta-a-pua-2026','https://morro-br.com/index.php/resultados/circuito-ultramacho-senta-a-pua-624'),
(39970,'Trilha ou misto','7km,14km,21km,42km','trail','2026-03-14','2026-03-14',4,'Long Trail 42 km. Data da inscrição local. Adventure com 14 km no UTMB e 15 nos resultados importados. Conferir separadamente.','https://www.race83.com.br/evento/2342/trun-etapa-pipa-2026','https://utmb.world/utmb-index/races/61038.trun-trailrunseries2026trunpipa-longtrail.2026'),
(40447,'Trilha ou misto','7km,14km,21km,42km','trail','2026-04-04','2026-04-04',4,'Percurso nominal de trilha. Há nove resultados competitivos, cinco Experience e um participativo na classe de 42 km.','https://www.races.com.br/corridasanta2026','https://cuponsdecorrida.com/resultados/corrida-santa-2026'),
(40980,'Rua','5km,10km,21km,42km','rua','2026-05-17','2026-05-17',4,'FMO de 17/05. Distinguir da outra maratona de Olinda realizada em 31/05.','https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/86772/2b9d2d103287428fb23e8e8ff15925ec639137825817377284.pdf#page=1','https://www.zeniteesportes.com/resultados?evento=534'),
(41082,'Trilha ou misto','7km,14km,21km,42km','trail','2026-04-25','2026-04-25',4,'Terreno misto entre praias, trilhas e travessias. A prova oferece solo e equipes.','https://www.ubatuba.sp.gov.br/noticias/28praias27abr/','https://www.cronoserv.com.br/resultado/28-praias-costa-norte,260055'),
(42782,'Ciclismo',NULL,'rua','2026-05-17','2026-05-17',0,'Mountain bike XCM em todas as distâncias. Ficha inativada. Preservar os 343 registros, dos quais 304 eram conclusões.','https://www.quedasadventure.com.br/EVENTOS/index.php?id=48','https://www.quedasadventure.com.br/resultados/g-live.html?f=eventos/2026/ucc2026/UCC2026.clax'),
(44199,'Trilha ou misto','5km,10km,22km,42km,66km','trail','2026-06-28','2026-06-28',5,'Roots Racing. Os cinco percursos são de montanha. Distâncias nominais conforme a cronometragem.','https://www.rootsracing.com.br/42km-guarulhos','https://ravelisports.com.br/resultados/g-live.html?f=eventos/2026/ULTRA-GUARULHOS/CORRIDA.clax'),
(44586,'Rua','7km,21km,42km','rua','2026-06-14','2026-06-14',3,'A cronometragem identifica 42.195 metros e 16 conclusões. Mantido o tipo rua da ficha. Sem certificação independente de piso ou aferição.','https://www.timeupmarcacoes.com.br/evento/maratona-de-santo-antonio-2026','https://timeupmarcacoes.com.br/resultados/eventos/2026/MARATONA_SANTO_ANTONIO/MARATONA_SANTO_ANTONIO.clax'),
(45804,'Rua','21km,42km','rua','2026-08-01','2026-08-01',2,'Percurso em asfalto. São 33 resultados da classe geral e um cadeirante. As duplas aparecem na meia.','https://visitveadeiros.com.br/chapada-dos-veadeiros-recebe-1a-maratona-e-12a-meia-maratona/','https://brlive.info/brlive/g-live.html?f=resultados/bsb/bsb.maratonaemeiachapada.01082026.clax'),
(46817,'Rua','5km,10km,21km,42km','rua','2026-08-23','2026-08-23',4,'Manter 264 na comparação. Conferir as seis marcas adicionais do resumo provisório da Cronoserv, inclusive uma abaixo de 19 minutos.','https://www.cronoserv.com.br/evento/3680?tab=result','https://zbrevents.com.br/tau42k/'),
(48354,'Trilha ou misto','6km,10km,21km,42km','trail','2026-09-19','2026-09-19',4,'Pico do Jaraguá. Somente o componente de corrida em trilha da etapa multiesportiva. Não cadastrar os percursos de bicicleta.','https://rockymountaingames.com.br/rocky-mountain-games-confira-os-highlights-da-etapa-no-pico-do-jaragua/','https://www.polesportivo.com.br/resultado.php?ev=1447'),
(48640,'Recoletar','5km','rua','2026-09-27','2026-09-27',1,'Ficha dos 5 km. Os 268 líquidos de 42 km ficam abaixo de 40 min. Rever associação dos 10 km, 42 km e revezamento com a ficha e cronometragem corretas. Preservar vínculos.','https://www.sescpr.com.br/maratona/regulamentos/regulamento-corrida-5km/','https://www.sescpr.com.br/maratona/resultados-2026/'),
(49401,'Rua','5km,10km,21km,42km','rua','2026-10-18','2026-10-18',4,'Edição de Imperatriz em 18/10. Quatro distâncias de rua e classificação individual.','https://hotbel.com.br/maratona-hotbel-2026/','https://resultados.metasportoficial.com/#/maratona-hotbel-2026'),
(49893,'Rua','5km,10km,21km,42km','rua','2026-09-27','2026-09-27',4,'Rio Verde. Quatro corridas de rua em 27/09. Conferir 26 chegadas na maratona.','https://visiterioverde.com.br/noticias/maratona-dr-gordon-movimentou-rio-verde-com-provas-de-diferentes-distancias','https://resultados.racetag.com.br/clubcrono/#/maratona-dr-gordon-2026'),
(51619,'Trilha ou misto','6km,12km,21km,42km','trail','2026-11-15','2026-11-15',4,'Serra da Bocaina. Quatro distâncias individuais de trilha em São José do Barreiro.','https://circuitodasserras.com.br/etapa/circuito-das-serras-bocaina','https://www.polesportivo.com.br/resultado.php?ev=1470'),
(51980,'Trilha ou misto','4km,6km,12km,21km,42km','trail','2026-11-22','2026-11-22',5,'Trilha. O CLAX registra uma desclassificação pela federação sem publicação e sem posição. Rever o status dessa linha no portal.','https://www.ce.gov.br/pefoce/2026/11/30/do-esporte-a-inclusao-pefoce-marca-presenca-na-2a-edicao-do-desafio-crato-raizes-do-araripe/','https://old.cronoscariri.com.br/resultados/eventos/2026/raizesdoararipe2026.clax')
), alvos(id_evento,km,tipo,dia) AS (VALUES
(34834,10,'trail','2026-09-05'),
(34834,42,'trail','2026-09-05'),
(34834,80,'trail','2026-09-05'),
(34839,5,'trail','2026-05-03'),
(34839,10,'trail','2026-05-03'),
(34839,21,'trail','2026-05-03'),
(34839,42,'trail','2026-05-03'),
(34839,100,'trail','2026-05-01'),
(34839,160,'trail','2026-05-01'),
(34839,230,'trail','2026-05-01'),
(35906,5,'trail','2026-01-31'),
(35906,42.2,'rua','2026-02-01'),
(38070,7,'trail','2026-05-17'),
(38070,14,'trail','2026-05-16'),
(38070,21,'trail','2026-05-17'),
(38070,42,'trail','2026-05-16'),
(39970,7,'trail','2026-03-14'),
(39970,14,'trail','2026-03-14'),
(39970,21,'trail','2026-03-14'),
(39970,42,'trail','2026-03-14'),
(40447,7,'trail','2026-04-04'),
(40447,14,'trail','2026-04-04'),
(40447,21,'trail','2026-04-04'),
(40447,42,'trail','2026-04-04'),
(40980,5,'rua','2026-05-17'),
(40980,10,'rua','2026-05-17'),
(40980,21,'rua','2026-05-17'),
(40980,42,'rua','2026-05-17'),
(41082,7,'trail','2026-04-25'),
(41082,14,'trail','2026-04-25'),
(41082,21,'trail','2026-04-25'),
(41082,42,'trail','2026-04-25'),
(44199,5,'trail','2026-06-28'),
(44199,10,'trail','2026-06-28'),
(44199,22,'trail','2026-06-28'),
(44199,42,'trail','2026-06-28'),
(44199,66,'trail','2026-06-28'),
(44586,7,'rua','2026-06-14'),
(44586,21,'rua','2026-06-14'),
(44586,42,'rua','2026-06-14'),
(45804,21,'rua','2026-08-01'),
(45804,42,'rua','2026-08-01'),
(46817,5,'rua','2026-08-23'),
(46817,10,'rua','2026-08-23'),
(46817,21,'rua','2026-08-23'),
(46817,42,'rua','2026-08-23'),
(48354,6,'trail','2026-09-19'),
(48354,10,'trail','2026-09-19'),
(48354,21,'trail','2026-09-19'),
(48354,42,'trail','2026-09-19'),
(48640,5,'rua','2026-09-27'),
(49401,5,'rua','2026-10-18'),
(49401,10,'rua','2026-10-18'),
(49401,21,'rua','2026-10-18'),
(49401,42,'rua','2026-10-18'),
(49893,5,'rua','2026-09-27'),
(49893,10,'rua','2026-09-27'),
(49893,21,'rua','2026-09-27'),
(49893,42,'rua','2026-09-27'),
(51619,6,'trail','2026-11-15'),
(51619,12,'trail','2026-11-15'),
(51619,21,'trail','2026-11-15'),
(51619,42,'trail','2026-11-15'),
(51980,4,'trail','2026-11-22'),
(51980,6,'trail','2026-11-22'),
(51980,12,'trail','2026-11-22'),
(51980,21,'trail','2026-11-22'),
(51980,42,'trail','2026-11-22')
), catalogo AS (
 SELECT p.id_evento,count(*) AS cadastrados,count(a.km) FILTER (WHERE p.percurso_bloqueado) AS verificados,
 max(p.data_percurso) FILTER(WHERE p.percurso_evento BETWEEN 42 AND 42.2) AS data_42,
 bool_or(p.percurso_evento BETWEEN 42 AND 42.2 AND p.tipo_corrida='rua' AND p.unidade_de_medida='km') AS maratona_rua
 FROM public.tb_evento_corridas_percursos p JOIN decisao d USING(id_evento)
 LEFT JOIN alvos a ON p.id_evento=a.id_evento AND p.percurso_evento=a.km AND p.unidade_de_medida='km'
   AND p.tipo_corrida=a.tipo AND p.data_percurso=a.dia::date
 GROUP BY 1
), classificacao AS (
 SELECT r.id_evento,r.percurso BETWEEN 42 AND 42.2 AS faixa,r.tempo_total,
 coalesce(r.modalidade,'') ~* '(REVEZ|DUPLA|QUARTETO|OCTETO|EQUIPE)' AS equipe,
 r.pcd IS FALSE AND coalesce(r.modalidade,'') !~* '(CADEIR|DEFICI|ANDANTE|HAND|BIKE|GUIA|(^|[^A-Z0-9])(PCD|ACD|DI|DV|DA|DMAI|DMS|CAD)([^A-Z0-9]|$))' AS geral
 FROM public.tb_resultados r JOIN decisao d USING(id_evento)
 WHERE r.concluinte IS TRUE AND r.homologado IS TRUE AND r.status_final=0
), totais AS (
 SELECT id_evento,count(*) AS volume,count(*) FILTER (WHERE faixa) AS n42,
 count(*) FILTER (WHERE faixa AND equipe) AS equipes,
 count(*) FILTER (WHERE faixa AND NOT equipe AND tempo_total>TIME '00:00') AS solos,
 count(*) FILTER (WHERE faixa AND NOT equipe AND geral AND tempo_total>TIME '00:00') AS desempenho,
 count(*) FILTER (WHERE faixa AND tempo_total<TIME '00:40') AS abaixo_40min
 FROM classificacao GROUP BY 1
), dados AS (
 SELECT d.id_evento,e.nome_evento AS prova,d.grupo,o.antes,e.categorias AS agora,c.data_42,
 coalesce(c.cadastrados,0) AS percursos,t.n42 AS linhas_42,t.equipes,
 CASE WHEN d.grupo='Rua' AND c.maratona_rua AND e.ativo AND e.tipo_corrida='rua' THEN t.solos ELSE 0 END AS individuais_rua,
 CASE WHEN d.grupo='Rua' AND c.maratona_rua AND e.ativo AND e.tipo_corrida='rua' AND (e.ranking IS NULL OR e.ranking<>'false') THEN t.desempenho ELSE 0 END AS desempenho_rua,
 CASE WHEN e.ativo AND e.tipo_corrida='rua' AND t.n42>0 AND c.maratona_rua IS NOT TRUE THEN 1 ELSE 0 END AS pendente_d02,
 coalesce((SELECT count(*) FROM origem)=19 AND t.volume=o.volume AND t.n42=o.n42
 AND e.nome_evento IS NOT NULL AND e.pais='BR' AND e.tipo_corrida=d.esporte AND e.categorias IS NOT DISTINCT FROM d.classes
 AND e.data_inicial=d.ini::date AND e.data_final=d.fim::date AND e.ativo=(d.grupo<>'Ciclismo')
 AND coalesce(c.cadastrados,0)=d.previstos AND coalesce(c.verificados,0)=d.previstos
 AND CASE WHEN d.id_evento=35906 THEN t.equipes=168 AND t.solos=78 WHEN d.id_evento=48640 THEN t.abaixo_40min=268 ELSE TRUE END,false) AS confere,
 d.observacao,d.fonte,d.complemento
 FROM decisao d LEFT JOIN origem o USING(id_evento) LEFT JOIN public.tb_evento_corridas e USING(id_evento)
 LEFT JOIN catalogo c USING(id_evento) LEFT JOIN totais t USING(id_evento)
)
SELECT * FROM dados ORDER BY pendente_d02 DESC,individuais_rua DESC,grupo,id_evento

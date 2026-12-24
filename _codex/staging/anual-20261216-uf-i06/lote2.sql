WITH entrada AS (SELECT * FROM (VALUES
 ('36467','292175038','2026-04-26','2ª EDIÇÃO - 4ª COPA PEIXE BIKE SHOP','','SP',NULL,'Martinópolis','SP','BR','3529203','3422','0'),
 ('36922','292175038','2026-03-08','Igara Day Run','Igara','AC',NULL,'Canoas','RS','BR','4304606','4523','356'),
 ('37644','292175038','2026-02-08','2ª CORRIDA E CAMINHADA ZUMBI DOS PALMARES','','BA',NULL,'Caém','BA','BR','2905107','1721','1559'),
 ('38817','292175038','2026-02-07','RFRUN 2026','','RJ',NULL,'Niterói','RJ','BR','3303302','3047','138'),
 ('39772','292175038','2026-03-08','14ª CORRIDA E CAMINHADA DO DIA INTERNACIONAL DA MULHER','','PR',NULL,'Foz do Iguaçu','PR','BR','4108304','3855','399'),
 ('42689','292748185','2026-09-27','EU VENCI A TERCEIRA PONTE 2026 - 10 MILHAS','Vitoria','ES','2999','Vitória','ES','BR','3205309','2999','0'),
 ('43015','292175038','2026-05-24','CIRCUITO PETROBRAS - PR','','PR',NULL,'Araucária','PR','BR','4101804','3757','134'),
 ('43871','292175038','2026-08-23','Meia Maratona ChÃo Batido','Herval D` Oeste','SC','4241','Herval d''Oeste','SC','BR','4206702','4241','120'),
 ('44217','292175038','2026-06-28','CORRIDA PADROEIRO SÃO JOÃO BATISTA - 2026','','SP',NULL,'Peruíbe','SP','BR','3537602','3519','234'),
 ('44408','292175038','2026-07-05','MEIA MARATONA DE CEARA-MIRIM','CEARA MIRIM','RN','939','Ceará-Mirim','RN','BR','2402600','939','451'),
 ('44908','292739952','2026-09-27','Circuito Fit Life - Pinheiro Eusébio','Eusebio','CE','786','Eusébio','CE','BR','2304285','786','0'),
 ('44984','292175038','2026-07-12','COOPER RUN','','SP',NULL,'Atibaia','SP','BR','3504107','3139','221'),
 ('45342','304463587','2026-09-06','5ª Corrida Cresol 7 De Setembro','Itapejara D Oeste','PR','3895','Itapejara d''Oeste','PR','BR','4111209','3895','182'),
 ('45725','295993099','2026-10-11','2ª CORRIDA NOSSA SENHORA APARECIDA - PIUMA ES','Piuma','ES','2979','Piúma','ES','BR','3204203','2979','287'),
 ('45726','296392443','2026-10-11','CIRCUITO DAS SERRAS - PALMÁCIA','Palmacia','CE','858','Palmácia','CE','BR','2310100','858','1333'),
 ('46613','298898916','2026-10-17','Odonto Run','SAO JOSE DOS CAMPOS','SP','3652','São José dos Campos','SP','BR','3549904','3652','0'),
 ('46640','292175038','2026-09-27','Circuito Sest Senat - Teotônio Vilela Al','Teotonio Vilela','AL','1581','Teotônio Vilela','AL','BR','2709152','1581','454'),
 ('46658','292175038','2026-09-20','CIRCUITO PRIMAVERA','SAO PAULO','SP','3657','São Paulo','SP','BR','3550308','3657','0'),
 ('46660','292175038','2026-09-20','Corridão Respeitar & Amar','SAO GONCALO','RJ','3072','São Gonçalo','RJ','BR','3304904','3072','0'),
 ('46663','292175038','2026-09-20','Guerreiros na Lama - Etapa Haras NSG','SAO PEDRO','SP','3658','São Pedro','SP','BR','3550407','3658','0'),
 ('46666','292175038','2026-09-20','Viva Easy Run - 20.09','BRASILIA','DF','5486','Brasília','DF','BR','5300108','5486','0'),
 ('46786','292175038','2026-08-23','ACÁCIA RUN 5K 2026','JI PARANÁ','RO','4545','Ji-Paraná','RO','BR','1100122','4545','218'),
 ('47258','295992506','2026-10-11','2ª CORRIDA BRISANET','SAO MIGUEL','RN','1046','São Miguel','RN','BR','2412500','1046','482'),
 ('47278','292746239','2026-09-26','BPM RUN 2026','Eusebio','CE','786','Eusébio','CE','BR','2304285','786','0'),
 ('47839','292175038','2026-09-20','6ª CORRIDA MYFITNESS CORRENDO PELA VIDA','Nova Iguacu','RJ','3049','Nova Iguaçu','RJ','BR','3303500','3049','185'),
 ('47841','292175038','2026-09-20','CH FITNESS RUN','Sao Goncalo','RJ','3072','São Gonçalo','RJ','BR','3304904','3072','170'),
 ('47996','292175038','2026-09-20','1º Corre Palestina','Palestina de Goias','GO','5389','Palestina de Goiás','GO','BR','5215652','5389','172'),
 ('48008','309944550','2026-09-20','AGUAS DO CERRADO','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','241'),
 ('48019','292175038','2026-09-20','CORRIDA DA LUPO','GOIANIA','GO','5247','Goiânia','GO','BR','5208707','5247','988'),
 ('48021','292175038','2026-09-20','CORRIDA DAS FLORES','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','225'),
 ('48033','345884795','2026-09-20','CORRIDA TRILHA DO OURO','Ribeirao das Neves','MG','2703','Ribeirão das Neves','MG','BR','3154606','2703','65'),
 ('48039','292175038','2026-09-20','PULSE RUN SUNSET','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','0'),
 ('48632','292175038','2026-09-27','1° CORRIDA SAI POBREZA','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','682'),
 ('48635','292175038','2026-09-27','3º Circuito da Transparência','GOIANIA','GO','5247','Goiânia','GO','BR','5208707','5247','577'),
 ('48649','345968703','2026-09-27','CORRIDA DA RANY','PILOES','PB','1219','Pilões','PB','BR','2511608','1219','157'),
 ('48657','292828077','2026-09-27','INTER ALDEIA 2026','SANTANA DE PARNAIBA','SP','3627','Santana de Parnaíba','SP','BR','3547304','3627','0'),
 ('48661','292748220','2026-09-27','SELVA RACE','Nova Iguacu','RJ','3049','Nova Iguaçu','RJ','BR','3303500','3049','0'),
 ('48668','292175038','2026-09-26','AVE BRANCA RUN','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','0'),
 ('48679','292175038','2026-09-26','TALK RUN','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','836'),
 ('48751','346491775','2026-12-06','Track&Field 8ª Corrida e Caminhada da Engenharia | Itapeva','Vila Ophélia - Itapeva','SP',NULL,'Itapeva','SP','BR','3522406','3348','286'),
 ('48787','308452227','2026-11-07','CORRIDA AIMORÉS NIGHT RUN','60 - Aimorés','MG',NULL,'Aimorés','MG','BR','3101102','2082','306'),
 ('48836','307813832','2026-10-10','CORRIDA DAS MULHERES OUTUBRO ROSA – SÃO LUIZ DO PARAITINGA','SÃO LUÍS DO PARAITINGA','SP',NULL,'São Luiz do Paraitinga','SP','BR','3550001','3654','42'),
 ('48924','294268511','2026-10-03','BTR- BAYERISCHE- 5H NIGHT RUN','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','220'),
 ('48930','294268912','2026-10-03','SUNSET RUN - ROCKETS 2026','Ji - PARANÀ','RO','4545','Ji-Paraná','RO','BR','1100122','4545','122'),
 ('48931','294269236','2026-10-03','SUPERA PINK NIGHT RUN 2026','Santo Antonio Da Patrulha','RS','4809','Santo Antônio da Patrulha','RS','BR','4317608','4809','274'),
 ('48933','294264096','2026-09-30','3° CORRIDA RÚSTICA NA ROÇA','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','0'),
 ('48934','294264494','2026-09-30','CORRIDA CRISTÃ','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','1825'),
 ('48935','343535877','2026-09-28','5º CORRIDA E CAMINHADA UNESP ROSANA','PORTO PRIMAVERA-ROSANA','SP',NULL,'Rosana','SP','BR','3544251','3591','0'),
 ('49036','345884795','2026-10-11','CPTR COPA VALE DOS PIRENEUS TRAIL RUNNING - ETAPA RAINHA','Pirenópoli','GO',NULL,'Pirenópolis','GO','BR','5217302','5318','494'),
 ('49077','296198885','2026-10-11','AMBrunning','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','438'),
 ('49082','296010363','2026-10-11','CORRIDA DO CRUZEIRO - DIVINOPOLIS','Divinopolis','MG','2320','Divinópolis','MG','BR','3122306','2320','1208'),
 ('49106','343538270','2026-10-05','2ª PROVA PEDESTRE E CAMINHADA UNESP MARILIA','MARILIA','SP','3420','Marília','SP','BR','3529005','3420','0'),
 ('49107','296199920','2026-10-11','CMBRUN 2026','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','447'),
 ('49115','296140693','2026-10-10','16ª CORRIDA DE CORUMBÁ','CLAUDIO','MG','2254','Cláudio','MG','BR','3116605','2254','139'),
 ('49125','296212431','2026-10-12','CORRIDA DA PADROEIRA','Brasilia','DF','5486','Brasília','DF','BR','5300108','5486','1758'),
 ('49308','358260033','2026-11-29','I CORRIDA DO CHOPP OKTOBER RUN GUARUJÁ 5K','274 - Barra Funda - Guarujá','SP',NULL,'Guarujá','SP','BR','3518701','3303','0'),
 ('49490','346491775','2026-12-12','Track&Field Amendoeiras Run | Lagoa Santa','Estância das Amendoeiras - Lagoa Santa','MG',NULL,'Lagoa Santa','MG','BR','3137601','2500','146'),
 ('49630','302457060','2026-10-24','Coffee & Milk - INTERNACIONAL RUN - 2026','LETHEM','RR',NULL,'LETHEM','XX','GY',NULL,NULL,'147'),
 ('49731','352991264','2026-12-06','3ª EDIÇÃO DA CORRIDA DO MAJOR','Dias Dávila','BA',NULL,'Dias d''Ávila','BA','BR','2910057','1777','0'),
 ('49732','351123611','2026-12-06','6ª CORRIDA RÚSTICA DE SÃO JOSÉ - IMBAÚ/PR','CORRIDA RÚSTICA DE SÃO JOSÉ - IMBAÚ','PR',NULL,'Imbaú','PR','BR','4110078','3881','277'),
 ('49769','348273652','2026-11-28','Corrida de Rua Ecoville 2 2026','Parnamirim','TO',NULL,'Parnamirim','RN','BR','2403251','1009','0'),
 ('49841','346624186','2026-11-29','CORRIDA DA POLENTA','108 - Venda Nova do Imigrante','ES',NULL,'Venda Nova do Imigrante','ES','BR','3205069','2995','328'),
 ('49897','345969705','2026-09-12','CORRIDA DE RUA DOS DISTRITOS - ETAPA OUROANA','Ouroana, Distrito de Rio Verde','GO',NULL,'Rio Verde','GO','BR','5218805','5330','149'),
 ('49903','308050722','2026-05-30','CORRIDA DE RUA DOS DISTRITOS - ETAPA RIVERLANDIA','Riverlândia, Rio Verde','GO',NULL,'Rio Verde','GO','BR','5218805','5330','147'),
 ('49907','308058344','2026-03-28','CORRIDA DE RUA DOS DISTRITOS - ETAPA LAGOA DO BAUZINHO','Lagoa do Bauzinho, Rio Verde','GO',NULL,'Rio Verde','GO','BR','5218805','5330','134'),
 ('50128','346679976','2026-11-29','1ª RUN UMAFLEX - 2026','Rua Manoel Ramires, PR 323, n°1544 - Parque Industrial, Umuarama','PR',NULL,'Umuarama','PR','BR','4128104','4126','360'),
 ('50289','343286381','2026-11-22','1ª Corrida Fit Run Madalena','Rua Antônio Severo Pinho, Madalena','CE',NULL,'Madalena','CE','BR','2307635','831','0'),
 ('50290','348005430','2026-11-29','2ª Corrida de Santa Luzia','265, 58 046 - Antonio Pereira, Ibicuitinga - CE, 62955-000','CE',NULL,'Ibicuitinga','CE','BR','2305332','802','0'),
 ('50353','303753896','2026-08-30','12ª ETAPA CIRCUITO SESC DE CORRIDAS','Santana do Livramento','RS',NULL,'Sant''Ana do Livramento','RS','BR','4317103','4806','327'),
 ('50364','303724121','2026-09-27','Corrida Voz da Bahia','SAJ','BA',NULL,'Santo Antônio de Jesus','BA','BR','2928703','2004','434'),
 ('50370','303718461','2026-08-30','Corrida do Samba','SAJ','BA',NULL,'Santo Antônio de Jesus','BA','BR','2928703','2004','596'),
 ('50375','303713927','2026-08-02','16° Corrida da Superação','Jenipapo - Ubaíra','BA',NULL,'Ubaíra','BA','BR','2932101','2050','102'),
 ('50377','303714799','2026-08-02','IDSAJ Run','SAJ','BA',NULL,'Santo Antônio de Jesus','BA','BR','2928703','2004','162'),
 ('50380','303713369','2026-07-26','Medlar Run','SAJ','BA',NULL,'Santo Antônio de Jesus','BA','BR','2928703','2004','194'),
 ('50386','303706204','2026-06-07','Corrida da Andaiá FM','SAJ','BA',NULL,'Santo Antônio de Jesus','BA','BR','2928703','2004','705'),
 ('50388','303702901','2026-05-17','2ª Corrida de SAJ','SAJ','BA',NULL,'Santo Antônio de Jesus','BA','BR','2928703','2004','445'),
 ('50411','303722177','2026-09-20','Corrida do Fogo','SAJ','BA',NULL,'Santo Antônio de Jesus','BA','BR','2928703','2004','472'),
 ('50441','342066131','2026-11-20','5ª CORRIDA RÚSTICA NOVEMBRO AZUL','DR. CAMARGO','PR',NULL,'Doutor Camargo','PR','BR','4107306','3837','367'),
 ('50751','305265472','2026-11-01','SANTANA DO LIVRAMENTO - CORRIDAS UNIMED - REGIÃO FRONTEIRA','Santana do Livramento','RS',NULL,'Sant''Ana do Livramento','RS','BR','4317103','4806','289'),
 ('51049','355166308','2026-12-13','1ª CORRIDA SHOPPING RUN','Tomé Açu','PA','123','Tomé-Açu','PA','BR','1508001','123','460'),
 ('51150','309946963','2026-11-08','CORRIDA DE AMOR','Ji PARANÁ','RO','4545','Ji-Paraná','RO','BR','1100122','4545','371'),
 ('51600','346074327','2026-11-15','CORRIDA DO SEMEADOR 2026 - KIDS','AV. MATO GROSSO, Nº66 - CENTRO - CAMPO NOVO DO PARECIS','MT',NULL,'Campo Novo do Parecis','MT','BR','5102637','5033','14'),
 ('51933','345957339','2026-11-20','CORRIDA CORRE PRETO','Portoalegre','RS',NULL,'Porto Alegre','RS','BR','4314902','4761','1276'),
 ('51951','343170945','2026-11-22','1ª Corrida 350 Anos de Nazaré Paulista','NAZARÉ','SP',NULL,'Nazaré Paulista','SP','BR','3532405','3458','0'),
 ('51977','345969717','2026-11-22','CORRIDA INTERNACIONAL MARCO ZERO 2026','JI - PARANÁ','RO','4545','Ji-Paraná','RO','BR','1100122','4545','1630'),
 ('52045','346744957','2026-11-29','2ª CORRIDA MEGA SUPERMERCADO - SANTA HELENA DE GOIÁS','Santa Helena','GO',NULL,'Santa Helena de Goiás','GO','BR','5219308','5336','409'),
 ('52232','344902076','2026-06-14','DESAFIO VOLTA AO MORRO - SANTO ANTONIO DE LEVEGER','','MT',NULL,'Santo Antônio de Leverger','MT','BR','5107800','5128','333'),
 ('59151','346738806','2026-11-29','1ª CORRIDA HOMENS DO FOGO 2026','5º BBM - AV. LUIZ AMADEU LODI, 470 - JD ALVORADA CENTRO SUL - SORRISO','MT',NULL,'Sorriso','MT','BR','5107925','5139','1016'),
 ('59154','346445740','2026-11-29','CORRIDA E CAMINHADA GB - REGISTRO/SP','CORRIDA E CAMINHADA GB - REGISTRO','SP',NULL,'Registro','SP','BR','3542602','3572','170'),
 ('59181','346616711','2026-11-29','1ª RUSTICA DOS VINHEDOS 2026','Santana do Livramento','RS',NULL,'Sant''Ana do Livramento','RS','BR','4317103','4806','227'),
 ('59337','351780971','2026-12-06','1ª Corrida de Rua Correr é Massa na Cidade de Maúa','Mauá –','SP',NULL,'Mauá','SP','BR','3529401','3424','1577'),
 ('59601','355916980','2026-12-13','3ª ETAPA – São Luiz do Paraitinga - CENTRO HISTÓRICO','SÃO LUÍS DO PARAITINGA','SP',NULL,'São Luiz do Paraitinga','SP','BR','3550001','3654','92'),
 ('59909','356097100','2026-12-13','CIRCUITO DAS ESTAÇÕES ETAPA VERÃO 2026','JOÃO PESSOA OU CABEDELO','PB',NULL,'Cabedelo','PB','BR','2503209','1117','2607'),
 ('59926','356084580','2026-12-13','Desafio dos Fortes - Race Tour','','TO',NULL,'Palmas','TO','BR','1721000','239','1237')
 ) AS dados(chave,rev,dia,titulo,cidade_ant,uf_ant,loc_ant,destino,uf,pais,ibge,local_novo,n)),
 anteriores AS (SELECT DISTINCT (v->>'id_evento')::int AS id_evento, (v->>'conclusoes')::int AS n
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') w CROSS JOIN jsonb_array_elements(w->'itens')v
 WHERE r.id=443 AND r.cell_id=470 AND c.version=r.cell_version AND c.version=3 AND r.frozen AND NOT c.archived
 AND md5(c.content)='dd56a33b3fbbda3640b9bbbfee6d62cc' AND w->>'codigo' IN ('g03','g07','g01')
 AND r.id=(SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=470)),
 mun AS MATERIALIZED (
 SELECT c.*,count(*) OVER(PARTITION BY c.id_localidade) AS ids,
        count(*) OVER(PARTITION BY c.uf,upper(unaccent(trim(c.nome_cidade)))) AS nomes
 FROM public.tb_cidades c
), loc AS MATERIALIZED (
 SELECT d.*,count(*) OVER(PARTITION BY upper(trim(d.estado)),public.get_tag(d.nome_cidade)) AS tags,
        count(*) OVER(PARTITION BY upper(trim(d.estado)),upper(unaccent(trim(d.nome_cidade)))) AS nomes
 FROM public.tbbi_dim_localidade d
), depara AS MATERIALIZED (
 SELECT c.id_localidade,c.uf,c.nome_cidade,c.cod_cidade, (c.cod_cidade BETWEEN 1000000 AND 9999999 AND l.nome_pais='Brasil' AND c.ids=1 AND c.nomes=1 AND l.tags=1 AND l.nomes=1 AND c.nome_cidade=l.nome_cidade AND c.uf=l.estado) AS unico FROM mun c JOIN loc l
 ON c.id_localidade=l.id_localidade
),
 lote AS MATERIALIZED (
 SELECT e.id_evento,e.xmin::text AS rev,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,e.nome_evento,e.data_final,
  d.destino AS nova_cidade,d.uf AS nova_uf,d.pais AS novo_pais,d.ibge::int AS codigo,d.local_novo::int AS local_novo,a.n AS conclusoes
 FROM entrada d JOIN public.tb_evento_corridas e ON e.id_evento=d.chave::int AND e.xmin::text=d.rev
 JOIN anteriores a ON a.id_evento=e.id_evento AND a.n=d.n::int
 LEFT JOIN depara c ON c.cod_cidade=d.ibge::int AND c.id_localidade=d.local_novo::int AND c.uf=d.uf AND c.nome_cidade=d.destino AND c.unico
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.id_localidade IS NOT DISTINCT FROM d.loc_ant::int AND (e.id_localidade IS NULL OR e.id_localidade=d.local_novo::int) AND e.cod_cidade IS NULL
 AND e.nome_evento=d.titulo AND e.data_final=d.dia::date AND e.cidade IS NOT DISTINCT FROM d.cidade_ant AND e.estado IS NOT DISTINCT FROM d.uf_ant
 AND (coalesce(e.localizacoes,'{}'::jsonb)='{}'::jsonb OR (e.localizacoes->'enriquecimento'->'fields'='{}'::jsonb))
 AND e.latitude IS NULL AND e.longitude IS NULL AND coalesce(trim(e.coordenadas::text),'')=''
 AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento AND (g.status IS DISTINCT FROM 'insufficient_data' OR g.lease_until IS NOT NULL))
 AND ((c.id_localidade IS NOT NULL AND d.pais='BR') OR (e.id_evento=49630 AND d.pais='GY' AND d.uf='XX' AND d.destino=e.cidade AND e.cidade='LETHEM' AND e.estado='RR' AND d.ibge IS NULL AND d.local_novo IS NULL AND EXISTS(SELECT 1 FROM public.tb_paises_iso3166 WHERE cod_alpha2='GY')))
 AND EXISTS (SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)
 )
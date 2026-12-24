WITH entrada AS (SELECT * FROM (VALUES
 ('38108','292175038','2026-05-17','FUT RUN BAND PAULISTA','','','Bauru','SP','BR','3506003','3159','0'),
 ('38185','356603063','2026-01-15','Track&Field Experience 2026 - Corrida Sagrada','','','Salvador','BA','BR','2927408','1989','0'),
 ('40567','292175038','2026-04-12','Circuito Corre Que da bom  Pelo Mundo-Itália','','','Brasília','DF','BR','5300108','5486','0'),
 ('42139','292347144','2026-01-18','Cocoa Beach Brazil International 5K-10K','Cocoa Beach','XX','Cocoa Beach','XX','US',NULL,NULL,'71'),
 ('42789','292175038','2026-05-17','4° Corrida Lixo Zero 2026','','','Campinas','SP','BR','3509502','3197','265'),
 ('43197','292175038','2026-05-30','Corrida pela Vida 2026','','','Brasília','DF','BR','5300108','5486','0'),
 ('43374','292175038','2026-05-31','CORRIDA DE SÃO JOÃO BATISTA','','','Açu','RN','BR','2400208','912','0'),
 ('44192','292175038','2026-06-28','2ª CIRCUITO UFRN','','','Natal','RN','BR','2408102','1000','0'),
 ('45800','292175038','2026-08-01','3º CORRIDA PELA VIDA - UNIDOS CONTRA O CÂNCER','','','Macapá','AP','BR','1600303','141','0'),
 ('46453','292175038','2026-08-16','CAPIM AÇU EXTREME','','','Santo Antônio','RN','BR','2411502','1036','0'),
 ('46827','292175038','2026-08-22','CIRCUITO DE CORRIDA - ETAPA INTEGRADO','','','Campo Mourão','PR','BR','4104303','3797','784'),
 ('47078','292175038','2026-08-30','1° CTRUN FESTIVAL','','','São Tomás de Aquino','MG','BR','3165107','2833','0'),
 ('47106','292175038','2026-08-30','CORRIDA E CAMINHADA AGOSTO LILÁS','','','São Lourenço','MG','BR','3163706','2817','0'),
 ('47124','292175038','2026-08-30','UNIÃO EXTREME - CORRIDA DE OBSTÁCULOS','','','João Câmara','RN','BR','2405801','974','0'),
 ('47319','292175038','2026-09-06','CHAMPIONS RUN','','','Umirim','CE','BR','2313757','905','0'),
 ('47343','292175038','2026-09-05','PEDESTRE DA INDEPENDÊNCIA DE TANGARÁ','','','Tangará','RN','BR','2414001','1065','0'),
 ('47352','292175038','2026-09-05','CORRIDA DA INDEPENDENCIA 2026','','','Cruz','CE','BR','2304251','783','0'),
 ('47353','292175038','2026-09-06','1ª Corrida da Padroeira','','','Santos','SP','BR','3548500','3637','534'),
 ('47356','292175038','2026-09-07','6º CORRIDA 7 DE SETEMBRO OLIVEIRAS','','','Tamboril','CE','BR','2313203','896','0'),
 ('47363','292175038','2026-09-07','INDEPENDÊNCIA - BARAÚNA','','','Baraúna','RN','BR','2401453','924','0'),
 ('47565','292175038','2026-09-13','2º BOA CORRIDA - BOA ESPERANCA DO NORTE','RUA DOS JASMINS - CENTRO','','Boa Esperança do Norte','MT','BR',NULL,NULL,'236'),
 ('48573','346491775','2026-12-05','Track&Field Light Run | Companhia Belém Academia','Companhia Belém Academia','','Belém','PA','BR','1501402','5570','0'),
 ('48671','292883835','2026-09-26','CORRIDA DA MP','','','Fortaleza','CE','BR','2304400','789','0'),
 ('49063','298536127','2026-10-24','I Circuito Sauim de Coleira','Manaus/AM: Av. Bem-Te','VI','Manaus','AM','BR','1302603','5476','0'),
 ('49100','296012564','2026-10-10','DESAFIO CONSTRUINDO SAÚDE','','','São Roque de Minas','MG','BR','3164308','2823','0'),
 ('49129','296213050','2026-10-11','1ª CORRIDA CONTRA A POLIO','','','Quinze de Novembro','RS','BR','4315354','4773','0'),
 ('49526','346491775','2026-11-28','Track&Field SUNSET ARARAQUARA','','','Araraquara','SP','BR','3503208','3128','221'),
 ('49552','346491775','2026-11-08','Track&Field Corrida da Vitória','','','Divinópolis','MG','BR','3122306','2320','0'),
 ('49628','302224117','2026-10-24','3ª Ekiden 2026','','','Anápolis','GO','BR','5201108','5167','0'),
 ('49647','302224861','2026-10-21','3A CORRIDA DO TIRO :: VIDEIRA / SC','','','Videira','SC','BR','4219309','4423','0'),
 ('49654','302225093','2026-10-19','Outubro Run Sunset','Barraca Sunset (Praia do Coquiro)','','Luís Correia','PI','BR','2205706','626','0'),
 ('49803','345884795','2026-11-08','Circuito Trilhas & Montanhas SP 2026 - 9ª etapa Taubaté','','','Taubaté','SP','BR','3554102','3698','0'),
 ('49814','303020355','2026-11-01','1ª CORRIDA VILHENA CORE','Vila Mandi Pará - distrito de Santana do Araguaia','','Santana do Araguaia','PA','BR','1506708','102','0'),
 ('51960','347036410','2026-11-22','2ª CORRIDA DE RUA 49 ANOS DE PIMENTA BUENO','','','Pimenta Bueno','RO','BR','1100189','5345','161'),
 ('51963','343055189','2026-11-22','4ª Corrida e Caminhada em Prevenção ao Câncer 2026','','','Votuporanga','SP','BR','3557105','3733','0'),
 ('51990','343058745','2026-11-22','CORRIDA E CAMINHADA SEST SENAT PELOTAS / RS','','','Pelotas','RS','BR','4314407','4746','0'),
 ('52063','343811556','2026-12-05','MOVA-SE - MOVIMENTO • SAÚDE • SOLIDARIEDADE','Arraial dAjuda','BR','Porto Seguro','BA','BR','2925303','1964','0'),
 ('52235','344511077','2026-03-21','1ª CORRIDA DO CONDOMINIO PORTAL DAS AGUAS','','','Chapada dos Guimarães','MT','BR','5103007','5041','0'),
 ('59150','346445203','2026-11-29','5 ETAPA RASTRO DA ONÇA TRAIL','CABREÚVA','','Cabreúva','SP','BR','3508405','3186','0'),
 ('59153','346445676','2026-11-29','CORRIDA DA PRIMAVERA - ETAPA FINAL','LAGO ERNANI JOSE MACHADO','','Lucas do Rio Verde','MT','BR','5105259','5073','0'),
 ('59163','346612076','2026-11-28','2ª BEER COFFEE RUN','PIRATUBA/SC','','Piratuba','SC','BR','4213104','4333','0'),
 ('59170','346613665','2026-11-28','DESAFIO DA GARE','','','Passo Fundo','RS','BR','4314100','4740','0'),
 ('59178','346615759','2026-11-29','1ª CORRIDA ACEC 20 ANOS','ESTACIONAMENTO - ANGRA SHOPPING (PQ. DAS PALMEIRAS)','','Angra dos Reis','RJ','BR','3300100','3000','0'),
 ('59211','346624112','2026-11-29','CORRIDA DA FÉ 2026','','','Belém','PA','BR','1501402','5570','0'),
 ('59218','346626450','2026-11-29','Corrida OAB Mogi 2026','','','Mogi das Cruzes','SP','BR','3530607','3437','839'),
 ('59229','346628998','2026-11-29','III Corrida da Imaculada','','','Ceará-Mirim','RN','BR','2402600','939','0'),
 ('59267','346999198','2026-11-28','2ª Edição Corrida Farmelhor','','','Nova Cruz','RN','BR','2408300','1002','0'),
 ('59276','347488254','2026-11-29','1ª CORRIDA DE RUA DE MONÇÕES-SP – MONÇÕES RUN','','','Monções','SP','BR','3531001','3442','0'),
 ('59307','350804615','2026-12-05','2ª Corrida da Imaculada','Lajes RN','','Lajes','RN','BR','2406700','984','0'),
 ('59308','348251456','2026-12-05','CORRIDA BENEFICENTE AMIGOS DO LUCIANO DO ESPORTE','SENADOR CANEDO','','Senador Canedo','GO','BR','5220454','5421','0'),
 ('59309','351787786','2026-12-06','CORRIDA SANTA JULIANA 2ª EDIÇÃO','Santa Juliana Mg','','Santa Juliana','MG','BR','3157708','2740','148'),
 ('59310','351787786','2026-12-06','Stronger Box Run','São Bernardo do Campo','','São Bernardo do Campo','SP','BR','3548708','3639','80'),
 ('59311','355905486','2026-12-12','2ª Corrida do Camarão','Pendência RN','','Pendências','RN','BR','2409902','1018','0'),
 ('59496','350346023','2026-12-04','Endurance Mult Sports','','','Araraquara','SP','BR','3503208','3128','0'),
 ('59506','350794537','2026-12-05','CORRIDA FAP','SANTA TERESA','','Santa Teresa','ES','BR','3204609','2986','0'),
 ('59536','351373179','2026-12-06','DESAFIO DA SERRA MTB E TRAIL RUN','','','Campos Gerais','MG','BR','3111606','2198','0'),
 ('59548','351133125','2026-12-05','Corrida Noturna Aniversário de Diadema (67 anos)','','','Diadema','SP','BR','3513801','3243','0'),
 ('59854','355904772','2026-12-12','1ª Corrida de Rua JR','','','Serra Caiada','RN','BR','2410306','1055','0'),
 ('59856','355906242','2026-12-12','2ª CORRIDA DA BIBLIA BREVES','','','Breves','PA','BR','1501808','14','103'),
 ('59858','355905609','2026-12-12','2º DESAFIO 5K JABORÁ','Jaborá/SC','','Jaborá','SC','BR','4208609','4267','0'),
 ('59866','355922940','2026-12-12','CIRCUITO SESC UNIAO DOS PALMARES','','','União dos Palmares','AL','BR','2709301','1583','326'),
 ('59872','355910513','2026-12-12','Corrida Rede Amazonica','','','Rio Branco','AC','BR','1200401','4598','0'),
 ('59875','355910709','2026-12-12','MAGIQ RUN RIO - 2ª ETAPA - GIRASSOL DE AÇO','- RJ','','Rio de Janeiro','RJ','BR','3304557','3067','239'),
 ('59882','355912772','2026-12-13','15º Desafio Marina Andrade 19k','','','Cubatão','SP','BR','3513504','3240','0'),
 ('59884','355912877','2026-12-13','1ª Corrida de Aniversario Santa Casa','','','Ponta Grossa','PR','BR','4119905','4013','0'),
 ('59891','355915510','2026-12-13','2ª CORRIDA DESAFIO DE ANCHIETA','ANCHIETA','','Anchieta','ES','BR','3200409','2929','0'),
 ('59894','355915796','2026-12-13','2ª EDIÇÃO CROSS RÚSTICO DESAFIO DAS EQUIPES 2026','','','Marituba','PA','BR','1504422','57','0'),
 ('59901','355918086','2026-12-13','5ª RÚSTICA NATAL DO AMOR','','','Passo Fundo','RS','BR','4314100','4740','164'),
 ('59905','355918505','2026-12-13','8o DESAFIO PEDRA A PEDRA','','','Imbituba','SC','BR','4207304','4248','0'),
 ('59916','355922201','2026-12-13','CORRIDA DO EMPREENDEDOR 2026','','','São Luís','MA','BR','2111300','476','0'),
 ('59917','355922296','2026-12-13','Corrida do Marinheiro','Capitania dos Porto em Parnaíba','','Parnaíba','PI','BR','2207702','660','0'),
 ('59918','355922328','2026-12-13','CORRIDA DO SAMU','BAIXA DA FLUMINENSE','','Nilópolis','RJ','BR','3303203','3046','0'),
 ('59919','355922382','2026-12-13','CORRIDA DO SOCIAL 2026','CENTRO','','Angra dos Reis','RJ','BR','3300100','3000','0'),
 ('59924','355945627','2026-12-13','Corrida Solidária','Distribuidora do Bahia','','Américo Brasiliense','SP','BR','3501707','3111','139'),
 ('59927','356163425','2026-12-13','I CORRIDA PACE:AMIGO','','','Cristalina','GO','BR','5206206','5222','137'),
 ('59928','356163425','2026-12-13','II Corrida Beneficente Nelson Neto | Edição Natal Feliz','','','Senador Canedo','GO','BR','5220454','5421','120'),
 ('59938','355942501','2026-12-13','UNOPAR RUN','','','Palmeira dos Índios','AL','BR','2706307','1548','131')
 ) AS dados(chave,rev,dia,titulo,cidade_ant,uf_ant,destino,uf,pais,ibge,local_novo,n)),
 anteriores AS (SELECT (v->>'id_evento')::int AS id_evento, (v->>'conclusoes')::int AS n
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') w CROSS JOIN jsonb_array_elements(w->'itens')v
 WHERE r.id=396 AND r.cell_id=470 AND c.version=r.cell_version AND c.version=3 AND r.frozen AND NOT c.archived
 AND md5(c.content)='dd56a33b3fbbda3640b9bbbfee6d62cc' AND w->>'codigo'='g02'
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
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.id_localidade IS NULL AND e.cod_cidade IS NULL
 AND e.nome_evento=d.titulo AND e.data_final=d.dia::date AND e.cidade IS NOT DISTINCT FROM d.cidade_ant AND e.estado IS NOT DISTINCT FROM d.uf_ant
 AND (coalesce(e.localizacoes,'{}'::jsonb)='{}'::jsonb OR (e.id_evento=49552 AND e.localizacoes->'enriquecimento'->'fields'='{}'::jsonb))
 AND e.latitude IS NULL AND e.longitude IS NULL AND coalesce(trim(e.coordenadas::text),'')=''
 AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento AND (g.status IS DISTINCT FROM 'insufficient_data' OR g.lease_until IS NOT NULL))
 AND ((c.id_localidade IS NOT NULL AND d.pais='BR') OR (e.id_evento=47565 AND d.uf='MT' AND d.destino='Boa Esperança do Norte' AND d.pais='BR' AND d.ibge IS NULL AND d.local_novo IS NULL AND NOT EXISTS (SELECT FROM public.tb_cidades WHERE cod_cidade=5101837))
 OR (e.id_evento=42139 AND d.pais='US' AND d.uf='XX' AND d.destino=e.cidade AND e.cidade='Cocoa Beach' AND e.estado='XX' AND d.ibge IS NULL AND d.local_novo IS NULL AND EXISTS(SELECT 1 FROM public.tb_paises_iso3166 WHERE cod_alpha2='US')))
 AND EXISTS (SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)
 )
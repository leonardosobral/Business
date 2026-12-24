-- Histórico por prova · decisões, conferências e pendências de 16 a 18/12/2026
-- Índice dos congelamentos. Nunca somar as linhas como descontos, a mesma prova pode aparecer em várias rodadas.
-- As células de origem preservam a decisão na data. Nome e data do cadastro só complementam valores ausentes.
-- 478 contém também as fontes manuais. Para os lotes de cidade e idade, usar Histórico em lotes.
WITH refs(execucao,celula,linhas) AS (VALUES
 (495,511,51),(502,519,3),(580,549,4),(587,552,14),(589,554,2),(608,559,2),
 (621,564,7),(642,566,15),(665,572,49),(689,578,139),(703,582,6),(715,585,15),
 (727,588,5),(750,591,26),(751,592,15),(762,593,19),(769,594,4),(777,595,10),(778,596,4)
), fontes AS MATERIALIZED (
 SELECT f.*,r.started_at::date AS registrado,r.result
 FROM refs f JOIN estudo.notebook_runs r ON r.id=f.execucao AND r.cell_id=f.celula
 JOIN estudo.notebook_cells c ON c.id=r.cell_id AND c.notebook_id=70
 WHERE r.status='ok' AND r.frozen AND NOT r.truncated AND r.row_count=f.linhas AND jsonb_array_length(r.result->'rows')=f.linhas
), base AS (
 SELECT execucao AS k,celula,registrado,x,
 coalesce(nullif((x->>'principal')::int,0),(x->>'id_evento')::int,
  CASE WHEN execucao IN (502,608) THEN (x->>'manter')::int WHEN execucao=769 THEN 48640 END,(x->>'a')::int) AS id_evento,
 (x->>'a')::int AS a,(x->>'b')::int AS b,nullif((x->>'reserva')::int,0) AS reserva
 FROM fontes CROSS JOIN jsonb_array_elements(result->'rows') x
 WHERE (execucao<>495 OR x->>'decisao'='contar_uma_vez')
 AND (execucao<>751 OR (x->>'corrigidos')::int>0)
), manuais(id_evento,tema,situacao,detalhe,fonte) AS (VALUES
 (38108,'Localidade','Cadastro','Bauru/SP/BR · A Futfanatics indica a etapa de 17/05 da FutRun Band Paulista em Bauru no calendário de 2026.','https://www.futfanatics.com.br/futrun/eventos'),
 (38185,'Localidade','Cadastro','Salvador/BA/BR · A edição Track&Field de 15 de janeiro de 2026 foi realizada em Salvador, no percurso da Lavagem do Bonfim.','https://aloalobahia.com/noticias/2026/01/14/mais-de-2-000-atletas-participam-da-corrida-sagrada-durante-lavagem-do-bonfim/'),
 (40567,'Localidade','Cadastro','Brasília/DF/BR · A Federação de Atletismo do DF registra a etapa Itália de 12/04/2026 no Plano Piloto.','https://www.fatdf.org.br/calendario-rua/'),
 (42139,'Localidade','Cadastro','Cocoa Beach/XX/US · A cronometragem registra a prova de 18/01 em Cocoa Beach, Estados Unidos. A Federação Paulista também confirma o país.','https://globalcronometragem.com.br/evento.php?slug=cocobeach2026'),
 (42789,'Localidade','Cadastro','Campinas/SP/BR · A Emdec confirma a quarta edição em 17/05/2026, com largada na Praça Arautos da Paz, Campinas.','https://www.emdec.com.br/emdec-presta-apoio-operacional-a-corrida-lixo-zero-no-domingo-17-05/'),
 (43197,'Localidade','Cadastro','Brasília/DF/BR · A Federação de Atletismo do DF registra a Corrida Pela Vida de 30/05/2026 na Esplanada dos Ministérios, em Brasília.','https://www.fatdf.org.br/calendario-rua/'),
 (43374,'Localidade','Cadastro','Açu/RN/BR · O regulamento da Ingresso84, evento 742, identifica Assú/RN e 31/05/2026. A cobertura local confirma a largada na matriz de São João Batista. Município IBGE 2400208.','https://www.blogrsj.com/2026/03/corrida-de-sao-joao-batista-2-lote-de.html'),
 (44192,'Localidade','Cadastro','Natal/RN/BR · O 2º Circuito UFRN de 28/06/2026 ocupa o Campus Central em Natal. A Federação Norte-rio-grandense de Ciclismo organiza a prova de ciclismo. Revisar modalidade.','https://portalgazetarn.com/inscricoes-para-o-2o-circuito-ufrn-de-ciclismo-entram-na-reta-final/'),
 (45800,'Localidade','Cadastro','Macapá/AP/BR · A Chip Macapá liga a prova de 01/08/2026 à cronometragem do cadastro. O comprovante público de inscrição da mesma edição indica Av. FAB em Macapá/AP. Link apenas para a cronometragem para preservar dados pessoais.','https://www.chipmacapa.com.br/resultados?pagina=1'),
 (46453,'Localidade','Cadastro','Santo Antônio/RN/BR · Cartaz da Ingresso84 confirma Capim Açu em Santo Antônio/RN em 16/08/2026.','https://www.ingresso84.com.br/static/uploads/eventos/821/2026-08-16%20144028.jpg'),
 (46827,'Localidade','Cadastro','Campo Mourão/PR/BR · A Secretaria de Esportes confirma a etapa Integrado em 22/08/2026 no Colégio Integrado da Avenida Irmãos Pereira, em Campo Mourão.','https://campomourao.slimsoft.com.br/eventos/4a-etapa-do-circuito-de-corrida-de-rua-campo-mourao-2026-etapa-integrado/'),
 (47078,'Localidade','Cadastro','São Tomás de Aquino/MG/BR · O portal da prova informa 30/08/2026 no Parque de Exposições Elpídio Teófilo em São Tomás de Aquino, MG.','https://activesports.com.br/evento-detalhes/1-ct-run-festival-/158'),
 (47106,'Localidade','Cadastro','São Lourenço/MG/BR · O cartaz da própria edição na XCM confirma São Lourenço, 6 km e 30/08/2026.','https://www.xcmcrono.com.br/img/events/199fc52b6d68c5fab8527301cadc6b73.jpeg'),
 (47124,'Localidade','Cadastro','João Câmara/RN/BR · Cartaz da Ingresso84 indica João Câmara para a edição de 30/08/2026.','https://www.ingresso84.com.br/static/uploads/eventos/767/2026-06-22%20162753.jpg'),
 (47319,'Localidade','Cadastro','Umirim/CE/BR · Cartaz da Champions Run 2026 vinculado à ficha da XCM confirma Umirim/CE.','https://www.xcmcrono.com.br/img/events/53b575806234befe25f8f0dcf8365bb3.png'),
 (47343,'Localidade','Cadastro','Tangará/RN/BR · Calendário de 05/09 menciona Tangará/RN. Condiz com a etapa pedestre da Ingresso84 e a categoria Tangaraense do cartaz.','https://running.life/pt/event/corrida-da-independencia-de-tangara'),
 (47352,'Localidade','Cadastro','Cruz/CE/BR · Cartaz da XCM identifica a equipe de Cruz/CE e apoio da prefeitura. Entre 96 resultados locais, 92 identificam Cruz no campo de cidade. https://www.xcmcrono.com.br/img/events/9705d4dd5116537f35b6fc99b71bed95.png','https://www.xcmcrono.com.br/resultados?id=243'),
 (47353,'Localidade','Cadastro','Santos/SP/BR · A Prefeitura de Santos confirmou a primeira edição em 06/09/2026, com largada na Praça José Bonifácio.','https://www.santos.sp.gov.br/?q=noticia%2F1a-corrida-da-padroeira-une-esporte-e-fe-pelas-ruas-do-centro-historico-de-santos'),
 (47356,'Localidade','Cadastro','Tamboril/CE/BR · O cartaz da XCM confirma Oliveiras, Tamboril, e 06/09 às 17h. Manter a data do cadastro em 07/09 para revisão.','https://www.xcmcrono.com.br/img/events/7b348ca947f36eddfed02e2cfd4f4bd8.png'),
 (47363,'Localidade','Cadastro','Baraúna/RN/BR · A prova municipal de 07/09/2026 está na Ingresso84, evento 828. A cobertura de 08/09 confirma o município de Baraúna no RN e o ciclismo. Revisar modalidade.','https://portalgazetarn.com/prova-da-independencia-movimenta-ciclismo-em-barauna-com-disputas-acirradas-e-presenca-de-atletas-de-mossoro/'),
 (47565,'Localidade','Cadastro','Boa Esperança do Norte/MT/BR · A Prefeitura de Vera confirmou a realização da segunda edição em 13 de setembro, no centro de Boa Esperança do Norte. IBGE 5101837. Município ausente no cadastro local e BI. Manter ambos os identificadores nulos até inclusão da referência.','https://www.vera.mt.gov.br/Imprensa/Noticias/Atletas-de-vera-conquistam-podios-na-2-boa-corrida-em-boa-esperanca-do-norte-3169/'),
 (48573,'Localidade','Cadastro','Belém/PA/BR · 05/12/2026 · Palco Belém confirma a Light Run da Track&Field com a Companhia Belém Academia.','https://palcobelem.com.br/evento/light-run-gui-boratto-belem-2026'),
 (48671,'Localidade','Cadastro','Fortaleza/CE/BR · Capa da XCM traz Corrida do MP. O MPCE confirma a corrida no Cambeba em Fortaleza no dia 26/09.','https://mpce.mp.br/corrida-do-mp-fortalece-vinculos-e-destaca-importancia-do-cuidado-com-a-saude-fisica-e-mental/'),
 (49063,'Localidade','Cadastro','Manaus/AM/BR · 24/10/2026 · O circuito de MentedeCorredor largou no Bosque da Ciência do INPA, na Av. Bem-Te-Vi em Manaus. A sigla VI veio da rua.','https://linhadechegada.app/corridas/i-circuito-sauim-de-coleira-manaus-2026-gdxrda'),
 (49100,'Localidade','Cadastro','São Roque de Minas/MG/BR · 10/10/2026 · Jornal Panorama confirma o Desafio Construindo Saúde em São Roque de Minas, na data da CronoActive.','https://jornalpanoramaminas.com.br/vargem-bonita-e-representada-no-desafio-construindo-saude-em-sao-roque-de-minas/'),
 (49129,'Localidade','Cadastro','Quinze de Novembro/RS/BR · 11/10/2026 · XCM Sports confirma a 1ª Corrida Contra a Pólio do Rotary de Quinze de Novembro.','https://copaxcc.xcmsports.com.br/eventdetails?event=corridacontraapolio'),
 (49526,'Localidade','Cadastro','Araraquara/SP/BR · 28/11/2026 · O calendário e a cobertura fotográfica da prova Track&Field registram esta edição em Araraquara.','https://lhever.com/eventos/araraquara-sp/sunset-araraquara'),
 (49552,'Localidade','Cadastro','Divinópolis/MG/BR · 08/11/2026 · A página da organização identifica Divinópolis e a largada no Parque da Ilha, Rua João Dias Filho.','https://www.tfsports.com.br/tf-experience/experience-321/'),
 (49628,'Localidade','Cadastro','Anápolis/GO/BR · A organização de Anápolis e a cronometragem de 24/10 têm 30 equipes em comum. A galeria da prova confirma a data de outubro. A inscrição tem data anterior. Revisar o revezamento.','https://www.anapolisesportes.com.br/ekiden/'),
 (49647,'Localidade','Cadastro','Videira/SC/BR · 21/10/2026 · Inscrição da 3ª Corrida do Tiro confirma a Rua Coberta em Videira, também identificada na cronometragem.','https://clubedeeventos.com.br/todos-os-resultados/3-corrida-do-tiro'),
 (49654,'Localidade','Cadastro','Luís Correia/PI/BR · 19/10/2026 · Outubro Run Sunset no Coqueiro em Luís Correia. A página da PHB Crono confirma a data e a Barraca Sunset.','https://running.life/pt/event/outubro-run-sunset'),
 (49803,'Localidade','Cadastro','Taubaté/SP/BR · 08/11/2026 · O circuito identifica a 9ª etapa no SIN Ecopark em Taubaté.','https://www.trilhasemontanhas.com.br/etapas/sp-2026-taubate'),
 (49814,'Localidade','Cadastro','Santana do Araguaia/PA/BR · 01/11/2026 · A prova da SportTimer aconteceu em Vila Mandi Pará, distrito de Santana do Araguaia, conforme descrição do registro e calendário.','https://running.life/pt/event/corrida-vilhena-core'),
 (51960,'Localidade','Cadastro','Pimenta Bueno/RO/BR · 22/11/2026 · A página de inscrição da segunda edição confirma a Praça dos Pioneiros em Pimenta Bueno.','https://www.sympla.com.br/evento/lgc/3563505'),
 (51963,'Localidade','Cadastro','Votuporanga/SP/BR · 22/11/2026 · Regulamento do evento do Instituto de Cancerologia de Votuporanga e Equilíbrio Esportes informa o município e a data.','https://prevencaoaocancer.com.br/'),
 (51990,'Localidade','Cadastro','Pelotas/RS/BR · 22/11/2026 · A listagem da cronometragem Sul Brasilis identifica Pelotas/RS no título da etapa SEST SENAT nesta data.','https://resultados.sulbrasilis.com.br/'),
 (52063,'Localidade','Cadastro','Porto Seguro/BA/BR · 05/12/2026 · Inscrição confirma Erê Beach Club em Arraial d’Ajuda, distrito de Porto Seguro segundo a Prefeitura. https://portoseguro.ba.gov.br/noticia/arraial-d-ajuda-e-eleito-destino-mais-acolhedor-do-mundo','https://www.races.com.br/movase2026'),
 (52235,'Localidade','Cadastro','Chapada dos Guimarães/MT/BR · Regulamento localiza a largada no condomínio do Manso em Chapada dos Guimarães (https://site.sorriso.mt.gov.br/dl/61160#page=1). A entrega de kits em Cuiabá não indica a largada. Revisar 21/03 no cadastro e 22/03 no regulamento.','https://www.acronoesportes.com.br/painel/upload/doc/inscricao/doc-53-50d76dbf397787e4f546d4fbb2e6d42a.pdf#page=3'),
 (59150,'Localidade','Cadastro','Cabreúva/SP/BR · 29/11/2026 · A inscrição da Alcateia Crono identifica Cabreúva como sede da quinta etapa.','https://www.alcateiacrono.com.br/novo-cadastro/2026/trail-run/5-etapa-rastro-da-onca'),
 (59153,'Localidade','Cadastro','Lucas do Rio Verde/MT/BR · 29/11/2026 · O calendário da etapa final do circuito municipal confirma o Lago Ernani José Machado em Lucas do Rio Verde.','https://corrida.wtennis.com.br/corrida-da-primavera-4a-etapa-do-circuito-municipal-de-corridas-de-rua-lucas-do-rio-verde/'),
 (59163,'Localidade','Cadastro','Piratuba/SC/BR · 28/11/2026 · A página de resultados da Quedas Adventure identifica a segunda edição em Piratuba/SC.','https://www.quedasadventure.com.br/resultados-eventos/'),
 (59170,'Localidade','Cadastro','Passo Fundo/RS/BR · 28/11/2026 · A Prefeitura de Passo Fundo confirma o Desafio da Gare com largada no Parque da Gare.','https://www.pmpf.rs.gov.br/esportes/corridagare/'),
 (59178,'Localidade','Cadastro','Angra dos Reis/RJ/BR · 29/11/2026 · A agenda de corridas de Angra dos Reis confirma a primeira corrida ACEC nesta data. O registro traz Angra Shopping no Parque das Palmeiras.','https://www.angraclick.com.br/'),
 (59211,'Localidade','Cadastro','Belém/PA/BR · 29/11/2026 · A Corrente Running confirma largada na Travessa Alferes Costa, bairro Marco em Belém.','https://eventos.correnterunning.com.br/evento/corrida-da-fe-2026-2704'),
 (59218,'Localidade','Cadastro','Mogi das Cruzes/SP/BR · 29/11/2026 · A página da organização da 3ª Corrida OAB Mogi das Cruzes confirma a arena no Ginásio Hugo Ramos.','https://aesatsp.com.br/'),
 (59229,'Localidade','Cadastro','Ceará-Mirim/RN/BR · 29/11/2026 · O calendário cita a Ingresso84 e a largada da terceira edição em frente ao santuário de Nossa Senhora da Conceição em Ceará-Mirim.','https://linhadechegada.app/corridas/iii-corrida-da-imaculada-ceara-mirim-2026-pqp24x'),
 (59267,'Localidade','Cadastro','Nova Cruz/RN/BR · 2ª Corrida Farmelhor em 28/11/2026 na Rua Mário Negócio, 21, bairro São Sebastião, Nova Cruz/RN.','https://linhadechegada.app/corridas/2a-corrida-farmelhor-nova-cruz-2026-zpn25t'),
 (59276,'Localidade','Cadastro','Monções/SP/BR · O calendário confirma a 1ª Monções Run na cidade em 29/11/2026.','https://www.largadas.com.br/corrida/1-corrida-de-rua-de-moncoes-sp-moncoes-run-rua-de-moncoes'),
 (59307,'Localidade','Cadastro','Lajes/RN/BR · A 2ª Corrida da Imaculada em 05/12/2026 consta no calendário em Lajes/RN. A Ingresso84 lista o resultado nessa data.','https://www.raceup.org/pt-br/event/corrida-da-imaculada-lajes-2026-12-05-lajes'),
 (59308,'Localidade','Cadastro','Senador Canedo/GO/BR · A corrida beneficente Amigos do Luciano do Esporte está no calendário de Senador Canedo/GO em 05/12/2026.','https://corridasbr.com.br/m/corrida.php?codigo=65933'),
 (59309,'Localidade','Cadastro','Santa Juliana/MG/BR · Calendário do evento da Sport Timer confirma a segunda edição em Santa Juliana/MG em 06/12/2026.','https://corrida.wtennis.com.br/corrida-santa-juliana-2a-edicao/'),
 (59310,'Localidade','Cadastro','São Bernardo do Campo/SP/BR · A Stronger Box Run da Sport Timer consta em São Bernardo do Campo/SP em 06/12/2026.','https://www.corridinhas.com.br/race/stronger-box-run-2026'),
 (59311,'Localidade','Cadastro','Pendências/RN/BR · A plataforma de inscrições confirma Pendências/RN, com s, e 12/12/2026 na segunda edição.','https://www.ingresso84.com.br/evento/847/2-corrida-do-camarao'),
 (59496,'Localidade','Cadastro','Araraquara/SP/BR · A inscrição e o catálogo RaceTag Clutch UF7WCP coincidem em Endurance, data 04/12/2026, Ginásio da Pista e 5.000 m. A inscrição informa Araraquara/SP e modalidade de pista.','https://www.even3.com.br/competicao-de-atletismo-5-000-metros-endurance-sports-brasil-805937/'),
 (59506,'Localidade','Cadastro','Santa Teresa/ES/BR · A edição Santa Teresa da Corrida FAP aparece em 05/12/2026 em Santa Teresa/ES.','https://corrida.wtennis.com.br/1a-corrida-fap-edicao-santa-teresa/'),
 (59536,'Localidade','Cadastro','Campos Gerais/MG/BR · A ficha específica do Trail Run confirma 06/12/2026 no Lago dos Ipês, Campos Gerais/MG. A CronoActive também relaciona as duas modalidades na mesma data.','https://activesports.com.br/evento-detalhes/desafio-da-serra-trail-run-2026/195'),
 (59548,'Localidade','Cadastro','Diadema/SP/BR · Inscrições da prova de aniversário de 67 anos indicam Diadema/SP e a largada de 05/12/2026 na Rua Almirante Barroso.','https://koro.com.br/eventos/corrida-noturna-aniversario-de-diadema-6-g577'),
 (59854,'Localidade','Cadastro','Serra Caiada/RN/BR · A inscrição da JR Assessoria marca 12/12/2026 na Rua Fausto Ribeiro de Andrade em Serra Caiada/RN.','https://www.ingresso84.com.br/evento/866/1-corrida-de-rua-jr'),
 (59856,'Localidade','Cadastro','Breves/PA/BR · O catálogo RaceTag, evento 1FP73EY, confirma a Avenida Rio Branco em Breves/PA em 12/12/2026.','https://correnterunning.com.br/resultados/racetag/data/events.json'),
 (59858,'Localidade','Cadastro','Jaborá/SC/BR · O 2º Desafio 5k Jaborá consta no dia 12/12/2026 em Jaborá/SC.','https://cuponsdecorrida.com/provas/2-desafio-5k-jabora'),
 (59866,'Localidade','Cadastro','União dos Palmares/AL/BR · A Sporting Crono indica a etapa União dos Palmares/AL em 12/12/2026.','https://sportingcrono.com.br/evento/circuito-sesc-de-corridas-uniao-dos-palmares-al/'),
 (59872,'Localidade','Cadastro','Rio Branco/AC/BR · O ge Acre confirma a Corrida Rede Amazônica em Rio Branco no dia 12/12/2026.','https://ge.globo.com/ac/atletismo/noticia/2026/12/03/corrida-rede-amazonica-acre-reune-esporte-e-solidariedade-no-dia-12-de-dezembro-em-rio-branco.ghtml'),
 (59875,'Localidade','Cadastro','Rio de Janeiro/RJ/BR · A 2ª etapa Girassol de Aço consta em 12/12/2026 no Rio de Janeiro/RJ.','https://corrida.wtennis.com.br/magiq-run-rio-2a-etapa-girassol-de-aco-rio-de-janeiro/'),
 (59882,'Localidade','Cadastro','Cubatão/SP/BR · Desafio de 19 km da Marina Andrade em 13/12, em Cubatão. Rever modalidade de remo.','https://www.cbnsantos.com.br/noticias/esporte/desafio-19k-marina-andrade.html'),
 (59884,'Localidade','Cadastro','Ponta Grossa/PR/BR · A primeira corrida do aniversário da Santa Casa de Ponta Grossa, em 13/12, celebra os 114 anos do hospital.','https://dpontanews.com.br/ponta-grossa/evento-celebra-os-114-anos-do-hospital-e-marca-o-pre-lancamento-da-campanha-up-uniao-premiada/'),
 (59891,'Localidade','Cadastro','Anchieta/ES/BR · Segunda edição do desafio em Anchieta em 13/12. Confere com a FL Eventos.','https://linhadechegada.app/corridas/2a-corrida-desafio-de-anchieta-2026-ef7e95'),
 (59894,'Localidade','Cadastro','Marituba/PA/BR · A Corrente Running registra a segunda edição na Reserva Jardins, em Marituba, em 13/12.','https://eventos.correnterunning.com.br/evento/cross-rustico-desafio-das-equipes-2-edicao-5278'),
 (59901,'Localidade','Cadastro','Passo Fundo/RS/BR · Quinta edição em 13/12, com largada em Passo Fundo, na avenida Álvaro de Miranda.','https://ongamor.xcmsports.com.br/eventdetails?event=ongamor'),
 (59905,'Localidade','Cadastro','Imbituba/SC/BR · Fotos da 8ª edição do Desafio Pedra a Pedra em Imbituba em 13/12/2026.','https://kdrd.focoradical.com.br/'),
 (59916,'Localidade','Cadastro','São Luís/MA/BR · Prova da ACM na Litorânea em São Luís em 13/12. Arquivo de resultados SLZ e ACM.','https://jornalpequeno.com.br/2026/12/07/corrida-do-empreendedor-movimenta-a-litoranea-neste-domingo-13/'),
 (59917,'Localidade','Cadastro','Parnaíba/PI/BR · Corrida do Marinheiro no dia 13/12 na Capitania dos Portos em Parnaíba.','https://circuitoatleta.com.br/eventos/corrida-do-marinheiro'),
 (59918,'Localidade','Cadastro','Nilópolis/RJ/BR · O regulamento no item 1.1 indica Parque do Gericinó, em Nilópolis, dia 13/12.','https://abbasport.com.br/regulamento.pdf#page=1'),
 (59919,'Localidade','Cadastro','Angra dos Reis/RJ/BR · A Prefeitura de Angra dos Reis promoveu a corrida no centro em 13/12, com 3 e 5 km.','https://abihrj.com.br/noticias/angra-dos-reis-faz-a-1a-corrida-do-social-gratuita-e-inclusiva-em-13-de-dezembro'),
 (59924,'Localidade','Cadastro','Américo Brasiliense/SP/BR · A Clutch informa a largada de 13/12 em frente à Distribuidora Bahia do Corte em Américo Brasiliense, na av. Nestor Fernandes.','https://www.sportflow.com.br/event/corrida-solidaria'),
 (59927,'Localidade','Cadastro','Cristalina/GO/BR · Primeira Corrida Pace Amigo, Cristalina, em 13/12.','https://running.life/pt/event/corrida-paceamigo'),
 (59928,'Localidade','Cadastro','Senador Canedo/GO/BR · Segunda edição Natal Feliz, 5 e 9 km, em 13/12. Evento em Senador Canedo com SportTimer.','https://www.gotrilha.com.br/corridas/corrida-beneficente-nelson-neto-natal-feliz'),
 (59938,'Localidade','Cadastro','Palmeira dos Índios/AL/BR · A cidade de Palmeira dos Índios está na agenda de 13/12 da Sporting Crono e no calendário do evento.','https://corridabrasil.com/corrida/unopar-run-palmeira-dos-indios-al-2026-12-13'),
 (48934,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/corrida-crist'),
 (49125,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://hpcronometragem.com.br/v1/resultados_.php?a=OTc='),
 (51977,'Localidade','Cadastro','Ji-Paraná/RO/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://ravsports.com.br/public_html/resultados/racetag/#/corrida-internacional-marco-zero-2026'),
 (59337,'Localidade','Cadastro','Mauá/SP/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://sporttimer.com.br/site/eventosel.php?ev=2798'),
 (45726,'Localidade','Cadastro','Palmácia/CE/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://esportecorrida.com.br/v3/login.php?evt=2652'),
 (51933,'Localidade','Cadastro','Porto Alegre/RS/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://resultados.racetag.com.br/trichip/#/corrida-corre-preto-2026'),
 (49082,'Localidade','Cadastro','Divinópolis/MG/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://esportecorrida.com.br/v3/resultado_.php?evt=2831'),
 (48019,'Localidade','Cadastro','Goiânia/GO/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://brlive.info/brlive/g-live.html?f=resultados/bsb/gyn.correlupo.20092026.clax'),
 (48679,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://brlive.info/brlive/g-live.html?f=resultados/bsb/bsb.talkrun.27092026.clax'),
 (48632,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/1-corrida-sai-pobreza'),
 (48635,'Localidade','Cadastro','Goiânia/GO/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://brlive.info/brlive/g-live.html?f=resultados/bsb/gyn.circuitodatransparenciatcego.27092026.clax'),
 (47258,'Localidade','Cadastro','São Miguel/RN/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://correparaiba.com.br/inscricao/Q3N5YVVWQW00R2R4SGFOR0dIRHpoZz09/2-corrida-brisanet'),
 (51049,'Localidade','Cadastro','Tomé-Açu/PA/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.chipbreubranco.com.br/inscricao-select/3613/1-corrida-shopping-run'),
 (46640,'Localidade','Cadastro','Teotônio Vilela/AL/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://oxeeventos.com.br/evento/9632/circuito-sest-senat-teotonio-vilela-al'),
 (44408,'Localidade','Cadastro','Ceará-Mirim/RN/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.ingresso84.com.br/evento/745/meia-maratona-de-ceara-mirim'),
 (49107,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/cmbrun-2026'),
 (49077,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/ambrunning'),
 (51150,'Localidade','Cadastro','Ji-Paraná/RO/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://ravsports.com.br/public_html/resultados/racetag/#/corrida-de-amor'),
 (50353,'Localidade','Cadastro','Sant''Ana do Livramento/RS/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.lgoecronometragem.com/resultados/372'),
 (50751,'Localidade','Cadastro','Sant''Ana do Livramento/RS/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://cronometraeventos.com.br/resultadosDetalhes.php?id=318'),
 (45725,'Localidade','Cadastro','Piúma/ES/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://esportecorrida.com.br/v3/login.php?evt=2656'),
 (48931,'Localidade','Cadastro','Santo Antônio da Patrulha/RS/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://result.racetag.com.br/trichip/#/supera-pink-night-run-2026'),
 (48008,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/aguas-do-cerrado'),
 (59181,'Localidade','Cadastro','Sant''Ana do Livramento/RS/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://cronometraeventos.com.br/resultadosDetalhes.php?id=342'),
 (48021,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://hpcronometragem.com.br/v1/resultados_.php?a=OTQ='),
 (48924,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/btr-bayerische-5h-night-run'),
 (46786,'Localidade','Cadastro','Ji-Paraná/RO/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://ravsports.com.br/public_html/resultados/racetag/#/acacia-run-5k-2026'),
 (47839,'Localidade','Cadastro','Nova Iguaçu/RJ/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://esportecorrida.com.br/v3/evento.php?evt=2770'),
 (45342,'Localidade','Cadastro','Itapejara d''Oeste/PR/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.paguecorridas.com.br/evento/8998/5-corrida-cresol-7-de-setembro'),
 (47996,'Localidade','Cadastro','Palestina de Goiás/GO/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://sporttimer.com.br/site/relatorio_resultado.php?ev=2600'),
 (47841,'Localidade','Cadastro','São Gonçalo/RJ/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://esportecorrida.com.br/v3/evento.php?evt=2768'),
 (48649,'Localidade','Cadastro','Pilões/PB/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://resultados.racetag.com.br/mycrono/#/corrida-da-rany'),
 (49115,'Localidade','Cadastro','Cláudio/MG/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://resultados.cronochip.com.br/corrida/1222'),
 (48930,'Localidade','Cadastro','Ji-Paraná/RO/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://ravsports.com.br/public_html/resultados/racetag/#/sunset-run-rockets-2026'),
 (43871,'Localidade','Cadastro','Herval d''Oeste/SC/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.pfeventos.com.br/evento/2026/trail-run/meia-maratona-chao-batido'),
 (48033,'Localidade','Cadastro','Ribeirão das Neves/MG/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://esportecorrida.com.br/v3/resultado_.php?evt=2795'),
 (42689,'Localidade','Cadastro','Vitória/ES/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://esportecorrida.com.br/v3/evento.php?evt=2363'),
 (44908,'Localidade','Cadastro','Eusébio/CE/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://forchip.com.br/v5/evento.php?evt=2613'),
 (46613,'Localidade','Cadastro','São José dos Campos/SP/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.sympla.com.br/evento/odonto-run/3536833'),
 (46658,'Localidade','Cadastro','São Paulo/SP/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.sympla.com.br/evento/circuito-primavera/3470799'),
 (46660,'Localidade','Cadastro','São Gonçalo/RJ/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.sympla.com.br/evento/corridao-respeitar-amar/3531294'),
 (46663,'Localidade','Cadastro','São Pedro/SP/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.sympla.com.br/evento/guerreiros-na-lama-etapa-haras-nsg/3483856'),
 (46666,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.sympla.com.br/evento/viva-easy-run-20-09/3540460'),
 (47278,'Localidade','Cadastro','Eusébio/CE/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://forchip.com.br/v5/login.php?evt=2737'),
 (48039,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/pulse-run-sunset'),
 (48657,'Localidade','Cadastro','Santana de Parnaíba/SP/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://inscricoes.corridaeaventura.com.br/resultados/1034-inter-aldeia-2026'),
 (48661,'Localidade','Cadastro','Nova Iguaçu/RJ/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://esportecorrida.com.br/v3/resultado_.php?evt=2807'),
 (48668,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/ave-branca-run'),
 (48933,'Localidade','Cadastro','Brasília/DF/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://chipkm.com.br/resultados/racetag/#/3-corrida-rstica-na-roa'),
 (49106,'Localidade','Cadastro','Marília/SP/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.',''),
 (49731,'Localidade','Cadastro','Dias d''Ávila/BA/BR · Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.','https://www.centraldasinscricoes.com.br/inscricao-select/3-edicao-da-corrida-do-major-2026'),
 (38817,'Localidade','Cadastro','Niterói/RJ/BR · Cronometragem e endereço da prova coincidem.','https://esportecorrida.com.br/v1/resultados_.php?a=MjI5MA=='),
 (39772,'Localidade','Cadastro','Foz do Iguaçu/PR/BR · Regulamento cita a GRESFI, na Avenida JK.','https://minhasinscricoes.com.br/GerenciadorV2/pdf/regulamento/RegulamentoPDF_555697CA-D660-419F-958D-2DEFAB3235F1.pdf#page=1'),
 (43015,'Localidade','Cadastro','Araucária/PR/BR · A etapa no Paraná ocorreu no Parque Cachoeira.','https://circuitopetrobras.com.br/todas-as-etapas/?e-page-83c7a30=4'),
 (44217,'Localidade','Cadastro','Peruíbe/SP/BR · A Cronoserv confirma o município e a data.','https://www.cronoserv.com.br/resultados?q=PADROEIRO'),
 (44984,'Localidade','Cadastro','Atibaia/SP/BR · A Cronoserv confirma o município e a data.','https://www.cronoserv.com.br/resultados?q=COOPER+RUN'),
 (52232,'Localidade','Cadastro','Santo Antônio de Leverger/MT/BR · A Crono Esportes aponta a Comunidade de Morrinhos. Localização em https://www.secom.mt.gov.br/documents/d/sinfra/cpe-75-2025-aviso-de-abertura-de-licitacao-doe-25-08-2025#page=1','https://www.acronoesportes.com.br/evento/2026/trail-run/7-desafio-volta-ao-morro-5km-10km-e-21km'),
 (59926,'Localidade','Cadastro','Palmas/TO/BR · Largada na Praia da Graciosa.','https://viaesporte.com/evento/desafio-dos-fortes-3-etapa-circuito-race-tour-2026'),
 (36922,'Localidade','Cadastro','Canoas/RS/BR · Igara é o bairro da largada em Canoas, no Rio Grande do Sul.','https://www.trichip.com.br/resultado-evento/igara-day-run-2026'),
 (49630,'Localidade','Cadastro','LETHEM/XX/GY · A cidade registrada fica na Guiana. Largada e chegada na Coffee & Milk Bakery, em Lethem.','https://running.life/pt/event/coffee-milk-internacional-run'),
 (49769,'Localidade','Cadastro','Parnamirim/RN/BR · O formulário Doity usa TO. A cidade de Parnamirim e o condomínio Ecoville 2 no dia da prova constam em RN nos calendários SaferCorridas e Corrida Brasil.','https://safercorridas.com.br/prova/corrida-de-rua-ecoville-2-2026-11-28'),
 (59909,'Localidade','Cadastro','Cabedelo/PB/BR · Largada em Intermares, Cabedelo. João Pessoa foi a entrega de kits.','https://ge.globo.com/pb/circuito-das-estacoes/noticia/2026/12/12/circuito-das-estacoes-etapa-verao-acontece-neste-domingo-em-intermares-em-cabedelo.ghtml'),
 (49036,'Localidade','Cadastro','Pirenópolis/GO/BR · Calendário da etapa Rainha.','https://www.adventuremag.com.br/calendario/10856/1/Copa-Vale-dos-Pireneus-Trail-Running---Etapa-Rainha-2026'),
 (36467,'Localidade','Cadastro','Martinópolis/SP/BR · A imprensa local confirma a etapa de 26/04. Rever modalidade separadamente (ciclismo).','https://www.fmmetropole.com.br/noticias/esportes/martinopolis-sedia-2-etapa-da-copa-peixe-de-ciclismo-24-04-2026'),
 (50364,'Localidade','Cadastro','Santo Antônio de Jesus/BA/BR · A imprensa local confirma a sede desta edição. O cadastro trazia apenas SAJ.','https://vozdabahia.com.br/voz-da-bahia-abre-inscricoes-para-a-1a-corrida-e-anuncia-primeiro-lote-promocional-com-vagas-limitadas/'),
 (50370,'Localidade','Cadastro','Santo Antônio de Jesus/BA/BR · A imprensa local confirma a sede desta edição. O cadastro trazia apenas SAJ.','https://blogdovalente.com.br/esporte/2026/07/corrida-do-samba-une-esporte-saude-e-musica-com-percursos-de-3-km-e-5-km-em-santo-antonio-de-jesus-faca-ja-sua-inscricao/'),
 (50377,'Localidade','Cadastro','Santo Antônio de Jesus/BA/BR · A imprensa local confirma a sede desta edição. O cadastro trazia apenas SAJ.','https://blogdovalente.com.br/saj/2026/08/secretario-de-esportes-destaca-apoio-a-idsaj-run-e-convida-populacao-para-agenda-esportiva-em-santo-antonio-de-jesus/'),
 (50380,'Localidade','Cadastro','Santo Antônio de Jesus/BA/BR · A imprensa local confirma a sede desta edição. O cadastro trazia apenas SAJ.','https://blogdovalente.com.br/saj/2026/07/medlar-run-segue-com-inscricoes-abertas-para-corrida-de-5-km-e-caminhada-de-3-km-em-santo-antonio-de-jesus/'),
 (50386,'Localidade','Cadastro','Santo Antônio de Jesus/BA/BR · A imprensa local confirma a sede desta edição. O cadastro trazia apenas SAJ.','https://blogdovalente.com.br/saj/2026/05/corrida-dos-30-anos-da-andaia-fm-confirma-del-feliz-carol-souza-e-dj-ferrary-no-after-em-santo-antonio-de-jesus/'),
 (50388,'Localidade','Cadastro','Santo Antônio de Jesus/BA/BR · A imprensa local confirma a sede desta edição. O cadastro trazia apenas SAJ.','https://blogdovalente.com.br/saj/2026/03/2a-corrida-e-caminhada-de-santo-antonio-abre-inscricoes-para-evento-em-maio//'),
 (50411,'Localidade','Cadastro','Santo Antônio de Jesus/BA/BR · A imprensa local confirma a sede desta edição. O cadastro trazia apenas SAJ.','https://blogdovalente.com.br/category/noticia/politica/saj/page/20/'),
 (59151,'Localidade','Cadastro','Sorriso/MT/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://old.agitoesportes.com.br/racetagpro/#/1-corrida-homens-do-fogo-2026'),
 (50128,'Localidade','Cadastro','Umuarama/PR/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://feraesportes.com.br/evento/1-run-umaflex-2026'),
 (50290,'Localidade','Cadastro','Ibicuitinga/CE/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://tempuscrono.com.br/eventos/2a-corrida-de-santa-luzia/'),
 (49897,'Localidade','Cadastro','Rio Verde/GO/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://correagora.com.br/event/v2/IoFUv5tA1dX0twIG9A5n'),
 (49903,'Localidade','Cadastro','Rio Verde/GO/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://correagora.com.br/event/v2/f4s5woXxrrDjh903q9fl'),
 (49907,'Localidade','Cadastro','Rio Verde/GO/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://correagora.com.br/event/v2/4yHvYb3fzHWc4zKEb9ph'),
 (48751,'Localidade','Cadastro','Itapeva/SP/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://link-prod.tfsports.com.br/events/8-corrida-e-caminhada-da-engenharia-02609251739'),
 (48787,'Localidade','Cadastro','Aimorés/MG/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://site.ticketsports.com.br/Inscricao/categoria.aspx?__idEvento=88589&origem=novo-site&lang=en-US'),
 (48836,'Localidade','Cadastro','São Luiz do Paraitinga/SP/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://estounessa.com.br/#/inscricao/corrida-das-mulheres-outubro-rosa-----sao-luiz-do-paraitinga'),
 (59601,'Localidade','Cadastro','São Luiz do Paraitinga/SP/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://estounessa.com.br/#/inscricao/3-etapa-----sao-luiz-do-paraitinga---centro-historico'),
 (48935,'Localidade','Cadastro','Rosana/SP/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.',''),
 (49308,'Localidade','Cadastro','Guarujá/SP/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://site.ticketsports.com.br/Inscricao/categoria.aspx?__idEvento=88127&origem=novo-site&lang=en-US'),
 (49490,'Localidade','Cadastro','Lagoa Santa/MG/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://www.tfsports.com.br/tf-experience/experience-203'),
 (49732,'Localidade','Cadastro','Imbaú/PR/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://app.assessocor.online/evento/corrida-rustica-de-sao-jose---imbaupr/942'),
 (49841,'Localidade','Cadastro','Venda Nova do Imigrante/ES/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://site.ticketsports.com.br/Inscricao/categoria.aspx?__idEvento=88811&origem=novo-site&lang=en-US'),
 (50289,'Localidade','Cadastro','Madalena/CE/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://tempuscrono.com.br/eventos/1a-corrida-fit-run-madalena/'),
 (50375,'Localidade','Cadastro','Ubaíra/BA/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://platoon.com.br/wiclax-player/g-live.html?f=..%2Fresultados%2Fkairos%2FSUPERACAO.clax'),
 (50441,'Localidade','Cadastro','Doutor Camargo/PR/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://esporteconecta.com.br/5-corrida-rustica-novembro-azul'),
 (51600,'Localidade','Cadastro','Campo Novo do Parecis/MT/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://resultados.racetag.com.br/agitoesportes/#/corrida-do-semeador-2026-kids'),
 (51951,'Localidade','Cadastro','Nazaré Paulista/SP/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://www.cronoserv.com.br/evento/3787?tab=result'),
 (52045,'Localidade','Cadastro','Santa Helena de Goiás/GO/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://sporttimer.com.br/site/eventosel.php?ev=2466'),
 (59154,'Localidade','Cadastro','Registro/SP/BR · Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.','https://app.assessocor.online/resultado/261116'),
 (52196,'Localidade','Cadastro','Montevidéu · UY. Conferir a data.','https://eventos.montevideo.gub.uy/actividad/maraton-de-montevideo-2026'),
 (45269,'Localidade','Cadastro','Jaguaribe/CE','https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/87179/943123b1aaca4e99a9cb6a882cb9f6d4639153299079752806.pdf'),
 (42335,'Localidade','Cadastro','Pontal do Araguaia/MT','https://sapl.barradogarcas.mt.leg.br/docadm/5931'),
 (47355,'Localidade','Cadastro','Cabo Frio/RJ','https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/86917/706dffbcbcec469594db3fcf3776f6bb639141195549164525.pdf'),
 (39936,'Localidade','Cadastro','Rio de Janeiro/RJ','https://cdn.ticketsports.com.br/ticketagora/arquivos/evento/85335/e050fe67a7b24f928353e15ada27d6a2639034732942886868.pdf'),
 (42422,'Localidade','Cadastro','Chapecó/SC','https://fcatletismo.org.br/?id=2437&pagina=corrida&tipo=c'),
 (40060,'Faixa etária','Cadastro','581 intervalos explícitos recuperados da categoria. Sem inferência de idade individual.','https://resultadorun.com.br/prova/porto-bracuhy-2026'),
 (50078,'Faixa etária','Cadastro','137 intervalos explícitos recuperados da categoria. Sem inferência de idade individual.','https://resultados.eventosesportes.com.br/#/superacao-running-1-edicao'),
 (50125,'Faixa etária','Cadastro','242 intervalos explícitos recuperados da categoria. Sem inferência de idade individual.','https://resultados.eventosesportes.com.br/#/corrida-do-soldado-2026')
), inativos(id_evento,conclusoes) AS (VALUES
 (34844,0),
 (35593,0),
 (36266,0),
 (36655,0),
 (37774,0),
 (38388,0),
 (38624,457),
 (40782,0),
 (40783,0),
 (40784,0),
 (40785,0),
 (40786,0),
 (42607,0),
 (43818,0),
 (43911,0),
 (45366,0),
 (45369,0),
 (45647,0),
 (45934,0),
 (46091,0),
 (46274,0),
 (46277,0),
 (47501,0),
 (47850,0),
 (48041,1138),
 (48500,0),
 (48518,0),
 (48553,0),
 (48554,0),
 (49075,0),
 (49294,0),
 (49400,0),
 (59428,330),
 (59429,96)
), historico AS (
 SELECT k,celula,registrado,id_evento,
 CASE WHEN reserva<>id_evento THEN reserva WHEN a=id_evento THEN b WHEN b=id_evento THEN a
 WHEN k=703 THEN nullif((x->>'origem')::int,id_evento) END AS relacionado,
 coalesce(x->>'prova',x->>'nome_evento',x->>'nome',nullif(concat_ws(' / ',x->>'prova_a',x->>'prova_b'),'')) AS prova,
 CASE WHEN k=778 THEN 'Maratona individual' WHEN k=777 THEN 'Tempo zerado' WHEN k=769 THEN 'Recoleta de Foz'
 WHEN k=762 THEN 'Percurso e modalidade' WHEN k=751 THEN 'Revisão anterior de tempos' WHEN k IN (750,587) THEN 'Faixa etária'
 WHEN k IN (703,715,727) THEN 'Conferência de 2025' WHEN k=580 THEN 'Localidade e coleta'
 WHEN k=608 THEN 'Inativação' ELSE 'Duplicidade' END AS tema,
 CASE WHEN k=778 THEN 'Estudo · filtro aplicado'
 WHEN k=777 AND x->>'copia'='true' THEN 'Conferência · cópia'
 WHEN k=777 THEN 'Pendente · sem alteração'
 WHEN k=762 AND id_evento=48640 THEN 'Histórico · ver 769'
 WHEN k=751 THEN 'Histórico · revalidar'
 WHEN k IN (769,762,750,608,587,580) THEN 'Cadastro e coleta'
 WHEN k IN (703,715,727) THEN coalesce(x->>'situacao',x->>'estado_revisao','Conferência')
 WHEN k IN (665,689) THEN concat('Revisão · ',x->>'decisao')
 ELSE 'Estudo · contar uma vez' END AS situacao,
 CASE WHEN k=778 THEN concat(x->>'carga_antes',' → ',x->>'carga_depois',' na carga de 17/12. Excluídos ',x->>'carga_excluidos',
 ' resultados de equipes nos 42 a 42,2 km. ',x->>'motivo',' Modalidades na origem · ',x->>'modalidades_excluidas','.')
 WHEN k=777 THEN concat(x->>'zerados',' com líquido zerado. ',x->>'evidencia',' ',x->>'proximo')
 WHEN k=769 THEN concat(x->>'grupo',' · ',x->>'antes',' → ',x->>'total',' classificações na origem após recoleta.')
 WHEN k=762 THEN concat(x->>'grupo',' · ',x->>'observacao')
 WHEN k=751 THEN concat('Revisões na origem antes da regra de preservação · ',x->>'corrigidos','. ',x->>'motivo','. ',x->>'revisao')
 WHEN k=750 THEN concat(x->>'conferem',' registros · ',x->>'categoria',' → ',coalesce(x->>'faixa_esperada','sem faixa válida'),'.')
 WHEN k=587 THEN concat(x->>'corretas',' registros · ',x->>'categoria',' · ',x->>'antes',' → ',x->>'esperada','.')
 WHEN k IN (703,715,727) THEN concat_ws(' ',x->>'criterio',CASE WHEN k<>727 THEN concat('Variação no estudo · ',x->>'acrescimo','.') END)
 WHEN k=580 THEN concat_ws(' · ',x->>'decisao',x->>'cidade',x->>'uf',x->>'localidade',x->>'ressalva')
 WHEN k=608 THEN concat('Ficha ',reserva,' inativada. Preservada ',id_evento,'. ',x->>'fonte')
 ELSE concat_ws(' ',coalesce(x->>'criterio',x->>'motivo',CASE WHEN k=589 THEN 'Resultados em comum e vínculos preservados.' ELSE 'Classificações coincidentes no Paraná.' END),
 CASE WHEN reserva IS NOT NULL THEN concat('Referência ',id_evento,', reserva ',reserva,'.') END,
 CASE WHEN coalesce(x->>'retirar',x->>'iguais','0')::int>0 THEN concat('Fora da contagem nesta etapa · ',coalesce(x->>'retirar',x->>'iguais'),'.') END) END AS detalhe,
 coalesce(x->>'url_resultado',x->>'fonte') AS fonte,
 coalesce(x->>'dia',x->>'data_final',x->>'data') AS data_prova
 FROM base
 UNION ALL
 SELECT k,celula,registrado,id_evento,NULL,x->>'prova','Caminhada','Pendente · sem alteração',
 CASE WHEN id_evento=45042 THEN '5 km · 155 caminhadas entre 400 registros. Uma com tempo zerado. Outras 245 são corrida.'
 ELSE '5 km · 87 caminhadas entre 151 registros. Duas com tempo zerado. Outras 64 são corrida. Fonte extraoficial. Conferir também os 18 km.' END,
 x->>'fonte',x->>'dia' FROM base WHERE k=777 AND id_evento IN (45042,50452)
 UNION ALL
 SELECT NULL,478,DATE '2026-12-16',33084,37644,NULL,'Vínculo da prova','Cadastro e coleta',
 '1.559 resultados de São Paulo de 2025 saíram da ficha de Caém de 2026. Conferência por número, sexo, distância e tempos.',
 'https://cloudngui.z15.web.core.windows.net/#/ranking?idCorrida=CONSCIENCIA','2025-11-20'
 UNION ALL
 SELECT NULL,478,DATE '2026-12-16',id_evento,NULL,NULL,tema,situacao,detalhe,fonte,NULL FROM manuais
 UNION ALL
 SELECT 413,482,DATE '2026-12-16',id_evento,NULL,NULL,'Ficha inativa','Estudo · fora do recorte',
 concat('Já inativa na base de 16/12. Conclusões na ficha · ',conclusoes,'.',CASE WHEN id_evento=48041 THEN ' Cópia já retirada antes deste filtro.' ELSE '' END),NULL,NULL
 FROM inativos
)
SELECT h.id_evento,coalesce(h.prova,e.nome_evento) AS prova,h.tema,h.situacao,h.detalhe,h.relacionado,
 h.registrado,coalesce(h.data_prova,e.data_final::text) AS data_prova,h.celula,h.k AS execucao,h.fonte,
 coalesce(h.id_evento>0 AND h.detalhe<>'' AND coalesce(h.prova,e.nome_evento)<>'' AND
 (SELECT count(*) FROM fontes)=(SELECT count(*) FROM refs),false) AS confere
FROM historico h LEFT JOIN public.tb_evento_corridas e ON e.id_evento=h.id_evento
ORDER BY h.registrado DESC,h.k DESC NULLS LAST,h.tema,h.id_evento,h.relacionado,h.detalhe

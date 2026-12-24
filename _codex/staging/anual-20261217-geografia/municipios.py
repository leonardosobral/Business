from contexto import *
import csv,unicodedata,re
B={x['id_evento']:x for x in read('antes')['fila']}
M={x[0]:x[1:4] for x in read('fatos')['mun'] if x[1:3]==x[4:]}
assert len(B)==2825 and len(M)==5570
pend={59878,59220,46854,49634}
correcoes={}
def entrada(i,municipio,fonte,obs,uf=''):
 assert i in F and i not in correcoes and not B[i]['em_uso']
 if municipio=='VE':
  city,estado,cod,mid,pais='Santa Elena de Uairén','XX',None,None,'VE'
 elif municipio=='MT':
  city,estado,cod,mid,pais='Boa Esperança do Norte','MT',5101837,None,'BR'
 else:
  city,estado,cod=M[municipio];mid=municipio;pais='BR'
  assert (uf or F[i]['uf'])==estado,(i,F[i],M[municipio])
 assert B[i]['cidade']==F[i]['cidade'] and B[i]['estado']==F[i]['uf'] and B[i]['id_localidade'] in (None,mid)
 correcoes[i]=dict(id=i,city=city,uf=estado,pais=pais,mid=mid,cod=cod,fonte=fonte,obs=obs)
def norm(s):return re.sub('[^a-z]','',unicodedata.normalize('NFD',s.lower()))
for i,a in F.items():
 if a['local']:
  assert norm(a['cidade'])==norm(M[a['local']][0])
  entrada(i,a['local'],'tb_cidades + tbbi_dim_localidade','Mesmo ID e UF. Acentuação ou pontuação da cidade.')
def ins(i,mid,slug,obs,uf=''):
 entrada(i,mid,'https://incentivoesporte.com.br/#/evento/'+slug,obs,uf)
ins(36464,3600,'3-edicao---4-copa-peixe-bike-shop','3ª etapa em Salmourão. MTB, revisar modalidade.')
ins(36470,3494,'1-edicao---4-copa-peixe-bike-shop','Balneário Grande Lago em Paraguaçu Paulista. MTB, revisar modalidade.')
ins(36560,3104,'6-cross-duathlon---lokos-do-pedal-2026','São Martinho d’Oeste. Mesmo dia e local da 39279. Revisar número da edição, duplicidade e modalidade duatlo.')
ins(37137,3516,'5-desafio-kids---lokos-do-pedal-2026','Jardim Itália em Penápolis. MTB, revisar modalidade.')
entrada(38352,5486,'https://brasilcorrida.com.br/#/evento/km-s-running','Brazlândia é uma região administrativa do DF. Agregação municipal por Brasília.','DF')
entrada(43488,3327,'https://www.fotop.com.br/eventos/mahalo-move2run-ville-de-provence-06-06-26/e/288112','Move2Run no Ville de Provence. Mesma data da cronometragem Global.','SP')
entrada(37644,1721,'https://cronoschip.com.br/files/uploads/regras/ORoOBPAA1767107952215.pdf#page=1','Várzea da Pedra, Caém. Classificação errada já transferida para São Paulo em 2025. Sem resultados atuais.')
entrada(45853,1556,'https://www.realtiming.com.br/evento-realizado/paradise_etapa6-2026','Etapa 6, 29/11. Conferir modalidade trail.')
entrada(46644,1491,'https://www.trailrunningbrasil.com.br/calendario/10591/1/Trail-Run-Paradise-5-etapa-2026','Etapa 5 em 27/09. Conferir modalidade trail.')
entrada(46698,1533,'https://www.trailrunningbrasil.com.br/calendario/10866/1/Aputrail-2026-Predadores---Etapa-Tubarao','Terceira etapa da Aputrail em 30/08, Tubarão. Conferir modalidade trail.')
entrada(47128,'VE','https://clicksport.fotto.com.br/en/desafio-elite-venezuela-2026/e/420820','Desafio Elite Venezuela de 29/08, Gran Sabana, Bolívar. Preservar cidade. XX é o marcador de evento no exterior. Excluir do Brasil pelo país.')
entrada(47565,'MT','https://www.ibge.gov.br/cidades-e-estados/mt/boa-esperanca-do-norte.html','Novo município do MT. Incluir nas dimensões com código 5101837, sem reaproveitar o ID de Sorriso.')
for i in (48881,49778):entrada(i,912,'https://www.ibge.gov.br/cidades-e-estados/rn/assu.html','Assú/RN. Açu é a grafia utilizada nas duas tabelas do sistema para o mesmo município 2400208.')
entrada(49230,5148,'tb_cidades + tbbi_dim_localidade','Remover o marcador de localização antes da cidade.')
entrada(49383,4929,'https://mevou.com.br/events/rustica-mulheres-em-movimento-xangri-la-1790684620772x413822469338562600','Atlântida pertence a Xangri-lá. Rústica em 17/10.')
entrada(49876,4462,'tb_cidades + tbbi_dim_localidade','Preposição correta em Barão de Cotegipe/RS.')
entrada(50140,3983,'https://feraesportes.com.br/evento/2-corrida-pace-poeira','Água Boa é distrito de Paiçandu. Reserva da 44174 na execução 502. Descontar uma única vez.')
entrada(50369,1758,'tb_cidades + tbbi_dim_localidade','Conceição da Feira/BA, ajustar preposição.')
entrada(50423,3534,'https://www.corridasbr.com.br/SP/mostracorrida.asp?escolha=56380','Largada na Praça Elza Husek Lonchiati, Pirapozinho.')
entrada(50792,4165,'https://vemcorrer.com/evento/download-regulamento?id=887','Parque Linear do Itacolomi, Balneário Piçarras.')
entrada(50861,1129,'https://correparaiba.com.br/uploads/eventos/278/9494329102026092538.pdf','Remover o prefixo Prefeitura Municipal de.')
entrada(50938,5185,'https://sporttimer.com.br/site/eventosel.php?ev=2660','Inscrição confirma Bom Jesus de Goiás.')
entrada(50950,5201,'https://running.life/pt/event/campestre-fire-run','Campestre de Goiás, 07/11. Mesma UF e etapa da ficha. Conferido também na agenda Biib.')
entrada(51087,5486,'https://centraldacorrida.com.br/evento/corridadoidosotaguaparque','Parque Taguaparque em Taguatinga, região administrativa do DF. Agregação municipal por Brasília.')
entrada(51116,3627,'https://www.associacaonewville.com.br/Paginas/Mapa.aspx','Endereço do Residencial New Ville, bairro Suru. Município do condomínio, portaria de largada não verificada.')
entrada(51177,3627,'https://alphaville6.org.br/contato/','Endereço do Residencial 6 e edição anterior Raveli em Santana de Parnaíba. Sem confirmação da portaria.')
entrada(51179,1906,'https://www.desafiolatitude12.com.br/','Praia do Forte, Sapiranga. Revisar modalidade trail.')
for i in (51239,49544):entrada(i,2834,'https://www.ibge.gov.br/cidades-e-estados/mg/sao-tome-das-letras.html','São Tomé das Letras, código 3165206. Remover H da grafia de cadastro.')
entrada(51241,2092,'https://www.portaldascorridas.com.br/event-details/cavacos-run','Campo Society de Cavacos. Endereço de inscrição em Alterosa.')
entrada(51952,5010,'tb_cidades + tbbi_dim_localidade','Retirar MS no final do nome e padronizar acento.')
entrada(59312,5183,'https://sporttimer.com.br/site/eventosel.php?ev=2732','Inscrição confirma Bela Vista de Goiás em 13/12.')
entrada(59557,2564,'https://sporttimer.com.br/site/eventosel.php?ev=2778','Clube Campestre do Buriti, Monte Alegre de Minas.')
entrada(36479,4929,F[36479]['insc'],'Sprint Nocaute em 10/01 na Praia de Atlântida em Xangri-lá.')
entrada(37869,1407,'https://soucorredor.com.br/evento/6590/cristao_run/','Praça Duque de Caxias, Olinda. Coordenadas preexistentes divergentes, revisar o mapa separadamente.')
entrada(48897,4387,F[48897]['site'],'Retirar pontuação inicial. Cidade e UF no próprio título.')
entrada(48920,3261,F[48920]['site'],'Jardim Brasil, Engenheiro Coelho. Nome completo no endereço da inscrição.')
for i in (49109,49121,49644):entrada(i,3558,'tb_cidades + tbbi_dim_localidade','Presidente Bernardes em SP. Correção de grafia e cidade da edição de 2025, evento 33586. Conferir as datas.')
entrada(49243,3188,F[49243]['insc'],'A inscrição, endereço e coordenadas confirmam Cachoeira Paulista/SP. Mesma data da 44462. Revisar duplicidade.','SP')
entrada(49367,2530,'https://mariana.portaldacidade.com/noticias/cultura/mariana-tem-fim-de-semana-com-eventos-gratuitos-de-cultura-esporte-e-lazer-5140','Distrito de Padre Viegas em Mariana.')
entrada(49877,5505,F[49877]['site'],'Lindolfo Collor/RS. Cadastro com uma letra L faltando.')
entrada(50278,3012,F[50278]['insc'],'Papucaia pertence a Cachoeiras de Macacu, RJ. Conferir modalidade revezamento.')
entrada(51606,3223,'https://streetracebrasil.com.br/1-corrida-rustica-do-circuito-ummes-chavantes-a-canitar','Largada na prefeitura de Chavantes. Chegada em Canitar.')
entrada(59304,4164,F[59304]['site'],'Retirar endereço anexado à cidade, Estádio Municipal Domingos da Silva.')
entrada(59907,3725,'https://www.gotrilha.com.br/resultados/cioste-run-vargem-grande-paulista','CIA Oeste de 13/12 em Vargem Grande Paulista, ficha da Cronoserv 3809.')
assert set(F)==pend|set(correcoes) and not pend & set(correcoes)
assert all(B[k]['rev']==next(r['rev'] for r in read('fatos')['eventos'] if r['id']==k) for k in correcoes)
for k,t in B.items():
 if k in F:continue
 assert t['municipio']==t['dim'] and t['uf_bi']==t['uf_ibge']==t['estado'] and t['municipio'].upper()==t['cidade'].upper() and t['cod_cidade']==None and t['ibge'] and t['id_localidade'] and not t['em_uso']
assert all(i['cod_cidade']==None for i in B.values())
if __name__=='__main__':
 print(len(correcoes),len(B)-len(F))

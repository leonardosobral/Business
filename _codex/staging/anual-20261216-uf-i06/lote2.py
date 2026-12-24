from lote import *
a2={i['id']:i for i in ler('possiveis')['items']}
prev={x['dados']['id_evento']:x['dados'] for x in ler('conferir')['lista'] if x['k'] in ('g03','g07','g01')}
geo2={i[0]:i[1:] for i in ler('segundo')['geo']}
dest={}
def incluir(k,city,desc,url=None,uf=None,pais='BR'):
 r=a2[k]; x=prev[k]
 rev,coord,status,lease,empty,fields,active=geo2[k]
 assert active and rev==r['rev'] and not r['cod'] and k not in dest
 if any(y[3] not in [None,'insufficient_data'] or y[4] for y in ler('segundo')['geo'] if y[0]==k) or coord or status not in [None,'insufficient_data'] or lease or not (empty or fields):
  return
 uf=uf or r['estado']
 if pais=='BR':
  cc=[c for c in ler('cadastros')['cidades'] if c[0:2]==[city,uf] and c[4:]==c[0:2]]
  assert len(cc)==1,(k,city,uf)
  ib,loc=cc[0][2:4]
  assert not r['idloc'] or r['idloc']==loc
 else:
  assert k==49630 and city==r['local'] and uf=='XX' and pais=='GY'
  ib=loc=None
 dest[k]=dict(id=k,dia=r['data'],nome=r['titulo'],cidade=city,uf=uf,pais=pais,n=x['conclusoes'],ibge=ib,local=loc,evidencia=desc,url=url or r['insc'] or r['res'] or r['site'])
for k,x in prev.items():
 if x.get('sugestao'):
  assert a2[k]['estado']==x['uf'] and (not x['localidade'] or x['localidade']==x['id_candidato'])
  incluir(k,x['sugestao'],'Grafia normalizada única na UF, verificada entre o cadastro de municípios e a dimensão de localidades do BI.')
incluir(37644,'Caém','Largada na comunidade Várzea da Pedra, em Caém.','https://cronoschip.com.br/files/uploads/regras/ORoOBPAA1767107952215.pdf#page=1')
incluir(38817,'Niterói','Cronometragem e endereço da prova coincidem.','https://esportecorrida.com.br/v1/resultados_.php?a=MjI5MA==')
incluir(39772,'Foz do Iguaçu','Regulamento cita a GRESFI, na Avenida JK.','https://minhasinscricoes.com.br/GerenciadorV2/pdf/regulamento/RegulamentoPDF_555697CA-D660-419F-958D-2DEFAB3235F1.pdf#page=1')
incluir(43015,'Araucária','A etapa no Paraná ocorreu no Parque Cachoeira.','https://circuitopetrobras.com.br/todas-as-etapas/?e-page-83c7a30=4')
incluir(44217,'Peruíbe','A Cronoserv confirma o município e a data.','https://www.cronoserv.com.br/resultados?q=PADROEIRO')
incluir(44984,'Atibaia','A Cronoserv confirma o município e a data.','https://www.cronoserv.com.br/resultados?q=COOPER+RUN')
incluir(52232,'Santo Antônio de Leverger','A Crono Esportes aponta a Comunidade de Morrinhos. Localização em https://www.secom.mt.gov.br/documents/d/sinfra/cpe-75-2025-aviso-de-abertura-de-licitacao-doe-25-08-2025#page=1','https://www.acronoesportes.com.br/evento/2026/trail-run/7-desafio-volta-ao-morro-5km-10km-e-21km')
incluir(59926,'Palmas','Largada na Praia da Graciosa.','https://viaesporte.com/evento/desafio-dos-fortes-3-etapa-circuito-race-tour-2026')
incluir(36922,'Canoas','Igara é o bairro da largada em Canoas, no Rio Grande do Sul.','https://www.trichip.com.br/resultado-evento/igara-day-run-2026','RS')
incluir(49630,'LETHEM','A cidade registrada fica na Guiana. Largada e chegada na Coffee & Milk Bakery, em Lethem.','https://running.life/pt/event/coffee-milk-internacional-run','XX','GY')
incluir(49769,'Parnamirim','O formulário Doity usa TO. A cidade de Parnamirim e o condomínio Ecoville 2 no dia da prova constam em RN nos calendários SaferCorridas e Corrida Brasil.','https://safercorridas.com.br/prova/corrida-de-rua-ecoville-2-2026-11-28','RN')
incluir(59909,'Cabedelo','Largada em Intermares, Cabedelo. João Pessoa foi a entrega de kits.','https://ge.globo.com/pb/circuito-das-estacoes/noticia/2026/12/12/circuito-das-estacoes-etapa-verao-acontece-neste-domingo-em-intermares-em-cabedelo.ghtml')
incluir(49036,'Pirenópolis','Calendário da etapa Rainha.','https://www.adventuremag.com.br/calendario/10856/1/Copa-Vale-dos-Pireneus-Trail-Running---Etapa-Rainha-2026')
incluir(36467,'Martinópolis','A imprensa local confirma a etapa de 26/04. Rever modalidade separadamente (ciclismo).','https://www.fmmetropole.com.br/noticias/esportes/martinopolis-sedia-2-etapa-da-copa-peixe-de-ciclismo-24-04-2026')
for k,url in {"50364":"https://vozdabahia.com.br/voz-da-bahia-abre-inscricoes-para-a-1a-corrida-e-anuncia-primeiro-lote-promocional-com-vagas-limitadas/","50370":"https://blogdovalente.com.br/esporte/2026/07/corrida-do-samba-une-esporte-saude-e-musica-com-percursos-de-3-km-e-5-km-em-santo-antonio-de-jesus-faca-ja-sua-inscricao/","50377":"https://blogdovalente.com.br/saj/2026/08/secretario-de-esportes-destaca-apoio-a-idsaj-run-e-convida-populacao-para-agenda-esportiva-em-santo-antonio-de-jesus/","50380":"https://blogdovalente.com.br/saj/2026/07/medlar-run-segue-com-inscricoes-abertas-para-corrida-de-5-km-e-caminhada-de-3-km-em-santo-antonio-de-jesus/","50386":"https://blogdovalente.com.br/saj/2026/05/corrida-dos-30-anos-da-andaia-fm-confirma-del-feliz-carol-souza-e-dj-ferrary-no-after-em-santo-antonio-de-jesus/","50388":"https://blogdovalente.com.br/saj/2026/03/2a-corrida-e-caminhada-de-santo-antonio-abre-inscricoes-para-evento-em-maio//","50411":"https://blogdovalente.com.br/category/noticia/politica/saj/page/20/"}.items():
 assert url
 incluir(int(k),'Santo Antônio de Jesus','A imprensa local confirma a sede desta edição. O cadastro trazia apenas SAJ.',url)
for k,city in {59151:'Sorriso',50128:'Umuarama',50290:'Ibicuitinga',49897:'Rio Verde',49903:'Rio Verde',49907:'Rio Verde',48751:'Itapeva',48787:'Aimorés',48836:'São Luiz do Paraitinga',59601:'São Luiz do Paraitinga',48935:'Rosana',49308:'Guarujá',49490:'Lagoa Santa',49732:'Imbaú',49841:'Venda Nova do Imigrante',50289:'Madalena',50375:'Ubaíra',50441:'Doutor Camargo',51600:'Campo Novo do Parecis',51951:'Nazaré Paulista',52045:'Santa Helena de Goiás',59154:'Registro'}.items():
 incluir(k,city,'Nome da prova ou endereço do cadastro identifica o município na UF. Conferência com o município oficial e o BI.')
def montar():
 rows=[]
 for k,e in sorted(dest.items()):
  r=a2[k]
  rows.append('('+','.join(map(lit,[k,r['rev'],e['dia'],r['titulo'],r['local'],r['estado'],r['idloc'],e['cidade'],e['uf'],e['pais'],e['ibge'],e['local'],e['n']]))+')')
 base=(W1/'lote.sql').read_text()
 sql=base[:base.index('VALUES')+6]+'\n '+',\n '.join(rows)+base[base.index('\n ) AS dados'):]
 sql=sql.replace('uf_ant,destino','uf_ant,loc_ant,destino').replace('r.id=396','r.id=443').replace("w->>'codigo'='g02'","w->>'codigo' IN ('g03','g07','g01')").replace('anteriores AS (SELECT','anteriores AS (SELECT DISTINCT').replace('e.id_localidade IS NULL AND e.cod_cidade','e.id_localidade IS NOT DISTINCT FROM d.loc_ant::int AND (e.id_localidade IS NULL OR e.id_localidade=d.local_novo::int) AND e.cod_cidade').replace('e.id_evento=49552 AND ','')
 sql=sql[:sql.index('OR (e.id_evento=47565')]+"""OR (e.id_evento=49630 AND d.pais='GY' AND d.uf='XX' AND d.destino=e.cidade AND e.cidade='LETHEM' AND e.estado='RR' AND d.ibge IS NULL AND d.local_novo IS NULL AND EXISTS(SELECT 1 FROM public.tb_paises_iso3166 WHERE cod_alpha2='GY')))
 AND EXISTS (SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)
 )"""
 assert not (W1/'antes2.json').exists()
 (W1/'lote2.sql').write_text(sql)
 salvar('fontes2',list(dest.values()))
 print(len(dest),sum(e['n'] for e in dest.values()),Counter((e['n']>0,e['pais']) for e in dest.values()))
def testar():
 sql=(W1/'lote2.sql').read_text()
 res=get('previa2',sql+""" SELECT jsonb_build_object('n',count(*),'ids',jsonb_agg(id_evento ORDER BY id_evento),'soma',sum(conclusoes),'sha',encode(sha256(convert_to(string_agg(to_jsonb(l)::text,'|' ORDER BY id_evento),'UTF8')),'hex'))::text AS payload FROM lote l""")
 print(res['n'],res['soma'],set(dest)-set(res['ids']),res['sha'])
 assert set(dest)==set(res['ids']) and res['n']==len(dest) and res['soma']==sum(x['n'] for x in dest.values())
 salvar('antes2',res)
if __name__=='__main__':
 if 'montar' in sys.argv:montar()
 if 'testar' in sys.argv:testar()

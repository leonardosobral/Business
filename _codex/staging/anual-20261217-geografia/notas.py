from quadro import *
from io import StringIO
docs=root/'_codex/docs'
reg=Q/'registro.md'
intro='## Registro de decisões e fontes\n\n'
assert old['s'].startswith(intro) and len(old['s'])>40000
assert read('validado')['divergencias']==[] and read('quadro-run')['n']==4
assert read('painel-live')['blocked']==6
assert read('atual-geografia')['total']==dict(g01=3,g02=3,g03=0,g04=4,g05=0,g06=4,g07=1)
assert read('quadro-run')['id']=='571'
links={
59878:'https://brlive.info/brlive/g-live.html?f=resultados/bsb/bsb.mrunners.12122026.clax',
59220:'https://brlive.info/brlive/g-live.html?f=resultados/slz/slz.sosmovase.29112026.clax',
46854:'https://www.resultadoingresso84.com.br/g-live.html?f=eventos/2026/ESTUDANTE.clax',
49634:F[49634]['res']}
def ficha(i):return 'https://business.roadrunners.run/eventos/?id_evento='+str(i)
def link(i):return '['+str(i)+']('+ficha(i)+')'
obs={
59878:('MRUNNER','83 tempos em 87 registros','Manter e conferir as categorias solo e trio antes de importar. O diretório bsb não confirma Brasília.'),
59220:('Corrida SOS Mova-se','128 tempos em 130 registros','Manter. Há 5 km e caminhada no arquivo. Conferir a modalidade e o local. A sigla slz não comprova São Luís.'),
46854:('2ª Corrida do Estudante','165 marcações','Manter. Há 66 registros com valores de 16h ou 17h que parecem horários do dia. Validar largadas por bateria e categorias escolares. Canguaretama/RN é uma hipótese.'),
49634:('Outubro Rosa Movimento que Cuida','141 registros sem tempo','Aguardar confirmação. O arquivo é da véspera da prova e a origem informa GOIANIA/PE. Verificar a classificação final ou eventual cancelamento antes de alterar o cadastro.')}
body="""### 17/12/2026 · Decisão sobre as quatro provas sem vínculo municipal

**Todas permanecem ativas.** Nenhuma tem link de inscrição cadastrado, site, regulamento ou inscrição adicional. Todas estão marcadas como resultado completo, inclusive as três sem linhas importadas. Nenhuma tem conclusões válidas no portal. A ausência de classificação no portal, sozinha, não justifica inativar uma prova.

| Ficha | Prova e data | Inscrição | Portal | Cronometragem | Encaminhamento |
|---|---|---|---|---|---|
"""
for i,(name,res,info) in obs.items():
 a=F[i]
 body+='| '+link(i)+' | '+name+' · '+a['data'][8:]+'/'+a['data'][5:7]+' | Sem link | '+('141 sem tempo' if i==49634 else 'Sem coleta')+' | ['+res+']('+links[i]+') | '+info+' |\n'
body+="""
**Como acompanhar.** A célula 548, execução 571, monta o quadro a partir do cadastro ativo e dos resultados atuais. As contagens externas acima são da conferência manual de 17/12. O arquivo da [TR Crono](https://resultados.racetag.com.br/trcrono/data/1HQ5H7E/event.json) tinha a lista atualizada em 23/10 às 20h43 de Brasília. O status 4 dos 141 registros significa “Sem registro de tempo total”. A [primeira edição da Corrida do Estudante](https://www.focoradical.com.br/evento/20250811-1a-corrida-do-estudante-canguaretama-16561) é uma pista para a cidade. Confirmar a largada de 2026. Não somar as marcações externas ao total do estudo sem validar as modalidades e homologar os resultados.

### 17/12/2026 · Correções no cadastro e nas dimensões municipais

- **Geografia na origem, execução 563.** Das 12.511 fichas ativas brasileiras até 17/12, 12.507 têm vínculo municipal e código IBGE. As três sem cidade são também as três sem UF. A quarta tem uma combinação inválida de cidade e UF. As regras se sobrepõem.
- **Provas com conclusões.** A regra g03 passou de 26 provas com 7.629 conclusões para zero. A regra g05 segue zerada. A fila da célula 518 e o diagnóstico da execução 540 documentam o cenário anterior. A execução 540 usava a base física e já descontava as 300 cópias da prova 50140 no Paraná. Manter a deduplicação da execução 502.
- **2.821 fichas atualizadas.** Em 2.748, apenas o código IBGE foi preenchido, com cidade, UF e ID coincidentes nas duas referências. Outras 72 receberam ajustes nacionais e uma teve o país corrigido. Conferência independente das 2.825 fichas, inclusive as quatro preservadas, sem divergências. As duas reversões foram testadas em transação antes da gravação.
- **Duas correções de escopo.** [Boa Esperança do Norte/MT](https://www.ibge.gov.br/cidades-e-estados/mt/boa-esperanca-do-norte.html) foi cadastrada nas duas referências, com código 5101837 e ID 5572. A prova 47565 tem 236 conclusões. O [Desafio Elite, 47128](https://clicksport.fotto.com.br/en/desafio-elite-venezuela-2026/e/420820) ocorreu em Santa Elena de Uairén, Venezuela. Foi corrigido de BR/AC para VE/XX. Suas 220 conclusões sairão do recorte brasileiro na próxima carga.
- **Conferências adicionais.** Para as fichas 51116 e 51177 foi usado o município dos residenciais [New Ville](https://www.associacaonewville.com.br/Paginas/Mapa.aspx) e [Alphaville 6](https://alphaville6.org.br/contato/), Santana de Parnaíba/SP. A portaria de largada segue sem confirmação. No DF, as regiões administrativas foram associadas a Brasília. Revisar a modalidade das fichas 36464, 36470, 37137 e 36560. Conferir possíveis duplicidades 36560/39279 e 49243/44462 e o mapa da 37869. Nenhum evento foi inativado.
- **Fechamento.** As oito consultas obrigatórias estão congeladas nas execuções 562 a 569. A de organizadores é opcional, de uso interno para análise de mercado, e tem botão próprio (execução 570). Nenhum indicador de organizador entra no estudo. Restam seis regras bloqueantes com ocorrências, duas geográficas, uma de tempo líquido, duas de faixas etárias e uma de percursos de maratona.
- **Leitor anual.** A execução 560 permanece na versão física anterior a estes ajustes. Reconciliar as novas localidades e o país na próxima carga anual. A atualização do diagnóstico não gera nova cópia da tabela fato.

### Histórico anterior à rodada municipal
"""
txt=intro+body+'\n'+old['s'][len(intro):]
assert len(txt)<70000 and reg.read_text().strip() in (old['s'],txt)
def write(path,content):
 if path.exists():assert path.read_bytes()==content
 else:
  with path.open('xb') as f:f.write(content)
def csvfile(k,rows):
 o=StringIO();wr=csv.writer(o,delimiter=';')
 for row in rows:
  wr.writerow([("'"+s if s.lstrip().startswith(('=','-','+','@')) else s) for s in (str(r or '') if r!=0 else '0' for r in row)])
 write(docs/('2026-12-17_'+k+'.csv'),o.getvalue().encode('utf-8-sig'))
rows=[['ID','Prova','Data','Cidade e UF cadastradas','Ativa','Inscrição','Linhas no portal','Conclusões no portal','Cronometragem','Conferência','Ficha Business','Fonte de resultados']]
for i,(name,res,info) in obs.items():
 rows.append([i,F[i]['nome'],F[i]['data'],'GOIANIA/PE' if i==49634 else 'Sem cidade ou UF','Sim','Sem link',read('quadro-run')['metrics'][str(i)],0,res,info,ficha(i),links[i]])
csvfile('quatro_provas_pendentes',rows)
rows=[['ID','Prova','Data','Cidade original','UF original','País original','Cidade corrigida','UF','País','ID localidade','IBGE','Fonte','Critério','Ficha']]
for i,c in sorted(correcoes.items()):
 a=F[i];rows.append([i,a['nome'],a['data'],a['cidade'],a['uf'],a['pais'],c['city'],c['uf'],c['pais'],5572 if i==47565 else c['mid'],c['cod'],c['fonte'],c['obs'],ficha(i)])
csvfile('municipios_fontes',rows)
write(docs/'2026-12-17_geografia.md',('# Geografia do estudo anual · 2026\n\n'+body.split('### Histórico anterior')[0].rstrip()+'\n\n[Quadro das quatro provas](2026-12-17_quatro_provas_pendentes.csv) · [Fontes das 73 correções](2026-12-17_municipios_fontes.csv) · [Caderno](https://business.roadrunners.run/estudo/?caderno=6&secao=70)\n').encode())
if __name__=='__main__':
 out=nb.cell('nota478',478,txt,markdown=True,sec=70)
 assert int(out['v'])==15 and out['md']==nb.md(txt)
 if reg.read_text().strip()==old['s']:reg.write_text(txt+'\n')
 assert reg.read_text().strip()==txt
 print('Versão',out,'registros',len(rows)-1,'caracteres',len(txt))

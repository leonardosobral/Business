from baseline import *
import notebook17 as nb
nb.P=D
nb.read=read17
nb.store=store17
nb.cells=lambda:{int(k):v for k,v in prev['fontes'].items()}
def texto(i):return nb.cells()[i]['s']
resumo="""**Versão em uso pela equipe.** O leitor interno usa a célula 418, revisão 8, execução 560. O corte vai de 01/01 a 16/12 de cada ano. A última prova com conclusões em 2026 é de 13/12. A edição continua em preparação até o fechamento de dezembro e a aprovação editorial.

**Tabela física.** Recibo de estudo.fat_perfil_br_2026_20261217 conferido em 17/12 às 08h22 de Brasília, com status ready_for_review. Das 6.859.404 conclusões da carga, as consultas descontam uma vez as 973 cópias identificadas no Paraná pela execução 502. O total é de 6.858.431. Os 24 meses, as 42 linhas de idades e os 22.325 registros do calendário conferem após padronizar o tipo do código do município. Os 835 indicadores mantiveram os valores, numeradores e denominadores da execução anterior, 536, preservada no histórico."""
retencao="""**[Bases e espaço](https://business.roadrunners.run/estudo/bases/).** A página administrativa consulta o catálogo do PostgreSQL e as referências nas células SQL ativas. Reutilize a carga para ajustar consultas e congelar novas saídas. Gere outra base completa quando for preciso renovar a origem ou o corte. A recomendação é preservar a fonte do leitor, a carga mais recente, a anterior como reserva e as versões com dependências.

**Revisão de espaço em 17/12.** Quatro versões somam 4,50 GB com índices. O histórico de execuções ocupa 61,60 MB. A de 17/12 alimenta a leitura interna e a R2 de 16/12 fica como reserva. A versão de 09/11 tem três views sem data e referência da prévia arquivada. O DBA pode avaliar a primeira de 16/12 (1,21 GB) depois de conferir o script 462 e o uso do calendário na consulta de inativos e duplicidades 482. Antes de excluir é preciso verificar rotinas externas e SQL dinâmico, obter autorização e testar a restauração. Nenhum objeto foi removido."""
links=texto(463).split('\n\n')[1]+' · [Bases e espaço](https://business.roadrunners.run/estudo/bases/)'
head='### 17/12/2026 · Carga física conferida · execução 560'
def res(i):
 a=texto(i)
 b=a.index('**Versão em uso pela equipe.**')
 c=a.index('\n\n',a.index('**Tabela física.**'))
 return a[:b]+resumo+a[c:]
s459=res(459)
ids=[2025,2026,464,465,466,467,479,343,347,354,357,380,351,353,355,359,378,361,362,363,364,405,366,367,368,384,334]
lista='\n'.join(f"- {lib.titles[i]} · célula {report(i)[0]} · execução {report(i)[1]}" for i in ids)
s459=s459[:s459.index('- Calendário 2025 por evento')]+lista+'\n\n'+s459[s459.index('As referências de atividades'):]
s459=s459.replace('## Distribuição',retencao+'\n\n## Distribuição')
m={507:538,508:539,510:542,509:541,511:540,535:559}
nota=re.sub(r'\b('+'|'.join(map(str,m))+r')\b',lambda z:str(m[int(z[0])]),texto(463).split('\n\n',2)[2])
nota=nota.replace('Os calendários 505 e 506 incluem','A carga de 17/12 confere com os calendários de controle 505 e 506, que incluem')
hist='\n\n### Histórico anterior à execução 560\n\n'
registro=head+'\n\n'+links+'\n\n'+resumo+'\n\n'+retencao+'\n\nNo controle de qualidade, as nove consultas estavam congeladas e dez regras ainda bloqueavam a publicação. O rascunho permanece interno.\n\n'+nota
intro='## Registro de decisões e fontes\n\n'
assert texto(478).startswith(intro)
docs={417:res(417).replace(' · [Manutenção]', ' · [Bases e espaço](https://business.roadrunners.run/estudo/bases/) · [Manutenção]'),459:s459,463:texto(463).split('\n\n')[0]+'\n\n'+links+'\n\n'+resumo+'\n\n'+nota,478:intro+registro+hist+texto(478)[len(intro):]}
def main():
 origin=Q/'registro.md'
 doc=root/'_codex/docs/2026-12-17_manutencao_anual.md'
 currentDoc=doc.read_text()
 assert currentDoc.startswith('# Manutenção do estudo anual · 17/12/2026\n\n')
 assert origin.read_text().strip() in (texto(478),docs[478])
 def valid(v):
  assert not v['executando'] and v['leitor']==560 and v['produtos']==prev['produtos']
  for i in ids+[418]:
   c,r=report(i)
   x=v['fontes'][str(c)]
   assert x['ok'] and x['run']==r and digest17(x['s'].strip())==new(i)['hash'],i
 v=current();valid(v)
 assert all(v['fontes'][str(i)]['s'] in [texto(i),s] for i,s in docs.items())
 for i,s in docs.items():
  if v['fontes'][str(i)]['s']==s:continue
  out=nb.cell('nota'+str(i),i,s,markdown=True,sec=nb.cells()[i]['n'])
  assert out['v']==nb.cells()[i]['v']+1 and out['md']==nb.md(s)
 live=current();valid(live)
 assert all(live['fontes'][str(i)]['s']==txt for i,txt in docs.items())
 assert all(live['fontes'][k]==v['fontes'][k] for k in v['fontes'] if int(k) not in docs)
 if origin.read_text().strip()==texto(478):origin.write_text(docs[478]+'\n')
 if head not in currentDoc:
  assert doc.read_text()==currentDoc
  first,tail=currentDoc.split('\n\n',1)
  doc.write_text(first+'\n\n'+registro+'\n\n[Revisar idades](2026-12-17_idades_anual.csv) · [Localidades e tempos](2026-12-17_localidades_tempos_anual.csv)'+hist+tail)
 assert origin.read_text().strip()==live['fontes']['478']['s']
 print('Notas conferidas',list(docs),'leitor',live['leitor'])
if __name__=='__main__':main()

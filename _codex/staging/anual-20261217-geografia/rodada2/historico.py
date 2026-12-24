from verificar import *
import notebook17 as nb
nb.P=W;nb.store=keep;nb.read=get;nb.cells=lambda:{r[0]:dict(id=r[0],n=r[3],v=r[1],md=r[2]) for r in get('cad')['atual']}
def registrar():
 s=(W/'historico.sql').read_text().strip()
 t=nb.cell('historico-celula',478,s,novo=True)
 out=nb.rodar('historico-run',t,s,'17/12 · Quatro fichas da manutenção e 240 chegadas válidas','Somente o cadastro ativo brasileiro é elegível. Para o detalhamento por distância consultar os percursos decimais. Municípios inferidos registrados na célula 478.',"""
 if(arrayLen(rows)!=4)throw(message='As fichas foram alteradas.');
 soma=0;mulheres=0;
 for(row in rows){
  if(!listFind('59878,59220,46854,49634',row.id_evento) || row.conferir!=0 || row.variacao_desde_1712!=0 || row.municipio!=(row.id_evento==49634?'Fora do estudo':'Vinculado'))throw(message='Cadastro ou resultados mudaram.');
  soma+=row.elegiveis;mulheres+=row.feminino;
  metrics[toString(row.id_evento)]=row.elegiveis;
 }
 if(soma!=240 || mulheres!=101)throw(message='Rever volumes.');
 """)
 tgt=Q/'municipios-recoleta-1712.sql'
 if tgt.exists():assert tgt.read_text().strip()==s
 else:tgt.write_text(s+'\n')
if __name__=='__main__':registrar()

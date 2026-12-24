from municipios import *
import notebook17 as nb
nb.P=P;nb.store=save;nb.read=read;nb.cells=lambda:{x['id']:x for x in read('estado')['cells']}
old=nb.cells()[478]
assert old['v']==14
if __name__=='__main__':
 s=(P/'quadro.sql').read_text().strip()
 test=cf(cfg({'s':s})+nb.preamble+'''new estudo.includes.SqlReadGuard().validate(cfg.s);
 cfquery(name="qt",datasource="runner_dba",timeout=25){writeOutput(preserveSingleQuotes(cfg.s));}
 report={"n":qt.recordcount,"ids":[]};for(j in qt)arrayAppend(report.ids,j.id_evento);''')
 print(test,flush=True)
 assert set(map(int,test['ids']))==pend and test['n']==4
 t=nb.cell('quadro-celula',478,s,novo=True)
 out=nb.rodar('quadro-run',t,s,'Manutenção · Municípios pendentes e coleta · 17/12','Origem ativa no Brasil. Usar os links e as evidências de cronometragem no Registro de decisões e fontes. A ausência de tempo no portal não comprova cancelamento.',"""
 if(arrayLen(rows)!=4)throw(message='Fila mudou.');
 for(row in rows){
  if(!listFind('59878,59220,46854,49634',row.id_evento) || row.conclusoes!=0 || row.com_tempo!=0 || row.linhas_rr!=(row.id_evento==49634?141:0))throw(message="Cadastro ou resultados mudaram.");
  metrics[toString(row.id_evento)]=row.linhas_rr;
 }
 """)
 tgt=Q/'municipios-pendentes.sql'
 if tgt.exists():assert tgt.read_text().strip()==s
 else:tgt.write_text(s+'\n')

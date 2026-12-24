from tbase import *
c=next(x for x in info['cel'] if x['id']==508)
assert c['run']==461 and md(c['s'])==c['md']
def rodar():
 assert not (z/'aux.json').exists()
 body=cfg(dict(s=c['s'],v=c['v'],run=c['run'],n=loadt('atual-idades')['total']['i06']))+"""
 svc=new estudo.includes.StudyNotebook().init();
 q=queryExecute("SELECT c.id FROM estudo.notebook_cells c WHERE c.id=508 AND c.notebook_id=70 AND NOT archived AND (SELECT max(r.id) FROM estudo.notebook_runs r WHERE r.cell_id=c.id)=CAST(:ref AS bigint) AND EXISTS (SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)",{ref=cfg.run},{datasource="runner_dba"});
 if(q.recordCount!=1)throw(message="Rever versão.");
 r=svc.execute(508,cfg.v,cfg.s,139);
 if(r.status!='ok' || r.truncated)throw(message='Falha de execução. '&r.error_message);
 d=deserializeJSON(r.result_json);
 n=0;gr=0;nasc=0;topo=0;fora=0;eventos={};
 for(row in d.rows){
   if(row.corte!='2026-12-16' || row.grupos!=arrayLen(row.itens))throw(message='Rever o corte ou os detalhes.');
   for(t in row.itens){
    eventos[toString(t.id_evento)]=true;
    n+=t.total;gr++;nasc+=t.nascimento_valido;topo+=t.na_ultima_idade;fora+=t.outras_divergencias;
   }
 }
 if(n!=cfg.n)throw(message='A origem mudou entre conferências.');
 frozen=svc.freeze(r.id,'Manutenção 2026 · Conferência das faixas após troca de função','Idades registradas no fechamento de 16/12. O arquivo da função não reprocessa registros históricos. Referência anterior à revisão da coluna idade_range.',139);
 report={"id":r.id,"cell":r.cell_id,"n":n,"grupos":gr,"nasc":nasc,"ultima":topo,"outras":fora,"provas":structCount(eventos),"frozen":frozen.frozen};"""
 out=cf(body);savet('aux',out);print(out)
if __name__=='__main__':rodar()

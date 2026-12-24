from diagnostico import *
from verificar import mud
target=Q/'investigacao-i06.sql'
def publicar():
 v=ler('validado')
 assert not target.exists() and not (W1/'aux.json').exists()
 assert len(mud)==171 and len(ler('fim')['novos'])==171
 assert construir()==(W1/'investigacao-i06.sql').read_text().strip()
 body=cfg(dict(s=construir(),md=age['md'],v=age['v'],ref=ler('depoisUF2-idades')['id'],items=v['n']))+"""
 svc=new estudo.includes.StudyNotebook().init();
 opts={datasource="runner_dba"};
 transaction {
  old=queryExecute("SELECT c.id FROM estudo.notebook_cells c JOIN estudo.notebooks n ON n.notebook_id=c.notebook_id WHERE c.id=473 AND c.notebook_id=70 AND n.caderno_id=6 AND NOT c.archived AND NOT n.archived AND md5(c.content)=:md AND c.version=CAST(:v AS int) AND (SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=c.id)=CAST(:last AS bigint) AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND NOT EXISTS (SELECT FROM estudo.notebook_cells a WHERE a.notebook_id=70 AND a.content LIKE '-- Complemento · i06 ·%' AND NOT a.archived) FOR UPDATE OF c,n",{md=cfg.md,v=cfg.v,last=cfg.ref},opts);
  if(old.recordcount!=1)throw(message='Verificar versão ou complemento existente.');
  novo=svc.createCell(70,'code','sql',cfg.s,139);
  if(compare(novo.content,cfg.s)!=0)throw(message='Validar SQL armazenado.');
  report={"id":novo.id,"version":novo.version};
 }"""
 out=cf(body)
 salvar('aux',out)
 print(out,flush=True)
 target.write_text(construir()+'\n')
def rodar():
 d=ler('aux');assert not (W1/'frozen.json').exists()
 assert target.read_text().strip()==construir()
 body=cfg(dict(s=construir(),id=d['id'],v=d['version'],lotes=ler('validado')['n']))+"""
 svc=new estudo.includes.StudyNotebook().init();
 r=svc.execute(cfg.id,cfg.v,cfg.s,139);
 if(r.status!='ok' || r.truncated || r.row_count!=cfg.lotes)throw(message='Divergência no diagnóstico. '&r.error_message);
 d=deserializeJSON(r.result_json);
 n=0;gr=0;nasc=0;topo=0;fora=0;eventos={};topoev={};
 for(row in d.rows){
   if(row.corte!='2026-12-16' || row.grupos!=arrayLen(row.itens))throw(message='Rever o corte ou os detalhes.');
   for(t in row.itens){
    k=toString(t.id_evento); eventos[k]=true;
    n+=t.total;gr++;nasc+=t.nascimento_valido;topo+=t.na_ultima_idade;fora+=t.outras_divergencias;
    if(t.na_ultima_idade>0)topoev[k]=true;
   }
 }
 if(n!=187280 || gr!=8365 || nasc!=57046 || topo!=8539 || fora!=94 || structCount(eventos)!=2161 || structCount(topoev)!=397)throw(message='Conferir contagens após a revisão geográfica.');
 frozen=svc.freeze(r.id,'Manutenção 2026 · i06 · Limite superior por prova e categoria','Corte de 16/12. Antes da conciliação de cópias. Conferência da célula 473, execução 454. Comparar com o regulamento por distância antes de ajustar a origem. Não altera idades ou classificações.',139);
 report={"id":r.id,"cell":r.cell_id,"n":n,"grupos":gr,"nasc":nasc,"ultima":topo,"outras":fora,"provas":structCount(eventos),"provas_ultima":structCount(topoev),"frozen":frozen.frozen};"""
 out=cf(body);salvar('frozen',out);print(out)
if __name__=='__main__':
 if 'publicar' in sys.argv:publicar()
 if 'rodar' in sys.argv:rodar()

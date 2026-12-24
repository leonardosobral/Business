from tbase import *
from install import manifest
from comum import query
def recheck(key):
 orig=next(x for x in loadt('info')['cel'] if x['key']=='mnt-2026-'+key)
 cell,ref=orig['id'],int(orig['run'])
 before=dict(cell=cell,id=ref)
 item=manifest[key]
 f=z/('atual-'+key+'.json')
 if f.exists():print(key,'já executado',flush=True);return
 c=orig['s'].strip()
 assert hashlib.md5(c.encode()).hexdigest()==orig['md']
 data=cfg(dict(cell=before['cell'],ref=before['id'],vers=orig["v"],rules=item['rules'],txt=c,title='Manutenção 2026 · '+item['title']+' · Faixas e vínculo de São Paulo'))
 body=data+'''
 opts={datasource="runner_dba"};
 svc=new estudo.includes.StudyNotebook().init();
 saved=queryExecute("SELECT content,version FROM estudo.notebook_cells c WHERE c.id=CAST(:id AS bigint) AND c.notebook_id=70 AND NOT archived AND (SELECT max(r.id) FROM estudo.notebook_runs r WHERE r.cell_id=c.id)=CAST(:ref AS bigint) AND EXISTS (SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)",{id=cfg.cell,ref=cfg.ref},opts);
 if(saved.recordCount != 1 || saved.version[1]!=cfg.vers || compare(trim(saved.content[1]),cfg.txt)!=0)throw(message="Versão ou execução divergente, revisar.");
 r=svc.execute(cfg.cell,saved.version[1],saved.content[1],139);
 if(r.status!='ok' || r.truncated || r.row_count<1)throw(message='Rodada incompleta. '&r.error_message);
 d=deserializeJSON(r.result_json);
 results={};metrics={};sums={};impact={};
 for(rec in d.rows){
   k=rec.codigo;
   if(rec.corte!='2026-12-16' || !structKeyExists(cfg.rules,k) || rec.nivel!=cfg.rules[k])throw(message='Conferir regra ou corte.');
   if(rec.lote==1){
     results[k]=rec.total;sums[k]=0;
     if(!isNull(rec.impacto))impact[k]=rec.impacto;
     if(!isNull(rec.atendidos))metrics[k]=[rec.atendidos,rec.universo];
   }
   if(rec.unidade=='provas')sums[k]+=arrayLen(rec.itens);
   else for(line in rec.itens)sums[k]+=line.afetados;
 }
 if(structCount(cfg.rules)!=structCount(results))throw(message='Regras incompletas');
 for(k in results)if(results[k]!=sums[k])throw(message='Detalhes incompletos');
 for(k in metrics)if(metrics[k][1]>metrics[k][2] || (k!='o03' && metrics[k][1]+results[k]!=metrics[k][2]))throw(message='Verificar cobertura.');
 if(structKeyExists(results,'g05') && results.g05!=0)throw(message="Divergência em geografia.");
 if(structKeyExists(results,'a02') && results.a02!=0)throw(message="Rever ISO.");
 frozen=svc.freeze(r.id,cfg.title,'Conferência interna após manutenção. Histórico preservado. Não altera os dados congelados da edição anual.',139);
 report={"id":r.id,"cell":r.cell_id,"version":saved.version[1],"total":results,"metrics":metrics,"impact":impact,"frozen":frozen.frozen,"ms":r.duration_ms};'''
 out=cf(body);print(key,out,flush=True);f.write_text(json.dumps(out,indent=2))
if __name__=='__main__':
 assert loadt('conferido')==loadt('transferido')['after']
 for key in sys.argv[1:]:recheck(key)

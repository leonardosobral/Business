from verificar import *
state=get('cad')['atual']
new=next(v for v in state if v[0]==548)
src=(Q/'municipios-pendentes.sql').read_text().strip()
assert hashlib.md5(src.encode()).hexdigest()==new[2]
if (W/'quadro-zerado.json').exists():print(get('quadro-zerado'));sys.exit()
cmd=cfg(dict(actor=139,s=src,md=new[2]))+preamble+"""
q=queryExecute("SELECT c.id FROM estudo.notebook_cells c WHERE c.id=548 AND c.notebook_id=70 AND c.version=1 AND md5(c.content)=:h AND NOT c.archived AND (SELECT max(r.id) from estudo.notebook_runs r WHERE r.cell_id=548)=571",{h=cfg.md},opts);
if(q.recordcount!=1)throw(message='Revisão concorrente.');
r=svc.execute(548,1,cfg.s,139);
if(r.status!='ok' || r.truncated||r.row_count!=0)throw(message='Rever a fila. '&r.error_message&' Linhas '&r.row_count);
fr=svc.freeze(r.id,'Municípios sem vínculo · 17/12 · fila zerada','A 49634 foi inativada. A 59220 foi confirmada em Paço do Lumiar. Brasília e Canguaretama foram inferidas e aprovadas para registro. Consultar as ressalvas na célula 478. O quadro original permanece na execução 571.',139);
report={"id":fr.id,"frozen":fr.frozen,"n":fr.row_count};"""
out=cf(cmd);keep('quadro-zerado',out);print(out)

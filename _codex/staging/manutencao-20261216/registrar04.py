from install import *
from comum import query
items=[]
for ident,v,sec,h in [(459,1,69,'30f1e8d03e43ae0d87bf5c99736b20a2'),(463,1,69,'fc5a1707460d5cdfb068e1c9ad1d8e94'),(478,4,70,'718b3f2b0e53d14e8f57c9988d4f8b5c')]:
 data=query('SELECT jsonb_build_object(\'txt\',content,\'v\',version)::text AS payload FROM estudo.notebook_cells WHERE id='+str(ident)+' AND NOT archived')
 s=data['txt']
 assert data['v']==v and hashlib.md5(s.encode()).hexdigest()==h
 if ident==459:
  s=s.replace('Calendário inclui todos os eventos BR pela data final, inclusive inativos e cancelados.', 'O calendário considera somente eventos ativos no Brasil pela data final. O controle também desconta as cópias ainda ativas da execução 393, com o detalhamento mensal na célula 482.').replace('use a versão registrada na seção Fontes BI do DBA.', 'use a revisão r2 da célula 484, na seção Fontes BI do DBA. A 462 registra a primeira carga, que ainda incluía inativos.')
 elif ident==463:
  s=s.replace('Carga concluída pelo DataGrip. O script integral está na célula 462','A carga inicial, hoje histórica, está na célula 462').replace('Conferir as 24 linhas com a execução 360.','A execução 407 aplica o filtro de ativos e o mapa de duplicidades ao calendário original. As 24 linhas conferem com a execução independente 406.').replace('2. Conferir a fato', '2. A execução 408 confere a primeira fato restrita aos ativos e às provas únicas validadas. A lista 410 ainda reflete a geografia original. Após a revisão r2 (célula 484), conferir a nova fato')
  s+='\n\n**Controle provisório de ativos até 16/12.** 9.180 provas e 5.211.364 conclusões em 2025. Em 2026, 12.495 provas e 6.861.936 conclusões. A execução 409 reúne 980 pares. A execução 411 classifica por década 5.818.682 conclusões, usando a origem de idades revista. Os outros capítulos do leitor preservam seus cortes históricos até o recálculo.'
 else:
  assert s==(Q/'registro.md').read_text().strip()
  s=s.replace('### Revisão de 16/12/2026', (W/'nota04.md').read_text()+'### Histórico anterior à regra de ativos · revisão de 16/12/2026',1)
  s+='\n| 16/12/2026 · manutenção assistida | 5 municípios e 49 pares | Fontes públicas e registros de chegada | Ajustar 5 fichas. Contar uma única vez 18 pares, com uma cópia já inativa | 389 a 394 |\n| 16/12/2026 · regra de ativos | 469 a 477, 482 e conferência anual | Cadastro ativo, controle por mês | 34 inativas e 17 outras cópias em 2026 | 395 a 402, 404 a 413 |'
  new=s
 items.append(dict(ident=ident,version=v,sec=sec,h=h,txt=s))
out=cf(cfg(dict(items=items))+'''
svc=new estudo.includes.StudyNotebook().init();
opts={datasource="runner_dba"};
updated={};
transaction{
 for(item in cfg.items){
  old=queryExecute("SELECT id FROM estudo.notebook_cells WHERE id=CAST(:id AS bigint) AND version=CAST(:v AS int) AND notebook_id=CAST(:sec AS bigint) AND md5(content)=:hash AND NOT archived AND cell_type='markdown' AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{id=item.ident,v=item.version,sec=item.sec,hash=item.h},opts);
  if(old.recordCount!=1)throw(message="Verificar texto alterado.");
  rec=svc.saveCell(item.ident,item.version,"markdown","markdown",item.txt,139);
  if(rec.version!=item.version+1 || compare(rec.content,item.txt)!=0)throw(message="Verificar texto");
  updated[toString(item.ident)]=rec.version;
 }
 report={"versions":updated};
}''')
print(out,flush=True)
(Q/'registro.md').write_text(new+'\n')
(W/'registro04.json').write_text(json.dumps(out))

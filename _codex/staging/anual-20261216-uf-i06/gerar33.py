from revisar33 import *
s=(W1/'aplicar2.py').read_text().replace('from lote import *','from revisar33 import *').replace('W=W1','W=out').replace('uf-i06-v2','grafias-33').replace('lote2.sql','lote.sql').replace('antes2.json','antes.json')
s=s[:s.index("assert all(i['cod_cidade']")]+"""assert all(i['cod_cidade'] is None and i['id_localidade']==i['local_novo'] and i['pais']==i['novo_pais']=='BR' and i['estado']==i['nova_uf'] and i['codigo'] and i['cidade']!=i['nova_cidade'] for i in items)
"""+s[s.index('raw=json.dumps'):]
s=s[:s.index(" assert (W/'fontes2")]+""" assert set(meta['ids'])==set(D) and meta['sum']==23258
 assert name=='geo' and meta['n']==bak['n']==33 and meta['sha']=='b160b8265c60343ad6a32c2c1b0ed2b8d17f71482b95b8d0100b686bb385b33b'
"""+s[s.index(' if not sim:'):]
s=s.replace("pilot['n']==94 and pilot['sim']","pilot['n']==33 and pilot['sim'] and pilot['restored']").replace("assign='cidade=p.nova_cidade,estado=p.nova_uf,pais=p.novo_pais,cod_cidade=p.codigo'","assign='cidade=p.nova_cidade,cod_cidade=p.codigo'")
s=s.replace(" AND e.cod_cidade IS NOT DISTINCT FROM p.codigo THEN"," AND e.cod_cidade IS NOT DISTINCT FROM p.codigo AND md5((to_jsonb(e)-ARRAY['cidade','cod_cidade','nome_evento_full_text'])::text)=p.restante THEN")
s=s.replace('body=cfg({',"""reverse="UPDATE public.tb_evento_corridas e SET cidade=c.nome_ant,cod_cidade=NULL FROM (VALUES "+','.join('('+str(i)+','+lit(t['cidade'])+','+str(t['ibge_por_id'])+','+lit(t['sugestao'])+','+str(t['localidade'])+')' for i,t in D.items())+") c(id,nome_ant,cod,atual,local_orig) WHERE e.id_evento=c.id AND e.cidade=c.atual AND e.cod_cidade=c.cod AND e.id_localidade=c.local_orig RETURNING CASE WHEN e.cidade=c.nome_ant AND e.id_localidade=c.local_orig AND e.cod_cidade IS NULL THEN 1 ELSE 0 END AS certo"
 lock="SELECT id FROM public.tb_evento_geocoding WHERE id_evento IN ("+ids+") ORDER BY id FOR UPDATE NOWAIT"
 body=cfg({'reverse':reverse,'lock':lock,""")
s=s.replace('  cfquery(name="mud"', '  queryExecute(cfg.lock,{},opts);\n  cfquery(name="mud"')
s=s.replace("g.status IS DISTINCT FROM 'insufficient_data' OR g.lease_until IS NOT NULL","g.status='running' OR g.lease_until IS NOT NULL")
s=s.replace('if(cfg.sim)transactionRollback();','''if(cfg.sim){
   cfquery(name="inverse",datasource="runner_dba",timeout=30){writeOutput(preserveSingleQuotes(cfg.reverse));}
   if(inverse.recordcount!=cfg.n)throw(message="Rever retorno.");
   for(line in inverse)if(line.certo!=1)throw(message="Rever estado original.");
   report["restored"]=true;
   transactionRollback();
  }''')
s=s.replace('print(remote(code,dict(path=path,hashes=', '''code=code.replace("assign=','.join(k+'=p.original_'+k for k in pairs)","assign='cidade=p.original_cidade,cod_cidade=p.original_cod_cidade'").replace("where='AND '.join(","where='e.xmin::text='+literal(done['rev'])+' AND '+'AND '.join(")
  print(remote(code,dict(path=path,hashes=''')
(W1/'aplicar33.py').write_text(s)

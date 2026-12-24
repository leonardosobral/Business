from verificar import *
e=next(i for i in get('situacao')['eventos'] if i['id']==49634)
assert e['ativo'] and e['v']==e['tmp']==141 and e['u']=='PE' and not e['perc']
def toggle(sim):
 k='inativar-teste' if sim else 'inativado'
 if (W/(k+'.json')).exists():return get(k)
 cmd=cfg(dict(actor=139,rev=e['rev'],hash=e['m'],sim=sim))+preamble+"""
 transaction{
  queryExecute("SET LOCAL lock_timeout='2s'",{},opts);
  queryExecute("SET LOCAL statement_timeout='12s'",{},opts);
  guard=queryExecute("SELECT id_evento FROM public.tb_evento_corridas e WHERE id_evento=49634 AND nome_evento='CORRIDA OUTUBRO ROSA MOVIMENTO QUE CUIDA 2026' AND ativo IS TRUE AND data_final=DATE '2026-10-24' AND e.xmin::text=:rev AND md5((to_jsonb(e)-'ativo')::text)=:h AND NOT EXISTS (SELECT 1 FROM public.tb_evento_geocoding WHERE id_evento=49634 AND (status='running' or lease_until is not null)) FOR UPDATE NOWAIT",{rev=cfg.rev,h=cfg.hash},opts);
  if(guard.recordcount!=1)throw(message='Ficha divergente.');
  chk="SELECT count(*) AS n, count(*) FILTER(WHERE status_final=4 AND concluinte IS FALSE AND coalesce(tempo_total,TIME '00:00:00')=TIME '00:00:00' AND coalesce(tempo_bruto,TIME '00:00:00')=TIME '00:00:00') AS vazios,md5(string_agg(id_resultado::text || ':' || xmin::text,',' ORDER BY id_resultado)) AS versoes FROM public.tb_resultados WHERE id_evento=49634";
  antes=queryExecute(chk,{},opts);
  if(antes.n[1]!=141 || antes.vazios[1]!=141)throw(message='Chegaram resultados.');
  acao=queryExecute("UPDATE public.tb_evento_corridas e SET ativo=FALSE WHERE id_evento=49634 AND ativo IS TRUE RETURNING e.xmin::text AS revisao,md5((to_jsonb(e)-'ativo')::text) AS outras",{},opts);
  if(acao.recordcount!=1||acao.outras[1]!=cfg.hash)throw(message='Mudança inesperada.');
  queryExecute("INSERT INTO public.tb_log(log_item,log_item_id,log_user,site) VALUES ('editar_evento_configuracoes','139,49634',:ip,'RH')",{ip=cgi.remote_addr},opts);
  depois=queryExecute(chk,{},opts);
  if(depois.n[1]!=141||depois.versoes[1]!=antes.versoes[1]||queryExecute("SELECT 1 FROM public.tb_evento_corridas WHERE id_evento=49634 AND ativo IS FALSE",{},opts).recordcount!=1)throw(message='Erro de integridade.');
  report={"n":depois.n[1],"rev":acao.revisao[1],"sim":cfg.sim,"outros":acao.outras[1]};
  if(cfg.sim)transactionRollback();
 }
 """
 out=cf(cmd)
 keep(k,out);print(out,flush=True)
 return out
def check(after):
 t=query("""SELECT jsonb_build_object('ativa',e.ativo,'rev',e.xmin::text,'m',md5((to_jsonb(e)-'ativo')::text),'tmp',(SELECT count(*) FROM tb_resultados_temp WHERE id_evento='49634'),'semtempo',(SELECT count(*) FROM tb_resultados WHERE id_evento=49634 AND status_final=4))::text AS payload FROM tb_evento_corridas e WHERE id_evento=49634""")
 assert t['m']==e['m'] and t['ativa']==(not after) and t['tmp']==t['semtempo']==141
 print(t,flush=True);return t
if __name__=='__main__':
 if not (W/'inativado.json').exists():
  toggle(True);assert check(False)['rev']==e['rev']
 actual=toggle(False);assert check(True)['rev']==actual['rev']
 p=W/'reverter-49634.sql'
 if not p.exists():p.write_text("BEGIN;\nUPDATE public.tb_evento_corridas e SET ativo=true WHERE id_evento=49634 AND NOT ativo AND e.xmin::text='"+actual['rev']+"' AND md5((to_jsonb(e)-'ativo')::text)='"+e['m']+"' RETURNING id_evento,ativo;\nROLLBACK;\n")

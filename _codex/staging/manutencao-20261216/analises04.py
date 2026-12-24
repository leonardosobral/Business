from install import *
D=W.parent/'anual-20261216-equipe'
esc=(W/'escopo04.sql').read_text().strip()
with_esc=esc+'\n'
def prepare():
 mat=(D/'material.sql').read_text().strip()
 sql=with_esc+mat[mat.index('SELECT ano,'):].replace('FROM estudo.edicoes_2025_2026_20261216','FROM escopo')
 (W/'material04.sql').write_text(sql+'\n')
 ctrl=(D/'controle.sql').read_text().strip()
 s=esc[:esc.index('), validas AS')]+"""), cadastro AS MATERIALIZED (
 SELECT id_evento,data_final,extract(year FROM data_final)::int AS ano,extract(month FROM data_final)::int AS mes
 FROM public.tb_evento_corridas
 WHERE ativo IS TRUE AND pais='BR' AND ((data_final >= DATE '2025-01-01' AND data_final < DATE '2025-12-17')
                   OR (data_final >= DATE '2026-01-01' AND data_final < DATE '2026-12-17'))
), calendario AS MATERIALIZED (
 SELECT e.* FROM cadastro e WHERE (SELECT count(*)=18 AND sum(retirar)=14144 FROM reservas)
 AND NOT EXISTS (SELECT 1 FROM reservas d WHERE d.id_evento=e.id_evento AND e.ano=2026)
"""+ctrl[ctrl.index('), por_evento AS'):]
 s=s.replace(esc.split('WITH reservas')[0],'-- Carga anual · Apuração mensal independente na origem. Somente provas ativas.\n-- Reservas de 2026 descontadas após o filtro de atividade. Coleta exige ao menos uma linha.\n')
 (W/'controle04.sql').write_text(s+'\n')
 for key in ('auditoria','pendencias'):
  sql=(D/(key+'.sql')).read_text().strip()
  sql=sql.replace('estudo.edicoes_2025_2026_20261216','escopo').replace('FROM estudo.fat_perfil_br_2026_20261216','FROM fato')
  sql=sql.replace('WITH ',esc+""", fato AS (
 SELECT f.* FROM estudo.fat_perfil_br_2026_20261216 f JOIN escopo e USING(id_evento)
 WHERE e.ano=2026 AND e.na_janela
), """,1)
  (W/(key+'04.sql')).write_text(sql+'\n')
 age=(B/'_codex/sql/2026-12-16_anual_idades.sql').read_text().strip()
 age=age.replace('WITH bruto AS (',esc+', bruto AS (').replace(' f LEFT JOIN public.tb_resultados r USING(id_resultado)',' f JOIN escopo e ON e.id_evento=f.id_evento AND e.ano=2026 AND e.na_janela LEFT JOIN public.tb_resultados r ON r.id_resultado=f.id_resultado')
 (W/'idades04.sql').write_text(age+'\n')
def preview(key):
 file=W/('resumo04-'+key+'.json')
 if file.exists():return
 sql=(W/(key+'04.sql')).read_text().strip()
 res=cf(cfg(dict(sql=sql,summary=key=='pendencias'))+'''
 safe=new estudo.includes.SqlReadGuard().validate(cfg.sql);
 opts={datasource="runner_dba",timeout=45};
 transaction isolation="repeatable_read" {
  queryExecute("SET TRANSACTION READ ONLY",{},opts);
  queryExecute("SET LOCAL ROLE estudo_reader",{},opts);
  queryExecute("SET LOCAL search_path=pg_catalog,public",{},opts);
  queryExecute("SET LOCAL statement_timeout='42s'",{},opts);
  check=queryExecute("SELECT pg_try_advisory_xact_lock(9282026,12) AS ok",{},opts);
  if(!check.ok[1])throw(message="Aguardar recurso.");
  t=getTickCount();
  query="WITH teste AS MATERIALIZED (" & safe & chr(10) & ") SELECT "&(cfg.summary?"count(*)":"jsonb_agg(to_jsonb(teste))::text")&" AS doc FROM teste";
  cfquery(name="q",datasource="runner_dba",timeout=45){writeOutput(preserveSingleQuotes(query));}
  report={"rows":cfg.summary?q.doc[1]:deserializeJSON(q.doc[1]),"ms":getTickCount()-t};
 }''')
 file.write_text(json.dumps(res,ensure_ascii=False,indent=2))
 print(key,res['ms'],str(res['rows'])[:200],flush=True)
if __name__=='__main__':
 for k in sys.argv[1:]:
  if k=='gerar':prepare()
  else:preview(k)

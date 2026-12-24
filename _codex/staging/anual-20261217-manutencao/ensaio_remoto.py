from gerar import *
s=emitir()
def conferir():
 pre=s[s.index('PERFORM 1 FROM (VALUES'):s.index(' FOR SHARE OF c,r;')].replace('PERFORM 1','SELECT count(*)')
 tr=s[s.index('WITH v AS (-- Complemento'):s.index(" ) THEN RAISE EXCEPTION 'A triagem mudou")]
 comp=s.split('CREATE TEMP TABLE _bqc_decisoes_r2 ON COMMIT DROP AS\n')[1].split('\n;\nCREATE TEMP TABLE _bqc_reservas_r2')[0]
 sql="""SELECT jsonb_build_object('revisoes',("""+pre+"""),'triagem',(select count(*) from ("""+tr+""")zz),'conferidas',(
  WITH novas AS MATERIALIZED ("""+comp+"""), prev AS (SELECT (x->>'evento_a')::int a,(x->>'evento_b')::int b,x FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x WHERE r.id=495)
  SELECT jsonb_build_array(count(*),count(*) filter(where to_jsonb(n) IS DISTINCT FROM p.x),sum(retirar),sum(retirar)filter(where e.ativo)) from novas n FULL JOIN prev p ON n.evento_a=p.a AND n.evento_b=p.b LEFT JOIN public.tb_evento_corridas e ON n.reserva=e.id_evento),
 'caem',(select count(*) from public.tb_resultados where id_resultado BETWEEN 32568528 AND 32570086 AND id_evento=33084 AND homologado AND concluinte AND status_final=0),
 'r2',(select count(*) from estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id WHERE r.id=442 AND r.frozen AND r.sql_text=trim(c.content) AND c.version=r.cell_version),
 'controle',(select count(*) from estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id WHERE r.id IN (485,486,487,488,489,490,491,493,494) AND r.frozen AND r.sql_text=trim(c.content) AND c.version=r.cell_version))::text AS payload"""
 r=query(sql);print(r,flush=True)
 assert r==dict(revisoes=5,triagem=0,conferidas=[51,0,14899,13761],caem=1559,r2=1,controle=9)
 store('guardas',r)
if __name__=='__main__':conferir()

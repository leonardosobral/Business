"""Verificação somente leitura, após o COMMIT da célula 515 no DataGrip."""
from gerar import *
from common import remote
def conferir():
 v=query("""SELECT jsonb_build_object('recibo',to_regclass('estudo.fat_perfil_br_2026_20261217_audit')::text,
 'anterior',to_regclass('estudo.fat_perfil_br_2026_20261216_r2_audit')::text,
 'modelo',(select md5(content) from estudo.notebook_cells where id=515 AND version=1 AND NOT archived),
 'consultas',(select jsonb_agg(jsonb_build_array(r.id,c.id,r.row_count,md5(r.result::text)) ORDER BY r.id) FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 WHERE r.id IN(492,495,496,497,498,499,500,501,502) AND r.frozen AND NOT r.truncated AND r.status='ok' AND NOT c.archived AND r.cell_version=c.version AND r.sql_text=trim(c.content)))::text AS payload""")
 assert v['anterior'] and v['modelo']==md(OUT.read_text()) and OUT.read_text()==emitir()
 for a,k in zip(v['consultas'],['triagem','dec-run','idade-run','mes-run','prev-run','duplicidade-tempos-run','detalhar-i05-run','detalhar-g03-run','revisar-pr-run'],strict=True):
  b=read(k)
  assert [int(b['id']),int(b['cell']),b['n'],b['md']]==a
 print('Consultas conferidas',len(v['consultas']),'Recibo',v['recibo'])
 if not v['recibo']:return
 s="""WITH m AS ("""+checar_mes()+"""
 ), ref AS (SELECT jsonb_array_elements(result->'rows') AS j FROM estudo.notebook_runs WHERE id=497),
 dif AS ((SELECT to_jsonb(m) FROM m EXCEPT ALL SELECT j FROM ref) UNION ALL (SELECT j FROM ref EXCEPT ALL SELECT to_jsonb(m) FROM m)),
 recibo AS (SELECT * FROM estudo.fat_perfil_br_2026_20261217_audit)
 SELECT jsonb_build_object('linhas',(SELECT count(*) FROM recibo),'diferencas',(SELECT count(*) FROM dif),
 'lote',(select jsonb_build_array(count(*),count(distinct id_resultado),count(*) filter(where id_evento=33084 and homologado and status_final=0 and concluinte)) from estudo.vw_resultados_comparativo_2025_2026_20261217 where id_resultado between 32568528 and 32570086),
 'revisao',(select jsonb_build_array(status,cutoff,quality->'eligible',quality->'manutencao'->'sem_idade',quality->'manutencao'->'faixas_complementadas',quality->'duplicidades'->'desconto_liquido',jsonb_array_length(monthly_rows)) from recibo))::text AS payload"""
 r=query(s);print(r)
 assert r=={'linhas':1,'diferencas':0,'lote':[1559]*3,'revisao':['ready_for_review','2026-12-16',6859404,2108,221,13761,12]}
 if not (P/'recibo.json').exists():store('recibo',r)
if __name__=='__main__':
 conferir()
 print(remote("print(json.dumps({'temporarios':len(list((ROOT/'_codex').glob('error-triage-op-*')))}))",{}))

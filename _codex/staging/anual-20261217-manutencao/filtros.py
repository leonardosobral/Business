"""Leituras do anual após o recibo de 17/12. Preserva o snapshot e as versões do DBA."""
from poscarga import *
from aplicacao import mensalpr,idadespr
import re
orig={i:(R/f'{i}.sql').read_text().strip() for i in [464,465,466,467,479]}
def filtro():
 return f"""WITH adicionais_pr AS MATERIALIZED (
 SELECT (x->>'manter')::int AS principal, (x->>'reserva')::int AS reserva,
        (x->>'iguais')::int AS n, (x->>'femininas')::int AS mulheres
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=3
 AND x->>'confere'='true' AND x->>'cenario_conclusoes'='6858431'
), valida_pr AS (
 SELECT count(*)=3 AND count(DISTINCT p.principal)=3 AND count(DISTINCT p.reserva)=3
   AND sum(p.n)=973 AND sum(p.mulheres)=547
   AND bool_and((p.principal=43452 AND p.reserva=48389 AND p.n=438)
       OR (p.principal=44174 AND p.reserva=50140 AND p.n=300)
       OR (p.principal=38726 AND p.reserva=50138 AND p.n=235)) AS ok
 FROM adicionais_pr p JOIN {cal} a ON a.id_evento=p.principal
 JOIN {cal} b ON b.id_evento=p.reserva
 WHERE a.na_janela AND b.na_janela AND a.ano=2026 AND b.ano=2026 AND a.ativo AND b.ativo
 AND a.data_final=b.data_final AND a.estado='PR' AND b.estado='PR'
 AND a.concluintes=p.n AND b.concluintes=p.n AND a.feminino=p.mulheres AND b.feminino=p.mulheres
 AND EXISTS (SELECT 1 FROM {fact}_audit audit WHERE audit.status='ready_for_review' AND audit.cutoff=DATE '2026-12-16'
      AND audit.quality->'duplicidades'->>'execucao'='495' AND audit.quality->>'eligible'='6859404')
), calendario_pr AS NOT MATERIALIZED (
 SELECT e.* FROM {cal} e WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=e.id_evento)
), fato_pr AS NOT MATERIALIZED (
 SELECT f.* FROM {fact} f WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=f.id_evento)
)
"""
def adaptar(q):
 l=q.replace('estudo.fat_perfil_br_2026_20261216_r2','fato_pr').replace('estudo.edicoes_2025_2026_20261216_r2','calendario_pr')
 assert '_20261216_r2' not in l and q!=l
 pref='-- 17/12 · Conferência após carga 515 e dedução da execução 502. Fechar contra 503 e 504.\n'+filtro()
 if '\nWITH ' in l:return pref+', '+l.replace('\nWITH ','\n',1)
 return pref+l
def preparar():
 v=query("""SELECT jsonb_build_object('base',(SELECT jsonb_agg(jsonb_build_array(id,md5(content))) FROM estudo.notebook_cells WHERE id IN(464,465,466,467,479) AND NOT archived),
 'n',(select count(*) from estudo.notebook_cells c join estudo.notebook_runs r on c.id=r.cell_id where r.id in(502,503,504) and c.id in(519,520,521) AND r.status='ok' AND NOT r.truncated AND r.frozen AND NOT c.archived AND c.version=r.cell_version AND c.content=r.sql_text))::text AS payload""")
 assert dict(v['base'])=={i:md(txt) for i,txt in orig.items()} and v['n']==3
 q={i:adaptar(orig[i]) for i in [464,465,467,479]}
 assert md(mensalpr())==read('mes-pr-cel')['md'] and md(idadespr())==read('idade-pr-cel')['md']
 print(cf(cfg({'sql':list(q.values())})+"""
 svc=new estudo.includes.SqlReadGuard();
 for(st in cfg.sql)svc.validate(st);
 report={"consultas":arrayLen(cfg.sql)};
 """))
 for i,x in q.items():write(f'pos-carga-{i}.sql',x)
def verificar():
 conferir()
 if not (P/'recibo.json').exists():
  print('Sem recibo, nenhuma troca de referências.');return
 for i,execucao in [(464,503),(479,504)]:
  r=query("WITH apurado AS ("+adaptar(orig[i])+"""), ref AS (SELECT jsonb_array_elements(result->'rows') AS linha FROM estudo.notebook_runs WHERE id="""+str(execucao)+""" AND frozen AND NOT truncated AND status='ok'),
 dif AS ((SELECT to_jsonb(a) FROM apurado a EXCEPT ALL SELECT linha FROM ref) UNION ALL (SELECT linha FROM ref EXCEPT ALL SELECT to_jsonb(a) FROM apurado a))
 SELECT jsonb_build_object('linhas',(SELECT count(*) FROM apurado),'divergencias',(SELECT count(*) FROM dif))::text AS payload""")
  assert r=={'linhas':24 if i==464 else 42,'divergencias':0},r
  print(i,r)
 if not (P/'pos-conferencia.json').exists():
  j=query("SELECT jsonb_build_object('resumo',to_jsonb(z))::text AS payload FROM ("+adaptar(orig[465])+")z")
  assert j['resumo']['participacoes']==6858431 and j['resumo']['provas']==7952 and j['resumo']['divergencias']==0
  store('pos-conferencia',j);print(j)
if __name__=='__main__':
 preparar();verificar()

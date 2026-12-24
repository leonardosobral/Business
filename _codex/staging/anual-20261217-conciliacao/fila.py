from saldo17 import *
import csv
folder=A.parents[1]/'docs'
def preparar():
 d=query("""WITH lote AS (
 SELECT x->>'id_evento' AS evento, x->>'categoria' AS cat, x->>'sexo' AS sexo,x->>'percurso' AS km,(x->>'afetados')::int AS n,(x->>'sem_nascimento')::int AS sem
 FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') l CROSS JOIN jsonb_array_elements(l->'itens') x
 WHERE r.id=483 AND r.frozen AND NOT r.truncated
 ), eventos AS (
 SELECT DISTINCT z->>0 AS evento FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') l CROSS JOIN jsonb_array_elements(l->'itens') z WHERE r.id=506 AND r.frozen AND (z->>13)::boolean AND (z->>15)::int>0
 ), genericas AS (
 SELECT x->>'id_evento' AS evento FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') l CROSS JOIN jsonb_array_elements(l->'itens') x WHERE r.id=496 AND r.frozen AND l->>'situacao' LIKE 'Idade desconhecida%'
 )
 SELECT jsonb_build_object('removidas',(select jsonb_agg(distinct evento) from lote where evento not in(select evento from eventos)),
 'genericas',(select jsonb_agg(evento) from genericas),
 'tratado',(select sum(sem) from lote join genericas using(evento) where cat in ('M0015','F0015')),
 'fila',(select result->'rows' from estudo.notebook_runs where id=511 AND frozen AND NOT truncated),
 'araraquara',(select coalesce(sum(n),0) from lote where evento='49526' AND km='5'),
 'recibo',to_regclass('estudo.fat_perfil_br_2026_20261217_audit')::text)::text AS payload""")
 save('filas',d)
 return d
def gravar(f,h,rs):
 assert not any(str(t).lstrip().startswith(('=','+','-','@')) for r in rs for t in r)
 if not f.exists():
  with f.open('x',encoding='utf-8-sig',newline='') as stream:csv.writer(stream,delimiter=';').writerows([h]+rs)
 with f.open(encoding='utf-8-sig',newline='') as stream:
  cab,*dados=csv.reader(stream,delimiter=';')
 assert len(dados)==len(rs) and cab==h and all(len(r)==len(h) for r in dados)
 return dados
if __name__=='__main__':
 d=load('filas') if (A/'filas.json').exists() else preparar()
 print({k:v for k,v in d.items() if k!='fila'})
 with (folder/'2026-12-16-ufs-e-faixas/revisao-apos-reprocessamento.csv').open(encoding='utf-8-sig',newline='') as f:h,*rs=csv.reader(f,delimiter=';')
 out=[]
 for r in rs:
  if r[4] in d['removidas']:continue
  hint='Conferir a faixa seguinte na mesma prova, distância e sexo'
  if r[4] in d['genericas'] and r[10] in ['M0015','F0015']:hint='Já tratado no estudo como idade desconhecida. Exigir nova fonte'
  elif r[0]=='Código ambíguo':hint='Conferir código na classificação original'
  elif r[0]=='Outra faixa começa no teto':hint='Conferir idade de transição no regulamento'
  if int(r[1])==0:hint='Nascimento válido tem prioridade. Revisar a categoria na origem'
  out.append([hint]+r)
 out.sort(key=lambda r:(r[0].startswith('Já tratado'),-int(r[2]),-int(r[3])))
 z=gravar(folder/'2026-12-17_idades_anual.csv',['Tratamento no anual']+h,out)
 assert sum(int(r[3]) for r in z)==7667 and sum(int(r[2])for r in z)==6086 and len(set(r[5]for r in z))==555
 print(len(z),sum(int(r[3]) for r in z if r[0].startswith('Já tratado')))
 h=['Pendência','Evento','Prova','Data','Cidade','UF','Código do município','Conclusões','Sem vínculo no BI','Tempo zerado','Ficha no Business']
 t=[[('Revisar município' if r['sem_localidade'] else 'Conferir cronometragem')]+[r[k] if r[k]!=None else '' for k in ['id_evento','nome_evento','data_final','cidade','estado','cod_cidade','concluintes','sem_localidade','tempo_zero']]+['https://business.roadrunners.run/eventos/?id_evento='+str(r['id_evento'])] for r in d['fila']]
 y=gravar(folder/'2026-12-17_localidades_tempos_anual.csv',h,t)
 assert len(y)==40 and sum(int(r[8])for r in y)==7329 and sum(int(r[9]) for r in y)==86

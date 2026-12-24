from saida import csvfile,url
from filer477 import *
def export():
 result=ler477('itens483',"""SELECT jsonb_build_object('rows',r.result->'rows')::text AS payload FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id AND c.version=r.cell_version AND c.content=r.sql_text WHERE r.id=483 AND r.cell_id=509 AND r.frozen AND NOT r.truncated AND r.status='ok'""")
 items=[dict(t,motivo=row['motivo'])for row in result['rows']for t in row['itens']]
 assert len(items)==1016 and len(set(x['id_evento']for x in items))==557
 assert all(sum(v[k]for v in items)==total for k,total in [('afetados',7669),('no_teto',198),('sem_nascimento',6088)])
 items.sort(key=lambda v:(-v['sem_nascimento'],-v['afetados'],v['prova'],str(v['percurso']),str(v['sexo']),v['categoria']))
 headers=['Motivo da revisão','Sem nascimento válido','Conclusões em alerta','Com idade no limite em 31/12','Evento','Prova','UF','Data','Percurso','Sexo','Categoria','Faixa atual no banco','Idade inicial no texto','Idade final no texto','Exemplo de categoria que começa na idade final','Exemplo de categoria seguinte na prova','Ficha no Business']
 cols='motivo sem_nascimento afetados no_teto id_evento prova uf data percurso sexo categoria anterior minimo maximo colide vizinha_na_prova'.split()
 data=[[x[k]for k in cols]+[url(x['id_evento'])]for x in items]
 rows=csvfile('revisao-apos-reprocessamento.csv',headers,data)
 assert [sum(int(x[j])for x in rows)for j in (1,2,3)]==[6088,7669,198]
 print(rows[:3],flush=True)
if __name__=='__main__':export()

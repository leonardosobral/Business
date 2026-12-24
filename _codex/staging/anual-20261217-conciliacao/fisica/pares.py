from base import *
sys.path.insert(0,str(C))
import pareamento as par
def executar():
 q=prefix()+" SELECT jsonb_build_object('dados', jsonb_agg(jsonb_build_array("+','.join(par.FIELDS)+") ORDER BY ano,id_evento)::text)::text AS payload FROM calendario_pr"
 rows=[dict(zip(par.FIELDS,r,strict=True)) for r in json.loads(query(q)['dados'])]
 assert len(rows)==22325
 s,m=par.calculate(rows,par.date(2026,12,16),'calendario_pr')
 for k,v in load('pares').items():
  if k not in ('fonte','metodologia'):assert s[k]==v,k
 s['fonte']=cal
 s['metodologia']='Calendário físico de 17/12. A carga desconta as reservas de 495 e a consulta retira as três cópias de 502 antes de formar os pares. '+s['metodologia']
 sql=par.build_sql(s,m,'calendario_pr').replace('anual-20261216-carga/pareamento.py','anual-20261217-conciliacao/fisica/pares.py')
 sql='-- Anual 2026 · pareamento sobre a carga de 17/12 · calendário após a dedução da 502\n'+prefix()+', '+sql.replace('\nWITH mapa AS (','\nmapa AS (',1)+'\n AND calendario='+par.literal(s['calendario'])+'::jsonb'
 check=query("SELECT jsonb_build_object('resumo',p.payload)::text AS payload FROM ("+sql+") p")
 par.equivalent(s,check['resumo']);apply17(466,sql)
 res=query(f"SELECT jsonb_build_object('resumo',result->'rows'->0->'payload')::text AS payload FROM estudo.notebook_runs WHERE id={new(466)['id']}")
 par.equivalent(s,res['resumo'])
 store17('pares',s);print('Pares',s['coorte_pareada']['pares'],s['coorte_pareada']['delta'])
if __name__=='__main__':executar()

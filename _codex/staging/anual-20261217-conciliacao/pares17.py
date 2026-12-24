from derivar import *
sys.path.insert(0,str(C))
import pareamento as par
def pares():
 raw=query(cal17()+" SELECT jsonb_build_object('dados', jsonb_agg(jsonb_build_array("+','.join(par.FIELDS)+") ORDER BY ano,id_evento)::text)::text AS payload FROM calendario_pr")
 ev=[dict(zip(par.FIELDS,x,strict=True)) for x in json.loads(raw['dados'])]
 assert len(ev)==22325
 s,m=par.calculate(ev,par.date(2026,12,16),'calendario_pr')
 s['fonte']='Notebook · calendários 505 e 506, controles 495 e 502'
 s['metodologia']='Provas ativas. Cópias confirmadas descontadas antes do pareamento. '+s['metodologia']
 print(s['calendario'],s['coorte_pareada'],s['coorte_mesmos_percursos']['pares'],flush=True)
 save('pares',s)
 q=par.build_sql(s,m,'calendario_pr').replace('anual-20261216-carga/pareamento.py','anual-20261217-conciliacao/pares17.py')
 sql='-- Conciliação 17/12 · edições pareadas · execução sobre os calendários 505 e 506\n'+juntar(cal17(),q)+'\n AND calendario='+par.literal(s['calendario'])+'::jsonb'
 checked=query("SELECT jsonb_build_object('resumo',p.payload)::text AS payload FROM (" + sql + ") p")
 par.equivalent(s,checked['resumo'])
 o=launch(466,sql)
 test=query(f"SELECT jsonb_build_object('resumo',result->'rows'->0->'payload')::text AS payload FROM estudo.notebook_runs WHERE id={o['id']}")
 par.equivalent(s,test['resumo'])
 save('pares-verificados',{'id':o['id']})
if __name__=='__main__':pares()

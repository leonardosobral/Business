from notebook import *
from atividades import aggregate,PERIODS
def rows(i):return run(i)['data']
def p(i):return rows(i)[0]['payload']
def check():
 for i,t in zip([3621,3622,3623],PERIODS):
  assert len(set(x.get('type') for x in rows(i)))==len(rows(i))
  assert all((x['inicio'],x['fim_exclusivo'])==t and x['brutos']>=x['com_indicacao_delete'] for x in rows(i))
 assert rows(479)==read(M/'resumo04-idades.json')['rows']
 assert len(rows(380))==3 and all(x['ano']==2026 and x['ano_base']==2025 for x in rows(380))
 assert p(334)['valor']==61146 and p(334)['ano']==2026
 assert [x['concluintes'] for x in p(355)['cobertura'] if x['universo']=='Todas as modalidades']==[5211364,6861936]
 assert p(353)['concluintes']==sum(x['elegiveis'] for x in p(353)['auditoria'])==p(364)['linhas'][1]['participacoes_elegiveis']
 assert p(353)['eventos']==p(364)['linhas'][1]['elegiveis_total'] and len(p(353)['grupos'])==50
 for i in [366,367]:
  assert p(i)['resumo']['calendario']==p(368)['edicoes']['2026']['resumo']['calendario']==p(364)['linhas'][1]['calendario']
  assert sum(x['contagem'] for x in p(i)['faixas'])==p(i)['resumo']['analisadas']
 for year,n in [(2025,5211364),(2026,6861936)]:
  assert [r['dados']['denominador'] for r in rows(359) if r['bloco']=='integridade' and r['dados']['ano']==year]==[n]
  assert len([x for x in rows(361) if x['ano']==year])==11
  assert sum(x['contagem'] for x in p(363)['linhas'] if x['ano']==year and x['categoria']!='Provas mapeadas')==max(x['denominador'] for x in p(363)['linhas'] if x['ano']==year)
  assert sum(x['dados']['total'] for x in rows(378) if x['bloco']=='geografia' and x['dados']['ano']==year and x['dados']['regiao']=='Brasil')==next(x['dados']['participacoes'] for x in rows(378) if x['bloco']=='integridade' and x['dados']['ano']==year)
 assert rows(384)[0]['provas']==next(x['dados']['eventos'] for x in rows(378) if x['bloco']=='integridade' and x['dados']['ano']==2026)
 from collections import defaultdict
 a=defaultdict(list)
 for x in p(351)['recortes']:a[x['indicador'],x['distancia'],x['segmento']].append(x)
 for k,v in a.items():assert sum(r['total'] for r in v)==v[0]['denominador']
if __name__=='__main__':
 check()
 if sys.argv[1]=='sources':
  freeze([351,353,355,359,378,361,363,364,366,367,368,384,479,380,334,3621,3622,3623])
  write(362,aggregate([int(execution(i)) for i in (3621,3622,3623)]))
  launch(362)
  assert sum(x['total'] for x in rows(362))==rows(362)[0]['denominador']
  freeze([362])

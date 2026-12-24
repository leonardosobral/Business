from checar import *
def gerar_check():
 code=(R/'checks.py').read_text().split('def check():',1)[1].split("if __name__==")[0]
 code=code[code.index(' assert len(rows(380))'):]
 code=code.replace('5211364','5212923').replace('6861936','6858431')
 exec('def conferido():\n'+code,globals());conferido()
def iniciais():
 for yr,i,fem in [(2025,354,2757857),(2026,357,3729310)]:
  for sexo,n in [('geral',total[yr]),('F',fem)]:
   rr=[r for r in rows(i) if r['sexo']==sexo and r['bloco']=='geracao']
   assert sum(r['total'] for r in rr)==n and all(r['denominador']==n and r['ano']==yr for r in rr)
 assert p(353)['concluintes']==sum(x['elegiveis'] for x in p(353)['auditoria'])==p(364)['linhas'][1]['participacoes_elegiveis']==79196
 assert p(353)['eventos']==p(364)['linhas'][1]['elegiveis_total'] and len(p(353)['grupos'])==50
 if not (A/'frozen-354.json').exists():freeze([354,357,364])
 for i in (380,405):launch(i,gerar17(i))
 assert int(p(405)['fonte_auditoria'])==ref(364)[1] and int(p(405)['total'])==20
def check_all():
 ids=[343,347,351,353,355,359,378,361,363,366,367,368,384,380,405]
 for i in ids:chk(run(i))
 gerar_check()
 assert p(343)['resultados']==total[2026] and p(347)['resultados']==total[2025]
 for yr,i in [(2025,347),(2026,343)]:
  assert next(r['total'] for r in p(i)['recortes'] if r['indicador']=='sexo' and r['categoria']=='F')==sum(x['femininas'] for x in rows(464) if x['ano']==yr)
 m={int(r['categoria']):r['total'] for r in p(343)['recortes'] if r['indicador']=='mes'}
 assert m=={r['mes']:r['participacoes'] for r in rows(464) if r['ano']==2026}
 assert sum(r['total'] for r in p(343)['recortes'] if r['indicador']=='uf')==total[2026]
 assert sum(r['total'] for r in p(343)['recortes'] if r['indicador']=='distancia_faixas')==sum(r['total'] for r in rows(357) if r['bloco']=='geracao_na_distancia')
 print('Conferências OK',p(405)['total'],p(405)['sem_historico'],flush=True)
 if not (A/'frozen-343.json').exists():freeze(ids)
if __name__=='__main__':
 iniciais();check_all()

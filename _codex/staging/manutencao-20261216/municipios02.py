from confere01 import *
base=(W/'municipios02.sql').read_text()
def lote(name):
 assert name=='geo'
 return base
if __name__=='__main__':
 r=query(base+resumo('lote'));print(r,flush=True)
 assert r['unicos']==r['n']==5 and len(r['sha'])==64
 with (W/'antes03-geo.json').open('x') as f:json.dump(r,f)

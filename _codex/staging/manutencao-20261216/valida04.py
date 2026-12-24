from install import *
p=B/'estudo/anual/carga.cfm'
s=p.read_text()
logic=s[s.index('<cfscript>')+len('<cfscript>'):s.index('</cfscript>')]
def test(script):
 v=cf(script+'''
 if(!cargaControleOK || !cargaAnaliseOK || !listFind("pending,matched",cargaEstado) || cargaTotais[2026].participacoes!=6861936 || cargaTotais[2025].participacoes!=5211364 || cargaMesmas.pares!=980 || cargaTotais[2026].cadastradas!=12495 || cargaTotais[2026].coletadas!=8008)throw(message="Revisar controles publicados.");
 report={"status":cargaEstado,"totais":cargaTotais,"pares":cargaMesmas.pares,"variacao":variacaoCarga(cargaMesmas.concluintes_2025,cargaMesmas.concluintes_2026)};
 ''')
 print(v,flush=True)
 (W/'tela04.json').write_text(json.dumps(v))
if __name__=='__main__':test(logic)

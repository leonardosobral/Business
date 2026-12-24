from notebook import *
file=B/'estudo/anual/carga.cfm'
def update():
 s=file.read_text()
 assert digest(s.encode())==read('release-baseline.json')['business']['estudo/anual/carga.cfm']
 s=s.replace("m.id=407 AND m.cell_id=464 AND m.cell_version=2","m.id=440 AND m.cell_id=464 AND m.cell_version=3").replace("r.cell_version=2 AND c.version=r.cell_version AND NOT c.archived AND r.sql_text=trim(c.content) AND r.frozen","r.cell_version=3 AND c.version=r.cell_version AND NOT c.archived AND r.sql_text=trim(c.content) AND r.frozen")
 s=s.replace('r.id=408 AND','r.id=437 AND').replace('r.id=409 AND','r.id=438 AND').replace('r.id=410 AND','r.id=439 AND').replace('Execução 409.', 'Execução 438.').replace('408 a 410','437 a 439')
 s=s.replace('As correções posteriores ao primeiro congelamento estão no','Acompanhe a revisão dos cadastros no').replace('A lista abaixo é histórica e será renovada após a nova carga.', 'A lista abaixo reflete a carga R2 de 16/12. A falta de vínculo no BI não significa necessariamente que o cadastro esteja sem cidade.')
 s=s.replace('O diagnóstico usa a primeira carga física com o filtro de ativos. As execuções 408 e 410','As execuções 437 e 439 da R2')
 s=s.replace('Carga física · <cfif','Carga física R2 · <cfif').replace('O notebook já considera somente provas ativas. As execuções 406 e 407 conferem mês a mês. A primeira carga física permanece no histórico. A revisão r2 aguarda execução no DataGrip para conferir o novo recibo.', 'O recibo da R2 não foi encontrado. Confira a versão da tabela de auditoria e as permissões de leitura.').replace('O recibo confere com o controle dos dois anos até 16/12 e com os 12 totais mensais de participações de 2026.', 'O calendário da R2 e o controle independente conferem nos 24 meses das duas edições. O recibo confirma os totais até 16/12 e os 12 volumes mensais de 2026.').replace('Os dados mensais vêm da execução 406.', 'Os dados mensais vêm da execução 406, conferida com a 440 sobre a R2.')
 s=s.replace('if(cargaControleOK && (cargaEstado=="matched" || cargaEstado=="pending"))', 'if(cargaControleOK && cargaEstado=="matched")')
 s=s.replace('cargaRecorte.referencia=="2025-12-16"', 'cargaRecorte.fonte=="estudo.edicoes_2025_2026_20261216_r2" && cargaRecorte.referencia=="2025-12-16"')
 assert 'r.cell_version=3' in s and 'r.cell_version=2' in s
 file.write_text(s)
def test():
 s=file.read_text().split('<cfscript>')[1].split('</cfscript>')[0]
 o=cf(s+"""
 if(!cargaControleOK || !cargaAnaliseOK || cargaEstado!='matched' || cargaMesmas.pares!=982 || cargaQualidade.sem_localidade!=70974 || cargaAnalise.row_count[3]!=163)throw(message="Conferir a revisão "&cargaEstado);
 report={"totals":cargaTotais,"paired":cargaMesmas,"status":cargaEstado,"quality":cargaQualidade};""")
 save("control_checked.json",o);print(o)
if __name__=='__main__':
 if sys.argv[1]=='update':update()
 test()

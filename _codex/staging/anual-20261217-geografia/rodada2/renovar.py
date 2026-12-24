from verificar import *
from repetir import fontes,painel
x=fontes();painel.cells=lambda:x;painel.P=W
for key in ['geografia','cadastro','resultados','idades','categorias','percursos','coleta','integridade','organizadores']:
 painel.recheck(key)
out=cf("report=new estudo.includes.StudyMaintenance().summary();")
keep('revisao',out)
print('verificação atual',out['complete'],out['blocked'])

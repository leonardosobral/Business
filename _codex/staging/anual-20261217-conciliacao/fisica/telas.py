from baseline import *
def alterar():
 for n in files[-2:]:
  path=root/n
  assert path.read_bytes()==(D/(path.name+'.antes')).read_bytes()
  s=path.read_text()
  if n.endswith('home.cfm'):
   key='<div class="study-actions"><button type="button" class="btn btn-link btn-sm" id="rename-book">'
   assert s.count(key)==1
   s=s.replace(key,key.replace('<button','<a href="/estudo/bases/" class="btn btn-outline-light btn-sm">Bases e espaço</a><button'))
  else:
   m={507:538,524:464,508:539,525:465,510:542,527:466,511:540,528:467}
   s=re.sub(r'\b('+'|'.join(map(str,m))+r')\b',lambda z:str(m[int(z[0])]),s)
   s=s.replace('AND c.version=1 AND r.cell_version=c.version','AND c.version=CASE WHEN c.id=464 THEN 4 ELSE 1 END AND r.cell_version=c.version').replace('AND r.cell_version=1 AND c.version=r.cell_version','AND r.cell_version=4 AND c.version=r.cell_version')
   s=s.replace('<a class="button" href="/estudo/?caderno=6&amp;secao=69">Abrir controle no notebook →</a>','<div><a class="button" href="/estudo/?caderno=6&amp;secao=69">Abrir notebook →</a> <a class="button" href="/estudo/bases/">Bases e espaço</a></div>')
  assert 'href="/estudo/bases/"' in s
  path.write_text(s)
 path=root/'estudo/bases/index.cfm'
 path.write_text(path.read_text().replace('linhas. Os tamanhos','linhas na tabela de fatos. Os tamanhos').replace('Referências no caderno</h3>','Referências no caderno</h3>\n                            <p>Menções pelo nome exato nas células SQL ativas, inclusive em comentários e scripts.</p>').replace('Dependências externas no PostgreSQL','Dependências e produtos').replace('Nenhuma encontrada no catálogo.', 'Nenhuma encontrada entre as views, funções, chaves estrangeiras e produtos consultados.').replace('O congelamento guarda o resultado da execução no histórico.', 'O congelamento guarda o resultado da execução no histórico. A carga anterior à mais recente fica marcada como reserva para retorno.'))
 path=root/'estudo/bases/roteiro.cfm'
 path.write_text(path.read_text().replace('Dependências externas no catálogo (','Dependências externas e produtos (').replace(' & " linhas.");',' & " linhas na tabela de fatos.");').replace('if (versaoBase.recent) arrayAppend(linhas, "- Versão anterior. Preserve como reserva até validar outra opção de retorno.");','').replace('    \n','\n'))
def testarCarga():
 s=(root/files[-2]).read_text().split('<cfscript>')[1].split('</cfscript>')[0]
 t=cf(s+'report={"estado":cargaEstado,"analise":cargaAnaliseOK,"totais":cargaTotais};')
 print(t)
 assert t['estado']=='matched' and t['analise']
if __name__=='__main__':
 if 'ajustar' in sys.argv:alterar()
 testarCarga()

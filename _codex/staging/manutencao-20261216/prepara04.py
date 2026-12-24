from install import *
import shutil,subprocess,tempfile
folder=W/'antes04'
folder.mkdir(exist_ok=False)
for path in ['build.py','manifest.json','guia.md','registro.md','impacto-duplicidades.sql']+[k+'.sql' for k in manifest]:
 shutil.copyfile(Q/path,folder/path)
s=(Q/'build.py').read_text()
s=s.replace("WHERE e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte","WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte")
s=s.replace("WHERE coalesce(e.data_final,e.data_inicial) BETWEEN j.inicio AND j.corte\n    OR (e.data_final IS NULL AND e.data_inicial IS NULL AND e.ativo IS TRUE)", "WHERE e.ativo IS TRUE AND (coalesce(e.data_final,e.data_inicial) BETWEEN j.inicio AND j.corte\n    OR (e.data_final IS NULL AND e.data_inicial IS NULL))")
s=s.replace("Diagnóstico de 2026, somente leitura.","Diagnóstico de 2026, apenas eventos ativos. Somente leitura.")
assert s.count("WHERE e.ativo IS TRUE")==2
with tempfile.TemporaryDirectory(dir=W) as tmp:
 t=Path(tmp)
 (t/'build.py').write_text(s)
 subprocess.run([sys.executable,'-B',str(t/'build.py')],check=True)
 for k in manifest:
  fp=k+'.sql'
  a=(Q/fp).read_text()
  b=(t/fp).read_text()
  assert b.count('WHERE e.ativo IS TRUE')==1
  assert b.replace("Diagnóstico de 2026, apenas eventos ativos. Somente leitura.","Diagnóstico de 2026, somente leitura.").replace('WHERE e.ativo IS TRUE AND e.pais','WHERE e.pais').replace('WHERE e.ativo IS TRUE AND (coalesce(e.data_final', 'WHERE coalesce(e.data_final').replace('OR (e.data_final IS NULL AND e.data_inicial IS NULL))','OR (e.data_final IS NULL AND e.data_inicial IS NULL AND e.ativo IS TRUE)')==a,k
 assert (Q/'manifest.json').read_bytes()==(t/'manifest.json').read_bytes()
 for p in t.iterdir():shutil.copyfile(p,Q/p.name)
p=Q/'guia.md'
s=p.read_text().replace("A primeira consulta verifica país e datas antes do filtro Brasil. As demais usam BR, inclusive inativos e cancelados.","**As nove verificações exigem evento ativo.** O status falso ou nulo exclui toda a ficha, inclusive os resultados. A primeira consulta verifica país e datas antes do filtro Brasil. As demais usam BR. Uma ficha ativa marcada como cancelada ou adiada com conclusões exige revisão. O painel mede a base ativa na origem, antes de descontar as duplicidades do estudo.")
p.write_text(s)
print('Antes',[(p.name,hashlib.md5(p.read_text().strip().encode()).hexdigest()) for p in folder.iterdir() if p.suffix in ('.sql','.md')])

from baseline import *
result=remote("""
results={}
for path in ('/estudo/bases/','/estudo/bases/index.cfm','/estudo/bases/roteiro.cfm?versao=20261216','/estudo/anual/carga.cfm','/estudo/bases/bases.css?v=20261217-1'):
 p=subprocess.run(['curl','-sS','--max-time','14','-w','RESULT%{http_code}:%{content_type}:%{redirect_url}', 'https://business.roadrunners.run'+path],text=True,capture_output=True,check=True)
 b,st=p.stdout.rsplit('RESULT',1)
 results[path]=[st.split('?')[0],len(b)]
 assert 'estudo.fat_perfil' not in b and 'Baixar roteiro do DBA' not in b and 'Revisão de retenção' not in b
print(json.dumps(results))
""",{})
print(result)
assert [r[0][:3] for r in result.values()]==['302','302','302','401','200']

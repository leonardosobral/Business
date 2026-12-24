from testar import *
live='live' in sys.argv
c=(root/files[0]).read_text()
s=(root/files[3]).read_text()
r=(root/files[2]).read_text()
assert all(a.index('backend_login.cfm')<a.index('require_admin.cfm')<a.index('StudyStorage()') for a in (s,r))
start='' if live else 'function inventory(){'+c.split('inventory() {')[1].split('return deserializeJSON(q.payload[1]);')[0]+'return deserializeJSON(q.payload[1]);}'
panel=s.split('<cfscript>')[1].split('</cfscript>')[0]
if not live:panel=panel.replace('new estudo.includes.StudyStorage().inventory()', 'inventory()')
body='<div class="study-space">'+s.split('<div class="study-space">')[1].split('</div>\n</div>\n</main>')[0]+'</div>'
gen=r.split('<cfscript>')[1].split('if (!isDefined(')[0]
gen+='inventario=storageInfo;outputFiles={};for(versaoBase in inventario.versions){'+r.split('    bloqueada =',1)[0][-0:0]+'bloqueada ='+r.split('    bloqueada =')[1].split('} catch (any')[0]+'outputFiles[versaoBase.key]=charsetEncode(arquivoRoteiro,"utf-8");}'
result=cf(start+panel+gen+'</cfscript><cfsavecontent variable="fragment">'+body+'</cfsavecontent><cfscript>report={"data":storageInfo,"page":fragment,"files":outputFiles};')
testar(result['data'])
assert result['page'].count('Baixar diagnóstico')==3 and result['page'].count('Baixar roteiro')==1
for a in result['data']['versions']:
 x=result['files'][a['key']]
 assert ('PARE —' in x)==a['protect'] and ('Faça backup' in x)==(not a['protect'])
 assert all(str(item['id']) in x for item in a['cells'])
 print(a['key'],len(x))
(D/('tela-live.json' if live else 'tela.json')).write_text(json.dumps(result,ensure_ascii=False))

from baseline import *
def testar(x):
 print({k:v for k,v in x.items() if k!='versions'})
 for a in x['versions']:print(a['key'],a['label'],a['reader'],a['protect'],a['bytes'],len(a['cells']),a['uses'])
 assert [a["key"] for a in x["versions"]]==['20261217','20261216_r2','20261216','20261109']
 assert [a['protect'] for a in x['versions']]==[True,True,False,True]
 assert x['reader_run']==560 and x['versions'][0]['reader']
 assert x['total_bytes']==sum(a['bytes'] for a in x['versions'])
 assert all(a['bytes']==sum(b['bytes'] for b in a['tables']) for a in x['versions'])
if __name__=='__main__':
 c=(root/files[0]).read_text()
 x=cf('function inventory(){'+c.split('inventory() {')[1].split('return deserializeJSON(q.payload[1]);')[0]+'return deserializeJSON(q.payload[1]);} report=inventory();')
 testar(x)
 (D/'test-pre.json').write_text(json.dumps(x,ensure_ascii=False))

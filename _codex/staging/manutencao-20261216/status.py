from ops import *
from comum import query
sql=(W/'status.sql').read_text()
result=query(sql)
print({k:v for k,v in result.items() if k!='checks'})
for row in result['checks']:print(row['cell_id'],row['id'],row['valid'],row['frozen'],row['bloqueios'],len(row['rows']))

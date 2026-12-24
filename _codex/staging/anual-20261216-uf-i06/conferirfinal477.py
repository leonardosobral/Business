from nota477 import *
from mov477 import common
from saida import outdir
import csv
def audit():
 receipts=remote(common+"""
files=[p/f for f in ('antes.json.gz','reverter-com-revisao.sql','confirmado.json')]
assert all(f.is_file() and f.stat().st_mode&0o777==0o600 for f in files)
assert p.stat().st_mode&0o777==0o700 and hashlib.sha256(files[1].read_bytes()).hexdigest()==payload['rev']
assert json.loads(files[2].read_bytes())==payload['check']
assert sum(len(g[-1])for g in groups)==179611
print(json.dumps(dict(arquivos=len(files),grupos=len(groups),temporarios=len(list((ROOT/'_codex').glob('error-triage-op-*'))))))
""",dict(p=location,sha=le('backup')['sha'],rev=le('rev')['md'],check=le('apply')))
 print(receipts);return receipts
def final():
 assert md(doc.read_text().strip())==le('fim')['md']==md(text) and text.startswith(intro) and text.endswith(old[len(intro):])
 assert sug.read_text().strip()==sqlsus and namefile.read_text().strip()==q
 with (outdir/'revisao-apos-reprocessamento.csv').open(encoding='utf-8-sig') as f:rows=list(csv.reader(f,delimiter=';'))[1:]
 assert len(rows)==1016 and len({x[4]for x in rows})==557 and all(len(x)==17 for x in rows)
 assert sum(int(x[2])for x in rows)==7669 and sum(int(x[1])for x in rows)==6088 and sum(int(x[3])for x in rows)==198
 assert all(not any(y.startswith(('=','+','-','@')) for y in x)for x in rows)
 assert le('fim')['congelados']==12 and le('nota')['complete']
 print('Revisão local conferida.',le('nota'),flush=True)
 audit()
if __name__=='__main__':final()

"""PostgreSQL embutido para quando o limite IPC do macOS impede o servidor de usuário único."""
import base64,hashlib,io,tarfile,tempfile,json,subprocess,sys,shutil,signal
from pathlib import Path
import test27
from carga27teste import fixtures
D=Path(__file__).resolve().parent
entry="""
import {PGlite} from './package/dist/index.js';
import {createInterface} from 'node:readline';
const db = await PGlite.create();
const lines = createInterface({input:process.stdin, terminal:false});
try {
  await db.exec("SET enable_nestloop=off; SET TimeZone='America/Sao_Paulo';");
  for await(const line of lines) {
    const sql=JSON.parse(line);
    try{
      const r=await db.exec(sql);
      console.log(JSON.stringify(r.flatMap(e=>e.rows.flatMap(Object.values))));
    } catch(e) {
      await db.exec('ROLLBACK;');
      console.log(JSON.stringify(['ERROR: '+e.message+' '+(e.where||'')+' '+(e.hint||'')]));
    }
  }
} finally {
  await db.close();
}
"""
def execute():
 for sig in [signal.SIGTERM,signal.SIGINT,signal.SIGHUP]:signal.signal(sig,test27.pg.handler)
 with tempfile.TemporaryDirectory(prefix='carga27-pglite-',dir=D) as tmp:
    scratch=Path(tmp)
    # NPM cache atestado para a versão local do PostgreSQL em WASM (PGlite 0.6.4).
    d=base64.b64decode("iRuBmkwJ0/vjJ9YQDJC1kk5s1eZI+hiNE9bvLXF7FaO0nvLyYc31l4sek+oDmBkBYz8rJp/XK6gg3SnTdNs0vQ==").hex()
    p=Path.home()/'.npm/_cacache/content-v2/sha512'/d[:2]/d[2:4]/d[4:]
    b=p.read_bytes()
    assert hashlib.sha512(b).hexdigest()==d
    with tarfile.open(fileobj=io.BytesIO(b),mode='r:gz') as t:
        t.extractall(path=scratch,filter='data')
    (scratch/'run.mjs').write_text(entry)
    if '--fixture' in sys.argv:
        fixtures(scratch)
        test27.tmp27=scratch
    proc=subprocess.Popen([shutil.which('node'),'run.mjs'],cwd=scratch,text=True,stdin=subprocess.PIPE,stdout=subprocess.PIPE)
    print('started',proc.pid,flush=True)
    try:
        def run(cmd,env,data=None):
            if cmd[0].endswith('initdb'):return ''
            assert cmd[0].endswith('postgres')
            proc.stdin.write(json.dumps(data)+'\n')
            proc.stdin.flush()
            out=proc.stdout.readline()
            assert out,'Execução interrompida'
            return ' '.join(map(str,json.loads(out)))
        test27.pg.run=run
        test27.test()
    finally:
        proc.stdin.close()
        try: proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            proc.terminate()
            proc.wait(timeout=10)
        print('reaped',proc.pid,proc.returncode)
        assert proc.returncode==0
 assert not scratch.exists()
if __name__=='__main__':execute()

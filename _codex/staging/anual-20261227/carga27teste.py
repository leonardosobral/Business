from carga27 import *
import tempfile,shutil
def fixtures(p):
    shutil.copyfile(MODELO,p/'606.sql')
    old=json.loads((ANT/'validos.json').read_text())
    refs=dict(zip([601,602,603,604,605,801,802,803,804,805,57],[608,609,610,611,612,845,846,847,848,849,58]))
    for a,n in zip(old,REFS):
        sql=migrar((ANT/f'novo{n}.sql').read_text(),refs)
        if n==511:sql=rotacao(sql)
        a.update(id=refs[a['id']],cell_id=refs[a['cell_id']],sha=sha(sql),assinatura=sha(sql),hash_celula=md5(sql),md=md5('teste'+sql))
        if a['row_count']==57:a['row_count']=58
        (p/f'novo{n}.sql').write_text(sql)
    (p/'validos.json').write_text(json.dumps(old))
    (p/'novaCarga.sql').write_text(emitir(p))
if __name__=='__main__':
 with tempfile.TemporaryDirectory(prefix='carga27-sim-',dir=D) as z:
    p=Path(z)
    fixtures(p)
    s=(p/'novaCarga.sql').read_text()
    print(len(s),sha(s))
    for f in ['606.sql','novo480.sql','novo511.sql','novo512.sql','novo513.sql','novo514.sql']:
        old=(p/f).read_text()
        (p/f).write_text(old+'\n-- falha')
        try: emitir(p)
        except ValueError as e: print('Recusa esperada',f,e)
        else: raise AssertionError('Sem bloqueio')
        finally:(p/f).write_text(old)
    import test27
    test27.tmp27=p
    test27.test()

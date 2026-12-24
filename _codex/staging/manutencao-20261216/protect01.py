from ops import *
code=code.replace("not any(compiled.rglob('*.cfm'))","not any(compiled.rglob('*.cfc'))")
files=['estudo/includes/StudyNotebook.cfc']
source=(W/'ops.py').read_text()
exec(source[source.index('def release'):source.index("if __name__")].replace("20261216-v1","20261216-protecao-v1").replace("W/'baseline.json'","W/'protect-baseline.json'").replace("(mode+'.json')","('protect-'+mode+'.json')"))
release(sys.argv[1])

from ops import *
files=['estudo/anual/carga.cfm','estudo/assets/notebook.js','estudo/index.cfm','estudo/anual/index.cfm']
source=(W/'ops.py').read_text()
exec(source[source.index('def release'):source.index("if __name__")].replace("20261216-v1","20261216-ativos2-v2").replace("W/'baseline.json'","W/'ativos2-baseline.json'").replace("(mode+'.json')","('ativos2-'+mode+'.json')"))
release(sys.argv[1])

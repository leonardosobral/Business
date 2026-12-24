from ops import *
files=['estudo/anual/carga.cfm']
source=(W/'ops.py').read_text()
exec(source[source.index('def release'):source.index("if __name__")].replace("20261216-v1","20261216-ativos-v1").replace("W/'baseline.json'","W/'ativos-baseline.json'").replace("(mode+'.json')","('ativos-'+mode+'.json')"))
release(sys.argv[1])

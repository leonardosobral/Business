from ops import *
files=['estudo/anual/idades.js','estudos/leitor/estudo.js','estudo/anual/index.cfm']
source=(W/'ops.py').read_text()
exec(source[source.index('def release'):source.index("if __name__")].replace("20261216-v1","20261216-idades-v1").replace("W/'baseline.json'","W/'ages-baseline.json'").replace("(mode+'.json')","('ages-'+mode+'.json')"))
release(sys.argv[1])

from common import *
s=(W/'release.py').read_text().replace('names=names[:3]+names[4:]; mode=sys.argv[1]',"names=names[3:4]; mode=sys.argv[1]").replace('r2-leitura-1','r2-base-1').replace("before=read('release-baseline.json')","before={'business':{n:read('release-baseline.json')['business'][n] for n in names}}").replace("save('release-'","save('release-base-'")
exec(s)

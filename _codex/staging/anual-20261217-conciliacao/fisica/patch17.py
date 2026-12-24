from baseline import *
p=dict(mode='patch',stage=read17('deploy-prepare')['prepared'],site='business',roots=dict(business='/var/www/business.roadrunners.run'),files={'business':{n:base64.b64encode((root/n).read_bytes()).decode() for n in files}})
print(remote(code,p))
launchRelease('verify')

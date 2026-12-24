import re,subprocess,concurrent.futures,collections
urls={59878:'https://brlive.info/brlive/resultados/bsb/bsb.mrunners.12122026.clax',59220:'https://brlive.info/brlive/resultados/slz/slz.sosmovase.29112026.clax',46854:'https://www.resultadoingresso84.com.br/eventos/2026/ESTUDANTE.clax'}
def get(i):
 d=subprocess.run(['curl','-fsSL','--max-time','18',urls[i]],capture_output=True,check=True).stdout
 return d
def verificar(i):
 d=get(i)
 print(i,len(d),d[:65],collections.Counter(re.findall(rb'<([a-zA-Z0-9_]+)\b',d)).most_common(14),collections.Counter(re.findall(rb'\s([a-zA-Z0-9_]+)="',d)).most_common(17),flush=True)
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(3) as e:list(e.map(verificar,urls))

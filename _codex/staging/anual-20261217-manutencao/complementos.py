from notebook17 import *
def adicionar(k,ref,titulo,nota,testes):
 s=(P/(k+'.sql')).read_text().strip()
 a=cell(k+'-cel',ref,s,novo=True)
 return rodar(k+'-run',a,s,'Manutenção de 17/12 · '+titulo,nota,testes)
if __name__=='__main__':
 adicionar('duplicidade-tempos',480,'Mesmo arquivo com tempos diferentes','Em 973 chegadas o líquido da ficha A coincide com o bruto da B. Conferir os três pares antes da próxima carga. A versão da célula 515 ainda inclui as duas fichas.',"""
 n=0;inv=0;
 for(x in rows){
  if(x.iguais!=x.total_a||x.iguais!=x.total_b||x.liquido_a_bruto_b!=x.iguais||x.invertidos_a!=0||x.invertidos_b==0)throw(message='Verificar a identidade dos pares.');
  n+=x.iguais;inv+=x.invertidos_b;
 }
 if(n!=973||inv!=891||arrayLen(rows)!=3)throw(message='Rever as quantidades das fichas.');
 metrics['coincidencias']=n;metrics['inversoes']=inv;
 """)

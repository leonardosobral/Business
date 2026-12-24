from revisar import *
def monthly():
 r=read('dec-run')
 s=cells()[460]['s']
 s=once(s,'-- Carga anual · Apuração mensal independente na origem. Somente provas ativas.', '-- 17/12 · Auditoria da nova carga · 01/01 a 16/12 nos dois anos. Somente provas ativas.')
 s=once(s,'r.id=393 AND r.cell_id=481',f"r.id={r['id']} AND r.cell_id={r['cell']}")
 s=once(s,'r.row_count=49','r.row_count=51')
 s=once(s,'count(*)=18 AND sum(retirar)=14144','count(*)=20 AND sum(retirar)=14899')
 return s
def validar():
 m=monthly()
 write('controle-mensal.sql',m)
 a=cell('mes-cel',460,m,novo=True,sec=69)
 rodar('mes-run',a,m,'Controle mensal de 17/12 · Novo mapa de cópias','Corte de 16/12 nos dois anos. Validar contra o calendário após carregar.',"""
 if(arrayLen(rows)!=24)throw(message='Verificar os meses.');
 for(i=1;i<=24;i++){
  row=rows[i];y=i<=12?'2025':'2026';
  if(row.ano!=y || row.mes!=1+(i-1) mod 12 || row.participacoes<=0 || row.coletadas>row.cadastradas || row.com_conclusoes>row.coletadas)throw(message='Conferir os meses.');
  if(!structKeyExists(metrics,y))metrics[y]={"cadastradas":0,"coletadas":0,"com_conclusoes":0,"participacoes":0,"femininas":0};
  for(k in metrics[y])metrics[y][k]+=row[k];
 }
 """)
if __name__=='__main__':validar()

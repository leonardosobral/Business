"""Apuração independente no notebook. Não modifica o SQL da versão 515."""
from gerar import *
def aplicar():
 ref=read('revisar-pr-run')
 assert ref['cell']==519 and int(ref['id'])==502
 sql=(P/'revisar-pr.sql').read_text().strip()
 assert md(sql)==read('revisar-pr-cel')['md']
 return """
, confirmacao_pr AS MATERIALIZED (
"""+sql+"""
), previsto_pr AS (
 SELECT x FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=r.cell_version AND c.version=1
 AND r.sql_text=trim(c.content) AND NOT c.archived AND r.status='ok' AND r.frozen AND NOT r.truncated
), ignorar_pr AS (
 SELECT a.reserva FROM confirmacao_pr a JOIN previsto_pr p ON p.x=to_jsonb(a)
 WHERE a.confere AND a.cenario_conclusoes=6858431
)
"""
def mensalpr():
 s=monthly()
 s=once(s,'), cadastro AS MATERIALIZED (',')'+aplicar()+', cadastro AS MATERIALIZED (')
 s=once(s,' AND NOT EXISTS (SELECT 1 FROM reservas d',' AND (SELECT count(DISTINCT reserva) FROM ignorar_pr)=3 AND NOT EXISTS (SELECT 1 FROM ignorar_pr i WHERE e.id_evento=i.reserva AND e.ano=2026)\n AND NOT EXISTS (SELECT 1 FROM reservas d')
 return '-- 17/12 · Calendário com as três cópias do Paraná descontadas · validação 502\n'+s
def idadespr():
 s=analise()
 s=once(s,'), bruto AS (',')'+aplicar()+', bruto AS (')
 s=once(s,' AND (SELECT count(*) FROM mapa)=20',' AND (SELECT count(DISTINCT reserva) FROM ignorar_pr)=3 AND NOT EXISTS (SELECT 1 FROM ignorar_pr i WHERE i.reserva=e.id_evento)\n AND (SELECT count(*) FROM mapa)=20')
 return '-- 17/12 · Perfil por idade com as três cópias do Paraná descontadas · validação 502\n'+s
def aplicar_notebook():
 for k,q,base,titulo,checks in [
 ('mes-pr',mensalpr(),460,'Calendário consolidado',"""
 if(arrayLen(rows)!=24)throw(message='Rever o calendário.');
 for(x in rows){
  y=toString(x.ano);
  if(!structKeyExists(metrics,y))metrics[y]={"cadastradas":0,"coletadas":0,"com_conclusoes":0,"participacoes":0,"femininas":0};
  for(ky in metrics[y])metrics[y][ky]+=x[ky];
 }
 p=metrics['2026'];
 if(metrics['2025'].participacoes!=5212923||p.cadastradas!=12487||p.coletadas!=8000||p.com_conclusoes!=7952||p.participacoes!=6858431||p.femininas!=3729310)throw(message='Rever o fechamento.');
 """),
 ('idade-pr',idadespr(),479,'Idades por década',"""
 ct=0;total=0;
 for(x in rows){
  if(x.serie=='idades_geral')ct+=x.contagem;
  if(x.serie=='qualidade_idades_geral')total+=x.contagem;
  if(x.serie=='cobertura_idades_geral'&&x.ordem==2){metrics['n']=x.contagem;metrics['percentual']=x.percentual;metrics['populacao']=x.denominador;}
 }
 if(ct!=metrics.n||total!=6858431||metrics.populacao!=total||arrayLen(rows)!=42)throw(message='Rever o perfil de idade.');
 """)]:
  write(k+'.sql',q)
  a=cell(k+'-cel',base,q,novo=True,sec=69)
  rodar(k+'-run',a,q,'17/12 · '+titulo+' · Paraná revisado','Apuração interna anterior à atualização do leitor. Revalida as três cópias da execução 502 na origem. Corte em 16/12.',checks)
if __name__=='__main__':aplicar_notebook()

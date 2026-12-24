from revisar33 import *
import subprocess,datetime,hashlib,urllib.parse
def fetch(s):
 b=json.loads(subprocess.check_output(['curl','-fsSL','--max-time','22','--retry','1','https://cloudng.azurewebsites.net/api/'+s]))
 assert b['sucesso'];return b['retorno']
def compare():
 r=fetch('ObterCorridaPorIdCorrida?idCorrida=CONSCIENCIA')
 created=datetime.datetime.fromtimestamp(r['timeStampMsCreationTime']/1000,datetime.timezone(datetime.timedelta(hours=-3))).isoformat()
 groups=fetch('ListarValoresPossiveisFiltroPublico?guidCorrida='+r['guidCorrida'])
 base='ListarTemposCorridaPorFiltro?guidCorrida='+r['guidCorrida']+'&valorFiltroUrlEncoded='
 print(created,[x['urlEncoded'] for x in groups],flush=True)
 api=Counter(); btimes=Counter()
 for g in groups:
  k=g['urlEncoded']
  if not re.fullmatch('[FM](?:5|10)',k):continue
  reg=fetch(base+urllib.parse.quote(k))
  for t in reg:
   b=str(t['numeroCorredor']).strip()
   if not b.isdigit():
    assert b.upper() in ['NUMERO','NÚMERO']; continue
   u=dict(zip(t['colunasCorrida'],t['valoresCorrida']))
   tm=lambda s:str(s).strip().split('.')[0].split(',')[0].rjust(8,'0')
   v='|'.join([str(int(b)),k,tm(u['TempoLiquido'])])
   api[v]+=1
   btimes[v+'|'+tm(u['TempoChegada'])]+=1
  print(k,len(reg),len(api),flush=True)
 print('tempo',list(set(t.split('|')[2] for t in api))[:1],len(api),flush=True)
 raw=query("""WITH itens AS (SELECT num_peito,sexo,percurso,tempo_total,tempo_bruto FROM public.tb_resultados WHERE id_evento=37644 AND homologado AND concluinte AND status_final=0)
 SELECT jsonb_build_object('itens',jsonb_agg(jsonb_build_array(num_peito,sexo,percurso,to_char(tempo_total,'HH24:MI:SS'),to_char(tempo_bruto,'HH24:MI:SS'))))::text AS payload FROM itens""")
 db=Counter();dbbruto=Counter()
 for bib,sexo,km,tempo,bruto in raw['itens']:
  val='|'.join([str(bib),sexo+str(km),tempo]);db[val]+=1;dbbruto[val+'|'+(bruto or '')]+=1
 qtd=lambda l:dict(Counter(x.split('|')[1] for x in l.elements()))
 v=dict(evento=r['nomeCorrida'],criado=created,site=qtd(api),banco=qtd(db),liquido=qtd(api&db),liquido_bruto=qtd(btimes&dbbruto),n_api=sum(api.values()),n_db=sum(db.values()),unicos=len(api),iguais=sum((api&db).values()))
 save33('comparacao',v);print(v)
def investigar():
 r=query("""SELECT jsonb_build_object(
 'logs',(SELECT jsonb_agg(jsonb_build_array(id_evento, data_processamento, erro_execucao)) FROM public.tb_resultados_processa_logs WHERE id_evento IN (33084,37644,46229)),
 'imp',(SELECT jsonb_agg(jsonb_build_array(id_evento,cod_timer,total_resultados,data_recebimento,status_processamento,id_evento_informado)) FROM public.tb_resultados_importacoes WHERE id_evento IN(33084,37644,46229)),
 'aud',(SELECT jsonb_agg(jsonb_build_array(id_evento,source,status,total_resultados_analisados,total_resultados_gravados,data_auditoria)) FROM public.tb_evento_corridas_audits WHERE id_evento IN(33084,37644,46229)),
 'hist',(SELECT jsonb_agg(jsonb_build_array(id_evento,operacao,registrado_em,entidade)) FROM (SELECT * FROM public.tb_evento_fatos_historico WHERE id_evento IN(33084,37644,46229) LIMIT 12)f),
 'sp',(SELECT jsonb_agg(jsonb_build_array(id_evento,nome_evento,cidade,ativo,data_final,concluintes)) FROM estudo.edicoes_2025_2026_20261216_r2 WHERE ano=2025 AND (id_evento=33084 OR (estado='SP' AND data_final=DATE '2025-11-20') OR nome_evento ilike '%CONSCI%NCIA%')),
 'eventos',(SELECT jsonb_agg(jsonb_build_array(id_evento,nome_evento,cidade,ativo,data_final,resultado_completo)) FROM public.tb_evento_corridas WHERE data_final BETWEEN DATE '2025-01-01' AND DATE '2026-12-31' AND (nome_evento ilike '%CONSCI%NCIA%' OR nome_evento ilike '%zumbi dos palmares%' OR cidade='Caém') AND estado IN ('SP','BA'))
 )::text AS payload""")
 save33('busca',r)
 print({k:str(v)[:320] for k,v in r.items()})
if __name__=='__main__':
 if 'comparar' in sys.argv:compare()
 if 'buscar' in sys.argv:investigar()

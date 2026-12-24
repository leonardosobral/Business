from verificar import *
import hashlib
f=W/'processar.cfscript'
if not (W/'ensaio-procedimento.cfscript').exists():(W/'ensaio-procedimento.cfscript').write_text(f.read_text())
s=(W/'ensaio-procedimento.cfscript').read_text()
# Reuse the two live summary aggregations only. Both legacy routines end with an unscoped UPDATE, including rows with NULL on both sides.
orig=get('local')['func']['atualiza_resultados_resumo_2025'].replace('\r','')
sum25=orig[orig.index('    insert into tb_resultados_resumo_2025'):orig.index('    UPDATE tb_resultados_resumo_2025')].strip().rstrip(';').split(';')
assert len(sum25)==2
orig2=get('situacao')['rotinas']['gera_resultados'].replace('\r','')
sum1=orig2[orig2.index('    insert into tb_resultados_resumo\n'):orig2.index('    UPDATE tb_resultados_resumo\n')].strip().rstrip(';')
assert sum1.count('var_id_evento')==1
cmds=["""INSERT INTO public.tb_resultados_processa(cod_evento,id_evento,data_processamento_inicial,chave_processamento,erro_execucao)
 VALUES (:s,:ev,now(),md5(concat(now()::varchar,:s))::uuid,false)""",
 """WITH processado AS (
 SELECT t.*,upper(trim(replace(t.nome,chr(160),' '))) AS atleta, (t.tempo_total::time / t.percurso::numeric)::time AS ritmo,
  p.chave_processamento AS chave
 FROM public.tb_resultados_temp t JOIN public.tb_resultados_processa p ON p.id_evento=:ev AND p.data_processamento_final IS NULL
 WHERE t.id_evento=:s AND t.chave_processamento IS NULL AND t.modalidade<>'KIDS' AND t.sexo IN ('F','M')
 AND public.tempo_valido(t.tempo_total) AND public.tempo_valido(t.tempo_bruto)
 )
 INSERT INTO public.tb_resultados (id_evento,num_peito,nome,modalidade,pace,percurso,sexo,tempo_bruto,tempo_total,classificacao_categoria,classificacao_sexo,classificacao_total,nome_categoria,homologado,concluinte,data_nascimento,chave_processamento,chave_verificacao,status_final,pcd,idade_range)
 SELECT :ev,num_peito::int,atleta,modalidade,ritmo,percurso::numeric,sexo,tempo_bruto::time,tempo_total::time,classificacao_categoria::int,classificacao_sexo::int,classificacao_total::int,categoria,true,true,data_nascimento::date,chave,
 md5(concat(num_peito,atleta,tempo_bruto,ritmo::varchar))::uuid,0,
 strpos(upper(concat(atleta,' ',categoria,' ',percurso,' ',modalidade)),'PCD')>0,public.extrair_faixa_etaria(categoria)::int4range
 FROM processado""",
 """UPDATE public.tb_resultados_temp t SET chave_processamento=r.chave_processamento FROM public.tb_resultados r
 WHERE t.id_evento=:s AND r.id_evento=:ev AND t.num_peito::int=r.num_peito AND t.percurso::numeric=r.percurso AND t.chave_processamento IS NULL"""]
for a in sum25:
 assert a.count('p_cod_evento')==2
 cmds.append(a.strip().replace('p_cod_evento',':ev'))
cmds.append(sum1.replace('var_id_evento',':ev'))
cmds.extend(["""UPDATE public.tb_resultados_resumo_2025 s SET tipo_corrida=p.tipo_corrida FROM public.tb_evento_corridas_percursos p WHERE s.id_evento=:ev AND p.id_evento=s.id_evento AND s.percurso=p.percurso_evento""",
 """UPDATE public.tb_resultados_resumo s SET tipo_corrida=d.tipo_corrida FROM public.tb_resultados_resumo_2025 d WHERE s.id_evento=:ev AND s.id_evento=d.id_evento AND s.modalidade=d.modalidade AND d.sexo IS NULL AND d.percurso::int=s.percurso""",
 """UPDATE public.tb_resultados_processa SET data_processamento_final=clock_timestamp(),chave_verificacao=(SELECT md5(concat(sum(num_peito)::varchar,sum(tempo_bruto)::varchar))::uuid FROM public.tb_resultados WHERE id_evento=:ev) WHERE id_evento=:ev AND cod_evento=:s AND data_processamento_final IS NULL"""])
for i,q in enumerate(cmds):
 assert ':ev' in q and not any(k in q.lower() for k in ('delete ','truncate ','alter ','drop ','insert into tb_evento'))
s=s[:s.index(' for(tbl in')]+s[s.index(' for(v in'):]
s=s[:s.index('  // The historical')]+s[s.index('  diag='):]
s=s.replace('  queryExecute("CALL public.gera_resultados(cast(:s AS varchar))",p,opts);','\n'.join('  queryExecute("'+q+'",p,opts);' for q in cmds))
s=s.replace('["tb_resultados_resumo","tb_resultados_resumo_2025"]','["tb_resultados_resumo","tb_resultados_resumo_2025","tb_resultados","tb_resultados_temp","tb_evento_corridas_percursos","tb_evento_corridas"]').replace('r.id_evento NOT IN (46854,59220,59878)',"r.id_evento::text NOT IN ('46854','59220','59878')")
# Validate out-of-scope writes in the cheap, relevant summary tables. All inserts are separately confined/checked by event.
s=s.replace(',"tb_resultados","tb_resultados_temp","tb_evento_corridas_percursos","tb_evento_corridas"','')
s=s.replace('  proc=queryExecute','  proc=queryExecute')
f.write_text(s)

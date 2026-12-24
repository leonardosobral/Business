from common import *
f='estudo.fat_perfil_br_2026_20261216_r2'
e='estudo.edicoes_2025_2026_20261216_r2'
def annual(i):return src(i).replace('2026-10-01','2026-12-17').replace('2025-10-01','2025-12-17').replace('2026-09-30','2026-12-16').replace('30/09','16/12')
for i,key in [(464,'material'),(465,'auditoria'),(467,'pendencias')]:
 write(i,(D/(key+'.sql')).read_text().replace('_20261216','_20261216_r2'))
write(466,(W/'pares.sql').read_text())
write(479,(B/'_codex/sql/2026-12-16_anual_idades.sql').read_text().replace('_20261216','_20261216_r2'))
for i in [343,351,353,357,354]:
 t=annual(i)
 t=t[t.index('WITH '):]
 if i==354:
  t=t.replace('public.tb_evento_corridas',e).replace("e.pais='BR'","e.ano=2025 AND e.na_janela")
 else:
  t=t.replace('estudo.vw_resultados_2026 r JOIN public.tb_evento_corridas e USING(id_evento)',f+' r JOIN '+e+' e USING(id_evento)'+(' LEFT JOIN public.tb_resultados x ON x.id_resultado=r.id_resultado AND x.id_evento=r.id_evento' if i in (357,353) else '')).replace("e.pais='BR'","e.ano=2026 AND e.na_janela").replace('r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE','r.resultado_homologado IS TRUE').replace('r.data_nascimento','x.data_nascimento').replace('r.modalidade','x.modalidade')
 if i==343:
  t=t[:t.index('), idade AS MATERIALIZED')]+t[t.index('), distancias AS MATERIALIZED'):]
  t=t[:t.index(" UNION ALL SELECT 'idade'")]+t[t.index(" UNION ALL SELECT 'distancia_faixas'"):]
  t=t.replace('r.idade_range,','').replace(' Sem filtro de idade 14+, pois os intervalos amplos não permitem esse corte com precisão.','')
  t=t.replace(" SELECT 'cidade','geral'"," SELECT 'cidade','geral'")
  t=re.sub(r" UNION ALL\n SELECT 'cidade'.*?GROUP BY 3\n","",t)
 header='-- R2 · somente ativos no Brasil. Cortes por data final de 01/01 a 16/12. Status 0, homologado e concluinte.\n'
 if i==354:header+='-- Edições congeladas de 2025 e resultados operacionais conferidos pelo denominador.\n'
 if i in (357,354):header+='-- Idade em 31/12. Prioridade para nascimento plausível. Quando uma faixa de categoria finita de 14+ cruza duas gerações, a idade central define a geração, com empate pela menor idade.\n'
 if i==353:header+='-- Modalidade complementada pelo ID do resultado. Floripa recebe a revisão oficial somente na montagem do estudo.\n'
 write(i,header+t)
write(347,f"""-- Referência brasileira no mesmo corte até 16/12. Só a categoria F entra no comparativo de participação feminina.
SELECT jsonb_build_object('resultados',sum(concluintes),'ultima_data_evento',max(data_final) FILTER(WHERE concluintes>0),
 'recortes',jsonb_build_array(jsonb_build_object('indicador','sexo','categoria','F','total',sum(feminino),
 'denominador',sum(concluintes),'percentual',sum(feminino)*100.0/nullif(sum(concluintes),0)))) AS payload
FROM {e} WHERE ano=2025 AND na_janela""")
write(355,f"""-- Cobertura por ano e modalidade no calendário ativo. Coleta significa presença de resultado de qualquer situação.
WITH universos AS(SELECT 'Todas as modalidades' AS universo UNION ALL SELECT 'Rua/trail'),
cobertura AS(
 SELECT ano||' · até 16/12' AS escopo,ano,u.universo,make_date(ano,1,1)::text AS inicio,make_date(ano,12,17)::text AS fim_exclusivo,
 count(*) AS cadastradas,count(*) FILTER(WHERE registros_coletados>0) AS coletadas,count(*) FILTER(WHERE concluintes>0) AS com_concluintes,
 sum(registros_coletados) AS resultados_brutos,sum(concluintes) AS concluintes,
 count(*) FILTER(WHERE registros_coletados>0)*100.0/nullif(count(*),0) AS coleta_pct
 FROM {e} c CROSS JOIN universos u
 WHERE c.na_janela AND (u.universo='Todas as modalidades' OR c.tipo_corrida IN('rua','trail'))
 GROUP BY ano,u.universo)
SELECT jsonb_build_object('coletado_em',current_timestamp,'cobertura',(SELECT jsonb_agg(to_jsonb(c) ORDER BY escopo,universo) FROM cobertura c)) AS payload""")
write(384,f"""-- Frequência do percurso exato de 5 km em provas de rua com conclusão até 16/12.
SELECT count(*) AS provas,count(*) FILTER(WHERE EXISTS (
 SELECT 1 FROM jsonb_array_elements(percursos) d WHERE (d->>'percurso')::numeric=5 AND (d->>'concluintes')::bigint>0)) AS com_5km
FROM {e} WHERE ano=2026 AND na_janela AND tipo_corrida='rua' AND concluintes>0""")

from checks import *
sources={'age2026':357,'az':380,'g':343,'b':347,'calendar':464,'perf':351,'portal':353,'cov':355,'cities':359,'capital':378,'profile':361,'sport':362,'mapping':363,'registry':364,'price':366,'general':367,'size':368,'editions':384,'pairs':466,'ny':334,'ageDec':479,'revisao':405,'quality':465}
def q(s): return "'"+s.replace("'","''")+"'"
def literal(obj):return q(json.dumps(obj,ensure_ascii=False,separators=(',',':')))+'::jsonb'
def ref(i,**kwargs):
 r=run(i)
 return dict(celula=int(r['cell']),revisao=r['version'],execucao=int(r['id']),coletado_em=r['date'],**kwargs)
def line(i):
 r=ref(i)
 return f"Notebook · célula {r['celula']} rev{r['revisao']} · congelamento {r['execucao']} · coleta 16/12/2026"
def cte(name,i):
 r=run(i)
 return f""",
{name} AS (SELECT result->'rows' AS rows,result->'rows'->0->'payload' AS p FROM estudo.notebook_runs
 WHERE id={r['id']} AND cell_id={r['cell']} AND cell_version={r['version']} AND frozen AND status='ok' AND NOT truncated AND row_count={r['rows']} AND jsonb_array_length(result->'rows')={r['rows']})"""
cut='2026-12-16'
period=dict(inicio='2026-01-01',fim=cut)
notes={357:'Idade em 31/12 pelo nascimento plausível. Faixa finita a partir de 14 anos entre duas gerações usa a idade central, a menor no empate. As demais ambíguas ficam sem classificação.',
380:'Variação em pontos percentuais da parcela Alfa e Z sobre todas as conclusões do gênero entre 01/01 e 16/12 de cada ano.',
343:'Brasil, eventos ativos pela data final até 16/12, excluídas cópias confirmadas. Conclusões homologadas com status final 0. Distâncias exigem rua e percurso positivo.',
351:'Provas de rua com distância e tempo válidos. As faixas de desempenho seguem em revisão.',
353:'Desempenho nos 42 km. Floripa usa os 3.592 concluintes de geral e elite na RaceTag, célula 402, execução 210. Há 16 registros a mais na base operacional.',
355:'A presença de uma linha de resultado indica coleta. O total de conclusões exige homologação e status final 0.',
359:'Local da prova. Revisar casos sem vínculo de localidade no BI.',
378:'Capital e interior da prova de rua. Localidades sem classificação permanecem no denominador.',
361:'Contas cadastradas até 16/12. Peso entre 20 e 300 kg, inclusive. Informações de perfil observadas na coleta.',
362:'Atividades registradas entre 01/01 e 16/12. Cada atividade conta uma vez.',
363:'Cada evento conta uma vez, com resultado, link ou situação conhecida. O mapeamento inclui resultados ainda sem coleta.',
364:'Percurso de rua cadastrado entre 42 e 42,2 km. Conferir os casos com resultados sem percurso correspondente.',
366:'Preços anunciados. A análise exclui valores simbólicos e não representa vendas.',
367:'Menor preço capturado da categoria geral por prova. Opções específicas, kits e lotes têm recortes próprios.',
368:'Corridas de rua elegíveis com conclusões registradas. A cobertura da coleta pode alterar o porte observado.',
384:'Provas de rua com conclusões em 5 km sobre as provas de rua com conclusões.',
466:'Soma das conclusões das mesmas provas, com uma edição por ano. Período de 01/01 a 16/12 em ambos os anos. Diferenças de coleta podem afetar a comparação.',
479:'Idade em 31/12 pelo nascimento ou pela faixa inteiramente contida na década. Todas as conclusões do recorte permanecem no denominador.',
464:'Provas ativas sem as cópias confirmadas, de 01/01 a 16/12 em ambos os anos. Dezembro parcial.'}
def assembly():
 s=src(414)
 head="""-- Rascunho anual de 2026, revisão R2. Somente resultados congelados.
-- A execução 351 fornece a ordem das categorias e as unidades. Todos os indicadores vêm das referências abaixo.
-- A correção oficial de Floripa fica restrita ao quadro de desempenho.
"""+s[s.index('WITH anterior'):s.index(',age2023 AS (')].replace('id=233 AND cell_id=251 AND cell_version=39','id=351 AND cell_id=251 AND cell_version=42')
 head+=''.join(cte(alias,i) for alias,i in sources.items())
 head+=""",
official AS (SELECT result->'rows'->0->'payload' AS p FROM estudo.notebook_runs
 WHERE id=210 AND cell_id=402 AND cell_version=1 AND frozen AND status='ok' AND NOT truncated AND row_count=1),
m AS (SELECT portal.p || jsonb_build_object(
 'top10',(SELECT jsonb_agg(CASE WHEN v->>'id_evento'='34529' THEN v||(official.p->'classificados_geral_elite') ELSE v END ORDER BY CAST(v->>'posicao' AS integer)) FROM jsonb_array_elements(portal.p->'top10')v),
 'grupos',(SELECT jsonb_agg(CASE WHEN v->>'id_evento'='34529' THEN v||(SELECT o FROM jsonb_array_elements(official.p->'grupos')o WHERE o->>'grupo'=v->>'grupo') ELSE v END ORDER BY v->>'id_evento',v->>'grupo') FROM jsonb_array_elements(portal.p->'grupos')v),
 'concluintes',(portal.p->>'concluintes')::int-(f->>'concluintes')::int+(official.p->'classificados_geral_elite'->>'concluintes')::int,
 'top10_soma',(portal.p->>'top10_soma')::int-(f->>'concluintes')::int+(official.p->'classificados_geral_elite'->>'concluintes')::int
 ) AS p FROM portal CROSS JOIN official CROSS JOIN jsonb_array_elements(portal.p->'top10')f
 WHERE f->>'id_evento'='34529' AND f->>'concluintes'='3608' AND official.p->'classificados_geral_elite'->>'concluintes'='3592' AND jsonb_array_length(official.p->'grupos')=5)
"""
 mid=s[s.index(',medalvalues AS'):s.index(',updates AS(')]
 for a,b in [("WHERE v->>'id_evento'<>'34529' AND kv.key","WHERE kv.key"),(" WHERE v->>'id_evento'<>'34529'",""),("v->>'concluintes_estudo'","v->>'participacoes'"),('provas_cadastradas','cadastradas'),('provas_com_resultado_coletado','coletadas'),('provas_com_concluintes_elegiveis','com_conclusoes'),("jsonb_array_elements(p->'mensais')v","jsonb_array_elements(rows)v"),("(9,'Set')","(9,'Set'),(10,'Out'),(11,'Nov'),(12,'Dez')")]:mid=mid.replace(a,b)
 parts=[]
 for v in s.split(',updates AS(')[1].split('),comparacoes AS(')[0].split('\n UNION ALL '):
  if v.startswith(("SELECT 'qualidade_corte14","SELECT 'qualidade_conclusao","SELECT 'idades_'","SELECT 'qualidade_idades_'")):continue
  key=int(re.search(r'célula (\d+)',v)[1])
  key={350:464,377:362}.get(key,key)
  l=q(line(key))+" AS fonte,"+q(notes[key] if not v.startswith("SELECT 'estacoes'") else 'Estações por meses inteiros. Verão inclui dezembro até 16/12, janeiro e fevereiro.')+" AS nota"
  v=v.split("'Notebook ·")[0]+l+v.split(" AS nota",1)[1]
  v=re.sub(r"CASE WHEN v->>'id_evento'='34529' THEN NULL ELSE (.*?) END",r"\1",v)
  if v.startswith(("SELECT 'maratonas_top","SELECT 'maratonas_medalhas")):
   v=v.replace('(0)::integer AS ordem',"(SELECT (z->>'posicao')::int FROM jsonb_array_elements(m.p->'top10')z WHERE z->>'id_evento'=v->>'id_evento') AS ordem")
  if key==384:v="SELECT 'eventos_com_5km' AS serie,'5 km' AS categoria,(100.0*(v->>'com_5km')::numeric/nullif((v->>'provas')::numeric,0))::text AS valor,v->'com_5km' AS n,v->'provas' AS d,"+l+",1 AS ordem FROM editions,jsonb_array_elements(rows)v"
  if v.startswith(("SELECT 'meses'","SELECT 'trimestres'")):v=v.replace('(0)::integer AS ordem',"(v->>'categoria')::integer AS ordem")
  parts.append(v.replace('%-10-01','%-12-17').replace('WHEN mes<=2 THEN','WHEN mes=12 OR mes<=2 THEN'))
 parts.append(f"SELECT v->>'serie',v->>'rotulo',v->>'percentual',v->'contagem',v->'denominador',{q(line(479))},{q(notes[479])},(v->>'ordem')::int FROM ageDec,jsonb_array_elements(rows)v")
 for order,(name,label,field) in enumerate([('concluintes','2025','concluintes_2025'),('concluintes','2026','concluintes_2026'),('variacao','2026 / 2025','variacao_pct'),('amostra','Pares de edições','pares')],1):
  parts.append(f"SELECT 'comparativo_pareadas_{name}','{label}',p->'coorte_pareada'->>'{field}',"+("p->'coorte_pareada'->'delta',p->'coorte_pareada'->'concluintes_2025'" if name=='variacao' else f"p->'coorte_pareada'->'{field}',NULL::jsonb")+f",{q(line(466))},{q(notes[466])},{order} FROM pairs")
 parts.extend([f"SELECT 'maratonas_destaques','New York',p->>'valor',p->'valor',NULL::jsonb,{q(line(334)+' · NYRR · ')}||(p->>'url'),p->>'nota',5 FROM ny",
 f"""SELECT 'maratonas_revisao_eventos','#'||(v->>'id_evento')||' · '||(v->>'nome_evento'),v->>'situacao',v->'elegiveis',NULL::jsonb,{q(line(405))},(v->>'evidencia')||' '||(v->>'proximo_passo'),(v->>'id_evento')::int FROM revisao,jsonb_array_elements(p->'casos')v""",
 f"SELECT 'maratonas_revisao_situacoes',v->>'situacao',v->>'eventos',v->'eventos',p->'total',{q(line(405))},p->>'regra',0 FROM revisao,jsonb_array_elements(p->'resumo')v"])
 assert len(parts)==108
 body='\n,updates AS(\n '+'\n UNION ALL '.join(parts)+'\n)'
 new=s[s.index(',comparacoes AS('):s.index('    series AS(')]
 new=new[:new.index("coalesce((SELECT CASE WHEN jsonb_typeof")]+"""coalesce((SELECT jsonb_build_object('unidade',c->'atual'->'unidade','casas_decimais',c->'atual'->'casas_decimais') FROM anterior,jsonb_array_elements(p->'comparacoes')c WHERE u.serie in ('perfil_cards','maratonas_destaques') AND c->>'serie'=u.serie AND c->>'categoria'=u.categoria),'{}'::jsonb)||"""+new[new.index("jsonb_build_object('valor',valor"):]
 new+="""
 series AS(SELECT jsonb_build_object('id',n.serie,'unidade',CASE n.serie WHEN 'comparativo_pareadas_concluintes' THEN 'participacoes' WHEN 'comparativo_pareadas_amostra' THEN 'provas' ELSE n.unidade END,
 'casas_decimais',CASE WHEN n.serie LIKE '%idades_%' OR n.serie='comparativo_pareadas_variacao' THEN 2 WHEN n.serie LIKE 'comparativo_pareadas_%' THEN 0 ELSE n.decimais END,
 'filtros',jsonb_build_object('ano',CASE WHEN n.serie LIKE '%2025' THEN 2025 ELSE 2026 END,'corte',CASE WHEN n.serie LIKE '%2025' THEN '2025-12-16' ELSE '2026-12-16' END),
 'valores',n.valores,'ressalva',CASE WHEN n.serie='maratonas_revisao_eventos' THEN (SELECT p->>'regra' FROM revisao) ELSE n.nota END,'pagina_pdf',NULL,'status','notebook_em_conciliacao') AS x FROM newseries n),
 allcomparisons AS(SELECT x AS c FROM comparacoes)
 SELECT jsonb_build_object('meta',"""
 tail=s[s.index(",'series',(SELECT jsonb_agg(x ORDER BY coalesce"):s.index(" AS payload FROM anterior CROSS JOIN g")]
 defs=read('base.json')['comparativo']['provas']['definicoes']
 defs['provas_cadastradas']='Provas ativas no Brasil por data final, descontadas as duplicidades confirmadas.'
 tail=tail.replace("(anterior.p->'comparativo'->'provas')||",literal(dict(definicoes=defs))+"||").replace("(anterior.p->'comparativo'->'mulheres')||","").replace("(anterior.p->'comparativo')||","")
 tail=tail.replace("'parcial',false","'parcial',mes=12").replace("Jan–Set tem janela de datas completa, mas","Dezembro é parcial e").replace('Jan–Set','Até 16/12').replace('30/09','16/12').replace('CadastrosBR pela data final01/01','Cadastros ativos no Brasil pela data final de 01/01')
 tail+=""" AS payload FROM anterior CROSS JOIN g CROSS JOIN b
 WHERE (SELECT count(*) FROM m)=1 AND (SELECT count(*) FROM pairmonths)=12
 AND (SELECT sum(n26) FROM pairmonths)=(g.p->>'resultados')::bigint AND (SELECT sum(n25) FROM pairmonths)=(b.p->>'resultados')::bigint
 AND (SELECT rows->0->>'divergencias' FROM quality)='0' AND (SELECT rows->0->>'participacoes' FROM quality)=g.p->>'resultados'
 AND (SELECT p->>'corte' FROM pairs)='2026-12-16'
 AND NOT EXISTS(SELECT 1 FROM updates GROUP BY serie,categoria HAVING count(*)>1)
 AND """+' AND\n '.join(f'(SELECT count(*) FROM {alias})=1' for alias in sources)
 return head+mid+body+new+metadata()+tail
def metadata():
 work=read('annual.json')['meta']['edicao_trabalho']
 work.update(aviso='Rascunho interno de 01/01 a 16/12. Última prova de 2026 com conclusões em 13/12. Dezembro parcial nos dois anos.',base_inicial_run=351,base_inicial_celula=251)
 updates={
 'inscricoes':([366,367],'Conferir os preços resumidos e as opções de categoria geral, descontos, kits e lotes. A amostra segue parcial.'),
 'cna':([351],'Validar PCD, modalidade e elegibilidade para ranking nas faixas recalculadas.'),
 'ritmo42':([351,364,405],'Revisar marcações de 5 km como 42 km, revezamentos e provas de MTB cadastradas como rua.'),
 'maratonas':([353,364,405],'Revisar 20 provas com resultado sem percurso correspondente. Seis aguardam a primeira análise.'),
 'q4':([343,464,465,466,467,479],'Outubro e novembro incluídos. Atualizar as coletas até 31/12 nos dois anos e repetir a conferência por prova.')}
 for t in work['temas']:
  if t['id'] in updates:
   ids,detail=updates[t['id']]
   t.update(secao=69,celulas=[ref(i)['celula'] for i in ids],pendencia=detail)
  if t['id']=='q4':t.update(aceite='Corte até 31/12/2026, fontes reconciliadas e comparativos para o mesmo período em 2025.')
  if t['id']=='maratonas': t.update(aceite='Resolver ou justificar as divergências e revisar o Top 10 após a reconciliação.')
  if t['id']=='floripa':t.update(pendencia='Reconciliar 3.608 conclusões na base com 3.592 na RaceTag. Os quadros de desempenho usam a fonte oficial.')
  for k in ['pendencia','aceite']:t[k]=t[k].replace('; ','. ')
 fl=read('base.json')['meta']['maratonas']['floripa']
 fl.update(incorporado_em=cut,nota=notes[353],concluintes_operacionais=3608)
 receipt=read('before.json')['receipt']
 bi=dict(relacao='estudo.fat_perfil_br_2026_20261216_r2',auditoria=ref(465),**{k:receipt[k] for k in ['snapshot_id','source_script_sha256','loaded_at','status']})
 refs=[ref(i) for i in sorted(set(sources.values())|{354,467,3621,3622,3623})]
 refs.append(dict(celula=402,execucao=210,revisao=1,coletado_em=fl['captura']))
 doc=dict(ano=2026,parcial=True,periodo_inicio='2026-01-01',periodo_fim_exclusivo='2026-12-17',corte=cut,contrato_versao=18,geracoes_metodo='proximidade_v2',geracoes_regra=notes[357],estado='rascunho',versao=4,escopo_trimestres=4,metodologia='concluintes_anual_2026_r2',origem='notebook',idades_anual=ref(479,corte=cut),edicao_trabalho=work,notebook_fontes=refs,totais_fontes=dict(resultados=line(343),eventos=line(464)),bi_fonte_versionada=bi,mapeamento=ref(363,corte=cut,destaque_categoria='Provas mapeadas'),maratonas_destaques=ref(353,corte=cut,provas=10,fonte_celula=ref(353)['celula'],fonte_execucao=ref(353)['execucao'],fonte_revisao=ref(353)['revisao']))
 return literal(doc)+f"""||jsonb_build_object(
 'ultima_data_evento',g.p->>'ultima_data_evento','coletado_em',g.p->>'coletado_em',
 'anual_r2',jsonb_build_object('corte','{cut}','pares_execucao',{execution(466)},'pares',(SELECT p FROM pairs),'controle',(SELECT rows->0 FROM quality)),
 'perfil',{literal(ref(361,corte=cut,regra_peso=notes[361]))}||jsonb_build_object('contas',(SELECT max((v->>'contas')::bigint) FROM profile,jsonb_array_elements(rows)v WHERE v->>'ano'='2026')),
 'inscricoes',(SELECT p->'resumo' FROM price)||{literal(ref(366,**period))},
 'inscricoes_geral',(SELECT p->'resumo' FROM general)||{literal(ref(367,**period))},
 'porte',(SELECT p->'edicoes'->'2026'->'resumo' FROM size)||{literal(ref(368,ano=2026,**period))},
 'maratonas',(SELECT jsonb_build_object('eventos',p->'eventos','concluintes',p->'concluintes','top10_concluintes',p->'top10_soma') FROM m)||{literal(ref(353,corte=cut,elegiveis_podio=10,bloqueadas=[],floripa=fl))},
 'maratonas_cadastro',(SELECT p FROM registry)||{literal(ref(364,corte=cut))},
 'maratonas_revisao',(SELECT p FROM revisao)||{literal(ref(405))},
 'maratonas_referencia_externa',(SELECT p FROM ny)||{literal(ref(334))})
"""
def candidate():
 check()
 sql=assembly().strip().rstrip(';')
 assert len(sql)<200000 and '30/09' not in sql
 write(418,sql)
 print(len(sql),flush=True)
 o=cf(cfg(dict(sql=sql))+"""
 safe=new estudo.includes.SqlReadGuard().validate(cfg.sql);
 opts={datasource='runner_dba'};
 transaction {
  queryExecute("SET TRANSACTION READ ONLY",{},opts);
  queryExecute("SET LOCAL ROLE estudo_reader",{},opts);
  queryExecute("SET LOCAL search_path=pg_catalog,public",{},opts);
  queryExecute("SET LOCAL statement_timeout='45s'",{},opts);
  queryExecute("SET LOCAL lock_timeout='2s'",{},opts);
  qry="SELECT payload::text AS doc FROM (" & safe & chr(10) & ") annual_source";
  cfquery(name="test",datasource="runner_dba",timeout=45){writeOutput(preserveSingleQuotes(qry));}
  if(test.recordCount!=1 || !isJSON(test.doc[1]))throw(message="Candidato inválido: " & test.recordCount);
  report={"doc":test.doc[1]};
 }
 """)
 a=json.loads(o['doc']);save('candidate.json',a)
 print(len(o['doc']),len(a['series']),len(a['comparacoes']),a['totais_atuais'],a['conciliacao'])
if __name__=='__main__':candidate()

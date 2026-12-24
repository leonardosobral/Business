from install import *
src=json.loads((W/'annual-before.json').read_text())
assert src['md5']=='331f6762ede00282c9672d1423a11a74' and src['run']==353 and src['versao']==3
old=src['content'].strip()
prefix=old[:old.index('WITH fonte')]
plan=json.loads(old.split("'edicao_trabalho',\n'")[1].split("'::jsonb)) AS payload")[0])
plan['aviso']='Rascunho interno. Idades até 16/12/2026. As outras seções mantêm os respectivos cortes históricos. Confira cada capítulo antes de citar dados.'
ageplan=dict(id='idade_anual',titulo='Idades e cobertura por década',status='Em revisão',secao=69,celulas=[479,473],pendencia='Conferir as provas sem classificação e os intervalos de idade com o DBA. Atualizar a carga após o fechamento de dezembro.',aceite='Denominador completo, recortes reconciliados e uma única faixa por conclusão com idade identificável.')
ageplan['celulas']=[479]
plan['temas'].insert(0,ageplan)
sql=prefix+"""-- Idades com corte próprio. Atualizar o ID e a revisão do congelamento e conferir o aviso após nova carga.
WITH fonte AS (
 SELECT result->'rows'->0->'payload' AS p FROM estudo.notebook_runs
 WHERE id=351 AND cell_id=251 AND cell_version=42 AND frozen AND status='ok' AND NOT truncated AND row_count=1
), idades AS MATERIALIZED (
 SELECT x->>'serie' AS serie,x->>'rotulo' AS rotulo,(x->>'ordem')::int AS ordem,
   x->'contagem' AS contagem,x->'denominador' AS denominador,x->'percentual' AS percentual,
   x->>'corte' AS corte,r.id AS execucao
 FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=378 AND r.cell_id=479 AND r.cell_version=1 AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=42
), definicoes AS (
 SELECT serie,jsonb_build_object('id',serie,'unidade','percentual','casas_decimais',2,
  'status','notebook_em_conciliacao','pagina_pdf',NULL,'filtros',jsonb_build_object('ano',2026,'corte',min(corte)),
  'ressalva','Idade em 31/12. Use nascimento plausível ou intervalo inteiramente contido na faixa. Todas as participações do recorte permanecem no denominador.',
  'valores',jsonb_agg(jsonb_build_object('rotulo',rotulo,'valor',NULL) ORDER BY ordem)) AS dados
 FROM idades GROUP BY serie
), versao AS (
 SELECT min(corte) AS corte,min(execucao) AS execucao FROM idades
 HAVING count(*)=42 AND count(distinct serie)=9 AND count(distinct corte)=1 AND min(corte)='2026-12-16'
), saida AS (
 SELECT p || jsonb_build_object(
 'series', (SELECT jsonb_agg(s ORDER BY ord) FROM jsonb_array_elements(p->'series') WITH ORDINALITY AS itens(s,ord)
            WHERE NOT EXISTS(SELECT 1 FROM definicoes d WHERE d.serie=s->>'id')) ||
           (SELECT jsonb_agg(dados ORDER BY serie) FROM definicoes),
 'comparacoes', (SELECT jsonb_agg(s ORDER BY ord) FROM jsonb_array_elements(p->'comparacoes') WITH ORDINALITY AS itens(s,ord)
                 WHERE NOT EXISTS(SELECT 1 FROM definicoes d WHERE d.serie=s->>'serie')) ||
  (SELECT jsonb_agg(jsonb_build_object('serie',serie,'categoria',rotulo,'status','recalculado',
     'atual',jsonb_build_object('valor',percentual,'contagem',contagem,'denominador',denominador,
       'fonte','Fato anual de 16/12/2026 · célula 479 · execução '||i.execucao,'base_rotulo','Participações até 16/12/2026',
       'populacao','Conclusões homologadas no Brasil, status 0, no recorte selecionado.',
       'nota','As datas de nascimento foram consultadas pelo ID do resultado na execução. As categorias da prova vêm da carga anual.'))
       ORDER BY serie,ordem) FROM idades i),
 'meta',p->'meta' || jsonb_build_object('idades_anual',jsonb_build_object('corte',v.corte,'execucao',v.execucao),
 'edicao_trabalho','"""+json.dumps(plan,ensure_ascii=False).replace("'","''")+"""'::jsonb)) AS payload
 FROM fonte CROSS JOIN versao v
)
SELECT payload FROM saida"""
sql=sql.replace("WITH ORDINALITY AS itens(s,ord)","WITH ORDINALITY AS itens(s,ord)")
# Give the ordinality columns their default names to keep the notebook guard's CTE rules.
sql=sql.replace("jsonb_agg(s ORDER BY ord)","jsonb_agg(itens.value ORDER BY itens.ordinality)").replace("AS itens(s,ord)","AS itens").replace("d.serie=s->>","d.serie=itens.value->>")
(B/'_codex/sql/2026-12-16_anual_saida_idades.sql').write_text(sql+'\n')

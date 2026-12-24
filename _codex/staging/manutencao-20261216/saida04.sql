-- Rascunho anual 2026. Uma única base de consultas: o caderno Estudo e publicação.
-- Não copia as queries analíticas nem altera as prévias pública/profissional Q3.
-- Depois de revisar e congelar os recortes, altere a referência de fonte abaixo
-- para um pacote compatível; preserve os cortes reais de cada indicador.
-- Executar + congelar esta célula atualiza SOMENTE o rascunho interno do anual.
-- Idades com corte próprio. Atualizar o ID e a revisão do congelamento e conferir o aviso após nova carga.
WITH fonte AS (
 SELECT result->'rows'->0->'payload' AS p FROM estudo.notebook_runs
 WHERE id=351 AND cell_id=251 AND cell_version=42 AND frozen AND status='ok' AND NOT truncated AND row_count=1
), idades AS MATERIALIZED (
 SELECT x->>'serie' AS serie,x->>'rotulo' AS rotulo,(x->>'ordem')::int AS ordem,
   x->'contagem' AS contagem,x->'denominador' AS denominador,x->'percentual' AS percentual,
   x->>'corte' AS corte,r.id AS execucao
 FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=411 AND r.cell_id=479 AND r.cell_version=2 AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=42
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
 'series', (SELECT jsonb_agg(itens.value ORDER BY itens.ordinality) FROM jsonb_array_elements(p->'series') WITH ORDINALITY AS itens
            WHERE NOT EXISTS(SELECT 1 FROM definicoes d WHERE d.serie=itens.value->>'id')) ||
           (SELECT jsonb_agg(dados ORDER BY serie) FROM definicoes),
 'comparacoes', (SELECT jsonb_agg(itens.value ORDER BY itens.ordinality) FROM jsonb_array_elements(p->'comparacoes') WITH ORDINALITY AS itens
                 WHERE NOT EXISTS(SELECT 1 FROM definicoes d WHERE d.serie=itens.value->>'serie')) ||
  (SELECT jsonb_agg(jsonb_build_object('serie',serie,'categoria',rotulo,'status','recalculado',
     'atual',jsonb_build_object('valor',percentual,'contagem',contagem,'denominador',denominador,
       'fonte','Ativos até 16/12/2026 · célula 479 · execução '||i.execucao,'base_rotulo','Participações até 16/12/2026',
       'populacao','Provas ativas no Brasil, sem as cópias confirmadas na execução 393. Conclusões homologadas com status 0.',
       'nota','Nascimento e categorias conferidos na origem para o calendário ativo da carga de 16/12.'))
       ORDER BY serie,ordem) FROM idades i),
 'meta',p->'meta' || jsonb_build_object('idades_anual',jsonb_build_object('corte',v.corte,'execucao',v.execucao),
 'edicao_trabalho','{"edicao": "anual-2026", "estado": "rascunho_interno", "periodo_alvo_inicio": "2026-01-01", "periodo_alvo_fim": "2026-12-31", "base_inicial_run": 351, "base_inicial_celula": 251, "aviso": "Rascunho interno. Idades nos eventos ativos até 16/12/2026. As outras seções mantêm os respectivos cortes históricos. Confira cada capítulo antes de citar dados.", "temas": [{"id": "idade_anual", "titulo": "Idades e cobertura por década", "status": "Em revisão", "secao": 69, "celulas": [479], "pendencia": "Conferir as provas sem classificação e os intervalos de idade com o DBA. Atualizar a carga após o fechamento de dezembro.", "aceite": "Denominador completo, recortes reconciliados e uma única faixa por conclusão com idade identificável."}, {"id": "inscricoes", "titulo": "Preços de inscrição, kits e lotes", "status": "Em revisão", "secao": 58, "celulas": [336, 340, 366, 367], "pendencia": "Ampliar a amostra de categoria geral; separar descontos, kids, kits e lotes; reconciliar preço resumido e opções.", "aceite": "Menor preço geral capturado por prova; mediana e cobertura explícitas. Taxas e descontos identificados antes de concluir."}, {"id": "cna", "titulo": "Faixas Corrida no Ar", "status": "Em revisão", "secao": 57, "celulas": [351], "pendencia": "Conferir flags PCD, modalidade e elegibilidade para ranking antes de recalcular as faixas.", "aceite": "População homogênea documentada e exclusões auditadas; uma faixa por resultado."}, {"id": "ritmo42", "titulo": "Ritmo nacional dos 42 km", "status": "Em revisão", "secao": 57, "celulas": [351, 404, 405], "pendencia": "Corrigir resultados de 5 km rotulados como 42 km e eventos MTB cadastrados como rua.", "aceite": "Validar a distância efetiva do resultado; congelar nova distribuição e conferir casos divergentes."}, {"id": "maratonas", "titulo": "Cadastro e universo das maratonas", "status": "Em revisão", "secao": 57, "celulas": [404, 405], "pendencia": "Revisar os 16 cadastros sem percurso correspondente e separar calendário, coleta e elegibilidade.", "aceite": "Resolver ou justificar cada divergência. O Top 10 revisado, inclusive Floripa, já permanece no Q3."}, {"id": "floripa", "titulo": "Floripa — importação operacional", "status": "Acompanhar", "secao": 61, "celulas": [401, 402], "pendencia": "Recolher/corrigir a importação operacional; desempenho do estudo já recuperado da RaceTag.", "aceite": "Conferir população 42K geral/elite e tempo líquido antes de trocar a fonte congelada."}, {"id": "q4", "titulo": "Quarto trimestre e fechamento anual", "status": "Aguardando período", "secao": 57, "celulas": [343, 350, 351, 353, 357, 378, 384, 387], "pendencia": "Incluir outubro–dezembro e refazer os comparativos com o mesmo período em 2025.", "aceite": "Corte até 31/12/2026, coletas por bloco e comparativos equivalentes; não apresentar o Q3 como ano completo."}, {"id": "verticais", "titulo": "Novos recortes e estudos verticais", "status": "Backlog", "secao": 59, "celulas": [339], "pendencia": "Priorizar hipóteses de conteúdo da referência Ticket Sports e possíveis verticais.", "aceite": "Definir pergunta, população e fonte disponível antes de prometer um novo capítulo."}]}'::jsonb)) AS payload
 FROM fonte CROSS JOIN versao v
)
SELECT payload FROM saida

-- 04 · Concluintes, status e tempos | Diagnóstico de 2026, apenas eventos ativos. Somente leitura. Até o corte de Brasília.
-- r06 a r08 estão fora do panorama. As outras regras usam status 0, homologado e concluinte. Nenhuma identificação individual.
-- Cada regra tem o total integral repetido em todos os lotes. Não somar as regras.
WITH janela AS (
 SELECT DATE '2026-01-01' AS inicio, least((now() AT TIME ZONE 'America/Sao_Paulo')::date,DATE '2026-12-31') AS corte
), eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.cod_cidade,e.id_localidade,e.data_final,e.data_inicial,
        e.tipo_corrida,e.ativo,e.status_evento,e.organizador,e.tag,e.url_resultado,e.url_inscricao,e.url_hotsite,
        e.valor_inscricao,e.resultado_completo,e.id_agrega_evento
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN j.inicio AND j.corte
), blocos AS (
 SELECT r.id_evento,r.modalidade,r.nome_categoria, count(*) AS total,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS concl,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND CASE
     WHEN upper(r.nome) LIKE ANY (ARRAY['%DQ%','%DSQ%','%DNF%','%DNS%','%OTL%','%DESCLASSIFICAD%'])
     THEN r.nome ~* '\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M' ELSE false END) AS sinal_nome,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.tempo_total IS NULL) AS sem_tempo,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.tempo_total=TIME '00:00:00') AS zerado,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.tempo_total>TIME '00:00:00' AND r.tempo_bruto>TIME '00:00:00' AND r.tempo_total>r.tempo_bruto) AS invertido,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.sexo='W') AS w,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND coalesce(r.sexo,'') NOT IN ('F','M','W')) AS outro_sexo,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.pcd IS NOT TRUE) AS sem_marca,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS NOT TRUE) AS sem_homologacao,
   count(*) FILTER(WHERE r.concluinte IS TRUE AND r.status_final IS DISTINCT FROM 0) AS contradicao,
   count(*) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS NOT TRUE) AS nao_concluiu
 FROM public.tb_resultados r JOIN eventos e USING(id_evento) GROUP BY 1,2,3
), grupos AS (
 SELECT id_evento,sum(concl) AS concluintes,sum(sem_tempo) AS sem_tempo,sum(zerado) AS zerado,sum(invertido) AS invertido,
   sum(w) AS w,sum(outro_sexo) AS outro_sexo,sum(sem_homologacao) AS sem_homologacao,sum(contradicao) AS contradicao,sum(nao_concluiu) AS nao_concluiu,
   -- Se o grupo já está sinalizado, contar as conclusões uma única vez.
   sum(CASE WHEN concat_ws(' ',modalidade,nome_categoria) ~* '\m(DSQ|DQ|DNF|DNS|OTL|DESCLASSIFICAD[OA])\M' THEN concl ELSE sinal_nome END) AS dsq,
   sum(sem_marca) FILTER(WHERE concat_ws(' ',modalidade,nome_categoria) ~* '\m(PCD|ACD|PNE|CADEIRANTE|HAND[ -]?BIKE)\M') AS pcd
 FROM blocos GROUP BY 1
), base AS MATERIALIZED (
 SELECT e.id_evento AS chave,e.nome_evento,e.data_final,g.* FROM grupos g JOIN eventos e USING(id_evento)
),
regras(codigo,regra,nivel,acao) AS (
 VALUES ('r01','Tempo líquido zerado','BLOQUEIO','Conferir o arquivo da cronometragem e a coluna importada.'),
    ('r02','Tempo líquido ausente','BLOQUEIO','Recuperar o tempo oficial ou documentar provas sem medição.'),
    ('r03','Tempo líquido maior que o bruto','REVISÃO','Checar troca de colunas e arredondamento.'),
    ('r04','Sexo registrado como W','BLOQUEIO','Confirmar convenção de origem antes de normalizar a codificação.'),
    ('r05','Sexo ausente ou outro código','REVISÃO','Conferir o código da fonte sem inferir sexo pelo nome.'),
    ('r06','Concluinte com outra situação final','REVISÃO','Conferir conflito de status fora do total oficial.'),
    ('r07','Status 0 sem homologação','REVISÃO','Verificar a homologação. As linhas ainda não integram o panorama.'),
    ('r08','Status 0 homologado sem conclusão','REVISÃO','Checar a marca de conclusão com a cronometragem.'),
    ('r09','Indício de desclassificação, ausência ou não conclusão no nome, modalidade ou categoria','REVISÃO','Conferir a classificação oficial, inclusive possíveis siglas no nome. Preservar a origem e registrar a decisão no estudo.'),
    ('r10','Modalidade ou categoria especial sem marcação','REVISÃO','Conferir classificação da prova. Não deduzir deficiência de uma pessoa pelo texto.')
), ocorrencias AS (
 SELECT b.chave AS ref, r.codigo, CASE r.codigo
      WHEN 'r01' THEN b.zerado
      WHEN 'r02' THEN b.sem_tempo
      WHEN 'r03' THEN b.invertido
      WHEN 'r04' THEN b.w
      WHEN 'r05' THEN b.outro_sexo
      WHEN 'r06' THEN b.contradicao
      WHEN 'r07' THEN b.sem_homologacao
      WHEN 'r08' THEN b.nao_concluiu
      WHEN 'r09' THEN b.dsq
      WHEN 'r10' THEN b.pcd
      ELSE 0 END AS n
 FROM base b CROSS JOIN regras r
), fila AS (
 SELECT f.codigo, f.n, CASE WHEN f.codigo IN ('r06','r07','r08') THEN 0 ELSE f.n END AS peso, jsonb_build_object('id_evento',b.id_evento,'prova',b.nome_evento,'data',b.data_final,'conclusoes',b.concluintes,'afetados',f.n) AS item,
        row_number() OVER(PARTITION BY f.codigo ORDER BY CASE WHEN f.codigo IN ('r06','r07','r08') THEN 0 ELSE f.n END DESC NULLS LAST,b.id_evento) AS pos
 FROM base b JOIN ocorrencias f ON b.chave=f.ref WHERE f.n>0
), lotes AS (
 SELECT codigo, 1+(pos-1)/80 AS lote, sum(n) AS qtd,sum(peso) AS peso,
        jsonb_agg(item ORDER BY pos) AS itens
 FROM fila GROUP BY codigo,1+(pos-1)/80
)
SELECT r.codigo,r.regra,r.nivel,'resultados' AS unidade,
       coalesce(sum(l.qtd) OVER(PARTITION BY r.codigo),0)::bigint AS total,
       sum(l.peso) OVER(PARTITION BY r.codigo)::bigint AS impacto,
       r.acao,j.corte,coalesce(l.lote,1) AS lote,coalesce(l.itens,'[]'::jsonb) AS itens
FROM regras r CROSS JOIN janela j LEFT JOIN lotes l USING(codigo)
ORDER BY r.codigo,l.lote

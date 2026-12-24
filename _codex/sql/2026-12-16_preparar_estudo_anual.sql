-- Brasil que Corre Provas 2026 | carga anual interna | versão 2026-12-16
-- Provas com data final de 01/01/2026 até 16/12/2026 inclusive. Sem publicação.
-- EXECUTAR INTEIRO EM NOVA CONEXÃO DO DATAGRIP, sem transação pendente.
-- Uma aba nova pode compartilhar conexão. O teste de isolamento não detecta
-- transação anterior já em REPEATABLE READ. Se ocorrer erro, executar ROLLBACK.
-- O corte limita a data das provas. A base é observada no instante da execução.
-- A versão é nova, sem troca de views existentes. Reexecutar com este nome falha.
-- Origem: notebook, célula 458 rev. 1 (MD5 5f291c05131e805c1706d7d12b9cf11e).
-- Gerador: _codex/staging/anual-20261216-carga/build.py.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL search_path=pg_catalog,public;
SET LOCAL standard_conforming_strings=on;
SET LOCAL TIME ZONE 'America/Sao_Paulo';
SET LOCAL lock_timeout='3s';
SET LOCAL statement_timeout='30min';

DO $preflight$
BEGIN
 IF current_setting('transaction_isolation') IS DISTINCT FROM 'repeatable read' THEN
   RAISE EXCEPTION 'Use uma nova conexão com REPEATABLE READ';
 END IF;
 IF NOT pg_try_advisory_xact_lock(9282026,1216) THEN
   RAISE EXCEPTION 'Carga anual em curso';
 END IF;
 IF current_date < DATE '2026-12-16' THEN
   RAISE EXCEPTION 'Data de corte ainda não atingida';
 END IF;
 IF EXISTS (SELECT 1 FROM (VALUES
       ('estudo.fat_perfil_br_2026_20261216'),
       ('estudo.fat_perfil_br_2026_20261216_audit'),
       ('estudo.edicoes_2025_2026_20261216'),
       ('estudo.vwbi_perfil_br_2026_20261216'),
       ('estudo.vw_resultados_2026_20261216'),
       ('estudo.vw_resultados_comparativo_2025_2026_20261216')
    ) t(nome) WHERE to_regclass(nome) IS NOT NULL) THEN
   RAISE EXCEPTION 'Versão já existente. Não sobrescrever dados anteriores';
 END IF;
 IF NOT EXISTS(SELECT 1 FROM estudo.notebook_cells WHERE id=458 AND version=1
     AND NOT archived AND md5(content)='5f291c05131e805c1706d7d12b9cf11e') THEN
   RAISE EXCEPTION 'A rotina de referência do notebook mudou. Revisar a célula 458';
 END IF;
 IF EXISTS(SELECT 1 FROM (SELECT 'tbbi_dim_data' AS dimension,count(*) AS duplicate_keys FROM (SELECT id_data FROM public.tbbi_dim_data WHERE id_data IS NOT NULL GROUP BY id_data HAVING count(*)>1)d
 UNION ALL SELECT 'tbbi_dim_localidade' AS dimension,count(*) AS duplicate_keys FROM (SELECT id_localidade FROM public.tbbi_dim_localidade WHERE id_localidade IS NOT NULL GROUP BY id_localidade HAVING count(*)>1)d
 UNION ALL SELECT 'tbbi_dim_geracoes' AS dimension,count(*) AS duplicate_keys FROM (SELECT id_geracao FROM public.tbbi_dim_geracoes WHERE id_geracao IS NOT NULL GROUP BY id_geracao HAVING count(*)>1)d
 UNION ALL SELECT 'tbbi_dim_faixas' AS dimension,count(*) AS duplicate_keys FROM (SELECT id_faixa FROM public.tbbi_dim_faixas WHERE id_faixa IS NOT NULL GROUP BY id_faixa HAVING count(*)>1)d
 UNION ALL SELECT 'tbbi_dim_cbat_categorias' AS dimension,count(*) AS duplicate_keys FROM (SELECT id_cbat_categoria FROM public.tbbi_dim_cbat_categorias WHERE id_cbat_categoria IS NOT NULL GROUP BY id_cbat_categoria HAVING count(*)>1)d
 UNION ALL SELECT 'tbbi_dim_organizacao_2026' AS dimension,count(*) AS duplicate_keys FROM (SELECT id_organizacao FROM public.tbbi_dim_organizacao_2026 WHERE id_organizacao IS NOT NULL GROUP BY id_organizacao HAVING count(*)>1)d
 UNION ALL SELECT 'tbbi_dim_cronometragem' AS dimension,count(*) AS duplicate_keys FROM (SELECT id_cronometragem FROM public.tbbi_dim_cronometragem WHERE id_cronometragem IS NOT NULL GROUP BY id_cronometragem HAVING count(*)>1)d
 ) d WHERE duplicate_keys>0) THEN RAISE EXCEPTION 'IDs duplicados nas dimensões; left join poderia multiplicar linhas'; END IF;
 IF EXISTS(SELECT data_referencia FROM public.tbbi_dim_data WHERE data_referencia IS NOT NULL
            GROUP BY data_referencia HAVING count(*)>1) THEN
   RAISE EXCEPTION 'Data de referência duplicada na dimensão';
 END IF;
END;
$preflight$;

-- Guardas dos classificadores e dos contratos reais dos leitores, relidos em 16/12.
CREATE TEMP TABLE _bqc_contract ON COMMIT DROP AS
SELECT * FROM (VALUES
    ('function', 'public.get_id_categoria_cbat(int4range)', 'aa6fe20f75af7d049cc0cb1bb49fbfc5'),
    ('function', 'public.get_id_dim_faixa(numeric,time without time zone)', '547a306bfba2b1bd9fe072b76869608d'),
    ('function', 'public.get_id_geracao(int4range,integer)', '4ceab31871e33e5eb841c16d6e37cd82'),
    ('function', 'public.get_id_geracao(int4range,integer,date,date)', '221972b658c5e11554e75a9b361da415'),
    ('view', 'estudo.vwbi_perfil_br_2026', '5960d1f7eebb55b41f3211ea7e3d71c4'),
    ('view', 'estudo.vw_resultados_2026', '5524665b7c60ed7455fceb7d36b56aca'),
    ('view', 'estudo.vw_resultados_comparativo_2025_2026', '5d6c7b6d81cbbe774e0963e6e8ab65fb'),
    ('view', 'public.vwbi_fat_perfil_br_2026', 'fddd821daa89826c4284eb5a81b954d0')
) AS c(kind,name,expected);
DO $contract$
DECLARE bad text;
BEGIN
 SELECT name INTO bad FROM _bqc_contract
 WHERE expected IS DISTINCT FROM CASE kind
   WHEN 'function' THEN md5(pg_get_functiondef(to_regprocedure(name)))
   WHEN 'view' THEN md5(pg_get_viewdef(to_regclass(name),true)) END LIMIT 1;
 IF FOUND THEN RAISE EXCEPTION 'Revisar objeto ausente ou alterado antes da carga: %',bad; END IF;
END;
$contract$;

-- Congela os dados de edição para refazer o pareamento das células 383 e 384.
-- Os calendários completos dos dois anos permitem detectar mais de uma prova
-- com a mesma chave no ano. Na comparação usar apenas na_janela nos dois lados.
-- Para inventário do ano anterior, usar ano=2025 sem o filtro de janela.
-- Nunca atribuir resultado a uma prova de 2026 posterior ao corte.
CREATE TABLE estudo.edicoes_2025_2026_20261216 AS
WITH eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.data_final,extract(year FROM e.data_final)::int AS ano,
   e.cidade,e.estado,e.tipo_corrida,e.id_agrega_evento,a.tipo_agregacao,e.resultado_completo,
   e.ativo,e.ranking,e.cod_cidade,
   CASE WHEN e.data_final<DATE '2026-01-01' THEN e.data_final<=DATE '2025-12-16'
        ELSE e.data_final<=DATE '2026-12-16' END AS na_janela
 FROM public.tb_evento_corridas e LEFT JOIN public.tb_agrega_eventos a USING(id_agrega_evento)
 WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2027-01-01'
), distancias AS (
 SELECT r.id_evento,r.percurso,count(*) AS registros_coletados,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS concluintes,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.sexo='F') AS feminino,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.origem_resultado='oficial') AS origem_oficial
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE e.ano=2025 OR e.na_janela
 GROUP BY r.id_evento,r.percurso
), totais AS (
 SELECT id_evento,sum(registros_coletados)::bigint AS registros_coletados,
   sum(concluintes)::bigint AS concluintes,sum(feminino)::bigint AS feminino,
   sum(origem_oficial)::bigint AS origem_oficial,
   jsonb_agg(jsonb_build_object('percurso',percurso,'concluintes',concluintes) ORDER BY percurso)
     FILTER (WHERE concluintes>0) AS percursos
 FROM distancias GROUP BY id_evento
), processamento AS (
 SELECT p.id_evento,count(*) FILTER (WHERE p.erro_execucao IS TRUE) AS processamentos_com_erro
 FROM public.tb_resultados_processa p JOIN eventos e USING(id_evento)
 WHERE e.ano=2025 OR e.na_janela
 GROUP BY p.id_evento
)
SELECT e.*,
  CASE WHEN e.ano=2025 OR e.na_janela THEN coalesce(t.registros_coletados,0) END AS registros_coletados,
  nullif(t.concluintes,0) AS concluintes,
  CASE WHEN t.concluintes>0 THEN t.feminino END AS feminino,
  CASE WHEN t.concluintes>0 THEN t.origem_oficial END AS origem_oficial,
  t.percursos,p.processamentos_com_erro
FROM eventos e LEFT JOIN totais t USING(id_evento) LEFT JOIN processamento p USING(id_evento);
CREATE UNIQUE INDEX ON estudo.edicoes_2025_2026_20261216(id_evento);
ANALYZE estudo.edicoes_2025_2026_20261216;

-- Projeção BI original. A dimensão usa data_inicial. O corte, os totais
-- mensais e a geração usam data_final. Sem veto global por idade, sexo,
-- homologação do evento, modalidade, deficiência, distância ou tempo.
CREATE TEMP TABLE _bqc_normalized ON COMMIT DROP AS
WITH fonte AS (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,
   r.idade_range,r.data_nascimento,r.id_usuario,r.pcd,r.homologado AS resultado_homologado,
   e.data_final,e.data_inicial,e.estado,e.cidade,e.organizador,e.homologado AS evento_homologado
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e ON e.id_evento=r.id_evento
 WHERE e.pais='BR' AND e.data_final>=DATE '2026-01-01' AND e.data_final<=DATE '2026-12-16'
   AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE
), lookup_data AS (
 SELECT data_referencia,min(id_data) AS id_data FROM public.tbbi_dim_data GROUP BY data_referencia
), lookup_local AS (
 SELECT upper(estado) AS estado,upper(nome_cidade) AS cidade,min(id_localidade) AS id_localidade
 FROM public.tbbi_dim_localidade GROUP BY upper(estado),upper(nome_cidade)
), lookup_org AS (
 SELECT nome_original,min(id_organizacao) AS id_organizacao
 FROM public.tbbi_dim_organizacao_2026 GROUP BY nome_original
), lookup_crono AS (
 SELECT id_evento,min(id_fornecedor) AS id_cronometrador
 FROM public.tb_evento_corridas_fornecedores WHERE id_fornecedor_tipo=2 GROUP BY id_evento
), lookup_strava AS (
 SELECT id,min(strava_id) AS id_atleta_strava FROM public.tb_usuarios WHERE id<>0 GROUP BY id
)
SELECT row_number() OVER(ORDER BY r.id_resultado)::integer AS id_fat_perfil_br_2026,
 dd.id_data,
 coalesce(dl.id_localidade,0) AS id_localidade,
 r.id_evento,
 coalesce(org.id_organizacao,0) AS id_organizador,
 coalesce(cr.id_cronometrador,0) AS id_cronometrador,
 r.id_resultado,
 public.get_id_geracao(r.idade_range,extract(year FROM r.data_final)::integer,
                      r.data_nascimento,r.data_final) AS id_geracao,
 public.get_id_categoria_cbat(r.idade_range) AS id_cbat_categoria,
 public.get_id_dim_faixa(r.percurso,r.tempo_total) AS id_faixa,
 r.data_final AS data_evento,r.percurso,r.sexo,r.tempo_total,r.idade_range,r.id_usuario,
 st.id_atleta_strava,r.pcd,r.evento_homologado,r.resultado_homologado
FROM fonte r
LEFT JOIN lookup_data dd ON dd.data_referencia=r.data_inicial
LEFT JOIN lookup_local dl ON dl.estado=upper(r.estado) AND dl.cidade=upper(r.cidade)
LEFT JOIN lookup_org org ON org.nome_original=r.organizador
LEFT JOIN lookup_crono cr ON cr.id_evento=r.id_evento
LEFT JOIN lookup_strava st ON st.id=r.id_usuario AND r.id_usuario<>0;
CREATE UNIQUE INDEX ON _bqc_normalized(id_resultado);
ANALYZE _bqc_normalized;
DO $source$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM _bqc_normalized) THEN RAISE EXCEPTION 'Fonte vazia'; END IF;
 IF EXISTS (SELECT 1 FROM _bqc_normalized WHERE id_resultado IS NULL OR length(sexo)>1) THEN
   RAISE EXCEPTION 'Resultado sem ID ou sexo incompatível com varchar(1)';
 END IF;
END;
$source$;

-- Uma única escrita, conferida por mês. Evita duplicar a fonte bruta em disco
-- e reler a projeção inteira a cada mês. Só há um COMMIT, ao fim da carga.
CREATE TABLE estudo.fat_perfil_br_2026_20261216 (
 id_fat_perfil_br_2026 integer PRIMARY KEY,
 id_data integer,
 id_localidade integer,
 id_evento integer,
 id_organizador integer,
 id_cronometrador integer,
 id_resultado integer,
 id_geracao integer,
 id_cbat_categoria integer,
 id_faixa integer,
 data_evento date,
 percurso numeric,
 sexo varchar(1),
 tempo_total time without time zone,
 idade_range int4range,
 id_usuario integer,
 id_atleta_strava integer,
 pcd boolean,
 evento_homologado boolean,
 resultado_homologado boolean
);
INSERT INTO estudo.fat_perfil_br_2026_20261216 (
 id_fat_perfil_br_2026,id_data,id_localidade,id_evento,id_organizador,id_cronometrador,id_resultado,id_geracao,id_cbat_categoria,id_faixa,data_evento,percurso,sexo,tempo_total,idade_range,id_usuario,id_atleta_strava,pcd,evento_homologado,resultado_homologado
)
SELECT id_fat_perfil_br_2026,id_data,id_localidade,id_evento,id_organizador,id_cronometrador,id_resultado,id_geracao,id_cbat_categoria,id_faixa,data_evento,percurso,sexo,tempo_total,idade_range,id_usuario,id_atleta_strava,pcd,evento_homologado,resultado_homologado
FROM _bqc_normalized;
CREATE UNIQUE INDEX ON estudo.fat_perfil_br_2026_20261216(id_resultado);
CREATE INDEX ON estudo.fat_perfil_br_2026_20261216(id_evento);
CREATE INDEX ON estudo.fat_perfil_br_2026_20261216(data_evento);
ANALYZE estudo.fat_perfil_br_2026_20261216;

-- Os IDs, medidas e chaves da fato ficam congelados. Rótulos de dimensões e
-- campos operacionais complementares de resultados seguem a fonte por ID.
CREATE VIEW estudo.vwbi_perfil_br_2026_20261216 AS
SELECT tbbi_fat_perfil_br_2026.id_fat_perfil_br_2026,
    tbbi_fat_perfil_br_2026.id_evento,
    tbbi_fat_perfil_br_2026.id_resultado,
    tbbi_fat_perfil_br_2026.data_evento,
    tbbi_fat_perfil_br_2026.percurso,
    tbbi_fat_perfil_br_2026.sexo,
    tbbi_fat_perfil_br_2026.tempo_total,
    EXTRACT(epoch FROM tbbi_fat_perfil_br_2026.tempo_total)::integer AS tempo_total_segundos,
    tbbi_fat_perfil_br_2026.idade_range,
    tbbi_fat_perfil_br_2026.id_usuario,
    tbbi_fat_perfil_br_2026.id_atleta_strava,
    tbbi_fat_perfil_br_2026.pcd,
    tbbi_fat_perfil_br_2026.evento_homologado,
    tbbi_fat_perfil_br_2026.resultado_homologado,
    dd.id_data,
    dd.data_referencia,
    dd.ano,
    dd.mes,
    dd.mes_extenso,
    dd.dia,
    dd.dia_do_ano,
    dd.dia_da_semana,
    dd.semana_calendario,
    dd.data_formatada,
    dd.trimestre,
    dd.trimestre_ano,
    dd.mes_ano,
    dd.ano_semana_calendario,
    dd.tipo_dia_semana,
    dd.feriado_nacional,
    dd.calendario_inicio_semana,
    dd.calendario_final_semana,
    tbbi_fat_perfil_br_2026.id_localidade,
    dl.nome_pais,
    dl.regiao,
    dl.estado,
    dl.nome_estado,
    dl.nome_cidade,
    dl.capital,
    dl.id_paises_iso3166,
    dg.id_geracao,
    dg.nome_geracao,
    df.id_faixa,
    df.nome_faixa,
    dfc.id_cbat_categoria,
    dfc.nome_cbat_categoria,
    ni.id_organizacao,
    ni.agrupamento,
    ni.nome_padrao,
    ni.nome_original,
    dc.id_cronometragem,
    dc.nome_cronometragem
   FROM estudo.fat_perfil_br_2026_20261216 AS tbbi_fat_perfil_br_2026
     LEFT JOIN public.tbbi_dim_data dd ON dd.id_data = tbbi_fat_perfil_br_2026.id_data
     LEFT JOIN public.tbbi_dim_localidade dl ON dl.id_localidade = tbbi_fat_perfil_br_2026.id_localidade
     LEFT JOIN public.tbbi_dim_geracoes dg ON dg.id_geracao = tbbi_fat_perfil_br_2026.id_geracao
     LEFT JOIN public.tbbi_dim_faixas df ON df.id_faixa = tbbi_fat_perfil_br_2026.id_faixa
     LEFT JOIN public.tbbi_dim_cbat_categorias dfc ON dfc.id_cbat_categoria = tbbi_fat_perfil_br_2026.id_cbat_categoria
     LEFT JOIN public.tbbi_dim_organizacao_2026 ni ON ni.id_organizacao = tbbi_fat_perfil_br_2026.id_organizador
     LEFT JOIN public.tbbi_dim_cronometragem dc ON dc.id_cronometragem = tbbi_fat_perfil_br_2026.id_cronometrador;

CREATE VIEW estudo.vw_resultados_2026_20261216 AS
SELECT v.id_resultado,
    r.num_peito,
    r.nome,
    r.data_nascimento,
    v.id_evento,
    r.modalidade,
    r.pace,
    v.percurso,
    v.sexo::character varying AS sexo,
    r.tempo_bruto,
    v.tempo_total,
    r.classificacao_categoria,
    r.classificacao_sexo,
    r.classificacao_total,
    r.velocidade_media,
    r.equipe,
    r.nome_categoria,
    v.id_usuario,
    r.id_categoria,
    v.resultado_homologado AS homologado,
    r.concluinte,
    r.chave_processamento,
    r.chave_verificacao,
    r.nacionalidade,
    r.status_final,
    r.hora_largada,
    r.tempo_f1_categoria,
    r.tempo_f1_sexo,
    r.tempo_f1_total,
    r.posicao_ranking,
    r.classificacao_pais,
    v.pcd,
    r.nome_full_text,
    v.idade_range,
    r.nome_normalizado,
    r.origem_resultado
   FROM estudo.vwbi_perfil_br_2026_20261216 v
     LEFT JOIN public.tb_resultados r ON r.id_resultado = v.id_resultado
  WHERE v.data_evento >= '2026-01-01'::date AND v.data_evento <= '2026-12-16'::date;

-- Contrato original da comparação: 2025 BR completo e operacional, sem
-- filtro de elegibilidade, e a fato elegível de 2026 com complemento vivo.
-- Usar os agregados congelados de edições para comparar volumes com o mesmo
-- corte. Não dividir os totais crus desta view, que têm populações distintas.
CREATE VIEW estudo.vw_resultados_comparativo_2025_2026_20261216 AS
 SELECT r.id_resultado,
    r.num_peito,
    r.nome,
    r.data_nascimento,
    r.id_evento,
    r.modalidade,
    r.pace,
    r.percurso,
    r.sexo,
    r.tempo_bruto,
    r.tempo_total,
    r.classificacao_categoria,
    r.classificacao_sexo,
    r.classificacao_total,
    r.velocidade_media,
    r.equipe,
    r.nome_categoria,
    r.id_usuario,
    r.id_categoria,
    r.homologado,
    r.concluinte,
    r.chave_processamento,
    r.chave_verificacao,
    r.nacionalidade,
    r.status_final,
    r.hora_largada,
    r.tempo_f1_categoria,
    r.tempo_f1_sexo,
    r.tempo_f1_total,
    r.posicao_ranking,
    r.classificacao_pais,
    r.pcd,
    r.nome_full_text,
    r.idade_range,
    r.nome_normalizado,
    r.origem_resultado
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2026-01-01'
 UNION ALL
 SELECT * FROM estudo.vw_resultados_2026_20261216;

DO $validate$
DECLARE fact_rows bigint;
BEGIN
 IF EXISTS (
   SELECT 1 FROM (VALUES
   ('estudo.vwbi_perfil_br_2026','estudo.vwbi_perfil_br_2026_20261216'),
   ('estudo.vw_resultados_2026','estudo.vw_resultados_2026_20261216'),
   ('estudo.vw_resultados_comparativo_2025_2026','estudo.vw_resultados_comparativo_2025_2026_20261216')
   ) p(old_name,new_name)
   CROSS JOIN LATERAL (SELECT jsonb_agg(jsonb_build_array(attnum,attname,atttypid,atttypmod,attcollation) ORDER BY attnum) AS signature
     FROM pg_attribute WHERE attrelid=to_regclass(p.old_name) AND attnum>0 AND NOT attisdropped) o
   CROSS JOIN LATERAL (SELECT jsonb_agg(jsonb_build_array(attnum,attname,atttypid,atttypmod,attcollation) ORDER BY attnum) AS signature
     FROM pg_attribute WHERE attrelid=to_regclass(p.new_name) AND attnum>0 AND NOT attisdropped) v
   WHERE o.signature IS DISTINCT FROM v.signature
 ) THEN RAISE EXCEPTION 'Contrato de colunas das views divergente'; END IF;
 IF EXISTS (
   SELECT 1 FROM estudo.fat_perfil_br_2026_20261216 f FULL JOIN _bqc_normalized n USING(id_resultado)
   WHERE ROW(f.*) IS DISTINCT FROM ROW(n.*)
 ) THEN RAISE EXCEPTION 'Divergência de IDs, campos ou flags na carga'; END IF;
 SELECT count(*) INTO fact_rows FROM estudo.fat_perfil_br_2026_20261216;
 IF (SELECT count(*) FROM estudo.vwbi_perfil_br_2026_20261216)<>fact_rows OR
    (SELECT count(*) FROM estudo.vw_resultados_2026_20261216)<>fact_rows THEN
   RAISE EXCEPTION 'Perda ou multiplicação de IDs nos adaptadores';
 END IF;
 IF EXISTS (
   WITH por_prova AS (
    SELECT id_evento,data_evento,count(*) AS total FROM estudo.fat_perfil_br_2026_20261216 GROUP BY id_evento,data_evento
   ), calendario AS (
    SELECT id_evento,data_final AS data_evento,concluintes FROM estudo.edicoes_2025_2026_20261216
    WHERE ano=2026 AND na_janela AND concluintes>0
   )
   SELECT 1 FROM por_prova f FULL JOIN calendario c USING(id_evento,data_evento)
   WHERE f.total IS DISTINCT FROM c.concluintes
 ) THEN RAISE EXCEPTION 'Concluintes por edição não conferem com a fato'; END IF;
 IF EXISTS (
   SELECT 1 FROM estudo.edicoes_2025_2026_20261216 e WHERE e.concluintes IS DISTINCT FROM
     (SELECT sum((d->>'concluintes')::bigint) FROM jsonb_array_elements(e.percursos) d)
   OR e.concluintes>e.registros_coletados
   OR (e.ano=2026 AND NOT e.na_janela AND e.registros_coletados IS NOT NULL)
 ) THEN RAISE EXCEPTION 'Percursos ou coleta incompatíveis com os totais da edição'; END IF;
 -- Validação independente das populações dos 24 meses, incluindo dezembro parcial.
 IF EXISTS (
   WITH origem AS (
     SELECT date_trunc('month',e.data_final)::date AS mes,count(*) AS total
     FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
     WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<=DATE '2026-12-16'
       AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE GROUP BY 1
   ), gravado AS (
     SELECT date_trunc('month',e.data_final)::date AS mes,sum(e.concluintes) AS total
     FROM estudo.edicoes_2025_2026_20261216 e WHERE e.ano=2025 OR e.na_janela GROUP BY 1
   )
   SELECT 1 FROM generate_series(DATE '2025-01-01',DATE '2026-12-01',INTERVAL '1 month') g(mes)
   LEFT JOIN origem o ON o.mes=g.mes::date LEFT JOIN gravado a ON a.mes=g.mes::date
   WHERE o.total IS NULL OR a.total IS DISTINCT FROM o.total
 ) THEN RAISE EXCEPTION 'Mês vazio ou divergência nos 24 meses'; END IF;
END;
$validate$;

CREATE TABLE estudo.fat_perfil_br_2026_20261216_audit (
 singleton boolean PRIMARY KEY DEFAULT true CHECK(singleton),
 loaded_at timestamptz NOT NULL,snapshot_id text NOT NULL,source_script_sha256 text NOT NULL,
 function_contract jsonb NOT NULL,views_before jsonb NOT NULL,
 monthly_rows jsonb NOT NULL,quality jsonb NOT NULL,status text NOT NULL,
 cutoff date NOT NULL,periodos jsonb NOT NULL,checked_at timestamptz NOT NULL
);
INSERT INTO estudo.fat_perfil_br_2026_20261216_audit
 (loaded_at,snapshot_id,source_script_sha256,function_contract,views_before,monthly_rows,quality,status,cutoff,periodos,checked_at)
WITH medidas AS (
 SELECT count(*) AS fact, count(DISTINCT id_evento) AS events, max(data_evento) AS last_event,
   count(*) FILTER(WHERE pcd IS NULL) AS null_pcd,
   count(*) FILTER(WHERE sexo IS NULL) AS null_sex,
   count(*) FILTER(WHERE percurso IS NULL) AS null_distance,
   count(*) FILTER(WHERE tempo_total IS NULL) AS null_time,
   count(*) FILTER(WHERE tempo_total=TIME '00:00:00') AS zero_time,
   count(*) FILTER(WHERE evento_homologado IS NULL) AS null_event_homologated,
   count(*) FILTER(WHERE id_localidade=0) AS unresolved_locality,
   count(*) FILTER(WHERE id_data IS NULL) AS missing_date_dimension,
   count(*) FILTER(WHERE id_organizador=0) AS unresolved_organizer,
   count(*) FILTER(WHERE id_cronometrador=0) AS unresolved_timer
 FROM estudo.fat_perfil_br_2026_20261216
), meses AS (
 SELECT date_trunc('month',data_evento)::date AS month,count(*) AS rows
 FROM estudo.fat_perfil_br_2026_20261216 GROUP BY 1
), periodos AS (
 SELECT p.ano,p.fim,count(*) AS cadastradas,
   count(*) FILTER(WHERE registros_coletados>0) AS com_coleta,
   count(*) FILTER(WHERE concluintes>0) AS com_concluintes,
   sum(coalesce(concluintes,0)) AS participacoes, max(data_final) FILTER(WHERE concluintes>0) AS ultima_prova
 FROM (SELECT DISTINCT * FROM (VALUES (2025,DATE '2025-12-16'),(2025,DATE '2025-12-31'),
       (2026,DATE '2026-12-16')) v(ano,fim)) p
 JOIN estudo.edicoes_2025_2026_20261216 e ON e.ano=p.ano AND e.data_final<=p.fim
 GROUP BY p.ano,p.fim
)
SELECT transaction_timestamp(),txid_current_snapshot()::text,
 'd9907382d2de1c9d396d4edb0d23c907c89aa0e74bca62cfa6783c99b34c6a08',
 (SELECT jsonb_object_agg(name,expected) FROM _bqc_contract WHERE kind='function'),
 (SELECT jsonb_object_agg(name,expected) FROM _bqc_contract WHERE kind='view'),
 (SELECT jsonb_agg(to_jsonb(m) ORDER BY m.month) FROM meses m),
 to_jsonb(q)||jsonb_build_object('eligible',(SELECT sum(concluintes) FROM estudo.edicoes_2025_2026_20261216 WHERE ano=2026 AND na_janela)),
 'ready_for_review',DATE '2026-12-16',
 (SELECT jsonb_agg(to_jsonb(p) ORDER BY p.ano,p.fim) FROM periodos p),clock_timestamp()
FROM medidas q;

COMMENT ON TABLE estudo.fat_perfil_br_2026_20261216 IS 'Carga interna 2026, data_final até 2026-12-16 inclusive. IDs próprios da versão. Conciliar por id_resultado.';
COMMENT ON TABLE estudo.edicoes_2025_2026_20261216 IS 'Calendário BR integral observado. Para comparar, filtrar na_janela em ambos os anos. Contagens e vínculos no mesmo snapshot da fato.';
COMMENT ON TABLE estudo.fat_perfil_br_2026_20261216_audit IS 'Recibo interno. source_script_sha256 identifica o original do DBA. Corte por data_final. Horário de execução registrado em loaded_at.';
REVOKE ALL ON estudo.fat_perfil_br_2026_20261216,
    estudo.fat_perfil_br_2026_20261216_audit,
    estudo.edicoes_2025_2026_20261216,
    estudo.vwbi_perfil_br_2026_20261216,
    estudo.vw_resultados_2026_20261216,
    estudo.vw_resultados_comparativo_2025_2026_20261216 FROM PUBLIC;
GRANT SELECT ON estudo.fat_perfil_br_2026_20261216,
    estudo.fat_perfil_br_2026_20261216_audit,
    estudo.edicoes_2025_2026_20261216,
    estudo.vwbi_perfil_br_2026_20261216,
    estudo.vw_resultados_2026_20261216,
    estudo.vw_resultados_comparativo_2025_2026_20261216 TO estudo_reader;
COMMIT;

-- Recibo agregado do lote confirmado. O status ready_for_review indica
-- controles aprovados no banco. A revisão editorial e a publicação são separadas.
SELECT loaded_at,checked_at,cutoff,status,periodos,monthly_rows,quality,snapshot_id
FROM estudo.fat_perfil_br_2026_20261216_audit;

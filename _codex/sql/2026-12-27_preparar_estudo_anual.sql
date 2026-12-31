-- 27/12/2026 · Brasil que Corre Provas · carga interna até 26/12 · versão 20261227.
-- Sem alteração do portal, dos resultados originais, dos congelamentos anteriores ou do leitor.
-- Fonte adicional de idade em 49526, sem idade por falta de comprovação em cinco eventos.
-- Triagem 845, decisões 851, fontes de idade 848, controle mensal 852, idades 853.
-- Derivada do SQL da célula 606 e dos cinco controles do notebook relidos em 27/12.
-- Uso intermediário. A conciliação editorial da execução 835 continua separada da carga física.
-- Célula 614 rev. 1, execução 851. 20 pares e 14899 conclusões nas reservas de 2026.
-- Apenas eventos ativos nos dois anos. Conferir as duas fichas de cada par antes do filtro.
-- Descontar dos ativos somente as reservas ainda ativas. O recibo detalha a sobreposição.
-- Brasil que Corre Provas 2026 | carga anual interna | versão 2026-12-27
-- Provas com data final de 01/01/2026 até 26/12/2026 inclusive. Sem publicação.
-- EXECUTAR INTEIRO EM NOVA CONEXÃO DO DATAGRIP, sem transação pendente.
-- Uma aba nova pode compartilhar conexão. O teste de isolamento não detecta
-- transação anterior já em REPEATABLE READ. Se ocorrer erro, executar ROLLBACK.
-- O corte limita a data das provas. A base é observada no instante da execução.
-- A versão é nova, sem troca de views existentes. Reexecutar com este nome falha.
-- Origem: notebook, célula 458 rev. 1 (MD5 5f291c05131e805c1706d7d12b9cf11e).
-- Gerador da rodada em carga27.py.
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
 IF current_date < DATE '2026-12-26' THEN
   RAISE EXCEPTION 'Data de corte ainda não atingida';
 END IF;
 IF EXISTS (SELECT 1 FROM (VALUES
       ('estudo.fat_perfil_br_2026_20261227'),
       ('estudo.fat_perfil_br_2026_20261227_audit'),
       ('estudo.edicoes_2025_2026_20261227'),
       ('estudo.vwbi_perfil_br_2026_20261227'),
       ('estudo.vw_resultados_2026_20261227'),
       ('estudo.vw_resultados_comparativo_2025_2026_20261227')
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

-- Guardas dos classificadores e dos contratos reais dos leitores, relidos em 27/12.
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

DO $origens$
DECLARE n integer;
BEGIN
 IF NOT EXISTS (SELECT 1 FROM estudo.notebook_cells WHERE id=606 AND version=1
      AND NOT archived AND md5(content)='389dea3f3512a8158d662276c4073852') THEN
   RAISE EXCEPTION 'Revisar o modelo de 23 de dezembro na célula 606';
 END IF;
 IF current_date<DATE '2026-12-27' OR NOT EXISTS(
   SELECT 1 FROM estudo.notebook_runs t JOIN estudo.notebook_runs d ON d.id=851
   WHERE t.id=845 AND t.started_at::date>DATE '2026-12-26' AND d.started_at>=t.frozen_at
 ) THEN RAISE EXCEPTION 'Conferir datas de execução e encerramento do corte'; END IF;
 IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '398b990eeb0e031cd9bd73abee2a1c0b'
    OR NOT EXISTS(SELECT 1 FROM estudo.notebook_cells WHERE id=484 AND version=1 AND NOT archived AND md5(content)='0c3de07362f7414a22fd0306ed6cbf11')
 THEN RAISE EXCEPTION 'Rever a função de idade ou o modelo da carga anterior'; END IF;
 PERFORM 1 FROM (VALUES
    (608,845,70,57,'69c9132c07b74d746e78cb8b85305ca3','925d81cb36b1762aff779fa336d7c29efdfecc1fbcfb1ea7a642d38facdbaa8f'),
    (614,851,70,57,'de065af83492eac8d3506e1f6f90a9ae','99f37fbd0ff2b430e2f84100616d04fe80b92fb860d06e811145b21e174fd475'),
    (611,848,70,19,'930c47f8e4f447e7743065b77ff093bd','3ccb65e430885e029bf893661f284958816cf710bfe72fdec7afd055da6a7b07'),
    (615,852,69,24,'feb11c7df5c3cf65ae9adfe8dde61f1c','3d9a61e87ecd42ca98ece0f2304b19e46af95022671283ef3cc2f431c817bab3'),
    (616,853,69,42,'b399dcb63802538cc247b588859a290f','3b5de96b6d03c27580f1a6a880bacb522da405e39fb8a7de0eeb5ff12e7373a1')
 ) x(cel,execucao,secao,linhas,resultado,assinatura)
 JOIN estudo.notebook_cells c ON c.id=x.cel AND c.notebook_id=x.secao
 JOIN estudo.notebooks b ON b.notebook_id=c.notebook_id AND b.caderno_id=6
 JOIN estudo.notebook_runs r ON r.id=x.execucao AND r.cell_id=c.id
 WHERE NOT b.archived AND NOT c.archived AND c.version=r.cell_version AND c.version=1
 AND r.status='ok' AND r.frozen AND NOT r.truncated AND r.row_count=x.linhas
 AND jsonb_array_length(r.result->'rows')=x.linhas AND r.sql_text=trim(c.content)
 AND lower(r.sql_sha256)=x.assinatura AND encode(sha256(convert_to(r.sql_text,'UTF8')),'hex')=x.assinatura
 AND md5(r.result::text)=x.resultado
 AND r.started_at::date>DATE '2026-12-26' AND r.frozen_at BETWEEN r.started_at AND transaction_timestamp()
 AND NOT EXISTS(SELECT 1 FROM estudo.notebook_runs s WHERE s.cell_id=c.id AND s.id>r.id)
 FOR SHARE OF c,r;
 GET DIAGNOSTICS n=ROW_COUNT;
 IF n<>5 THEN RAISE EXCEPTION 'Rever as cinco consultas congeladas do notebook. Não reutilizar um lote desatualizado'; END IF;
END;
$origens$;
DO $conf$
BEGIN
 IF EXISTS (
   WITH v AS (-- 27/12/2026 · Corte anual até 26/12 · Triagem de duplicidades
-- Complemento · Resultados iguais em provas com nomes diferentes
-- Apenas triagem. Nunca descontar nem somar as coincidências sem conferir as fontes.
-- Mesmo dia final, Brasil e UF. Buscamos pelo menos três coincidências entre os
-- peitos positivos divisíveis por 19 nas duas provas. Só então comparamos a prova inteira.
-- A amostra pode perder provas pequenas, duplicações parciais, mudanças de data, UF ou numeração.
WITH provas AS MATERIALIZED (
 SELECT id_evento,nome_evento,data_final,estado,count(*) OVER(PARTITION BY estado,data_final) AS qtd
 FROM public.tb_evento_corridas
 WHERE pais='BR' AND data_final BETWEEN DATE '2026-01-01'
   AND DATE '2026-12-26'
   AND nullif(trim(estado),'') IS NOT NULL
), amostra AS MATERIALIZED (
 SELECT p.id_evento,p.estado,p.data_final,t.num_peito,t.percurso,t.tempo_total,t.sexo
 FROM provas p JOIN public.tb_resultados t USING(id_evento)
 WHERE p.qtd>1 AND t.status_final=0 AND t.concluinte AND t.homologado
   AND t.num_peito>0 AND mod(t.num_peito,19)=0 AND t.percurso>0 AND t.tempo_total>TIME '00:00:00' AND t.sexo IN ('F','M')
), pares AS MATERIALIZED (
 SELECT a.id_evento AS evento_a,b.id_evento AS evento_b
 FROM amostra a JOIN amostra b USING(estado,data_final,num_peito,percurso,tempo_total,sexo)
 WHERE a.id_evento<b.id_evento
 GROUP BY 1,2 HAVING count(DISTINCT a.num_peito)>=3
), lados AS (
 SELECT evento_a,evento_b,evento_a AS id_evento FROM pares
 UNION ALL
 SELECT evento_a,evento_b,evento_b AS id_evento FROM pares
), chaves AS (
 SELECT l.evento_a,l.evento_b,t.num_peito,t.percurso,t.tempo_total,t.sexo,
        count(*) FILTER(WHERE t.id_evento=l.evento_a) AS na,
        count(*) FILTER(WHERE t.id_evento=l.evento_b) AS nb
 FROM lados l JOIN public.tb_resultados t USING(id_evento)
 WHERE t.status_final=0 AND t.concluinte AND t.homologado
 GROUP BY 1,2,3,4,5,6
), coincidencias AS MATERIALIZED (
 SELECT evento_a,evento_b,sum(na) AS total_a,sum(nb) AS total_b,
   count(*) FILTER(WHERE na=1 AND nb=1 AND num_peito>0 AND percurso>0 AND tempo_total>TIME '00:00:00' AND sexo IN ('F','M')) AS iguais
 FROM chaves GROUP BY 1,2
)
SELECT a.data_final,a.estado,c.evento_a,a.nome_evento AS prova_a,c.total_a,
       c.evento_b,b.nome_evento AS prova_b,c.total_b,c.iguais AS coincidencias,
       round(100.0*c.iguais/least(c.total_a,c.total_b),2) AS pct_da_menor
FROM coincidencias c JOIN provas a ON a.id_evento=c.evento_a JOIN provas b ON b.id_evento=c.evento_b
WHERE c.iguais>=10 AND 2*c.iguais>=least(c.total_a,c.total_b)
ORDER BY c.iguais DESC,c.evento_a,c.evento_b
   ), atual AS (SELECT to_jsonb(x) AS linha FROM v x), controle AS (
      SELECT jsonb_array_elements(result->'rows') AS linha FROM estudo.notebook_runs WHERE id=845
   )
   (SELECT linha FROM atual EXCEPT ALL SELECT linha FROM controle)
   UNION ALL
   (SELECT linha FROM controle EXCEPT ALL SELECT linha FROM atual)
 ) THEN RAISE EXCEPTION 'A triagem mudou desde a execução 845'; END IF;
END;
$conf$;

DO $origem_r2$
DECLARE quantidade integer;
BEGIN
 PERFORM 1
 FROM estudo.notebooks n JOIN estudo.notebook_cells c USING(notebook_id)
 JOIN estudo.notebook_runs r ON r.cell_id=c.id
 WHERE n.notebook_id=70 AND n.caderno_id=6 AND n.source_key='bqc-manutencao-2026'
   AND NOT n.archived AND NOT c.archived AND c.cell_type='code' AND c.lang='sql'
   AND c.version=r.cell_version AND r.frozen AND r.status='ok' AND NOT r.truncated
   AND r.row_count=57 AND jsonb_array_length(r.result->'rows')=57
   AND r.sql_text=btrim(c.content,E' \t\n\r')
   AND lower(r.sql_sha256)=encode(sha256(convert_to(r.sql_text,'UTF8')),'hex')
   AND ((c.id=608 AND c.version=1 AND r.id=845 AND lower(r.sql_sha256)='925d81cb36b1762aff779fa336d7c29efdfecc1fbcfb1ea7a642d38facdbaa8f')
     OR (c.id=614 AND c.version=1 AND r.id=851 AND lower(r.sql_sha256)='99f37fbd0ff2b430e2f84100616d04fe80b92fb860d06e811145b21e174fd475'
        AND md5(r.result::text)='de065af83492eac8d3506e1f6f90a9ae'
        AND NOT EXISTS (SELECT 1 FROM estudo.notebook_runs x WHERE x.cell_id=c.id AND x.id>r.id)))
 FOR SHARE OF c,r;
 GET DIAGNOSTICS quantidade = ROW_COUNT;
 IF quantidade<>2 THEN
   RAISE EXCEPTION 'Conferir a triagem e a última execução congelada da célula de decisões. Verificar versões, hashes e 57 pares';
 END IF;
END;
$origem_r2$;

CREATE TEMP TABLE _bqc_decisoes_r2 ON COMMIT DROP AS
-- 27/12/2026 · Corte anual até 26/12 · Contagem única com o vínculo 6131 e a justificativa de cada prova
-- Manutenção de 27/12 · Contagem única no estudo de 2026 | revisão da triagem 845
-- A lista é deliberada. Uma nova coincidência nunca entra sozinha.
-- Conferir as duas fichas inteiras. Só publicar contagens, sem nomes de atletas nem números de peito.
-- Não atualizar o portal, os vínculos de conta, o BI de origem ou as versões anteriores.
WITH referencia AS MATERIALIZED (
 SELECT (x->>'evento_a')::int AS evento_a,(x->>'evento_b')::int AS evento_b,
        (x->>'total_a')::int AS previsto_a,(x->>'total_b')::int AS previsto_b,
        (x->>'coincidencias')::int AS previstas,(x->>'data_final')::date AS dia,
        x->>'estado' AS uf,x->>'prova_a' AS prova_a,x->>'prova_b' AS prova_b
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=845 AND r.cell_id=608 AND r.cell_version=1 AND r.frozen AND NOT r.truncated
   AND r.status='ok' AND r.row_count=57 AND c.version=r.cell_version AND r.sql_text=trim(c.content)
   AND c.notebook_id=70 AND NOT c.archived
), escolha(manter,separar,localidade,criterio) AS (
 VALUES
 (45955,47353,3637,'Santos. Mesma classificação. Preservar o cadastro com percurso e conta'),
 (49526,59171,3128,'Araraquara. Preservar cadastro e conta. Usar categoria da chegada equivalente em 59171'),
 (38904,40339,893,'Cadastro com referência externa'),
 (49056,59274,1009,'Organizador e percursos'),
 (47111,47112,476,'Equivalentes nos campos do estudo. Desempate pelo menor ID'),
 (38983,48041,3396,'Cadastro ativo com percursos'),
 (44967,43753,2622,'Vínculo entre edições'),
 (46042,47355,3011,'Largada, organizador e vínculo entre edições'),
 (32659,38000,4331,'Mesmo resultado. Preservar a conta em 32659. A 38000 liga a edição de 2027 no portal'),
 (41589,41763,78,'Percursos cadastrados'),
 (42422,43005,4202,'Município conferido e organizador preenchido'),
 (48744,59650,3115,'Organizador, percursos e vínculo entre edições'),
 (51101,59035,1528,'Organizador e percursos'),
 (41666,42218,4634,'Percursos cadastrados'),
 (38977,39780,4386,'Preserva as contas vinculadas'),
 (38294,39936,3067,'Largada e organizador'),
 (49283,49387,5247,'Equivalentes nos campos do estudo. Desempate pelo menor ID'),
 (43055,45269,822,'Largada, organizador e percursos'),
 (48363,42267,1370,'Vínculo entre edições'),
 (48512,48173,4407,'Organizador e percurso')
), lados AS (
 SELECT evento_a AS id_evento FROM referencia UNION ALL SELECT evento_b FROM referencia
), ids AS MATERIALIZED (
 SELECT id_evento,count(*) AS usos FROM lados GROUP BY 1
), itens AS MATERIALIZED (
 SELECT t.id_evento,t.id_resultado,t.num_peito,t.percurso,t.sexo,t.tempo_total,t.tempo_bruto,
        upper(trim(t.nome)) AS nome,t.data_nascimento,t.idade_range,t.nome_categoria,t.pcd,
        nullif(t.id_usuario,0) AS conta,t.origem_resultado='oficial' AS oficial,
        t.status_final=0 AND t.homologado AND t.concluinte AS valido
 FROM ids i JOIN public.tb_resultados t USING(id_evento)
), totais AS (
 SELECT t.id_evento,count(*) AS registros,count(*) FILTER(WHERE valido) AS concluintes,
        count(*) FILTER(WHERE valido AND sexo='F') AS feminino
 FROM itens t GROUP BY 1
), protegidos AS MATERIALIZED (
 SELECT DISTINCT i.id_evento FROM itens i JOIN public.tb_resultados_vinculo v USING(id_resultado)
 UNION SELECT g.id_evento FROM public.tb_agregadores_eventos g JOIN ids i USING(id_evento)
), comparacao AS MATERIALIZED (
 SELECT p.evento_a,p.evento_b,
   count(*) AS iguais,count(DISTINCT a.id_resultado) AS unicos_a,count(DISTINCT b.id_resultado) AS unicos_b,
   count(*) FILTER(WHERE a.id_evento=49526 AND b.id_evento=59171 AND a.percurso=5
      AND a.oficial AND b.oficial AND a.pcd IS NOT DISTINCT FROM b.pcd
      AND a.idade_range IS NULL AND a.nome_categoria=a.sexo||'099'
      AND a.data_nascimento IS NULL AND b.data_nascimento IS NULL
      AND b.nome_categoria ~ '^[MF][0-9]{4}$' AND left(b.nome_categoria,1)=b.sexo
      AND b.idade_range IS NOT NULL AND NOT isempty(b.idade_range)
      AND (b.idade_range=public.extrair_faixa_etaria(b.nome_categoria)::int4range
        OR (b.nome_categoria='M0015' AND b.idade_range=int4range(0,15,'[)')))) AS detalhe,
   count(*) FILTER(WHERE a.tempo_bruto IS DISTINCT FROM b.tempo_bruto) AS bruto,
   count(*) FILTER(WHERE a.data_nascimento IS DISTINCT FROM b.data_nascimento) AS nascimento,
   count(*) FILTER(WHERE a.idade_range IS DISTINCT FROM b.idade_range OR a.nome_categoria IS DISTINCT FROM b.nome_categoria
                         OR a.pcd IS DISTINCT FROM b.pcd) AS categoria,
   count(*) FILTER(WHERE a.conta IS DISTINCT FROM b.conta AND a.conta IS NOT NULL) AS exclusiva_a,
   count(*) FILTER(WHERE a.conta IS DISTINCT FROM b.conta AND b.conta IS NOT NULL) AS exclusiva_b,
   count(*) FILTER(WHERE a.oficial IS TRUE AND b.oficial IS NOT TRUE) AS oficial_a,
   count(*) FILTER(WHERE b.oficial IS TRUE AND a.oficial IS NOT TRUE) AS oficial_b
 FROM referencia p JOIN itens a ON a.id_evento=p.evento_a
 JOIN itens b ON b.id_evento=p.evento_b AND a.num_peito=b.num_peito AND a.percurso=b.percurso
   AND a.tempo_total=b.tempo_total AND a.sexo=b.sexo AND a.nome=b.nome
 WHERE a.valido AND b.valido AND a.num_peito>0 AND a.percurso>0 AND a.tempo_total>TIME '00:00:00'
   AND a.sexo IN ('F','M') AND a.nome<>''
 GROUP BY 1,2
), aval AS (
 SELECT p.evento_a,p.evento_b,p.dia AS data_final,p.uf,a.id_localidade AS local_a,b.id_localidade AS local_b,
        p.prova_a,p.prova_b,ta.concluintes AS total_a,tb.concluintes AS total_b,
        coalesce(c.iguais,0) AS iguais,c.bruto,c.nascimento,c.categoria,c.exclusiva_a,c.exclusiva_b,
        e.manter,e.separar,e.criterio,ta.feminino,
        CASE
         WHEN a.id_evento IS NULL OR b.id_evento IS NULL OR ia.usos<>1 OR ib.usos<>1
           OR a.data_final IS DISTINCT FROM p.dia OR b.data_final IS DISTINCT FROM p.dia
           OR a.estado IS DISTINCT FROM p.uf OR b.estado IS DISTINCT FROM p.uf
           OR a.nome_evento IS DISTINCT FROM p.prova_a OR b.nome_evento IS DISTINCT FROM p.prova_b
           OR a.pais IS DISTINCT FROM 'BR' OR b.pais IS DISTINCT FROM 'BR'
           OR ta.concluintes IS DISTINCT FROM p.previsto_a OR tb.concluintes IS DISTINCT FROM p.previsto_b
          THEN 'Cadastro ou volume mudou desde a triagem'
         WHEN p.previsto_a<>p.previstas OR p.previsto_b<>p.previstas THEN 'Sobreposição parcial'
         WHEN c.iguais IS DISTINCT FROM p.previstas OR c.iguais<=0 OR c.unicos_a<>c.iguais OR c.unicos_b<>c.iguais THEN 'Conferir identificação e tempo líquido'
         WHEN a.id_localidade IS NULL OR a.id_localidade<=0 OR a.id_localidade IS DISTINCT FROM b.id_localidade
           OR upper(trim(a.cidade)) IS DISTINCT FROM upper(trim(b.cidade)) OR nullif(trim(a.cidade),'') IS NULL
           OR NOT EXISTS (SELECT 1 FROM public.tb_cidades m WHERE m.id_localidade=a.id_localidade
                          AND upper(trim(m.nome_cidade))=upper(trim(a.cidade)) AND m.uf=a.estado
                          AND (a.cod_cidade IS NULL OR a.cod_cidade=m.cod_cidade)
                          AND (b.cod_cidade IS NULL OR b.cod_cidade=m.cod_cidade))
           OR (e.localidade IS DISTINCT FROM a.id_localidade AND e.manter IS NOT NULL)
          THEN 'Conferir município de largada'
         WHEN c.nascimento>0 THEN 'Nascimento divergente ou ausente em um dos lados'
         WHEN c.bruto>0 THEN 'Conferir tempo bruto'
         WHEN p.evento_a=45955 AND (p.evento_b<>47353 OR p.dia<>DATE '2026-09-06' OR c.iguais<>534
           OR a.url_resultado IS DISTINCT FROM 'https://www.apuracaodetempos.com.br/Resultados/1corridadapadroeira/Resultados.html'
           OR replace(b.url_resultado,'http://','https://') IS DISTINCT FROM a.url_resultado) THEN 'Rever a fonte de Santos'
         WHEN p.evento_a=49526 AND (p.evento_b<>59171 OR p.dia<>DATE '2026-11-28'
           OR c.categoria<>221 OR c.detalhe<>221 OR c.iguais<>221
           OR b.url_resultado IS DISTINCT FROM 'https://resultado.chiptiming.com.br/resultados/2026/desafiofit2026')
           THEN 'Rever a origem das faixas em Araraquara'
         WHEN c.categoria>0 AND NOT (p.evento_a=49526 AND p.evento_b=59171 AND c.detalhe=221) THEN 'Conferir categoria, faixa e PCD'
         WHEN (c.exclusiva_a>0 AND (e.manter IS NULL OR e.manter<>p.evento_a))
           OR (c.exclusiva_b>0 AND (e.manter IS NULL OR e.manter<>p.evento_b)) THEN 'Vínculo de conta exclusivo'
         WHEN e.manter IS NULL THEN 'Sem decisão individual'
         WHEN a.data_inicial IS DISTINCT FROM b.data_inicial OR a.tipo_corrida IS DISTINCT FROM b.tipo_corrida
           OR a.status_evento IS DISTINCT FROM b.status_evento OR a.homologado IS DISTINCT FROM b.homologado
           OR a.ranking IS DISTINCT FROM b.ranking OR a.info_duplicado IS NOT NULL OR b.info_duplicado IS NOT NULL
           OR a.resultado_completo IS NOT TRUE OR b.resultado_completo IS NOT TRUE OR ta.registros<>tb.registros
           OR (e.separar=p.evento_a AND (a.id_agrega_evento IS NOT NULL OR c.oficial_a>0 OR b.ativo IS NOT TRUE))
           OR (e.separar=p.evento_b AND ((b.id_agrega_evento IS NOT NULL AND NOT (
               e.manter=32659 AND e.separar=38000 AND b.id_agrega_evento=6131 AND a.id_agrega_evento IS NULL
               AND p.dia=DATE '2026-03-15' AND c.iguais=837 AND c.exclusiva_b=0
               AND NOT EXISTS (SELECT 1 FROM public.tb_evento_corridas o WHERE o.id_agrega_evento=6131
                   AND o.id_evento<>38000 AND o.ativo AND o.data_final BETWEEN DATE '2025-01-01' AND DATE '2026-12-31')
           )) OR c.oficial_b>0 OR a.ativo IS NOT TRUE))
           OR EXISTS (SELECT 1 FROM public.tb_evento_corridas_fornecedores f WHERE f.id_evento=e.separar AND f.id_fornecedor_tipo=2)
           OR EXISTS (SELECT 1 FROM public.tb_evento_corridas o WHERE o.id_evento=e.separar AND nullif(trim(o.organizador),'') IS NOT NULL)
           OR EXISTS (SELECT 1 FROM protegidos v WHERE v.id_evento=e.separar)
           OR EXISTS (SELECT 1 FROM public.tb_evento_duplicidade_descartes d
                      WHERE least(d.id_evento_a,d.id_evento_b)=p.evento_a AND greatest(d.id_evento_a,d.id_evento_b)=p.evento_b)
          THEN 'Rever situação do evento, vínculo ou origem'
        END AS pendencia
 FROM referencia p JOIN ids ia ON ia.id_evento=p.evento_a JOIN ids ib ON ib.id_evento=p.evento_b
 LEFT JOIN escolha e ON least(e.manter,e.separar)=p.evento_a AND greatest(e.manter,e.separar)=p.evento_b
 LEFT JOIN public.tb_evento_corridas a ON a.id_evento=p.evento_a
 LEFT JOIN public.tb_evento_corridas b ON b.id_evento=p.evento_b
 LEFT JOIN totais ta ON ta.id_evento=p.evento_a LEFT JOIN totais tb ON tb.id_evento=p.evento_b
 LEFT JOIN comparacao c USING(evento_a,evento_b)
)
SELECT evento_a,evento_b,data_final,uf,
   CASE WHEN pendencia IS NULL THEN 'contar_uma_vez' ELSE 'revisar' END AS decisao,
   CASE WHEN pendencia IS NULL THEN manter END AS principal,
   CASE WHEN pendencia IS NULL THEN separar END AS reserva,
   CASE WHEN pendencia IS NULL THEN iguais ELSE 0 END AS retirar,
   CASE WHEN pendencia IS NULL THEN feminino ELSE 0 END AS feminino_reserva,
   coalesce(pendencia,criterio) AS motivo,
   total_a,total_b,iguais,bruto,nascimento,categoria,exclusiva_a,exclusiva_b,local_a,local_b,prova_a,prova_b
FROM aval ORDER BY retirar DESC,iguais DESC,evento_a,evento_b
;
CREATE TEMP TABLE _bqc_reservas_r2 ON COMMIT DROP AS
SELECT d.principal,d.reserva,d.data_final,d.retirar,e.ativo AS reserva_ativa,
       CASE WHEN e.ativo IS TRUE THEN d.retirar ELSE 0 END AS desconto_liquido
FROM _bqc_decisoes_r2 d LEFT JOIN public.tb_evento_corridas e ON e.id_evento=d.reserva
WHERE d.decisao='contar_uma_vez';
DO $conferir_r2$
BEGIN
 -- Compara a população de pares e toda a evidência de cada aprovação.
 IF (SELECT count(*) FROM _bqc_decisoes_r2)<>57 OR EXISTS (
   WITH congeladas AS (
    SELECT (x->>'evento_a')::int AS evento_a,(x->>'evento_b')::int AS evento_b,x AS dados
    FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x WHERE r.id=851
   )
   SELECT 1 FROM _bqc_decisoes_r2 d FULL JOIN congeladas c USING(evento_a,evento_b)
   WHERE d.decisao IS NULL OR d.decisao NOT IN ('revisar','contar_uma_vez')
      OR d.decisao IS DISTINCT FROM (c.dados->>'decisao')
      OR (d.decisao='contar_uma_vez' AND to_jsonb(d) IS DISTINCT FROM c.dados)
 ) THEN RAISE EXCEPTION 'As decisões mudaram desde o congelamento. Revisar e congelar novamente'; END IF;
 IF (SELECT count(*) FROM _bqc_reservas_r2)<>20
    OR (SELECT sum(retirar) FROM _bqc_reservas_r2) IS DISTINCT FROM 14899
    OR EXISTS (SELECT 1 FROM _bqc_decisoes_r2 d
      WHERE (evento_a>0 AND evento_a<evento_b AND data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-26'
       AND CASE WHEN decisao='contar_uma_vez' THEN
            principal IS NOT NULL AND reserva IS NOT NULL
            AND least(principal,reserva)=evento_a AND greatest(principal,reserva)=evento_b
            AND retirar>0 AND retirar=total_a AND retirar=total_b AND retirar=iguais
           ELSE retirar=0 AND principal IS NULL AND reserva IS NULL END) IS NOT TRUE)
    OR EXISTS (SELECT id FROM _bqc_decisoes_r2 d
        CROSS JOIN LATERAL (VALUES(d.evento_a),(d.evento_b)) v(id)
        GROUP BY id HAVING count(*)>1 AND bool_or(d.decisao='contar_uma_vez'))
 THEN RAISE EXCEPTION 'Duplicidades fora do corte, sobrepostas ou com totais divergentes'; END IF;
 -- Reconta as chaves dos dois lados. Mesmo número de linhas em um JOIN não prova bijeção.
 IF EXISTS (
   WITH chaves AS (
    SELECT d.principal,d.retirar,
       count(*) FILTER (WHERE t.id_evento=d.principal) AS a,
       count(*) FILTER (WHERE t.id_evento=d.reserva) AS b
    FROM _bqc_reservas_r2 d CROSS JOIN LATERAL (VALUES(d.principal),(d.reserva)) v(id)
    JOIN public.tb_evento_corridas e ON e.id_evento=v.id AND e.pais='BR' AND e.data_final=d.data_final
    JOIN public.tb_resultados t ON t.id_evento=e.id_evento
    WHERE t.status_final=0 AND t.concluinte AND t.homologado
    GROUP BY d.principal,d.retirar,t.num_peito,t.percurso,t.sexo,t.tempo_total,upper(trim(t.nome))
   )
   SELECT 1 FROM _bqc_reservas_r2 d LEFT JOIN chaves c USING(principal)
   GROUP BY d.principal,d.retirar HAVING count(c.a)<>d.retirar OR bool_or(c.a<>1 OR c.b<>1)
 ) THEN RAISE EXCEPTION 'Uma ou mais conclusões não têm uma correspondência única'; END IF;
END;
$conferir_r2$;

-- Segunda contagem, independente da fato e do calendário. Inclui provas sem conclusões.
-- Ativo nulo ou falso fica fora do estudo. A sobreposição é apenas informativa.
CREATE TEMP TABLE _bqc_origem_r2 ON COMMIT DROP AS
SELECT e.id_evento,e.data_final,e.ativo,count(r.id_resultado) AS concluintes
FROM public.tb_evento_corridas e
LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento
 AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE
WHERE e.pais='BR' AND e.data_final BETWEEN DATE '2025-01-01' AND DATE '2026-12-26'
GROUP BY e.id_evento,e.data_final,e.ativo;


-- Congela os dados de edição para refazer o pareamento das células 383 e 384.
-- Os calendários ativos dos dois anos permitem detectar mais de uma prova
-- com a mesma chave no ano. Na comparação usar apenas na_janela nos dois lados.
-- Para inventário do ano anterior, usar ano=2025 sem o filtro de janela.
-- Nunca atribuir resultado a uma prova de 2026 posterior ao corte.
CREATE TABLE estudo.edicoes_2025_2026_20261227 AS
WITH eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.data_final,extract(year FROM e.data_final)::int AS ano,
   e.cidade,e.estado,e.tipo_corrida,e.id_agrega_evento,a.tipo_agregacao,e.resultado_completo,
   e.ativo,e.ranking,e.cod_cidade,
   CASE WHEN e.data_final<DATE '2026-01-01' THEN e.data_final<=DATE '2025-12-26'
        ELSE e.data_final<=DATE '2026-12-26' END AS na_janela
 FROM public.tb_evento_corridas e LEFT JOIN public.tb_agrega_eventos a USING(id_agrega_evento)
 WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2027-01-01'
   AND e.ativo IS TRUE
   AND NOT EXISTS (SELECT 1 FROM _bqc_reservas_r2 d WHERE d.reserva=e.id_evento
                     AND e.data_final=d.data_final)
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
CREATE UNIQUE INDEX ON estudo.edicoes_2025_2026_20261227(id_evento);
ANALYZE estudo.edicoes_2025_2026_20261227;

-- Projeção BI original. A dimensão usa data_inicial. O corte, os totais
-- mensais e a geração usam data_final. Sem veto global por idade, sexo,
-- homologação do evento, modalidade, deficiência, distância ou tempo.

-- Exceções do estudo. Revalidar data, URL, ausência de nascimento e contagem por sexo.
CREATE TEMP TABLE _sem_idade ON COMMIT DROP AS WITH fontes(evento,dia,site,homens,mulheres) AS (
 VALUES (46804,DATE '2026-08-23','https://esportecorrida.com.br/v3/resultado_.php?evt=2715',802,260),
        (40541,DATE '2026-03-29','https://esportecorrida.com.br/v3/resultado_.php?evt=2391',69,379),
        (43491,DATE '2026-06-04','https://esportecorrida.com.br/v3/resultado_.php?evt=2549',74,50),
        (47602,DATE '2026-09-13','https://www.cronotag.com.br/v2/resultados_.php?a=1779',80,37),
        (41495,DATE '2026-05-24','https://globalcronometragem.com.br/evento.php?slug=1%C2%B0+Corrida+Wsnet++Run+2026',164,193)
)
 SELECT * FROM fontes;
DO $confirmar$
BEGIN
 IF EXISTS (
   SELECT 1 FROM _sem_idade s LEFT JOIN public.tb_evento_corridas e
    ON e.id_evento=s.evento AND e.data_final=s.dia AND e.url_resultado=s.site AND e.ativo AND e.pais='BR'
   LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento AND r.homologado AND r.concluinte AND r.status_final=0
   GROUP BY s.evento,s.homens,s.mulheres
   HAVING count(r.id_resultado)<>s.homens+s.mulheres OR count(r.data_nascimento)>0
    OR count(*) FILTER(WHERE r.sexo='F' AND r.nome_categoria='F0015')<>s.mulheres
    OR count(*) FILTER(WHERE r.sexo='M' AND r.nome_categoria='M0015')<>s.homens
 ) OR EXISTS (
    WITH revisao AS (SELECT (j->>'id_evento')::int AS id,(j->>'conclusoes')::int AS total
     FROM estudo.notebook_runs n CROSS JOIN jsonb_array_elements(n.result->'rows') rr
     CROSS JOIN jsonb_array_elements(rr->'itens') j
     WHERE n.id=848 AND rr->>'situacao' LIKE 'Idade desconhecida%')
    SELECT 1 FROM revisao v FULL JOIN _sem_idade s ON s.evento=v.id
    WHERE s.evento IS NULL OR v.id IS NULL OR v.total IS DISTINCT FROM s.homens+s.mulheres
 ) THEN RAISE EXCEPTION 'Fontes de idade alteradas. Rever os resultados das cinco provas'; END IF;
END;
$confirmar$;
-- Preservar a edição principal e a conta. Aproveitar apenas o intervalo da chegada equivalente.
CREATE TEMP TABLE _faixas_ara ON COMMIT DROP AS
 SELECT a.id_resultado,b.id_resultado AS auxiliar,b.idade_range
 FROM public.tb_resultados a JOIN public.tb_resultados b ON a.num_peito=b.num_peito
 AND a.percurso=b.percurso AND a.tempo_total=b.tempo_total AND a.sexo=b.sexo AND upper(trim(a.nome))=upper(trim(b.nome))
 WHERE a.id_evento=49526 AND b.id_evento=59171 AND a.percurso=5 AND a.idade_range IS NULL
 AND a.homologado AND b.homologado AND a.concluinte AND b.concluinte AND a.status_final=0 AND b.status_final=0
 AND a.data_nascimento IS NULL AND b.data_nascimento IS NULL AND b.idade_range IS NOT NULL AND NOT isempty(b.idade_range);
CREATE UNIQUE INDEX ON _faixas_ara(id_resultado);
CREATE UNIQUE INDEX ON _faixas_ara(auxiliar);
ANALYZE _faixas_ara;
DO $ara$
BEGIN
 IF (SELECT count(*) FROM _faixas_ara)<>221 OR NOT EXISTS(SELECT 1 FROM _bqc_reservas_r2 WHERE principal=49526 AND reserva=59171 AND retirar=221)
 OR NOT EXISTS(SELECT 1 FROM _bqc_reservas_r2 WHERE principal=45955 AND reserva=47353 AND retirar=534)
 THEN RAISE EXCEPTION 'Rever o pareamento de Santos ou Araraquara'; END IF;
END;
$ara$;

CREATE TEMP TABLE _bqc_normalized ON COMMIT DROP AS
WITH fonte AS (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,
   CASE WHEN si.evento IS NOT NULL THEN NULL::int4range ELSE coalesce(af.idade_range,r.idade_range) END AS idade_range,
   r.data_nascimento,r.id_usuario,r.pcd,r.homologado AS resultado_homologado,
   e.data_final,e.data_inicial,e.estado,e.cidade,e.organizador,e.homologado AS evento_homologado
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e ON e.id_evento=r.id_evento
 LEFT JOIN _sem_idade si ON si.evento=e.id_evento
 LEFT JOIN _faixas_ara af ON af.id_resultado=r.id_resultado
 WHERE e.pais='BR' AND e.data_final>=DATE '2026-01-01' AND e.data_final<=DATE '2026-12-26'
   AND e.ativo IS TRUE
   AND NOT EXISTS (SELECT 1 FROM _bqc_reservas_r2 d WHERE d.reserva=e.id_evento
                     AND e.data_final=d.data_final)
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
CREATE TABLE estudo.fat_perfil_br_2026_20261227 (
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
INSERT INTO estudo.fat_perfil_br_2026_20261227 (
 id_fat_perfil_br_2026,id_data,id_localidade,id_evento,id_organizador,id_cronometrador,id_resultado,id_geracao,id_cbat_categoria,id_faixa,data_evento,percurso,sexo,tempo_total,idade_range,id_usuario,id_atleta_strava,pcd,evento_homologado,resultado_homologado
)
SELECT id_fat_perfil_br_2026,id_data,id_localidade,id_evento,id_organizador,id_cronometrador,id_resultado,id_geracao,id_cbat_categoria,id_faixa,data_evento,percurso,sexo,tempo_total,idade_range,id_usuario,id_atleta_strava,pcd,evento_homologado,resultado_homologado
FROM _bqc_normalized;
CREATE UNIQUE INDEX ON estudo.fat_perfil_br_2026_20261227(id_resultado);
CREATE INDEX ON estudo.fat_perfil_br_2026_20261227(id_evento);
CREATE INDEX ON estudo.fat_perfil_br_2026_20261227(data_evento);
ANALYZE estudo.fat_perfil_br_2026_20261227;

-- Os IDs, medidas e chaves da fato ficam congelados. Rótulos de dimensões e
-- campos operacionais complementares de resultados seguem a fonte por ID.
CREATE VIEW estudo.vwbi_perfil_br_2026_20261227 AS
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
   FROM estudo.fat_perfil_br_2026_20261227 AS tbbi_fat_perfil_br_2026
     LEFT JOIN public.tbbi_dim_data dd ON dd.id_data = tbbi_fat_perfil_br_2026.id_data
     LEFT JOIN public.tbbi_dim_localidade dl ON dl.id_localidade = tbbi_fat_perfil_br_2026.id_localidade
     LEFT JOIN public.tbbi_dim_geracoes dg ON dg.id_geracao = tbbi_fat_perfil_br_2026.id_geracao
     LEFT JOIN public.tbbi_dim_faixas df ON df.id_faixa = tbbi_fat_perfil_br_2026.id_faixa
     LEFT JOIN public.tbbi_dim_cbat_categorias dfc ON dfc.id_cbat_categoria = tbbi_fat_perfil_br_2026.id_cbat_categoria
     LEFT JOIN public.tbbi_dim_organizacao_2026 ni ON ni.id_organizacao = tbbi_fat_perfil_br_2026.id_organizador
     LEFT JOIN public.tbbi_dim_cronometragem dc ON dc.id_cronometragem = tbbi_fat_perfil_br_2026.id_cronometrador;

CREATE VIEW estudo.vw_resultados_2026_20261227 AS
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
   FROM estudo.vwbi_perfil_br_2026_20261227 v
     LEFT JOIN public.tb_resultados r ON r.id_resultado = v.id_resultado
  WHERE v.data_evento >= '2026-01-01'::date AND v.data_evento <= '2026-12-26'::date;

-- Comparação de ativos: 2025 BR operacional, ano inteiro, somente eventos ativos, sem
-- filtro de elegibilidade, e a fato elegível de 2026 com complemento vivo.
-- Usar os agregados congelados de edições para comparar volumes com o mesmo
-- corte. Não dividir os totais crus desta view, que têm populações distintas.
CREATE VIEW estudo.vw_resultados_comparativo_2025_2026_20261227 AS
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
 WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2026-01-01' AND e.ativo IS TRUE
 UNION ALL
 SELECT * FROM estudo.vw_resultados_2026_20261227;

DO $validate$
DECLARE fact_rows bigint;
BEGIN
 IF EXISTS (
   SELECT 1 FROM (VALUES
   ('estudo.vwbi_perfil_br_2026','estudo.vwbi_perfil_br_2026_20261227'),
   ('estudo.vw_resultados_2026','estudo.vw_resultados_2026_20261227'),
   ('estudo.vw_resultados_comparativo_2025_2026','estudo.vw_resultados_comparativo_2025_2026_20261227')
   ) p(old_name,new_name)
   CROSS JOIN LATERAL (SELECT jsonb_agg(jsonb_build_array(attnum,attname,atttypid,atttypmod,attcollation) ORDER BY attnum) AS signature
     FROM pg_attribute WHERE attrelid=to_regclass(p.old_name) AND attnum>0 AND NOT attisdropped) o
   CROSS JOIN LATERAL (SELECT jsonb_agg(jsonb_build_array(attnum,attname,atttypid,atttypmod,attcollation) ORDER BY attnum) AS signature
     FROM pg_attribute WHERE attrelid=to_regclass(p.new_name) AND attnum>0 AND NOT attisdropped) v
   WHERE o.signature IS DISTINCT FROM v.signature
 ) THEN RAISE EXCEPTION 'Contrato de colunas das views divergente'; END IF;
 IF EXISTS (
   SELECT 1 FROM estudo.fat_perfil_br_2026_20261227 f FULL JOIN _bqc_normalized n USING(id_resultado)
   WHERE ROW(f.*) IS DISTINCT FROM ROW(n.*)
 ) THEN RAISE EXCEPTION 'Divergência de IDs, campos ou flags na carga'; END IF;
 SELECT count(*) INTO fact_rows FROM estudo.fat_perfil_br_2026_20261227;
 IF (SELECT count(*) FROM estudo.vwbi_perfil_br_2026_20261227)<>fact_rows OR
    (SELECT count(*) FROM estudo.vw_resultados_2026_20261227)<>fact_rows THEN
   RAISE EXCEPTION 'Perda ou multiplicação de IDs nos adaptadores';
 END IF;
 IF EXISTS (
   WITH por_prova AS (
    SELECT id_evento,data_evento,count(*) AS total FROM estudo.fat_perfil_br_2026_20261227 GROUP BY id_evento,data_evento
   ), calendario AS (
    SELECT id_evento,data_final AS data_evento,concluintes FROM estudo.edicoes_2025_2026_20261227
    WHERE ano=2026 AND na_janela AND concluintes>0
   )
   SELECT 1 FROM por_prova f FULL JOIN calendario c USING(id_evento,data_evento)
   WHERE f.total IS DISTINCT FROM c.concluintes
 ) THEN RAISE EXCEPTION 'Concluintes por edição não conferem com a fato'; END IF;
 IF EXISTS (
   SELECT 1 FROM estudo.edicoes_2025_2026_20261227 e WHERE e.concluintes IS DISTINCT FROM
     (SELECT sum((d->>'concluintes')::bigint) FROM jsonb_array_elements(e.percursos) d)
   OR e.concluintes>e.registros_coletados
   OR (e.ano=2026 AND NOT e.na_janela AND e.registros_coletados IS NOT NULL)
 ) THEN RAISE EXCEPTION 'Percursos ou coleta incompatíveis com os totais da edição'; END IF;
 -- Validação independente das populações dos 24 meses, incluindo dezembro parcial.
 IF EXISTS (
   WITH origem AS (
     SELECT date_trunc('month',e.data_final)::date AS mes,sum(e.concluintes) AS total
     FROM _bqc_origem_r2 e WHERE e.ativo IS TRUE GROUP BY 1
   ), gravado AS (
     SELECT date_trunc('month',e.data_final)::date AS mes,sum(e.concluintes) AS total
     FROM estudo.edicoes_2025_2026_20261227 e WHERE e.ano=2025 OR e.na_janela GROUP BY 1
   )
   SELECT 1 FROM generate_series(DATE '2025-01-01',DATE '2026-12-01',INTERVAL '1 month') g(mes)
   LEFT JOIN origem o ON o.mes=g.mes::date LEFT JOIN gravado a ON a.mes=g.mes::date
   WHERE coalesce(o.total,0)=0 OR a.total IS DISTINCT FROM (o.total -
     (SELECT coalesce(sum(d.retirar),0) FROM _bqc_reservas_r2 d
      WHERE d.reserva_ativa IS TRUE AND date_trunc('month',d.data_final)::date=g.mes::date))
 ) THEN RAISE EXCEPTION 'Mês vazio ou divergência nos 24 meses'; END IF;
 IF EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20261227 WHERE ativo IS NOT TRUE) OR EXISTS (
   SELECT 1 FROM _bqc_origem_r2 o
   LEFT JOIN estudo.edicoes_2025_2026_20261227 c USING(id_evento)
   LEFT JOIN _bqc_reservas_r2 d ON d.reserva=o.id_evento
   WHERE (o.ativo IS TRUE AND d.reserva IS NULL) IS DISTINCT FROM (c.id_evento IS NOT NULL)
      OR (c.id_evento IS NOT NULL AND coalesce(c.concluintes,0) IS DISTINCT FROM o.concluintes)
      OR (d.reserva IS NOT NULL AND (d.retirar IS DISTINCT FROM o.concluintes OR d.reserva_ativa IS DISTINCT FROM o.ativo))
 ) THEN RAISE EXCEPTION 'Falha na conciliação dos eventos ativos da revisão'; END IF;
 IF EXISTS (
   SELECT 1 FROM _bqc_reservas_r2 d
   LEFT JOIN estudo.edicoes_2025_2026_20261227 e ON e.id_evento=d.principal AND e.data_final=d.data_final
   WHERE e.concluintes IS DISTINCT FROM d.retirar
      OR EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20261227 x WHERE x.id_evento=d.reserva)
      OR EXISTS (SELECT 1 FROM estudo.fat_perfil_br_2026_20261227 x WHERE x.id_evento=d.reserva)
 ) THEN RAISE EXCEPTION 'Edição principal ausente ou cópia de reserva ainda presente'; END IF;
END;
$validate$;
DO $integridade$
BEGIN
 IF (SELECT count(*) FROM estudo.fat_perfil_br_2026_20261227 f JOIN _sem_idade s ON s.evento=f.id_evento
     WHERE f.idade_range IS NULL AND f.id_geracao=0 AND f.id_cbat_categoria=0) <> 2108
 OR (SELECT count(*) FROM estudo.fat_perfil_br_2026_20261227 f JOIN _faixas_ara a USING(id_resultado)
     WHERE f.id_evento=49526 AND f.idade_range=a.idade_range) <> 221
 THEN RAISE EXCEPTION 'Conferir as idades e as gerações das exceções'; END IF;
 IF (SELECT count(*)<>1559 OR count(DISTINCT id_resultado)<>1559
       OR count(*) FILTER(WHERE id_evento=33084 AND homologado AND concluinte AND status_final=0)<>1559
     FROM estudo.vw_resultados_comparativo_2025_2026_20261227 WHERE id_resultado BETWEEN 32568528 AND 32570086)
 OR EXISTS(SELECT 1 FROM estudo.fat_perfil_br_2026_20261227 WHERE id_resultado BETWEEN 32568528 AND 32570086)
 OR NOT EXISTS(SELECT 1 FROM estudo.edicoes_2025_2026_20261227 WHERE id_evento=33084 AND ano=2025 AND concluintes=1559)
 THEN RAISE EXCEPTION 'Lote de São Paulo precisa aparecer somente uma vez, em 2025'; END IF;
END;
$integridade$;
DO $conf$
BEGIN
 IF EXISTS (
   WITH v AS (-- Anual 2026. Mesmo formato e critérios do controle independente 460.
-- As duas edições e os totais por prova foram congelados na mesma transação da fato.
SELECT ano,extract(month FROM data_final)::int AS mes,make_date(ano,12,26) AS corte,
 count(*) AS cadastradas,count(*) FILTER(WHERE registros_coletados>0) AS coletadas,
 count(*) FILTER(WHERE concluintes>0) AS com_conclusoes,
 sum(coalesce(concluintes,0)) AS participacoes,sum(coalesce(feminino,0)) AS femininas,
 max(data_final) FILTER(WHERE concluintes>0) AS ultima_prova
FROM estudo.edicoes_2025_2026_20261227
WHERE na_janela
GROUP BY ano,extract(month FROM data_final) ORDER BY ano,mes
   ), atual AS (SELECT to_jsonb(x) AS linha FROM v x), controle AS (
      SELECT jsonb_array_elements(result->'rows') AS linha FROM estudo.notebook_runs WHERE id=852
   )
   (SELECT linha FROM atual EXCEPT ALL SELECT linha FROM controle)
   UNION ALL
   (SELECT linha FROM controle EXCEPT ALL SELECT linha FROM atual)
 ) THEN RAISE EXCEPTION 'Divergência nos 24 meses. Atualizar a conferência antes da carga'; END IF;
END;
$conf$;
DO $conf$
BEGIN
 IF EXISTS (
   WITH v AS (-- Brasil que Corre Provas · capítulo de idades do rascunho anual. Corte da carga em 26/12.
-- A fato já exige BR, status 0, homologado e concluinte. Um ID de resultado, uma participação.
-- Datas de nascimento vêm do cadastro operacional pelo ID do resultado no momento da execução.
-- Em 31/12 a idade é a diferença dos anos. Sem nascimento plausível, exigimos inclusão integral.
-- A leitura anterior separava até 13 e 14 a 19 e usava 5 anos de 20 a 69. A nova reúne até 19,
-- depois décadas até 69. Ambas fecham em 70+. Não redistribuir faixas ou inventar anos de nascimento.
-- Cada percentual considera a população completa do recorte, incluindo lacunas.
WITH bruto AS (
 SELECT f.sexo,f.idade_range AS faixa,
   CASE WHEN r.data_nascimento<=f.data_evento AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120
        THEN 2026-extract(year FROM r.data_nascimento)::integer END AS idade,
   count(*) AS n
 FROM estudo.fat_perfil_br_2026_20261227 f LEFT JOIN public.tb_resultados r USING(id_resultado)
 WHERE f.data_evento BETWEEN DATE '2026-01-01' AND DATE '2026-12-26'
 GROUP BY 1,2,3
), normal AS (
 SELECT *, CASE WHEN idade IS NOT NULL THEN int4range(idade,idade+1,'[)')
     WHEN NOT isempty(faixa) AND lower(faixa) BETWEEN 0 AND 120 AND (upper(faixa) IS NULL OR upper(faixa)<=121) THEN faixa END AS intervalo
 FROM bruto
), decadas(ordem,rotulo,limite) AS (
 VALUES (1,'Até 19',int4range(0,20)), (2,'20–29',int4range(20,30)), (3,'30–39',int4range(30,40)),
 (4,'40–49',int4range(40,50)), (5,'50–59',int4range(50,60)), (6,'60–69',int4range(60,70)), (7,'70+',int4range(70,NULL))
), classificados AS MATERIALIZED (
 SELECT n.sexo,n.n,d.rotulo,
   CASE WHEN n.idade IS NOT NULL THEN 'Nascimento plausível'
        WHEN d.ordem IS NOT NULL THEN 'Faixa da categoria'
        WHEN n.faixa IS NULL THEN 'Sem idade informada'
        WHEN n.intervalo IS NULL THEN 'Faixa inválida' ELSE 'Faixa ampla' END AS origem,
   CASE WHEN d.ordem=7 THEN true WHEN d.ordem=1 THEN upper(n.intervalo)<=14 OR lower(n.intervalo)>=14
        WHEN d.ordem IS NOT NULL THEN lower(n.intervalo)/5=(upper(n.intervalo)-1)/5 ELSE false END AS cinco
 FROM normal n LEFT JOIN decadas d ON n.intervalo <@ d.limite
), indices AS (
 SELECT 'idades_' AS eixo, ordem,rotulo FROM decadas
 UNION ALL SELECT 'qualidade_idades_',1,'Nascimento plausível'
 UNION ALL SELECT 'qualidade_idades_',2,'Faixa da categoria'
 UNION ALL SELECT 'qualidade_idades_',3,'Faixa ampla'
 UNION ALL SELECT 'qualidade_idades_',4,'Sem idade informada'
 UNION ALL SELECT 'qualidade_idades_',5,'Faixa inválida'
 UNION ALL SELECT 'cobertura_idades_',1,'Faixas de 5 anos'
 UNION ALL SELECT 'cobertura_idades_',2,'Faixas de 10 anos'
), sexos(genero) AS (VALUES ('geral'),('F'),('M')), apuracao AS (
 SELECT i.eixo||s.genero AS serie,i.ordem,i.rotulo,
   coalesce(sum(c.n) FILTER(WHERE CASE i.eixo
      WHEN 'idades_' THEN c.rotulo=i.rotulo WHEN 'qualidade_idades_' THEN c.origem=i.rotulo
      ELSE CASE WHEN i.ordem=1 THEN c.cinco ELSE c.rotulo IS NOT NULL END END),0)::bigint AS contagem,
   sum(c.n)::bigint AS denominador
 FROM indices i CROSS JOIN sexos s
 JOIN classificados c ON s.genero='geral' OR s.genero=c.sexo
 GROUP BY 1,2,3
)
SELECT serie,ordem,rotulo,contagem,denominador,round(100.0*contagem/nullif(denominador,0),4) AS percentual,DATE '2026-12-26' AS corte
FROM apuracao ORDER BY serie,ordem
   ), atual AS (SELECT to_jsonb(x) AS linha FROM v x), controle AS (
      SELECT jsonb_array_elements(result->'rows') AS linha FROM estudo.notebook_runs WHERE id=853
   )
   (SELECT linha FROM atual EXCEPT ALL SELECT linha FROM controle)
   UNION ALL
   (SELECT linha FROM controle EXCEPT ALL SELECT linha FROM atual)
 ) THEN RAISE EXCEPTION 'Divergência de idade em relação ao controle 853'; END IF;
END;
$conf$;


CREATE TABLE estudo.fat_perfil_br_2026_20261227_audit (
 singleton boolean PRIMARY KEY DEFAULT true CHECK(singleton),
 loaded_at timestamptz NOT NULL,snapshot_id text NOT NULL,source_script_sha256 text NOT NULL,
 function_contract jsonb NOT NULL,views_before jsonb NOT NULL,
 monthly_rows jsonb NOT NULL,quality jsonb NOT NULL,status text NOT NULL,
 cutoff date NOT NULL,periodos jsonb NOT NULL,checked_at timestamptz NOT NULL
);
INSERT INTO estudo.fat_perfil_br_2026_20261227_audit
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
 FROM estudo.fat_perfil_br_2026_20261227
), meses AS (
 SELECT date_trunc('month',data_evento)::date AS month,count(*) AS rows
 FROM estudo.fat_perfil_br_2026_20261227 GROUP BY 1
), periodos AS (
 SELECT p.ano,p.fim,count(*) AS cadastradas,
   count(*) FILTER(WHERE registros_coletados>0) AS com_coleta,
   count(*) FILTER(WHERE concluintes>0) AS com_concluintes,
   sum(coalesce(concluintes,0)) AS participacoes, max(data_final) FILTER(WHERE concluintes>0) AS ultima_prova
 FROM (SELECT DISTINCT * FROM (VALUES (2025,DATE '2025-12-26'),(2025,DATE '2025-12-31'),
       (2026,DATE '2026-12-26')) v(ano,fim)) p
 JOIN estudo.edicoes_2025_2026_20261227 e ON e.ano=p.ano AND e.data_final<=p.fim

 GROUP BY p.ano,p.fim
), conciliacao AS (
 SELECT p.ano,p.fim,count(*) AS provas_brutas,sum(e.concluintes) AS conclusoes_brutas,
   count(*) FILTER (WHERE e.ativo IS FALSE) AS provas_inativas,
   coalesce(sum(e.concluintes) FILTER (WHERE e.ativo IS FALSE),0) AS conclusoes_inativas,
   count(*) FILTER (WHERE e.ativo IS NULL) AS provas_ativo_nulo,
   coalesce(sum(e.concluintes) FILTER (WHERE e.ativo IS NULL),0) AS conclusoes_ativo_nulo,
   count(*) FILTER (WHERE e.ativo IS TRUE) AS provas_ativas,
   sum(e.concluintes) FILTER (WHERE e.ativo IS TRUE) AS conclusoes_ativas,
   count(d.reserva) AS reservas,coalesce(sum(d.retirar),0) AS conclusoes_reservas,
   count(d.reserva) FILTER (WHERE e.ativo IS NOT TRUE) AS reservas_ja_excluidas,
   coalesce(sum(d.retirar) FILTER (WHERE e.ativo IS NOT TRUE),0) AS conclusoes_ja_excluidas,
   count(d.reserva) FILTER (WHERE e.ativo IS TRUE) AS reservas_ativas,
   coalesce(sum(d.desconto_liquido),0) AS desconto_liquido,
   p.cadastradas AS provas_finais,p.participacoes AS conclusoes_finais
 FROM periodos p JOIN _bqc_origem_r2 e ON e.data_final BETWEEN make_date(p.ano,1,1) AND p.fim
 LEFT JOIN _bqc_reservas_r2 d ON d.reserva=e.id_evento
 GROUP BY p.ano,p.fim,p.cadastradas,p.participacoes
)
SELECT transaction_timestamp(),txid_current_snapshot()::text,
 'd9907382d2de1c9d396d4edb0d23c907c89aa0e74bca62cfa6783c99b34c6a08',
 (SELECT jsonb_object_agg(name,expected) FROM _bqc_contract WHERE kind='function'),
 (SELECT jsonb_object_agg(name,expected) FROM _bqc_contract WHERE kind='view'),
 (SELECT jsonb_agg(to_jsonb(m) ORDER BY m.month) FROM meses m),
 to_jsonb(q)||jsonb_build_object('manutencao',jsonb_build_object(
    'idades_execucao',848,'sem_idade',2108,'provas_sem_idade',(SELECT jsonb_agg(evento ORDER BY evento) FROM _sem_idade),
    'faixas_complementadas',221,'lote_sp_2025',1559,'controle_mensal',852,'controle_idades',853),
    'duplicidades',jsonb_build_object(
     'revisao','20261227','celula',614,'versao',1,'execucao',851,'triagem',845,
     'md5_resultado','de065af83492eac8d3506e1f6f90a9ae','sha256_sql','99f37fbd0ff2b430e2f84100616d04fe80b92fb860d06e811145b21e174fd475',
     'pares',20,'conclusoes_reservas',14899,'pendentes',57-20,
     'reservas_ja_excluidas',(SELECT count(*) FROM _bqc_reservas_r2 WHERE reserva_ativa IS NOT TRUE),
     'conclusoes_ja_excluidas',(SELECT coalesce(sum(retirar),0) FROM _bqc_reservas_r2 WHERE reserva_ativa IS NOT TRUE),
     'desconto_liquido',(SELECT sum(desconto_liquido) FROM _bqc_reservas_r2),
     'mapa',(SELECT jsonb_agg(to_jsonb(d) ORDER BY principal) FROM _bqc_reservas_r2 d)
  ),'conciliacao',(SELECT jsonb_agg(to_jsonb(c) ORDER BY c.ano,c.fim) FROM conciliacao c),'eligible',(SELECT sum(concluintes) FROM estudo.edicoes_2025_2026_20261227 WHERE ano=2026 AND na_janela)),
 'ready_for_review',DATE '2026-12-26',
 (SELECT jsonb_agg(to_jsonb(p) ORDER BY p.ano,p.fim) FROM periodos p),clock_timestamp()
FROM medidas q;

COMMENT ON TABLE estudo.fat_perfil_br_2026_20261227 IS 'Carga interna 2026, data_final até 2026-12-26 inclusive. IDs próprios da versão. Conciliar por id_resultado.';
COMMENT ON TABLE estudo.edicoes_2025_2026_20261227 IS 'Calendário BR de eventos ativos nos dois anos, sem as reservas identificadas no recibo em 2026. Para comparar, filtrar na_janela em ambos os anos. Contagens e vínculos no mesmo snapshot da fato.';
COMMENT ON TABLE estudo.fat_perfil_br_2026_20261227_audit IS 'Recibo interno. source_script_sha256 identifica o original do DBA. Corte por data_final. Horário de execução registrado em loaded_at.';
REVOKE ALL ON estudo.fat_perfil_br_2026_20261227,
    estudo.fat_perfil_br_2026_20261227_audit,
    estudo.edicoes_2025_2026_20261227,
    estudo.vwbi_perfil_br_2026_20261227,
    estudo.vw_resultados_2026_20261227,
    estudo.vw_resultados_comparativo_2025_2026_20261227 FROM PUBLIC;
GRANT SELECT ON estudo.fat_perfil_br_2026_20261227,
    estudo.fat_perfil_br_2026_20261227_audit,
    estudo.edicoes_2025_2026_20261227,
    estudo.vwbi_perfil_br_2026_20261227,
    estudo.vw_resultados_2026_20261227,
    estudo.vw_resultados_comparativo_2025_2026_20261227 TO estudo_reader;
COMMIT;

-- Recibo agregado do lote confirmado. O status ready_for_review indica
-- controles aprovados no banco. A revisão editorial e a publicação são separadas.
SELECT loaded_at,checked_at,cutoff,status,periodos,monthly_rows,quality,snapshot_id
FROM estudo.fat_perfil_br_2026_20261227_audit;

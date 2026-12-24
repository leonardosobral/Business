-- Reprocessamento histórico da regra i06 · 16/12/2026 · versão da função já instalada
-- Executar o arquivo inteiro em sessão nova do DataGrip como DBA, com parada no primeiro erro.
-- Não repetir o SQL de criação da função. Este arquivo aplica somente o lote conferido.
-- No erro, executar ROLLBACK. Nenhuma mudança persiste antes do COMMIT final.
-- Apenas conclusões elegíveis do Brasil em 2026 na execução 477 da célula 508.
-- Inclui o teto se a próxima faixa começa no ano seguinte na mesma prova, distância e sexo.
-- Limites em conflito, códigos ambíguos ou sem próxima faixa ficam para revisão.
-- A tabela de reversão guarda IDs e faixas, sem nomes ou datas de nascimento.
-- Não modifica congelamentos. Reexecutar 473, 474 e 508 após a confirmação.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL statement_timeout='8min';
SET LOCAL lock_timeout='3s';
SET LOCAL search_path=pg_catalog,public;
DO $check$
BEGIN
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '398b990eeb0e031cd9bd73abee2a1c0b' THEN
        RAISE EXCEPTION 'A definição de extrair_faixa_etaria mudou. Interromper e revisar.';
    END IF;
    IF to_regclass('estudo.bkp_idade_range_20261216_477') IS NOT NULL THEN
        RAISE EXCEPTION 'Já existe um lote de reversão. Não repetir o reprocessamento.';
    END IF;
END;
$check$;

CREATE TEMP TABLE idade_decisoes_477 ON COMMIT DROP AS
WITH lote AS MATERIALIZED (
    SELECT (x->>'id_evento')::integer AS id_evento,x->>'categoria' AS categoria,
           (l->>'minimo')::integer AS minimo,(l->>'maximo')::integer AS maximo,
           (x->>'total')::integer AS total
    FROM estudo.notebook_runs n
    JOIN estudo.notebook_cells c ON c.id=n.cell_id AND c.version=n.cell_version
    CROSS JOIN LATERAL jsonb_array_elements(n.result->'rows') l
    CROSS JOIN LATERAL jsonb_array_elements(l->'itens') x
    WHERE n.id=477 AND n.cell_id=508 AND n.status='ok' AND n.frozen AND NOT n.truncated
      AND NOT c.archived AND c.notebook_id=70 AND n.sql_text=trim(c.content)
      AND md5(c.content)='92ba8a77881ae91f58fb3ca541065c0d'
), eventos AS MATERIALIZED (
    SELECT e.id_evento,e.data_final
    FROM public.tb_evento_corridas e
    WHERE e.id_evento IN (SELECT id_evento FROM lote)
      AND e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
), por_categoria AS MATERIALIZED (
    SELECT r.id_evento,r.percurso,r.sexo,trim(r.nome_categoria) AS categoria,r.idade_range AS anterior,
           count(*) AS n,
           array_agg(r.id_resultado ORDER BY r.id_resultado) AS ids
    FROM eventos e JOIN public.tb_resultados r USING(id_evento)
    WHERE r.status_final=0 AND r.homologado AND r.concluinte
    GROUP BY 1,2,3,4,5
), vizinhos AS MATERIALIZED (
    SELECT DISTINCT id_evento,percurso,sexo,lower(anterior) AS inicio
    FROM por_categoria WHERE NOT isempty(anterior)
), candidatos AS MATERIALIZED (
    SELECT p.*,l.minimo,l.maximo,public.extrair_faixa_etaria(p.categoria)::int4range AS nova,
        v.inicio IS NOT NULL AS colide,
        w.inicio IS NOT NULL AS proxima
    FROM por_categoria p JOIN lote l USING(id_evento,categoria)
    LEFT JOIN vizinhos v ON v.id_evento=p.id_evento AND v.sexo=p.sexo AND v.percurso=p.percurso AND v.inicio=l.maximo
    LEFT JOIN vizinhos w ON w.id_evento=p.id_evento AND w.sexo=p.sexo AND w.percurso=p.percurso AND w.inicio=l.maximo+1
    WHERE p.anterior=int4range(l.minimo,l.maximo,'[)')
), decisoes AS (
    SELECT *, CASE WHEN nova IS DISTINCT FROM int4range(minimo,maximo,'[]') THEN 'revisar_codigo'
                   WHEN colide THEN 'revisar_sobreposicao'
                   WHEN NOT proxima THEN 'revisar_vizinha'
                   ELSE 'corrigir' END AS destino
    FROM candidatos
)
SELECT * FROM decisoes;

SELECT destino, sum(n) AS conclusoes, count(DISTINCT id_evento) AS provas
FROM pg_temp.idade_decisoes_477 GROUP BY destino ORDER BY destino;

CREATE TABLE estudo.bkp_idade_range_20261216_477 AS
SELECT u.id AS id_resultado,d.id_evento,d.categoria,d.anterior,d.nova,d.percurso,d.sexo
FROM pg_temp.idade_decisoes_477 d CROSS JOIN LATERAL unnest(d.ids) AS u(id)
WHERE d.destino='corrigir';
ALTER TABLE estudo.bkp_idade_range_20261216_477 ADD PRIMARY KEY(id_resultado);
REVOKE ALL ON estudo.bkp_idade_range_20261216_477 FROM PUBLIC;
ANALYZE estudo.bkp_idade_range_20261216_477;
DO $lote$
DECLARE
    quantidade bigint;
    assinatura text;
BEGIN
    SELECT count(*), md5(string_agg(id_resultado::text||'/'||id_evento::text||'/'||categoria||'/'||anterior::text||'/'||nova::text,'|' ORDER BY id_resultado))
      INTO quantidade,assinatura FROM estudo.bkp_idade_range_20261216_477;
    IF quantidade<>179611 OR assinatura IS DISTINCT FROM 'de4a4c10962c2a0ff1dc3ba6ed163a3e' THEN
        RAISE EXCEPTION 'O lote não corresponde ao conjunto conferido. Nenhuma atualização autorizada.';
    END IF;
    IF (SELECT sum(n) FROM pg_temp.idade_decisoes_477) IS DISTINCT FROM 187280 THEN
        RAISE EXCEPTION 'A fila de conferência mudou.';
    END IF;
    PERFORM e.id_evento FROM public.tb_evento_corridas e
    WHERE e.id_evento IN (SELECT id_evento FROM estudo.bkp_idade_range_20261216_477)
      AND e.ativo AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
    ORDER BY e.id_evento FOR SHARE;
    GET DIAGNOSTICS quantidade = ROW_COUNT;
    IF quantidade<>2042 THEN RAISE EXCEPTION 'Cadastro de eventos divergente'; END IF;
    UPDATE public.tb_resultados AS r
    SET idade_range=b.nova
    FROM estudo.bkp_idade_range_20261216_477 b
    WHERE r.id_resultado=b.id_resultado AND r.id_evento=b.id_evento
      AND r.idade_range=b.anterior AND trim(r.nome_categoria)=b.categoria
      AND r.percurso=b.percurso AND r.sexo=b.sexo
      AND r.homologado AND r.concluinte AND r.status_final=0;
    GET DIAGNOSTICS quantidade = ROW_COUNT;
    IF quantidade<>179611 THEN RAISE EXCEPTION 'Total inesperado de atualizações: %', quantidade; END IF;
    IF EXISTS (
        SELECT 1 FROM estudo.bkp_idade_range_20261216_477 b
        LEFT JOIN public.tb_resultados r USING (id_resultado)
        WHERE r.id_evento IS DISTINCT FROM b.id_evento OR r.idade_range IS DISTINCT FROM b.nova
    ) THEN RAISE EXCEPTION 'Conferência das faixas falhou'; END IF;
END;
$lote$;
COMMIT;

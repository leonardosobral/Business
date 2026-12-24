-- Reverte apenas o lote da execução 477. Mantém a tabela de auditoria.
-- Executar isoladamente, com parada no primeiro erro. Rodar ROLLBACK em caso de erro.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL statement_timeout='8min';
SET LOCAL lock_timeout='3s';
SET LOCAL search_path=pg_catalog,public;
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
    UPDATE public.tb_resultados AS r
    SET idade_range=b.anterior
    FROM estudo.bkp_idade_range_20261216_477 b
    WHERE r.id_resultado=b.id_resultado AND r.id_evento=b.id_evento
      AND r.idade_range=b.nova AND trim(r.nome_categoria)=b.categoria
      AND r.percurso=b.percurso AND r.sexo=b.sexo
      AND r.homologado AND r.concluinte AND r.status_final=0;
    GET DIAGNOSTICS quantidade = ROW_COUNT;
    IF quantidade<>179611 THEN RAISE EXCEPTION 'Total inesperado de atualizações: %', quantidade; END IF;
    IF EXISTS (
        SELECT 1 FROM estudo.bkp_idade_range_20261216_477 b
        LEFT JOIN public.tb_resultados r USING (id_resultado)
        WHERE r.id_evento IS DISTINCT FROM b.id_evento OR r.idade_range IS DISTINCT FROM b.anterior
    ) THEN RAISE EXCEPTION 'Conferência das faixas falhou'; END IF;
END;
$lote$;
COMMIT;

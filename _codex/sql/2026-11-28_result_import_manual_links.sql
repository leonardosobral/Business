-- Durable catalog links for an external event group. Read only by Business;
-- the public webhook continues writing its original submission and hints.
CREATE TABLE IF NOT EXISTS public.tb_resultados_importacoes_vinculos (
    event_group text PRIMARY KEY CHECK (event_group ~ '^[0-9a-f]{32}$'),
    id_evento integer NOT NULL REFERENCES public.tb_evento_corridas(id_evento) ON DELETE CASCADE,
    id_resultado_importacao bigint NOT NULL CHECK (id_resultado_importacao > 0),
    vinculado_por bigint NOT NULL CHECK (vinculado_por > 0),
    data_vinculo timestamptz NOT NULL DEFAULT now()
);

-- Expected: table present, five columns and one primary key.
SELECT to_regclass('public.tb_resultados_importacoes_vinculos') AS tabela,
       (SELECT count(*) FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'tb_resultados_importacoes_vinculos') AS colunas,
       (SELECT count(*) FROM pg_constraint
        WHERE conrelid = to_regclass('public.tb_resultados_importacoes_vinculos') AND contype = 'p') AS chaves_primarias;

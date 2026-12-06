BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL ROLE runner_dba;

ALTER TABLE public.tb_evento_corridas
    ADD COLUMN urls_inscricao_adicionais jsonb NOT NULL DEFAULT '[]'::jsonb,
    ADD CONSTRAINT evento_urls_inscricao_adicionais_list
        CHECK (jsonb_typeof(urls_inscricao_adicionais) = 'array'
               AND jsonb_array_length(urls_inscricao_adicionais) <= 10);

COMMIT;

BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL ROLE runner_dba;

CREATE TABLE public.tb_evento_comunicados_largada (
    id_evento integer NOT NULL REFERENCES public.tb_evento_corridas(id_evento) ON DELETE CASCADE,
    id_evento_percurso integer NOT NULL REFERENCES public.tb_evento_corridas_percursos(id_evento_percurso) ON DELETE CASCADE,
    id_conta bigint NOT NULL,
    id_usuario bigint NOT NULL,
    versao integer NOT NULL DEFAULT 1 CHECK (versao > 0),
    ativo boolean NOT NULL,
    comunicado jsonb NOT NULL CHECK (jsonb_typeof(comunicado) = 'object'),
    atualizado_em timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (id_evento, id_evento_percurso),
    CHECK (NOT ativo OR (
        comunicado ?& ARRAY['eventId','courseId','first','last','day','reviewed','validUntil','officialHost','url','status']
        AND comunicado->>'eventId'=id_evento::text AND comunicado->>'courseId'=id_evento_percurso::text
        AND comunicado->>'status' IN ('confirmed','pending')
    ) IS TRUE)
);

-- A retirada é uma atualização de versão. Não apagar o histórico da organização.
CREATE TABLE public.tb_evento_comunicados_largada_log (
    id_registro bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_evento integer NOT NULL,
    id_evento_percurso integer NOT NULL,
    id_conta bigint NOT NULL,
    id_usuario bigint NOT NULL,
    versao integer NOT NULL,
    ativo boolean NOT NULL,
    comunicado jsonb NOT NULL,
    registrado_em timestamptz NOT NULL DEFAULT now()
);

REVOKE ALL ON public.tb_evento_comunicados_largada, public.tb_evento_comunicados_largada_log FROM PUBLIC;
COMMIT;

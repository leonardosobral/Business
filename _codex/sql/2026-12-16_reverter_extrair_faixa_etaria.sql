-- Road Runners · 16/12/2026 · Reversão para a definição anterior
-- Rodar o arquivo inteiro em sessão nova, com interrupção no primeiro erro.
-- Qualquer erro exige ROLLBACK antes de continuar. A verificação ignora CR de fim de linha.
-- Preserva a assinatura, o dono e as permissões. Não altera registros nem congelamentos.
-- Novas coletas e reimportações passam a usar a definição instalada.
-- As duas rotinas de importação podem gravar idade_range também no ON CONFLICT.
-- A reversão do código não restaura faixas de importações já realizadas.
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '20s';
SET LOCAL standard_conforming_strings = on;

DO $conferir$
BEGIN
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '398b990eeb0e031cd9bd73abee2a1c0b' THEN
        RAISE EXCEPTION 'A função diverge da versão esperada. Revisar com o DBA antes de prosseguir.';
    END IF;
END;
$conferir$;

CREATE OR REPLACE FUNCTION public.extrair_faixa_etaria(texto text)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
DECLARE
    v_min TEXT;
    v_max TEXT;
BEGIN

    -------------------------------------------------------------------
    -- Proteção para NULL
    -------------------------------------------------------------------
    IF texto IS NULL THEN
        RETURN NULL;
    END IF;


    -------------------------------------------------------------------
    -- 1) ATÉ / ATE
    --
    -- Exemplos:
    --   F-ATÉ-19   -> [0,20)
    --   M-ATE-19   -> [0,20)
    --   M- ATÉ 29  -> [0,30)
    --   ATE 39     -> [0,40)
    --   ATÉ 99     -> [0,99]
    -------------------------------------------------------------------

    v_max := NULL;

    SELECT m[1]
    INTO v_max
    FROM regexp_matches(
        upper(texto),
        '(?:ATÉ|ATE)\s*[-–—]?\s*(\d{1,2})(?!\d)'
    ) AS m
    LIMIT 1;

    IF v_max IS NOT NULL THEN

        IF v_max::integer > 99 THEN
            RETURN NULL;
        END IF;

        IF v_max::integer = 99 THEN
            RETURN '[0,99]';
        END IF;

        -- Mantém a regra anterior
        IF substring(v_max, length(v_max), 1) IN ('4', '9') THEN
            v_max := (v_max::integer + 1)::text;
        END IF;

        RETURN '[0,' || v_max || ')';

    END IF;


    -------------------------------------------------------------------
    -- 2) SUB NN / SUB NN ANOS
    --
    -- Regra definida:
    -- a idade informada também está incluída.
    --
    -- Exemplos:
    --   SUB 20       -> [0,21)
    --   SUB 20 ANOS  -> [0,21)
    --   SUB-20       -> [0,21)
    --   SUB-20 ANOS  -> [0,21)
    -------------------------------------------------------------------

    v_max := NULL;

    SELECT m[1]
    INTO v_max
    FROM regexp_matches(
        upper(texto),
        '\mSUB\s*[-–—]?\s*(\d{1,2})(?!\d)'
    ) AS m
    LIMIT 1;

    IF v_max IS NOT NULL THEN

        IF v_max::integer > 99 THEN
            RETURN NULL;
        END IF;

        -- Se SUB 99, mantemos nosso limite máximo convencionado
        IF v_max::integer = 99 THEN
            RETURN '[0,99]';
        END IF;

        -- SUB 20 inclui a idade de 20 anos
        v_max := (v_max::integer + 1)::text;

        RETURN '[0,' || v_max || ')';

    END IF;


    -------------------------------------------------------------------
    -- 3) Faixa explícita terminando em 100
    --
    -- 100 é considerado equivalente a 99.
    --
    -- Exemplos:
    --   M-1-100   -> [1,99]
    --   M-14-100  -> [14,99]
    --   F-50-100  -> [50,99]
    --   M-70-100  -> [70,99]
    --
    -- Também aceita:
    --   50–100
    --   50—100
    -------------------------------------------------------------------

    v_min := NULL;

    SELECT m[1]
    INTO v_min
    FROM regexp_matches(
        upper(texto),
        '(?<!\d)(\d{1,2})\s*[-–—]\s*100(?!\d)'
    ) AS m
    LIMIT 1;

    IF v_min IS NOT NULL THEN

        IF v_min::integer > 99 THEN
            RETURN NULL;
        END IF;

        RETURN '[' || v_min || ',99]';

    END IF;


    -------------------------------------------------------------------
    -- 4) Faixa explícita normal
    --
    -- Separadores reconhecidos:
    --
    --   -    hífen normal
    --   –    en dash
    --   —    em dash
    --   /
    --   A
    --   a
    --
    -- Exemplos:
    --   10-17
    --   30–39
    --   40–49
    --   30—39
    --   10/17
    --   10A17
    --   10 a 17
    --   M1-13
    --   M-1-13
    --   M-2-99
    --   10K F-30/39
    -------------------------------------------------------------------

    v_min := NULL;
    v_max := NULL;

    SELECT
        m[1],
        m[2]
    INTO
        v_min,
        v_max
    FROM regexp_matches(
        texto,
        '(?<!\d)(\d{1,2})\s*(?:[-–—]|/|A|a|\s+a\s+)\s*(\d{1,2})(?!\d)'
    ) AS m
    LIMIT 1;

    IF v_min IS NOT NULL THEN

        IF v_min::integer > 99
           OR v_max::integer > 99
           OR v_min::integer > v_max::integer
        THEN
            RETURN NULL;
        END IF;

        IF v_max::integer = 99 THEN
            RETURN '[' || v_min || ',99]';
        END IF;

        -- Mantém a regra anterior:
        -- 30-39 -> [30,40)
        -- 40-49 -> [40,50)
        -- 30-34 -> [30,35)
        IF substring(v_max, length(v_max), 1) IN ('4', '9') THEN
            v_max := (v_max::integer + 1)::text;
        END IF;

        RETURN '[' || v_min || ',' || v_max || ')';

    END IF;


    -------------------------------------------------------------------
    -- 5) Faixa separada apenas por espaço
    --
    -- Exemplos:
    --   30 39 F -> [30,40)
    --   30 39 M -> [30,40)
    --   20 29 F -> [20,30)
    --   30 34 M -> [30,35)
    --   60 69 M -> [60,70)
    --   70 99 M -> [70,99]
    -------------------------------------------------------------------

    v_min := NULL;
    v_max := NULL;

    SELECT
        m[1],
        m[2]
    INTO
        v_min,
        v_max
    FROM regexp_matches(
        texto,
        '(?<!\d)(\d{1,2})\s+(\d{1,2})(?!\d)'
    ) AS m
    LIMIT 1;

    IF v_min IS NOT NULL THEN

        IF v_min::integer > 99
           OR v_max::integer > 99
           OR v_min::integer > v_max::integer
        THEN
            RETURN NULL;
        END IF;

        IF v_max::integer = 99 THEN
            RETURN '[' || v_min || ',99]';
        END IF;

        IF substring(v_max, length(v_max), 1) IN ('4', '9') THEN
            v_max := (v_max::integer + 1)::text;
        END IF;

        RETURN '[' || v_min || ',' || v_max || ')';

    END IF;


    -------------------------------------------------------------------
    -- 6) Faixa concatenada
    --
    -- Exemplos:
    --   1019      -> [10,20)
    --   10F1629   -> [16,30)
    --   10F5559   -> [55,60)
    --   10F6099   -> [60,99]
    -------------------------------------------------------------------

    v_min := NULL;
    v_max := NULL;

    SELECT
        m[1],
        m[2]
    INTO
        v_min,
        v_max
    FROM regexp_matches(
        texto,
        '(?<!\d)(\d{2})(\d{2})(?!\d)'
    ) AS m
    LIMIT 1;

    IF v_min IS NOT NULL THEN

        IF v_min::integer > 99
           OR v_max::integer > 99
           OR v_min::integer > v_max::integer
        THEN
            RETURN NULL;
        END IF;

        IF v_max::integer = 99 THEN
            RETURN '[' || v_min || ',99]';
        END IF;

        IF substring(v_max, 2, 1) IN ('4', '9') THEN
            v_max := (v_max::integer + 1)::text;
        END IF;

        RETURN '[' || v_min || ',' || v_max || ')';

    END IF;


    -------------------------------------------------------------------
    -- 7) ACIMA
    --
    -- Exemplos:
    --   60 ACIMA F -> [60,99]
    --   60 ACIMA   -> [60,99]
    -------------------------------------------------------------------

    v_min := NULL;

    SELECT m[1]
    INTO v_min
    FROM regexp_matches(
        upper(texto),
        '(?<!\d)(\d{1,2})\s+ACIMA(?![A-Z])'
    ) AS m
    LIMIT 1;

    IF v_min IS NOT NULL THEN

        IF v_min::integer > 99 THEN
            RETURN NULL;
        END IF;

        RETURN '[' || v_min || ',99]';

    END IF;


    -------------------------------------------------------------------
    -- 8) OU+
    --
    -- Exemplos:
    --   F70OU+ -> [70,99]
    --   M60OU+ -> [60,99]
    -------------------------------------------------------------------

    v_min := NULL;

    SELECT m[1]
    INTO v_min
    FROM regexp_matches(
        upper(texto),
        '(?<!\d)(\d{1,2})\s*OU\s*\+'
    ) AS m
    LIMIT 1;

    IF v_min IS NOT NULL THEN

        IF v_min::integer > 99 THEN
            RETURN NULL;
        END IF;

        RETURN '[' || v_min || ',99]';

    END IF;


    -------------------------------------------------------------------
    -- 9) Faixa aberta: NN+
    --
    -- Exemplos:
    --   60+
    --   70+
    --   F70+
    --   10K-F60+
    -------------------------------------------------------------------

    v_min := NULL;

    SELECT m[1]
    INTO v_min
    FROM regexp_matches(
        texto,
        '(?<!\d)(\d{1,2})\s*\+(?!\d)'
    ) AS m
    LIMIT 1;

    IF v_min IS NOT NULL THEN

        IF v_min::integer > 99 THEN
            RETURN NULL;
        END IF;

        RETURN '[' || v_min || ',99]';

    END IF;


    -------------------------------------------------------------------
    -- 10) Faixa aberta: +NN
    --
    -- Exemplos:
    --   +60
    --   (M) +60
    -------------------------------------------------------------------

    v_min := NULL;

    SELECT m[1]
    INTO v_min
    FROM regexp_matches(
        texto,
        '\+\s*(\d{1,2})(?!\d)'
    ) AS m
    LIMIT 1;

    IF v_min IS NOT NULL THEN

        IF v_min::integer > 99 THEN
            RETURN NULL;
        END IF;

        RETURN '[' || v_min || ',99]';

    END IF;


    -------------------------------------------------------------------
    -- Nenhuma faixa etária reconhecida
    -------------------------------------------------------------------

    RETURN NULL;

END;
$function$;

DO $conferir$
BEGIN
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '9efd9786f222a849a42f29203919c8ed' THEN
        RAISE EXCEPTION 'A função diverge da versão esperada. Revisar com o DBA antes de prosseguir.';
    END IF;
END;
$conferir$;

COMMIT;

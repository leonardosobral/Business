-- Road Runners · 16/12/2026 · Proposta para revisão do DBA · incluir a última idade da faixa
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
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '9efd9786f222a849a42f29203919c8ed' THEN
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
    --   de 30 até 39 anos -> [30,40)
    -------------------------------------------------------------------

    -- Evitar que marcadores genéricos de importação virem idades 0 ou 1.
    IF upper(btrim(texto)) ~ '^(?:[0-9]{0,2}[MFX]{1,2}[- ]?)?(?:0000|0?1[-/]0?1|0?0[-/]0?0)$' THEN
        RETURN NULL;
    END IF;

    -- Priorizar a idade explícita em "3 - 6 a 9 anos" e "de 30 até 39 anos".
    -- O limite inicial deve começar uma palavra. O 5 de F5 ATE 29 não é idade.
    IF upper(texto) ~ 'AT[EÉé]|ANOS?' THEN
        SELECT m[1], m[2] INTO v_min, v_max
        FROM regexp_matches(
            upper(texto),
            '\m(\d{1,2})\s+(?:AT[EÉé]|A)\s+(\d{1,2})\s+ANOS?\M'
        ) AS m LIMIT 1;
        IF v_min IS NULL THEN
            SELECT m[1], m[2] INTO v_min, v_max
            FROM regexp_matches(
                upper(texto),
                '\m(\d{1,2})\s+AT[EÉé]\s+(\d{1,2})(?!\d)(?!\s*KM?\M)'
            ) AS m LIMIT 1;
        END IF;
        IF v_min IS NOT NULL THEN
            IF v_min::integer > v_max::integer THEN
                RETURN NULL;
            END IF;
            IF v_max::integer = 99 THEN
                RETURN '[' || v_min || ',99]';
            END IF;
            RETURN int4range(v_min::integer, v_max::integer, '[]')::text;
        END IF;
        SELECT m[1] INTO v_max
        FROM regexp_matches(
            upper(texto),
            'AT[EÉé]\s*[-–—]?\s*(\d{1,2})(?!\d)(?!\s*KM?\M)'
        ) AS m LIMIT 1;
    END IF;

    IF v_max IS NOT NULL THEN

        IF v_max::integer > 99 THEN
            RETURN NULL;
        END IF;

        IF v_max::integer = 99 THEN
            RETURN '[0,99]';
        END IF;

        -- ATÉ inclui a idade escrita, qualquer que seja o último algarismo.
        RETURN int4range(0, v_max::integer, '[]')::text;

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

        -- Os dois extremos são inclusivos. Exemplo: de 36 a 41 equivale a [36,42).
        RETURN int4range(v_min::integer, v_max::integer, '[]')::text;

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

    -- F5 60+ / M10 60+: a distância antecede uma faixa aberta.
    -- Sem "+" nos códigos ambíguos de distância observados, exigir revisão.
    IF upper(btrim(texto)) ~ '^[MF]V?\d{1,2}\s+\d{2}\s*\+$' THEN
        v_min := substring(btrim(texto) FROM '(\d{2})\s*\+$');
        RETURN '[' || v_min || ',99]';
    END IF;
    IF upper(btrim(texto)) ~ '^[MF]V?(?:[4-8]|10|14|21|42)\s+(?:50|60|70)$' THEN
        RETURN NULL;
    END IF;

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

        -- Os dois extremos são inclusivos. Exemplo: de 36 a 41 equivale a [36,42).
        RETURN int4range(v_min::integer, v_max::integer, '[]')::text;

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

        -- Preservar 2024 / 2029 como códigos de faixa e M2025 / F2025 com prefixo.
        -- Um ano solto no título de uma corrida não fornece a idade.
        IF v_min IN ('19','20') AND upper(texto) ~ '\m(?:ANO|EDI[CÇ][AÃ]O|CORRIDA|PROVA)\s+(?:DE\s+)?(?:19|20)\d{2}\M' THEN
            RETURN NULL;
        END IF;

        IF v_min::integer > 99
           OR v_max::integer > 99
           OR v_min::integer > v_max::integer
        THEN
            RETURN NULL;
        END IF;

        IF v_max::integer = 99 THEN
            RETURN '[' || v_min || ',99]';
        END IF;

        -- Os dois extremos são inclusivos. Exemplo: de 36 a 41 equivale a [36,42).
        RETURN int4range(v_min::integer, v_max::integer, '[]')::text;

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
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')) IS DISTINCT FROM '398b990eeb0e031cd9bd73abee2a1c0b' THEN
        RAISE EXCEPTION 'A função diverge da versão esperada. Revisar com o DBA antes de prosseguir.';
    END IF;
END;
$conferir$;

DO $validar$
DECLARE
    caso record;
    obtido text;
BEGIN
    FOR caso IN
        SELECT * FROM (VALUES
            ('30 até 39'::text, '[30,40)'::text),
            ('M51 60'::text, '[51,61)'::text),
            ('F5 65+'::text, '[65,99]'::text),
            ('F5 60+'::text, '[60,99]'::text),
            ('M10 60+'::text, '[60,99]'::text),
            ('M21 70'::text, NULL::text),
            ('M42 70'::text, NULL::text),
            ('M10 60'::text, NULL::text),
            ('F10 60'::text, NULL::text),
            ('M5 60'::text, NULL::text),
            ('M14 70'::text, NULL::text),
            ('M0000'::text, NULL::text),
            ('5F0000'::text, NULL::text),
            ('F-1-1'::text, NULL::text),
            ('3 - 6 a 9 anos'::text, '[6,10)'::text),
            ('F5 30-39'::text, '[30,40)'::text),
            ('M-36-41'::text, '[36,42)'::text),
            ('M1617'::text, '[16,18)'::text),
            ('M3640'::text, '[36,41)'::text),
            ('F3140'::text, '[31,41)'::text),
            ('F30/34'::text, '[30,35)'::text),
            ('F35-39'::text, '[35,40)'::text),
            ('F 31 40'::text, '[31,41)'::text),
            ('10K F-30/39'::text, '[30,40)'::text),
            ('10F1629'::text, '[16,30)'::text),
            ('5F2030'::text, '[20,31)'::text),
            ('M2025'::text, '[20,26)'::text),
            ('2024'::text, '[20,25)'::text),
            ('2029'::text, '[20,30)'::text),
            ('CORRIDA 2026'::text, NULL::text),
            ('F-ATÉ-19'::text, '[0,20)'::text),
            ('ATE 20'::text, '[0,21)'::text),
            ('ATÉ 0'::text, '[0,1)'::text),
            ('F5 ATE 29'::text, '[0,30)'::text),
            ('M10 ATE 19'::text, '[0,20)'::text),
            ('5 km até 29 anos'::text, '[0,30)'::text),
            ('Feminino de 30 até 39 anos'::text, '[30,40)'::text),
            ('Masculino de 31 ATE 40 ANOS'::text, '[31,41)'::text),
            ('Fem 40 até 49 anos'::text, '[40,50)'::text),
            ('DE 50 ATE 99 ANOS'::text, '[50,99]'::text),
            ('DE 46 ATÉ 31 ANOS'::text, NULL::text),
            ('M-31-31'::text, '[31,32)'::text),
            ('M-31-30'::text, NULL::text),
            ('30–40'::text, '[30,41)'::text),
            ('31—40'::text, '[31,41)'::text),
            ('F 31 A 40'::text, '[31,41)'::text),
            ('F-1-100'::text, '[1,99]'::text),
            ('F-70-99'::text, '[70,99]'::text),
            ('F70OU+'::text, '[70,99]'::text),
            ('60+'::text, '[60,99]'::text),
            ('+60'::text, '[60,99]'::text),
            ('60 ACIMA F'::text, '[60,99]'::text),
            ('SUB 20'::text, '[0,21)'::text),
            ('SUB29M'::text, '[0,30)'::text),
            ('ATÉ 99'::text, '[0,99]'::text),
            ('GERAL F SOCIO'::text, NULL::text),
            ('PCD'::text, NULL::text),
            ('10KM'::text, NULL::text),
            (''::text, NULL::text),
            (NULL::text, NULL::text)
        ) AS casos(rotulo, esperado)
    LOOP
        obtido := public.extrair_faixa_etaria(caso.rotulo);
        IF obtido::int4range IS DISTINCT FROM caso.esperado::int4range THEN
            RAISE EXCEPTION 'Categoria %, esperado %, obtido %', caso.rotulo, caso.esperado, obtido;
        END IF;
    END LOOP;
END;
$validar$;

COMMIT;

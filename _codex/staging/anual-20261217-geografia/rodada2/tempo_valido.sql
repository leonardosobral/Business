CREATE OR REPLACE FUNCTION public.tempo_valido(p_tempo character varying)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
DECLARE
    --tempo_valido boolean := p_tempo ~ '^([0-1]{1}[0-9]{1}|[2-2]{1}[0-3]{1}):([0-5]{1}[0-9]{1}|[2-2]{1}[0-4]{1}):([0-5]{1}[0-9]{1}|[2-2]{1}[0-4]{1})$';
    tempo_valido boolean := p_tempo ~ '^(([01]?[0-9])|([2][0-3])):([0-5][0-9])(:[0-5][0-9](?:[.]\d{1,3})?)?$';
BEGIN
    RETURN tempo_valido;
END;
$function$

-- Administração do Todo Santo Dia. Requer o índice parcial ..._distancias_indice.sql.
-- Sem FK para a linha sincronizada. Se o Strava recriar a mesma atividade
-- para o mesmo atleta, a decisão mais recente continua valendo.
CREATE TABLE public.tsd_distancia_revisoes (
    revision_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    activity_id bigint NOT NULL CHECK (activity_id > 0),
    athlete_id bigint NOT NULL CHECK (athlete_id > 0),
    state text NOT NULL CHECK (state IN ('automatico','revisao','corrigida','original')),
    corrected_meters integer,
    reason text NOT NULL CHECK (length(btrim(reason)) BETWEEN 3 AND 400),
    admin_id integer CHECK (admin_id > 0),
    changed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    previous_revision bigint NOT NULL CHECK (previous_revision >= 0),
    CHECK (CASE WHEN state = 'corrigida' THEN corrected_meters IS NOT NULL AND corrected_meters >= 1000
                ELSE corrected_meters IS NULL END),
    UNIQUE (activity_id, athlete_id, previous_revision)
);

CREATE INDEX tsd_distancia_revisoes_atual_idx
    ON public.tsd_distancia_revisoes (activity_id, athlete_id, revision_id DESC);

-- Só para exibir a distância de origem e para liberações explícitas.
-- O payload de exclusão não contém distância e pode substituir o JSON original.
CREATE FUNCTION public.tsd_distancia_origem(raw_distance text, saved_distance double precision)
RETURNS numeric LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT CASE WHEN raw_distance ~ '^[0-9]{1,12}([.][0-9]{1,9})?$' THEN raw_distance::numeric
                ELSE saved_distance::numeric END
$$;

-- Apenas exceções. A tabela do Strava e as regras de dia válido ficam intactas.
-- Consumidores usam COALESCE(ajuste.metros, corrida.distance::numeric).
CREATE VIEW public.tsd_distancia_ajustes AS
WITH decisoes AS (
    SELECT DISTINCT ON (activity_id, athlete_id)
           activity_id, athlete_id, revision_id, state, corrected_meters
    FROM public.tsd_distancia_revisoes
    ORDER BY activity_id, athlete_id, revision_id DESC
), sinalizadas AS (
    SELECT activity_id, athlete_id FROM public.tb_strava_activities
    WHERE type IN ('Run','VirtualRun','TrailRun') AND distance >= 990
      AND strava_raw->>'flagged' = 'true'
)
SELECT activity_id, athlete_id, s.activity_id IS NOT NULL AS flagged,
       coalesce(d.state, 'automatico') AS state, coalesce(d.revision_id, 0) AS revision_id,
       CASE WHEN d.state = 'corrigida' THEN d.corrected_meters::numeric
            WHEN d.state = 'original' THEN (
                SELECT public.tsd_distancia_origem(a.strava_raw->>'distance', a.distance)
                FROM public.tb_strava_activities a
                WHERE a.activity_id = d.activity_id AND a.athlete_id = d.athlete_id
            )
            WHEN d.state = 'revisao' OR s.activity_id IS NOT NULL THEN 1000::numeric
       END AS metros
FROM sinalizadas s FULL JOIN decisoes d USING (activity_id, athlete_id);

-- Apenas a visão de cálculo pode ser consultada pelo portal.
REVOKE ALL ON public.tsd_distancia_revisoes FROM PUBLIC, runner;
REVOKE ALL ON public.tsd_distancia_ajustes FROM PUBLIC, runner;
GRANT SELECT ON public.tsd_distancia_ajustes TO runner;

-- Uma linha por atividade. Mesmas inscrições, janela e exclusões da Missão Lua.
CREATE VIEW public.tsd_distancias_lua_2026 AS
WITH inscritos AS (
    SELECT DISTINCT ON (u.strava_id) u.strava_id,
        CASE WHEN nullif(btrim(u.name),'') IS NULL OR u.name LIKE '%@%' THEN 'Atleta'
             ELSE u.name END AS athlete_name
    FROM public.tb_usuarios u
    LEFT JOIN public.tb_usuarios_gestao g ON g.id_usuario = u.id
    WHERE u.strava_id > 0 AND coalesce(g.ativo,true) AND NOT coalesce(g.excluido,false)
      AND EXISTS (SELECT 1 FROM public.desafios d WHERE d.id_usuario = u.id
                  AND d.desafio = 'todosantodia' AND d.status = 'C'
                  AND d.data_inscricao < DATE '2027-01-01')
    ORDER BY u.strava_id, u.id
)
SELECT a.activity_id, a.athlete_id, a.activity_date, i.athlete_name,
       public.tsd_distancia_origem(a.strava_raw->>'distance',a.distance) AS original_meters,
       coalesce(j.metros, a.distance::numeric) AS effective_meters,
       coalesce(j.flagged, false) AS flagged, coalesce(j.state, 'automatico') AS state,
       coalesce(j.revision_id, 0) AS revision_id, r.reason, r.changed_at
FROM inscritos i JOIN public.tb_strava_activities a ON a.athlete_id = i.strava_id
LEFT JOIN public.tsd_distancia_ajustes j USING (activity_id, athlete_id)
LEFT JOIN public.tsd_distancia_revisoes r ON r.revision_id = j.revision_id
WHERE a.activity_date BETWEEN DATE '2026-01-01' AND LEAST(current_date, DATE '2026-12-31')
  AND a.type IN ('Run','VirtualRun','TrailRun') AND a.distance >= 990
  AND a.distance < 'Infinity'::double precision
  AND (a.strava_raw->>'aspect_type' IS DISTINCT FROM 'delete'
       OR (a.activity_date <= DATE '2026-12-23'
           AND CAST(substring(a.strava_raw->>'event_time' FROM '^[1-9][0-9]{9}$') AS bigint) < 1798052006));

REVOKE ALL ON public.tsd_distancias_lua_2026 FROM PUBLIC, runner;

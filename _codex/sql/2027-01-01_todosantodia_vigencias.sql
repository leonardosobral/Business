-- Apply after Road Runners 2027-01-01_tsd_vigencias.sql. Keep all existing badges.
CREATE OR REPLACE PROCEDURE public.atualiza_todosantodia()
 LANGUAGE plpgsql
AS $procedure$
DECLARE

var_maior_sequencia integer;
var_sequencia_atual integer;
rec_participantes   record;
rec_atividades      record;
cur_participantes cursor for

SELECT
    distinct
    usr.id as usuario_id,
    usr.strava_id,
    pag.id_pagina, des.desafio, v.dias
FROM desafios des
inner join public.tsd_vigencias v on v.id_usuario = des.id_usuario
inner join tb_usuarios usr on usr.id = des.id_usuario
inner join tb_paginas pag on pag.id_usuario_cadastro = usr.id
WHERE des.status = 'C' and desafio = 'todosantodia'
ORDER BY usr.id;


BEGIN
    var_maior_sequencia  := 0;
    var_sequencia_atual  := 0;

    open cur_participantes;
    loop
        fetch cur_participantes into rec_participantes;
        exit when not found;

        WITH registros AS (
        select distinct dat_atividade from
            (
                SELECT DISTINCT activity_date::date AS dat_atividade
                FROM tb_strava_activities
                WHERE athlete_id = rec_participantes.strava_id
                    AND type IN ('Run', 'VirtualRun', 'TrailRun')
                    AND distance >= 990
                union all
                SELECT DISTINCT activity_date::date AS dat_atividade
                FROM tb_strava_activities
                WHERE id_athlete_donation = rec_participantes.strava_id
                    AND type IN ('Run', 'VirtualRun', 'TrailRun')
                    AND distance >= 990
            ) as qry_atividades
        WHERE dat_atividade <@ rec_participantes.dias AND dat_atividade <= current_date
        ),
        base AS (
        SELECT
            dat_atividade,
            ROW_NUMBER() OVER (ORDER BY dat_atividade) AS rn
        FROM registros
        ),
        grupos AS (
        SELECT
            dat_atividade,
            dat_atividade - rn::int AS grp
        FROM base
        ),
        sequencias AS (
        SELECT
            MIN(dat_atividade) AS dt_inicio,
            MAX(dat_atividade) AS dt_fim,
            COUNT(*)           AS qtd_dias
        FROM grupos
        GROUP BY grp
        ),
        ultima AS (
        SELECT *
        FROM sequencias
        ORDER BY dt_fim DESC
        LIMIT 1
        )
        SELECT distinct
        (SELECT MIN(dt_inicio) FROM sequencias) AS correndo_desde,
        (SELECT MAX(qtd_dias)  FROM sequencias) AS maior_sequencia,
        CASE
            WHEN (SELECT dt_fim FROM ultima) >= current_date - 1
            THEN (SELECT dt_inicio FROM ultima)
            ELSE NULL
        END AS correndo_atualmente,
        CASE
            WHEN (SELECT dt_fim FROM ultima) >= current_date - 1
            THEN (SELECT qtd_dias FROM ultima)
            ELSE NULL
        END AS sequencia_atual
        FROM grupos
        into
        rec_atividades;

if rec_atividades.maior_sequencia >= 30 then
        insert into
            tb_paginas_badges
            ( id_pagina, badge, valor, contador, meta )
        values
            ( rec_participantes.id_pagina, 'todosantodia_30', rec_atividades.maior_sequencia, 1, 30 )
        ON CONFLICT (id_pagina,badge) DO NOTHING;
        end if;

        if rec_atividades.maior_sequencia >= 100 then
        insert into
            tb_paginas_badges
            ( id_pagina, badge, valor, contador, meta )
        values
            ( rec_participantes.id_pagina, 'todosantodia_100', rec_atividades.maior_sequencia, 1, 100 )
        ON CONFLICT (id_pagina,badge) DO NOTHING;
        end if;

        if rec_atividades.maior_sequencia >= 365 then
        insert into
            tb_paginas_badges
            ( id_pagina, badge, valor, contador, meta )
        values
            ( rec_participantes.id_pagina, 'todosantodia_365', rec_atividades.maior_sequencia, 1, 365 )
        ON CONFLICT (id_pagina,badge) DO NOTHING;
        end if;

        if rec_atividades.maior_sequencia >= 500 then
        insert into
            tb_paginas_badges
            ( id_pagina, badge, valor, contador, meta )
        values
            ( rec_participantes.id_pagina, 'todosantodia_500', rec_atividades.maior_sequencia, 1, 500 )
        ON CONFLICT (id_pagina,badge) DO NOTHING;
        end if;

        if rec_atividades.maior_sequencia >= 750 then
        insert into
            tb_paginas_badges
            ( id_pagina, badge, valor, contador, meta )
        values
            ( rec_participantes.id_pagina, 'todosantodia_750', rec_atividades.maior_sequencia, 1, 750 )
        ON CONFLICT (id_pagina,badge) DO NOTHING;
        end if;

        if rec_atividades.maior_sequencia >= 1000 then
        insert into
            tb_paginas_badges
            ( id_pagina, badge, valor, contador, meta )
        values
            ( rec_participantes.id_pagina, 'todosantodia_1000', rec_atividades.maior_sequencia, 1, 1000 )
        ON CONFLICT (id_pagina,badge) DO NOTHING;
        end if;

        if rec_atividades.maior_sequencia >= 1500 then
        insert into
            tb_paginas_badges
            ( id_pagina, badge, valor, contador, meta )
        values
            ( rec_participantes.id_pagina, 'todosantodia_1500', rec_atividades.maior_sequencia, 1, 1500 )
        ON CONFLICT (id_pagina,badge) DO NOTHING;
        end if;

        if rec_atividades.maior_sequencia >= 2000 then
        insert into
            tb_paginas_badges
            ( id_pagina, badge, valor, contador, meta )
        values
            ( rec_participantes.id_pagina, 'todosantodia_2000', rec_atividades.maior_sequencia, 1, 2000 )
        ON CONFLICT (id_pagina,badge) DO NOTHING;
        end if;

    end loop;

    close cur_participantes;
END
$procedure$;

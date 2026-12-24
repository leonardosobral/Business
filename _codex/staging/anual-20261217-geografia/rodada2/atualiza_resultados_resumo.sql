CREATE OR REPLACE PROCEDURE public.atualiza_resultados_resumo(IN p_cod_evento integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE

BEGIN
    delete from tb_resultados_resumo where id_evento = p_cod_evento;

    insert into tb_resultados_resumo
    ( id_evento, percurso, modalidade, concluintes,inscritos,pace_medio,pace_medio_top_10,pace_medio_top_100,concluintes_sub3 )
      select
        id_evento,
        percurso,
        modalidade,
        count(*) FILTER (WHERE homologado = true and concluinte=true and status_final=0) as concluintes,
        count(*) as inscritos,
        avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as pace_medio,
        avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= 10 or classificacao_sexo <= 10) ) as pace_medio_top_10,
        avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= 100 or classificacao_sexo <= 100)) as pace_medio_top_100,
        count(*)  FILTER (WHERE homologado = true and concluinte=true and status_final=0 and tempo_total < '03:00:00'::time and percurso >= 42) as concluintes_sub3    from tb_resultados
    where id_evento  = p_cod_evento
    group by id_evento,percurso,modalidade;

    UPDATE tb_resultados_resumo
    SET tipo_corrida=subquery.tipo_corrida
    FROM (SELECT id_evento,percurso_evento,tipo_corrida from tb_evento_corridas_percursos
    ) AS subquery
    WHERE
    tb_resultados_resumo.id_evento  = p_cod_evento
    and tb_resultados_resumo.id_evento = subquery.id_evento
    and tb_resultados_resumo.percurso = subquery.percurso_evento;

    UPDATE tb_resultados_resumo
    SET tipo_corrida=subquery.tipo_corrida
    FROM (SELECT id_evento,percurso_evento,tipo_corrida from tb_evento_corridas_percursos
    ) AS subquery
    WHERE
    tb_resultados_resumo.tipo_corrida is null
    and tb_resultados_resumo.id_evento = subquery.id_evento
    and tb_resultados_resumo.percurso = subquery.percurso_evento;

END
$procedure$

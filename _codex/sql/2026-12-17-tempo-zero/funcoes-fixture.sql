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
$function$;
CREATE OR REPLACE PROCEDURE public.atualiza_resultados_resumo_2025(IN p_cod_evento integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE

BEGIN
    delete from tb_resultados_resumo_2025 where id_evento = p_cod_evento;

    insert into tb_resultados_resumo_2025
    (   id_evento,
        percurso,
        modalidade,
        sexo,
        concluintes,
        inscritos,
        pace_menor,
        pace_medio,
        pace_maior,
        pace_medio_top_10,
        pace_medio_top_100,
        pace_medio_5_porcento,
        pace_medio_10_porcento,
        pace_medio_50_porcento,
        limite_a,
        limite_a_concluintes,
        limite_b,
        limite_b_concluintes,
        limite_elite,
        limite_elite_concluintes,
        percentil,
        percentil_sem_desvio
    )
    WITH tot AS (
        SELECT
            id_evento,
            percurso,
            modalidade,
            sexo,
            count(*) as tot_atletas
        FROM
            tb_resultados
        where
            id_evento = p_cod_evento
        GROUP BY
            id_evento,
            percurso,
            modalidade,
            sexo
    )
        select
            res.id_evento,
            res.percurso,
            res.modalidade,
            res.sexo,
            count(*) FILTER (WHERE homologado = true and concluinte=true and status_final=0) as concluintes,
            count(*) as inscritos,
            min(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as pace_menor,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as pace_medio,
            max(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as pace_maior,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= 10  or classificacao_sexo <= 10)) as pace_medio_top_10,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= 100 or classificacao_sexo <= 100)) as pace_medio_top_100,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= (tot_atletas * 0.05) or classificacao_sexo <= (tot_atletas * 0.05))) as pace_medio_5_porcento,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= (tot_atletas * 0.10) or classificacao_sexo <= (tot_atletas * 0.10))) as pace_medio_10_porcento,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= (tot_atletas * 0.50) or classificacao_sexo <= (tot_atletas * 0.50))) as pace_medio_50_porcento,
            (select limite_a from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null) order by case when id_evento is null then 1 else 0 end limit 1) as limite_a,
            count(*)  FILTER (WHERE homologado = true and concluinte=true and status_final=0 and tempo_total < (select limite_a from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null))  ) as limite_a_concluintes,
            (select limite_b from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null) order by case when id_evento is null then 1 else 0 end limit 1) as limite_b,
            count(*)  FILTER (WHERE homologado = true and concluinte=true and status_final=0 and tempo_total < (select limite_b from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null))  ) as limite_b_concluintes,
            (select limite_elite from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null) order by case when id_evento is null then 1 else 0 end limit 1) as limite_elite,
            count(*)  FILTER (WHERE homologado = true and concluinte=true and status_final=0 and tempo_total < (select limite_elite from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null))  ) as limite_elite_concluintes,
            percentile_cont(0.5) within group (order by pace asc) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as percentil,
            ( select percentile_cont(0.5) within group (order by pace asc) 
              from tb_resultados ris 
              where ris.id_evento = res.id_evento and 
              ris.percurso = res.percurso and 
              ris.modalidade = res.modalidade and 
              ris.sexo = res.sexo and 
              ris.pace >= ( select percentile_cont(0.1) within group (order by pace asc) from tb_resultados r1 where r1.id_evento = res.id_evento and r1.percurso = res.percurso and r1.modalidade = res.modalidade and r1.sexo = res.sexo ) and 
              ris.pace <= ( select percentile_cont(0.7) within group (order by pace asc) from tb_resultados r1 where r1.id_evento = res.id_evento and r1.percurso = res.percurso and r1.modalidade = res.modalidade and r1.sexo = res.sexo )
            ) as percentil_sem_desvio 
        from tb_resultados res
            inner join tot on tot.id_evento = res.id_evento and tot.percurso = res.percurso and tot.modalidade = res.modalidade and tot.sexo = res.sexo
            where res.id_evento  = p_cod_evento
            group by res.id_evento,res.percurso,res.modalidade,res.sexo;

insert into tb_resultados_resumo_2025
    (   id_evento,
        percurso,
        modalidade,
        concluintes,
        inscritos,
        pace_menor,
        pace_medio,
        pace_maior,
        pace_medio_top_10,
        pace_medio_top_100,
        pace_medio_5_porcento,
        pace_medio_10_porcento,
        pace_medio_50_porcento,
        limite_a,
        limite_a_concluintes,
        limite_b,
        limite_b_concluintes,
        limite_elite,
        limite_elite_concluintes,
        percentil,
        percentil_sem_desvio
    )
    WITH tot AS (
        SELECT
            id_evento,
            percurso,
            modalidade,
            count(*) as tot_atletas
        FROM
            tb_resultados
        where
            id_evento = p_cod_evento
        GROUP BY
            id_evento,
            percurso,
            modalidade
    )
        select
            res.id_evento,
            res.percurso,
            res.modalidade,
            count(*) FILTER (WHERE homologado = true and concluinte=true and status_final=0) as concluintes,
            count(*) as inscritos,
            min(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as pace_menor,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as pace_medio,
            max(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as pace_maior,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= 10  or classificacao_sexo <= 10)) as pace_medio_top_10,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= 100 or classificacao_sexo <= 100)) as pace_medio_top_100,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= (tot_atletas * 0.05) or classificacao_sexo <= (tot_atletas * 0.05))) as pace_medio_5_porcento,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= (tot_atletas * 0.10) or classificacao_sexo <= (tot_atletas * 0.10))) as pace_medio_10_porcento,
            avg(pace) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null and ( classificacao_total <= (tot_atletas * 0.50) or classificacao_sexo <= (tot_atletas * 0.50))) as pace_medio_50_porcento,
            (select limite_a from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null) order by case when id_evento is null then 1 else 0 end limit 1) as limite_a,
            count(*)  FILTER (WHERE homologado = true and concluinte=true and status_final=0 and tempo_total < (select limite_a from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null))  ) as limite_a_concluintes,
            (select limite_b from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null) order by case when id_evento is null then 1 else 0 end limit 1) as limite_b,
            count(*)  FILTER (WHERE homologado = true and concluinte=true and status_final=0 and tempo_total < (select limite_b from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null))  ) as limite_b_concluintes,
            (select limite_elite from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null) order by case when id_evento is null then 1 else 0 end limit 1) as limite_elite,
            count(*)  FILTER (WHERE homologado = true and concluinte=true and status_final=0 and tempo_total < (select limite_elite from tb_resultados_resumo_limites where percurso = res.percurso and (id_evento = res.id_evento or id_evento is null))  ) as limite_elite_concluintes,
            percentile_cont(0.5) within group (order by pace asc) FILTER (WHERE homologado = true and concluinte=true and status_final=0 and pace is not null) as percentil,
            ( select percentile_cont(0.5) within group (order by pace asc) 
              from tb_resultados ris 
              where ris.id_evento = res.id_evento and 
              ris.percurso = res.percurso and 
              ris.modalidade = res.modalidade and 
              ris.pace >= ( select percentile_cont(0.1) within group (order by pace asc) from tb_resultados r1 where r1.id_evento = res.id_evento and r1.percurso = res.percurso and r1.modalidade = res.modalidade) and 
              ris.pace <= ( select percentile_cont(0.7) within group (order by pace asc) from tb_resultados r1 where r1.id_evento = res.id_evento and r1.percurso = res.percurso and r1.modalidade = res.modalidade)
            ) as percentil_sem_desvio 
        from tb_resultados res
            inner join tot on tot.id_evento = res.id_evento and tot.percurso = res.percurso and tot.modalidade = res.modalidade 
            where res.id_evento  = p_cod_evento
            group by res.id_evento,res.percurso,res.modalidade;

    UPDATE tb_resultados_resumo_2025
    SET tipo_corrida=subquery.tipo_corrida
    FROM (SELECT id_evento,percurso_evento,tipo_corrida from tb_evento_corridas_percursos
    ) AS subquery
    WHERE
    tb_resultados_resumo_2025.id_evento  = p_cod_evento
    and tb_resultados_resumo_2025.id_evento = subquery.id_evento
    and tb_resultados_resumo_2025.percurso = subquery.percurso_evento;

    UPDATE tb_resultados_resumo_2025
    SET tipo_corrida=subquery.tipo_corrida
    FROM (SELECT id_evento,percurso_evento,tipo_corrida from tb_evento_corridas_percursos
    ) AS subquery
    WHERE
    tb_resultados_resumo_2025.tipo_corrida is null
    and tb_resultados_resumo_2025.id_evento = subquery.id_evento
    and tb_resultados_resumo_2025.percurso = subquery.percurso_evento;

END
$procedure$;

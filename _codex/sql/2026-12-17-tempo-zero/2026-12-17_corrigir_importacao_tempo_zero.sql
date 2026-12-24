-- Business e RunnerHub • 17/12/2026 • Importar líquido zero como sem registro de tempo total
-- Executar o arquivo inteiro no DataGrip em uma sessão nova, como responsável da rotina.
-- Parar no primeiro erro e executar ROLLBACK se houver falha.
-- Substitui apenas public.gera_resultados(varchar). Nenhuma carga ou correção de dados é executada.
-- Comparação de versão normalizada apenas para CR. Não altera dono, assinatura ou permissões.
-- A reversão do código não desfaz importações realizadas no intervalo.
-- O valor zero exato, após normalização, recebe status 4, concluinte falso e líquido e ritmo nulos.
-- Um bruto válido é conservado. A situação definida por NP, desclassificação ou retirada tem precedência.
-- Em conflito de prova, distância e peito, o zero não altera a linha existente. Um líquido válido
-- continua podendo atualizar o resultado em nova coleta. Frações positivas mantêm a regra anterior.
-- Solicitar ao operador que evite disparar novos lotes durante a troca.
BEGIN;
SET LOCAL lock_timeout = '3s';
SET LOCAL statement_timeout = '20s';
SET LOCAL standard_conforming_strings = on;
SET LOCAL check_function_bodies = on;
SET LOCAL search_path = pg_catalog, public;

DO $conferir$
BEGIN
    IF NOT pg_try_advisory_xact_lock(20261217, 474001) THEN
        RAISE EXCEPTION 'Outra sessão está instalando ou revertendo esta regra.';
    END IF;
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.gera_resultados(character varying)')),chr(13),'')) IS DISTINCT FROM 'ddcf6d160dedfb90815dba4f3bc7363b' THEN
        RAISE EXCEPTION 'A versão de gera_resultados diverge da esperada. Conferir com o DBA.';
    END IF;
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.tempo_valido(character varying)')),chr(13),'')) IS DISTINCT FROM '0c282da3cf7a1ec845e8cd9e372d2d0b' THEN
        RAISE EXCEPTION 'A versão de tempo_valido mudou. Conferir com o DBA.';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.tb_tipos_status_final
        WHERE id_tipo_status_final=4 AND lower(btrim(descricao_status_final))='sem registro de tempo total'
    ) THEN
        RAISE EXCEPTION 'Confirmar o significado da situação 4 no cadastro.';
    END IF;
END;
$conferir$;

CREATE OR REPLACE PROCEDURE public.gera_resultados(IN p_cod_evento character varying)
 LANGUAGE plpgsql
AS $procedure$
DECLARE

var_gera_resultado_ini          timestamp;
var_id_evento                   integer;
var_nome                        varchar;
var_tempo_valido                boolean;
var_total_registros             integer;
var_total_registros_processados integer;
var_erros_ocorridos             boolean;
var_chave_processamento         varchar;
var_chave_verificacao           varchar;
var_pace                        varchar;
var_tempo_bruto                 varchar;
var_tempo_total                 varchar;
var_liquido_zerado              boolean;
var_hora_largada                varchar;
var_modalidade                  varchar;
var_percurso                    varchar;
var_homologado                  boolean;
var_concluinte                  boolean;
var_msg_erro                    varchar;
var_retorno                     integer;
var_status_final                integer;
var_np                          integer;
var_pcd                         boolean;
rec_resultados                  record;


cur_resultados cursor for
select distinct
    num_peito,
    nome,
    categoria               ,
    id_evento               ,
    modalidade,
    pace,
    regexp_replace(percurso, '[^0-9.]','','g') as percurso,
    substring(upper(sexo),1,1) as sexo,
    trim(tempo_bruto) as tempo_bruto,
    trim(tempo_total) as tempo_total,
    classificacao_categoria,
    classificacao_sexo,
    classificacao_total,
    velocidade_media,
    upper(trim(REPLACE(equipe,' ',' '))) as equipe,
    data_nascimento,
    substring(trim(nacionalidade),1,8) as nacionalidade,
    chave_processamento,
    hora_largada,
    regexp_replace(np, '\D','','g') as np
from
    tb_resultados_temp where id_evento = p_cod_evento
    and modalidade not in('KIDS')
    and chave_processamento is null
order by
    tempo_total desc, tempo_bruto desc;


BEGIN
    var_gera_resultado_ini          := current_timestamp;
    var_id_evento                   := null;
    var_erros_ocorridos             := false;
    var_total_registros             := 0;
    var_total_registros_processados := 0;
    var_chave_processamento         := md5(concat(var_gera_resultado_ini::varchar,p_cod_evento))::varchar;

    -- verifica se evento foi cadastrado
    select
        id_evento
    into
        var_id_evento
    from
         tb_evento_corridas
    where
         id_evento = p_cod_evento::integer;

    if var_id_evento is null then
        insert into tb_resultados_processa_logs
            ( cod_evento, data_processamento, erro_execucao, log_execucao )
        values
            ( p_cod_evento, current_timestamp, true,'Código do evento não encontrado na lista de corridas cadastradas');
        return;
    end if;

    open cur_resultados;
    loop
        fetch cur_resultados into rec_resultados;
        exit when not found;
        var_total_registros := var_total_registros + 1;
    end loop;
    close cur_resultados;

    if var_total_registros = 0 then
        insert into tb_resultados_processa_logs
            ( cod_evento, data_processamento, erro_execucao, log_execucao )
        values
            ( p_cod_evento, current_timestamp, true,'Não existem registros do evento para processamento');
        return;
    end if;

    insert into
        tb_resultados_processa
    values
        (
        p_cod_evento,
        var_id_evento,
        var_gera_resultado_ini,
        null,
        var_chave_processamento::uuid,
        false,
        null
        );

    open cur_resultados;
    loop
        fetch cur_resultados into rec_resultados;
        exit when not found;

        var_homologado  := true;
        var_concluinte  := true;
        var_status_final:= 0;
        var_liquido_zerado := false;

        if length(rec_resultados.np) > 0  and rec_resultados.np::integer = 1 then
            var_np := 1;
        else
            var_np := 0;
        end if;

        -- verifica nome
        var_nome := upper(trim(REPLACE(rec_resultados.nome,' ',' ')));
        if length(var_nome) < 1 or var_nome is null then
            var_msg_erro := concat('Nome do atleta não foi informado para o atleta número - ',rec_resultados.num_peito);
            var_retorno := grava_logs_resultados(
                        rec_resultados.id_evento,
                        rec_resultados.num_peito::integer,
                        rec_resultados.nome,
                        rec_resultados.categoria,
                        var_id_evento::integer,
                        var_chave_processamento,
                        var_msg_erro);
            var_erros_ocorridos := true;
            continue;
        end if;
        if var_nome = 'NAO ENCONTRADO' then
            var_msg_erro := concat('Registro ignorado devido à regra de exclusão - ',rec_resultados.num_peito, ' - ', var_nome);
            var_retorno := grava_logs_resultados(
                        rec_resultados.id_evento,
                        rec_resultados.num_peito::integer,
                        rec_resultados.nome,
                        rec_resultados.categoria,
                        var_id_evento::integer,
                        var_chave_processamento,
                        var_msg_erro);
            continue;
        end if;

        -- Padroniza nome de atleta desconhecido
        if position('NÃO CADASTRADO' in var_nome) > 0 or
           position('COMPETIDOR DESCONHECIDO' in var_nome) > 0 or
           position('SEM CADASTRO' in var_nome) > 0 then
           var_nome := 'ATLETA DESCONHECIDO';
        end if;

        -- verifica pace
        var_pace := rec_resultados.pace;
        if var_np = 1 then
            var_concluinte := false;
            var_pace := null;
        end if;

        if var_pace is not null then
            if length(var_pace) < 8 then
                var_pace := right(concat('00:',rec_resultados.pace),8);
            end if;
            var_tempo_valido := tempo_valido(var_pace::varchar);
            if  var_tempo_valido = false then
                var_msg_erro := concat('Pace incorreto para o atleta ',rec_resultados.num_peito,' - ',rec_resultados.nome,' - ',var_pace);
                var_retorno := grava_logs_resultados(
                            rec_resultados.id_evento,
                            rec_resultados.num_peito::integer,
                            rec_resultados.nome,
                            rec_resultados.categoria,
                            var_id_evento::integer,
                            var_chave_processamento,
                            var_msg_erro);
                var_erros_ocorridos := true;
                continue;
            end if;
        end if;

        -- valida tempo total
        var_tempo_total := rec_resultados.tempo_total;
        if var_np = 1 then
            var_tempo_total := null;
        end if;
        -- verifica se existem tempos de conclusão de prova
        if var_tempo_total is null then
           var_concluinte   := false;
           var_status_final := 4;
        end if;

        -- testa desclassificados
        if upper(trim(rec_resultados.modalidade)) = 'DESCLASSIFICADO'   or
           upper(trim(rec_resultados.modalidade)) = 'DSQ'   or
           -- upper(trim(rec_resultados.percurso))   = 'DESCLASSIFICADO'   or
           -- upper(trim(rec_resultados.percurso))   = 'DSQ'   or
           upper(replace(REGEXP_REPLACE(var_tempo_total,'[[:digit:]]','','g' ),':','')) = 'DESCLASSIFICADO' then
           var_status_final := 2;
           var_concluinte   := false;
           var_tempo_total  := null;
        end if;

        -- não processa percurso incorreto
        -- var_percurso := trim(LEADING '0' from regexp_replace(rec_resultados.percurso, '[^0-9.]','','g'));
        if rec_resultados.percurso ~ '^([0-9]+[.]?[0-9]*|[.][0-9]+)$' = false then
            var_msg_erro := concat('Percurso não reconhecido para o atleta - ',rec_resultados.num_peito, ' - ', var_nome);
            var_retorno := grava_logs_resultados(
                        rec_resultados.id_evento,
                        rec_resultados.num_peito::integer,
                        rec_resultados.nome,
                        rec_resultados.categoria,
                        var_id_evento::integer,
                        var_chave_processamento,
                        var_msg_erro);
            continue;
         end if;


        -- não processa modalidade incorreta
        var_modalidade := rec_resultados.modalidade;
        --var_modalidade := concat(trim(LEADING '0' from regexp_replace(rec_resultados.modalidade, '[^0-9.]','','g')),'K');

        --if var_modalidade = 'K' then
        --    var_msg_erro := concat('Modalidade não reconhecida para o atleta - ',rec_resultados.num_peito, ' - ', var_nome);
        --    var_retorno := grava_logs_resultados(
        --                rec_resultados.id_evento,
        --                rec_resultados.num_peito::integer,
        --                rec_resultados.nome,
        --                rec_resultados.categoria,
        --                var_id_evento::integer,
        --                var_chave_processamento,
        --                var_msg_erro);
        --    continue;
        --end if;

        if upper(replace(REGEXP_REPLACE(var_tempo_total,'[[:digit:]]','','g' ),':','')) = 'RETIRADA' then
           var_status_final := 1;
           var_concluinte   := false;
           var_tempo_total  := null;
        end if;

        if upper(replace(REGEXP_REPLACE(var_tempo_total,'[[:digit:]]','','g' ),':','')) = 'NÃO TERMINOU' then
           var_concluinte  := false;
           var_tempo_total := null;
        end if;

        if var_np = 1 then
           var_status_final := 3;
        end if;


        if  var_tempo_total is not null then
            var_tempo_total := replace(replace(replace(REGEXP_REPLACE(REGEXP_REPLACE(rec_resultados.tempo_total,'^0\:','00:'),'^1\:','01:'),'h',':'),'''',':'),',','.');
            var_tempo_valido := tempo_valido(var_tempo_total::varchar);
            if var_tempo_valido = false then
                var_msg_erro := concat('Tempo Total incorreto para atleta ',rec_resultados.num_peito,' - ',rec_resultados.nome,' - ',var_tempo_total);
                var_retorno := grava_logs_resultados(
                            rec_resultados.id_evento,
                            rec_resultados.num_peito::integer,
                            rec_resultados.nome,
                            rec_resultados.categoria,
                            var_id_evento::integer,
                            var_chave_processamento,
                            var_msg_erro);
                var_erros_ocorridos := true;
                continue;
            elsif var_tempo_total::time = TIME '00:00:00' then
                -- O valor de origem permanece na temporária. A situação 4 indica ausência de tempo.
                -- O bruto tem sua própria validação e não substitui o líquido.
                var_liquido_zerado := true;
                var_status_final := 4;
                var_concluinte := false;
                var_tempo_total := null;
                var_pace := null;
            else
                -- calcula o pace caso pace seja nulo
                if var_pace is null and var_tempo_total is not null then
                    var_pace := (var_tempo_total::time / rec_resultados.percurso::numeric)::time;
                else
                    if var_pace::time < ((var_tempo_total::time / rec_resultados.percurso::numeric)::time - '00:00:05'::interval)::time or
                       var_pace::time > ((var_tempo_total::time / rec_resultados.percurso::numeric)::time + '00:00:05'::interval)::time then
                        --var_msg_erro := concat('Pace informado não pode ser homologado para o atleta - ',rec_resultados.num_peito,' - ',rec_resultados.nome,' - ',rec_resultados.pace);
                        var_msg_erro := concat('Pace inconsistente. Foi recalculado para o atleta - ',rec_resultados.num_peito,' - ',rec_resultados.nome,' - ',rec_resultados.pace);
                        var_retorno := grava_logs_resultados(
                            rec_resultados.id_evento,
                            rec_resultados.num_peito::integer,
                            rec_resultados.nome,
                            rec_resultados.categoria,
                            var_id_evento::integer,
                            var_chave_processamento,
                            var_msg_erro);
                            var_pace := (var_tempo_total::time / rec_resultados.percurso::numeric)::time;
                            -- nesse caso vai ser recalculado o pace e considerar o resultado como homologado
                            --var_homologado := false;
                    end if;
                end if;
            end if;
        end if;

        -- valida tempo bruto
        var_tempo_bruto := rec_resultados.tempo_bruto;
        if var_np = 1 then
            var_tempo_bruto := null;
        end if;
        if  var_tempo_bruto is not null then
            var_tempo_bruto := replace(replace(replace(REGEXP_REPLACE(REGEXP_REPLACE(rec_resultados.tempo_bruto,'^0\:','00:'),'^1\:','01:'),'h',':'),'''',':'),',','.');
            var_tempo_valido := tempo_valido(var_tempo_bruto::varchar);

            if var_tempo_valido = false then
                var_msg_erro := concat('Tempo Bruto incorreto para atleta ',rec_resultados.num_peito,' - ',rec_resultados.nome,' - ',var_tempo_bruto);
                var_retorno := grava_logs_resultados(
                            rec_resultados.id_evento,
                            rec_resultados.num_peito::integer,
                            rec_resultados.nome,
                            rec_resultados.categoria,
                            var_id_evento::integer,
                            var_chave_processamento,
                            var_msg_erro);
                var_erros_ocorridos := true;
                continue;
            end if;
        end if;

        -- valida hora_largada
        var_hora_largada := trim(rec_resultados.hora_largada);
        if var_np = 1 or length(var_hora_largada) < 1 then
            var_hora_largada := null;
        end if;
        if  var_hora_largada is not null  then
            var_hora_largada := replace(replace(replace(REGEXP_REPLACE(REGEXP_REPLACE(rec_resultados.hora_largada,'^0\:','00:'),'^1\:','01:'),'h',':'),'''',':'),',','.');
            var_tempo_valido := tempo_valido(var_hora_largada::varchar);

            if var_tempo_valido = false then
                var_msg_erro := concat('Hora da largada incorreta para atleta ',rec_resultados.num_peito,' - ',rec_resultados.nome,' - ',var_hora_largada);
                var_retorno := grava_logs_resultados(
                            rec_resultados.id_evento,
                            rec_resultados.num_peito::integer,
                            rec_resultados.nome,
                            rec_resultados.categoria,
                            var_id_evento::integer,
                            var_chave_processamento,
                            var_msg_erro);
                var_erros_ocorridos := true;
                continue;
            end if;
        end if;

        -- valida sexo
        if rec_resultados.sexo <> 'M' and rec_resultados.sexo <> 'F' and rec_resultados.sexo <> 'X' and rec_resultados.sexo <> 'N' then
            var_msg_erro := concat('Gênero informado incorretamente para atleta ',rec_resultados.num_peito,' - ',rec_resultados.nome);
            var_retorno := grava_logs_resultados(
                        rec_resultados.id_evento,
                        rec_resultados.num_peito::integer,
                        rec_resultados.nome,
                        rec_resultados.categoria,
                        var_id_evento::integer,
                        var_chave_processamento,
                        var_msg_erro);
            var_erros_ocorridos := true;
            continue;
        end if;

        if strpos(upper(concat(rec_resultados.nome,' ',rec_resultados.categoria,' ',rec_resultados.percurso,' ', rec_resultados.modalidade,' ', rec_resultados.equipe)),'PCD') > 0 then
           var_pcd := true;
        else
           var_pcd := false;
        end if;

        insert into tb_resultados
        (   num_peito               ,
            nome                    ,
            id_evento               ,
            modalidade              ,
            pace                    ,
            percurso                ,
            sexo                    ,
            tempo_bruto             ,
            tempo_total             ,
            classificacao_categoria ,
            classificacao_sexo      ,
            classificacao_total     ,
            velocidade_media        ,
            equipe,
            nome_categoria,
            homologado,
            concluinte,
            data_nascimento,
            nacionalidade,
            chave_processamento,
            chave_verificacao,
            status_final,
            hora_largada,
            pcd,
            idade_range
        ) values (
            rec_resultados.num_peito::integer,
            var_nome,
            var_id_evento,
            var_modalidade,
            var_pace::time,
            rec_resultados.percurso::numeric,
            rec_resultados.sexo,
            var_tempo_bruto::time,
            var_tempo_total::time,
            rec_resultados.classificacao_categoria::integer,
            rec_resultados.classificacao_sexo::integer,
            rec_resultados.classificacao_total::integer,
            rec_resultados.velocidade_media::numeric,
            rec_resultados.equipe,
            rec_resultados.categoria,
            var_homologado,
            var_concluinte,
            rec_resultados.data_nascimento::date,
            rec_resultados.nacionalidade,
            var_chave_processamento::uuid,
            md5(concat(rec_resultados.num_peito::varchar,var_nome,var_tempo_bruto::varchar,var_pace::varchar))::uuid,
            var_status_final,
            var_hora_largada::time,
            var_pcd,
            extrair_faixa_etaria(rec_resultados.categoria)::int4range
        )
        ON CONFLICT (id_evento,percurso,num_peito) DO UPDATE
        SET
            nome            = excluded.nome,
            modalidade      = excluded.modalidade,
            pace            = excluded.pace,
            percurso        = excluded.percurso,
            sexo            = excluded.sexo,
            tempo_bruto     = excluded.tempo_bruto,
            tempo_total     = excluded.tempo_total,
            classificacao_categoria = excluded.classificacao_categoria,
            classificacao_sexo      = excluded.classificacao_sexo,
            classificacao_total     = excluded.classificacao_total,
            velocidade_media        = excluded.velocidade_media,
            equipe                  = excluded.equipe,
            nome_categoria          = excluded.nome_categoria,
            data_nascimento         = excluded.data_nascimento,
            nacionalidade           = excluded.nacionalidade,
            homologado              = excluded.homologado,
            concluinte              = excluded.concluinte,
            chave_processamento     = excluded.chave_processamento,
            chave_verificacao       = excluded.chave_verificacao,
            status_final            = excluded.status_final,
            hora_largada            = excluded.hora_largada,
            pcd                     = excluded.pcd,
            idade_range             = excluded.idade_range
        -- Um zero genérico não pode substituir um resultado existente, nem remover seus vínculos.
        WHERE NOT var_liquido_zerado;

        update
            tb_resultados_temp
        set
            chave_processamento = var_chave_processamento::uuid
        where
            id_evento   =   rec_resultados.id_evento and
            num_peito   =   rec_resultados.num_peito and
            nome        =   rec_resultados.nome      and
            categoria   =   rec_resultados.categoria;

    end loop;
    close cur_resultados;

    call atualiza_resultados_resumo_2025(var_id_evento);

    delete from tb_resultados_resumo where id_evento = var_id_evento;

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
    where id_evento  = var_id_evento
    group by id_evento,percurso,modalidade;

    UPDATE tb_resultados_resumo
    SET tipo_corrida=subquery.tipo_corrida
    FROM (SELECT id_evento,percurso_evento,tipo_corrida from tb_evento_corridas_percursos
    ) AS subquery
    WHERE
    tb_resultados_resumo.id_evento  = var_id_evento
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

    select
        md5(concat(sum(num_peito)::varchar,sum(tempo_bruto)::varchar))::varchar
    into
        var_chave_verificacao
    from
        tb_resultados where id_evento = var_id_evento;

    update
        tb_resultados_processa
    set
        data_processamento_final    = now(),
        erro_execucao               = var_erros_ocorridos,
        chave_verificacao           = var_chave_verificacao::uuid
    where
        cod_evento      = p_cod_evento  and
        id_evento       = var_id_evento and
        chave_processamento = var_chave_processamento::uuid;

END
$procedure$;

DO $verificar$
DECLARE
    v_texto text;
    v_tempo text;
BEGIN
    IF md5(replace(pg_get_functiondef(to_regprocedure('public.gera_resultados(character varying)')),chr(13),'')) IS DISTINCT FROM '03711eeec6354fb7009bf4fa8cfd5654' THEN
        RAISE EXCEPTION 'A versão instalada diverge da esperada. Desfazendo a alteração.';
    END IF;
    FOREACH v_texto IN ARRAY ARRAY['00:00:00','00:00','0:00:00','00:00:00.000','00h00''00,000'] LOOP
        v_tempo := replace(replace(replace(regexp_replace(regexp_replace(v_texto,'^0\:','00:'),'^1\:','01:'),'h',':'),'''',':'),',','.');
        IF public.tempo_valido(v_tempo::varchar) IS NOT TRUE OR v_tempo::time IS DISTINCT FROM time '00:00:00' THEN
            RAISE EXCEPTION 'Falha na normalização do tempo %.',v_texto;
        END IF;
    END LOOP;
    IF public.tempo_valido('00:00:00.585'::varchar) IS NOT TRUE OR time '00:00:00.585' <= time '00:00:00' THEN
        RAISE EXCEPTION 'Falha de validação de frações de segundo.';
    END IF;
END;
$verificar$;

COMMIT;

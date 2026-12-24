CREATE OR REPLACE PROCEDURE public.atualiza_classific_f1(IN p_cod_evento integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE

var_class_percurso  integer;
var_class_sexo      integer;
var_class_categ     integer;
var_class_pais      integer;
var_tempo_f1        time;

var_percurso_ant    decimal;
var_sexo_ant        varchar;
var_categ_ant       varchar;
var_nacionalidade_ant varchar;
var_modalidade_ant  varchar;

rec_percurso        record;
rec_categ           record;
rec_pais            record;
rec_atualiza        record;


cur_percurso cursor for
select
    id_evento,
    id_resultado,
    modalidade,
    num_peito,
    nome_categoria,
    sexo,
    percurso,
    pace,
    tempo_total
from
    tb_resultados where id_evento = p_cod_evento and
    concluinte      = true and
    status_final    = 0
order by modalidade,sexo,percurso,pace,tempo_total,nome_categoria desc;

cur_categ cursor for
select
    id_evento,
    id_resultado,
    modalidade,
    num_peito,
    nome_categoria,
    sexo,
    percurso,
    pace,
    tempo_total
from
    tb_resultados where id_evento = p_cod_evento and
    concluinte = true and
    status_final = 0
order by modalidade,sexo,percurso,nome_categoria,pace,tempo_total;

cur_pais cursor for
select
    id_evento,
    id_resultado,
    modalidade,
    num_peito,
    nome_categoria,
    nacionalidade,
    sexo,
    percurso,
    pace,
    tempo_total
from
    tb_resultados where id_evento = p_cod_evento and
    concluinte = true and
    status_final = 0
order by modalidade,sexo,percurso,nacionalidade,pace,tempo_total,nome_categoria desc;


BEGIN
    var_class_percurso  := 0;
    var_percurso_ant    := 0;
    var_sexo_ant        := ' ';
    var_modalidade_ant  := ' ';
    var_tempo_f1        := null;

    -- update tb_resultados
    -- set
    --     classificacao_total     = null,
    --     classificacao_sexo      = null,
    --     tempo_f1_sexo           = null
    -- where
    --     id_evento = p_cod_evento;

    select
        sum(coalesce(classificacao_categoria,0)) as atualiza_categ,
        sum(coalesce(classificacao_total,0)) as atualiza_total,
        sum(coalesce(classificacao_sexo,0)) as atualiza_sexo
    into
        rec_atualiza
    from
        tb_resultados
    where
        id_evento = p_cod_evento;

    open cur_percurso;
    loop
        fetch cur_percurso into rec_percurso;
        exit when not found;

        if rec_percurso.percurso != var_percurso_ant or rec_percurso.sexo != var_sexo_ant or rec_percurso.modalidade != var_modalidade_ant then
            var_percurso_ant    := rec_percurso.percurso;
            var_sexo_ant        := rec_percurso.sexo;
            var_modalidade_ant  := rec_percurso.modalidade;
            var_class_percurso  := 0;
            var_tempo_f1        := rec_percurso.tempo_total;
        end if;

        var_class_percurso  := var_class_percurso + 1;

        if rec_atualiza.atualiza_total = 0 then
            update tb_resultados
            set
                classificacao_total     = var_class_percurso
            where
                id_evento = rec_percurso.id_evento and
                id_resultado = rec_percurso.id_resultado;
        end if;

        if rec_atualiza.atualiza_sexo = 0 then
            update tb_resultados
            set
                classificacao_sexo      = var_class_percurso,
                tempo_f1_sexo           = rec_percurso.tempo_total - var_tempo_f1
            where
                id_evento = rec_percurso.id_evento and
                id_resultado = rec_percurso.id_resultado;
        end if;

        update tb_resultados
        set
            tempo_f1_sexo           = rec_percurso.tempo_total - var_tempo_f1
        where
            id_evento = rec_percurso.id_evento and
            id_resultado = rec_percurso.id_resultado;

    end loop;

    close cur_percurso;

    var_class_percurso  := 0;
    var_class_categ     := 0;
    var_percurso_ant    := 0;
    var_sexo_ant        := ' ';
    var_categ_ant       := ' ';
    var_modalidade_ant  := ' ';
    var_tempo_f1        := null;

    open cur_categ;
    loop
        fetch cur_categ into rec_categ;
        exit when not found;

        if rec_categ.percurso != var_percurso_ant or rec_categ.sexo != var_sexo_ant or rec_categ.nome_categoria != var_categ_ant or rec_categ.modalidade != var_modalidade_ant then
            var_percurso_ant    := rec_categ.percurso;
            var_sexo_ant        := rec_categ.sexo;
            var_modalidade_ant  := rec_categ.modalidade;
            var_categ_ant       := rec_categ.nome_categoria;
            var_tempo_f1        := rec_categ.tempo_total;
            var_class_categ     := 0;
        end if;

        var_class_categ  := var_class_categ + 1;

        if rec_atualiza.atualiza_categ = 0 then
            update tb_resultados
            set
                classificacao_categoria = var_class_categ,
                tempo_f1_categoria      = rec_categ.tempo_total - var_tempo_f1
            where
                id_evento = rec_categ.id_evento and
                id_resultado = rec_categ.id_resultado;
        end if;

        update tb_resultados
        set
            tempo_f1_categoria      = rec_categ.tempo_total - var_tempo_f1
        where
            id_evento = rec_categ.id_evento and
            id_resultado = rec_categ.id_resultado;

    end loop;
    close cur_categ;

    var_class_pais      := 0;
    var_percurso_ant    := 0;
    var_sexo_ant        := ' ';
    var_categ_ant       := ' ';
    var_modalidade_ant  := ' ';
    var_nacionalidade_ant := ' ';

    open cur_pais;
    loop
        fetch cur_pais into rec_pais;
        exit when not found;

        if rec_pais.percurso != var_percurso_ant or rec_pais.sexo != var_sexo_ant or rec_pais.nacionalidade != var_nacionalidade_ant or rec_pais.modalidade != var_modalidade_ant  then
            var_percurso_ant        := rec_pais.percurso;
            var_sexo_ant            := rec_pais.sexo;
            var_modalidade_ant      := rec_pais.modalidade;
            var_nacionalidade_ant   := rec_pais.nacionalidade;
            var_tempo_f1            := rec_pais.tempo_total;
            var_class_pais          := 0;
        end if;

        var_class_pais  := var_class_pais + 1;

        update tb_resultados
        set
            classificacao_pais  = var_class_pais
        where
            id_evento = rec_pais.id_evento and
            id_resultado = rec_pais.id_resultado;

    end loop;
    close cur_pais;

    update tb_resultados
    set
        classificacao_total     = null,
        classificacao_categoria = null,
        classificacao_sexo      = null,
        tempo_f1_categoria      = null,
        tempo_f1_sexo           = null
    where
        id_evento    = rec_percurso.id_evento and
        ( concluinte = false or status_final > 0 );

END
$procedure$

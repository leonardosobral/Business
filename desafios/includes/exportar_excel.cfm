<cfprocessingdirective pageencoding="utf-8"/>

<cfif isdefined("URL.tipo")>
    <cfif isDefined("URL.desafio") AND listFindNoCase("foco,desafiofoco", trim(URL.desafio))>
        <cfinclude template="../../includes/backend/backend_login.cfm"/>
        <cfinclude template="../../includes/backend/require_admin.cfm"/>

        <cfquery name="qFocoExport" timeout="10">
            WITH inscricoes AS (
                SELECT DISTINCT ON (id_usuario) id_usuario, status,
                       min(data_inscricao) OVER atleta AS primeira_inscricao,
                       bool_or(desafio = 'desafiofoco') OVER atleta AS fase_inicial,
                       bool_or(desafio = 'foco') OVER atleta AS retomada
                FROM desafios
                WHERE desafio IN ('foco', 'desafiofoco')
                WINDOW atleta AS (PARTITION BY id_usuario)
                ORDER BY id_usuario, (status = 'C') DESC NULLS LAST, (desafio = 'foco') DESC,
                         data_inscricao NULLS LAST, produto NULLS LAST, status NULLS LAST
            )
            SELECT usr.id,
                   upper(coalesce(pag.nome, usr.name, '')) AS nome,
                   coalesce(usr.email, '') AS email,
                   concat(usr.ddi_usuario, usr.ddd_usuario, usr.telefone_usuario) AS telefone,
                   coalesce(to_char(ins.primeira_inscricao, 'YYYY-MM-DD'), '') AS primeira_inscricao,
                   coalesce(ins.status, '') AS status,
                   CASE WHEN ins.fase_inicial AND ins.retomada THEN 'Fase inicial e retomada'
                        WHEN ins.fase_inicial THEN 'Fase inicial' ELSE 'Retomada' END AS fase
            FROM inscricoes ins
            JOIN tb_usuarios usr ON usr.id = ins.id_usuario
            LEFT JOIN LATERAL (
                SELECT pag.nome
                FROM tb_paginas pag
                WHERE pag.id_usuario_cadastro = usr.id AND pag.tag_prefix = 'atleta'
                ORDER BY pag.id_pagina
                LIMIT 1
            ) pag ON true
            <cfif URL.tipo EQ "semstrava">
                WHERE usr.strava_code IS NULL
            <cfelseif URL.tipo EQ "sempedido">
                WHERE usr.strava_code IS NOT NULL
                  AND NOT EXISTS (SELECT 1 FROM tb_transacoes tr WHERE tr.id_usuario = usr.id)
            <cfelseif URL.tipo NEQ "inscritos">
                WHERE EXISTS (SELECT 1 FROM tb_transacoes tr WHERE tr.id_usuario = usr.id)
                  AND NOT EXISTS (
                      SELECT 1 FROM tb_transacoes tr WHERE tr.id_usuario = usr.id AND tr.status_atual = 'order.paid'
                  )
            </cfif>
            ORDER BY nome, usr.id
        </cfquery>

        <cfset VARIABLES.focoExportSheet = spreadsheetNew("Inscrições Foco", true)/>
        <cfset VARIABLES.focoExportHeaders = ["ID", "Nome", "Email", "Telefone", "Primeira inscrição", "Status", "Fase"]/>
        <cfloop array="#VARIABLES.focoExportHeaders#" item="VARIABLES.focoExportHeader" index="VARIABLES.focoExportColumn">
            <cfset spreadsheetSetCellValue(VARIABLES.focoExportSheet, VARIABLES.focoExportHeader, 1, VARIABLES.focoExportColumn)/>
        </cfloop>
        <cfset spreadsheetFormatRow(VARIABLES.focoExportSheet, {bold = true, fgcolor = "FAB120", color = "333333"}, 1)/>

        <cfloop query="qFocoExport">
            <cfset VARIABLES.focoExportRow = qFocoExport.currentRow + 1/>
            <cfset spreadsheetSetCellValue(VARIABLES.focoExportSheet, qFocoExport.id, VARIABLES.focoExportRow, 1)/>
            <cfset spreadsheetSetCellValue(VARIABLES.focoExportSheet, qFocoExport.nome, VARIABLES.focoExportRow, 2, "String")/>
            <cfset spreadsheetSetCellValue(VARIABLES.focoExportSheet, qFocoExport.email, VARIABLES.focoExportRow, 3, "String")/>
            <cfset spreadsheetSetCellValue(VARIABLES.focoExportSheet, qFocoExport.telefone, VARIABLES.focoExportRow, 4, "String")/>
            <cfset spreadsheetSetCellValue(VARIABLES.focoExportSheet, qFocoExport.primeira_inscricao, VARIABLES.focoExportRow, 5, "String")/>
            <cfset spreadsheetSetCellValue(VARIABLES.focoExportSheet, qFocoExport.status, VARIABLES.focoExportRow, 6, "String")/>
            <cfset spreadsheetSetCellValue(VARIABLES.focoExportSheet, qFocoExport.fase, VARIABLES.focoExportRow, 7, "String")/>
        </cfloop>

        <cfset spreadsheetSetColumnWidth(VARIABLES.focoExportSheet, 2, 35)/>
        <cfset spreadsheetSetColumnWidth(VARIABLES.focoExportSheet, 3, 36)/>
        <cfset spreadsheetSetColumnWidth(VARIABLES.focoExportSheet, 4, 20)/>
        <cfset spreadsheetSetColumnWidth(VARIABLES.focoExportSheet, 5, 22)/>
        <cfset spreadsheetSetColumnWidth(VARIABLES.focoExportSheet, 7, 24)/>
        <cfset VARIABLES.focoExportFilename = "foco_inscricoes_#dateFormat(now(), 'yyyy-mm-dd')#.xlsx"/>
        <cfset VARIABLES.focoExportBinary = spreadsheetReadBinary(VARIABLES.focoExportSheet)/>
        <cfheader name="Content-Disposition" value="attachment; filename=#VARIABLES.focoExportFilename#"/>
        <cfcontent type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" variable="#VARIABLES.focoExportBinary#" reset="true"/>
        <cfabort/>
    </cfif>

    <cfquery name="qBaseExcel">
        WITH atv as (
        with atividades as
        (
            select
            athlete_id,
            count(distinct frequencia_fechamento) as frequencia_fechamento
            from
                (
                    select
                    athlete_id,
                    activity_date as frequencia_fechamento
                    from tb_strava_activities act
                    where activity_date between '2025-10-01'::date and now()::date
                ) as atv
            group by
            athlete_id
        )
        SELECT
        athlete_id,
        sum(distance) as distancia_percorrida,
        sum(total_elevation_gain) as altimetria,
        count(activity_id) as atividades,
        count(distinct activity_date::date) as dias_correndo,
        max(frequencia_fechamento) as frequencia_fechamento,
        max(dias_do_ano) as dias_do_ano
        FROM
        (
            SELECT
            at1.athlete_id,
            distance,
            total_elevation_gain,
            activity_id,
            activity_date::date,
            frequencia_fechamento,
            EXTRACT('doy' FROM current_date) as dias_do_ano
            FROM tb_strava_activities at1
            inner join atividades on atividades.athlete_id = at1.athlete_id
            WHERE activity_date >= '2025-01-01'
            -- AND distance >= 990
            -- AND type in ('Run','VirtualRun','TrailRun')
            AND extract(year from start_date) = extract(year from current_date)
        ) as qry1
         GROUP BY athlete_id
        )
        SELECT COALESCE(uf.nome_regiao, 'Exterior') as regiao,
        des.status,
        des.produto,
        des.data_inscricao,
        usr.id,
         coalesce(usr.ddi_usuario,'') as ddi_usuario,
         coalesce(usr.ddd_usuario,'') as ddd_usuario,
         coalesce(usr.telefone_usuario,'') as telefone_usuario,
        usr.email,
        usr.strava_id,
        usr.strava_code,
        usr.ddi_usuario,
        usr.ddd_usuario,
        COALESCE(upper(trim(unaccent(usr.cidade))), upper(trim(unaccent(pag.cidade)))) as cidade,
        COALESCE(usr.estado, pag.uf) as estado,
        upper(COALESCE(pag.nome, usr.name)) as nome,
        COALESCE(usr.genero, usr.strava_sex) as genero,
        usr.tag_usuario,
        usr.pais,
        (select status from tb_crm where id_usuario = usr.id order by id_interacao desc limit 1) as status_crm,
        CASE
            WHEN (select count(*) from tb_transacoes where id_usuario = usr.id and status_atual = 'order.paid') > 1 THEN 'duplicado'
            WHEN (select count(*) from tb_transacoes where id_usuario = usr.id and status_atual = 'order.paid') = 1 THEN 'pago'
            WHEN (select count(*) from tb_transacoes where id_usuario = usr.id) > 0 THEN 'pendente'
            ELSE null
        END as status_transacao,
        atv.distancia_percorrida,
        atv.dias_correndo,
        atv.atividades,
        atv.altimetria,
        atv.frequencia_fechamento as frequencia_fechamento,
        atv.frequencia_fechamento as nodesafio,
        CASE WHEN atv.frequencia_fechamento > 1 THEN 1 ELSE 0 END as ativo,
        atv.dias_do_ano,
        pag.tag,
        pag.verificado,
        coalesce('https://roadrunners.run/assets/paginas/' || pag.path_imagem, usr.strava_profile, usr.imagem_usuario, '/assets/user.png') as imagem_usuario
        FROM desafios des
        INNER JOIN tb_usuarios usr ON (des.id_usuario = usr.id)
        LEFT JOIN tb_paginas pag ON pag.id_usuario_cadastro = usr.id and pag.tag_prefix = 'atleta'
        LEFT JOIN atv on atv.athlete_id = usr.strava_id
        LEFT JOIN tb_uf uf ON usr.estado = uf.uf
        where desafio = <cfqueryparam cfsqltype="cf_sql_varchar" value="#lcase(trim(URL.desafio))#"/>
    </cfquery>

    <cfif URL.tipo EQ "semstrava">

        <cfquery name="qExportExcel" dbtype="query">
            select distinct nome, email, ddi_usuario || ddd_usuario || telefone_usuario as telefone
            from qBaseExcel
            where strava_code is null
        </cfquery>

    <cfelseif URL.tipo EQ "sempedido">

        <cfquery name="qExportExcel" dbtype="query">
            select distinct nome, email, ddi_usuario || ddd_usuario || telefone_usuario as telefone
            from qBaseExcel
            where status_transacao is null and strava_code is not null
        </cfquery>

    <cfelseif URL.tipo EQ "pendente">

        <cfquery name="qExportExcel" dbtype="query">
            select distinct nome, email, ddi_usuario || ddd_usuario || telefone_usuario as telefone
            from qBaseExcel
            where status_transacao = 'pendente'
        </cfquery>

    <cfelseif URL.tipo EQ "inscritos">

        <cfquery name="qExportExcel" dbtype="query">
            select distinct nome, email, ddi_usuario || ddd_usuario || telefone_usuario as telefone
            from qBaseExcel
            where status = 'C'
        </cfquery>

    <cfelse>

        <cfquery name="qExportExcel" dbtype="query">
            select distinct nome, email, ddi_usuario || ddd_usuario || telefone_usuario as telefone
            from qBaseExcel
            where status_transacao <> 'duplicado' AND status_transacao <> 'pago'
        </cfquery>

    </cfif>

    <cfset relatorioName = "exportacao_" & URL.tipo & "_" & LSDateFormat(Now(), "yyyy-mm-dd") & "_" & LSTimeFormat(Now(), "HH-MM") & "_u_ip" & CGI.REMOTE_ADDR/>

    <cfspreadsheet action="write"
        filename="/tmp/#relatorioName#.xlsx"
        overwrite="true"
        query="qExportExcel"
        sheetname="exportacao">

    <cfheader name="Content-Disposition" value="inline; filename=#relatorioName#.xlsx">
    <cfset a = spreadsheetRead("/tmp/#relatorioName#.xlsx", "exportacao")>

    <cfset bin = spreadsheetReadBinary(a)>
    <cfcontent type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" variable="#bin#" reset="true">

</cfif>

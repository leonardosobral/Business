<cfinclude template="../../estudo/anual/_guard.cfm"/>
<cfcontent type="application/json; charset=utf-8" reset="true"/>
<!--- Este arquivo é a memória da edição transferida. Não seguir automaticamente o último rascunho. --->
<cfquery name="marathonArchive" datasource="runner_dba" timeout="10">
    SELECT CAST(r.result->'rows'->0->'payload' AS text) AS payload
    FROM estudo.notebook_runs r
    JOIN estudo.notebook_cells c ON c.id=r.cell_id
    WHERE r.id=733 AND r.cell_id=418 AND r.cell_version=16
      AND c.source_key='bqc-2026-anual-output' AND NOT c.archived
      AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=1
      AND r.result->'rows'->0->'payload'->'meta'->'maratonas'->>'corte'='2026-12-16'
</cfquery>
<cfif marathonArchive.recordCount NEQ 1>
    <cfheader statuscode="409"/><cfoutput>{"error":"Edição de maratonas indisponível."}</cfoutput><cfabort/>
</cfif>
<cfoutput>#marathonArchive.payload[1]#</cfoutput>

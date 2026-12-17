<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/estudo/"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfheader name="Cache-Control" value="no-store"/>
<cfscript>
function studyStorageSize(required numeric amount) {
    if (arguments.amount >= 1000000000) return replace(numberFormat(arguments.amount / 1000000000,"0.00"),".",",") & " GB";
    if (arguments.amount >= 1000000) return replace(numberFormat(arguments.amount / 1000000,"0.00"),".",",") & " MB";
    if (arguments.amount >= 1000) return replace(numberFormat(arguments.amount / 1000,"0.00"),".",",") & " kB";
    return arguments.amount & " B";
}
function studyStorageCount(required numeric amount) {
    return replace(numberFormat(arguments.amount,","),",",".","all");
}
storageReady = false;
try {
    storageInfo = new estudo.includes.StudyStorage().inventory();
    storageReady = true;
} catch (any storageFailure) {
    writeLog(type="error",text="Falha no inventário das bases do estudo. " & storageFailure.message);
}
</cfscript>
<cfif NOT storageReady><cfheader statuscode="503"/></cfif>
<!DOCTYPE html>
<html lang="pt-br">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
<cfinclude template="../../includes/estrutura/header.cfm"/>
<main style="margin-top:-55px">
<div class="runpro-main-content">
<div class="study-space">
    <nav aria-label="Estudo"><a href="/estudo/">← Voltar ao caderno</a><a href="/estudo/anual/carga.cfm">Conferir carga anual →</a></nav>
    <div class="space-heading">
        <h1>Bases e espaço</h1>
        <cfif storageReady><small>Consulta em <cfoutput>#encodeForHTML(storageInfo.at)#</cfoutput> · Brasília</small></cfif>
    </div>
    <cfif NOT storageReady>
        <p role="alert">Não foi possível consultar o inventário. <a href="/estudo/bases/">Tentar novamente</a></p>
    <cfelse>
    <cfoutput>
    <div class="space-totals">
        <div>
            <span>Versões físicas</span>
            <strong>#studyStorageSize(storageInfo.total_bytes)#</strong>
            <small>#arrayLen(storageInfo.versions)# versões, incluindo índices</small>
        </div>
        <div>
            <span>Histórico do caderno</span>
            <strong>#studyStorageSize(storageInfo.notebook_bytes)#</strong>
            <small>#studyStorageCount(storageInfo.runs)# execuções · #studyStorageCount(storageInfo.frozen)# congeladas</small>
        </div>
        <div>
            <span>Schema estudo</span>
            <strong>#studyStorageSize(storageInfo.schema_bytes)#</strong>
            <small>Inclui as versões e o histórico</small>
        </div>
        <div>
            <span>Banco completo</span>
            <strong>#studyStorageSize(storageInfo.db_bytes)#</strong>
            <small>Todos os schemas do banco</small>
        </div>
    </div>
    <p>Uma nova carga física copia os dados da base. Revisar uma consulta no caderno não duplica a base. O congelamento guarda o resultado da execução no histórico. A carga anterior à mais recente fica marcada como reserva para retorno.</p>
    <section aria-labelledby="storage-versions">
        <h2 id="storage-versions">Versões da base</h2>
        <p class="space-reader"><b>Leitor do estudo</b>
            <cfif storageInfo.reader_run GT 0>Execução #studyStorageCount(storageInfo.reader_run)# · </cfif>
            <cfif len(storageInfo.reader_source)><code>#encodeForHTML(storageInfo.reader_source)#</code><cfelse>Fonte não identificada. Confirme com o DBA antes de qualquer limpeza.</cfif>
        </p>
        <cfif NOT arrayLen(storageInfo.versions)><p>Nenhuma versão física localizada.</p></cfif>
        <cfloop array="#storageInfo.versions#" index="stVersion">
            <details class="space-version">
                <summary>
                    <span class="space-title"><b>#encodeForHTML(stVersion.label)#</b>
                        <small><cfif stVersion.latest>Carga mais recente<cfelseif stVersion.recent>Reserva<cfelse>Carga anterior</cfif><cfif stVersion.reader> · Em uso pelo leitor</cfif></small>
                    </span>
                    <span><b>#studyStorageSize(stVersion.bytes)#</b><small>#studyStorageSize(stVersion.indexes)# em índices</small></span>
                    <span><b>#arrayLen(stVersion.uses)#</b><small>Dependências externas</small></span>
                    <span><b>#arrayLen(stVersion.cells)#</b><small>Células do caderno</small></span>
                    <cfif stVersion.protect><span class="space-state">Protegida</span><cfelse><span class="space-state space-review">Revisar com o DBA</span></cfif>
                </summary>
                <div class="space-body">
                    <div class="space-action">
                        <div>
                            <cfif stVersion.protect><b>Preservar esta versão</b><cfelse><b>Avaliar antes de excluir</b></cfif>
                            <cfloop array="#stVersion.reasons#" index="stReason"><small>#encodeForHTML(stReason)#</small></cfloop>
                            <cfif NOT stVersion.protect><small>O DBA precisa validar as referências, o backup e a restauração.</small></cfif>
                        </div>
                        <a href="/estudo/bases/roteiro.cfm?versao=#encodeForURL(stVersion.key)#">
                            <cfif stVersion.protect>Baixar diagnóstico<cfelse>Baixar roteiro do DBA</cfif> ↓
                        </a>
                    </div>
                    <h3>Objetos desta versão</h3>
                    <p>Estimativa de #studyStorageCount(stVersion.rows)# linhas na tabela de fatos. Os tamanhos das tabelas já incluem os índices.</p>
                    <ul class="space-objects">
                        <cfloop array="#stVersion.tables#" index="stObject">
                            <li><span>#encodeForHTML(stObject.kind)#</span><code>#encodeForHTML(stObject.name)#</code>
                                <span><cfif stObject.kind EQ "View">Sem cópia física<cfelse>#studyStorageSize(stObject.bytes)# <small>#studyStorageSize(stObject.indexes)# em índices</small></cfif></span>
                            </li>
                        </cfloop>
                    </ul>
                    <div class="space-refs">
                        <div>
                            <h3>Dependências e produtos</h3>
                            <cfif arrayLen(stVersion.uses)>
                                <ul><cfloop array="#stVersion.uses#" index="stUse"><li><code>#encodeForHTML(stUse)#</code></li></cfloop></ul>
                            <cfelse><p>Nenhuma encontrada entre as views, funções, chaves estrangeiras e produtos consultados.</p></cfif>
                        </div>
                        <div>
                            <h3>Referências no caderno</h3>
                            <p>Menções pelo nome exato nas células SQL ativas, inclusive em comentários e scripts.</p>
                            <cfif arrayLen(stVersion.cells)>
                                <ul><cfloop array="#stVersion.cells#" index="stCell"><li><a href="/estudo/?caderno=#encodeForURL(stCell.book)#&amp;secao=#encodeForURL(stCell.section)#">Célula #encodeForHTML(stCell.id)# · #encodeForHTML(stCell.title)#</a></li></cfloop></ul>
                            <cfelse><p>Nenhuma referência encontrada nas consultas.</p></cfif>
                        </div>
                    </div>
                </div>
            </details>
        </cfloop>
    </section>
    </cfoutput>
    <section class="space-note">
        <h2>Limpeza pelo DBA</h2>
        <p>Abra uma versão para baixar o diagnóstico ou o roteiro. Esta tela é somente leitura. Mesmo com zero referências, confira scripts externos, rotinas agendadas e consultas dinâmicas antes de decidir. Mantenha as versões protegidas fora da limpeza.</p>
        <small>Tamanhos em unidades decimais · 1 GB = 1.000 MB. O tamanho do banco indica espaço ocupado. A capacidade livre do servidor precisa ser verificada à parte.</small>
    </section>
    </cfif>
</div>
</div>
</main>
<cfinclude template="../../includes/estrutura/footer.cfm"/>
<link rel="stylesheet" href="/estudo/bases/bases.css?v=20261217-1"/>
</body>
</html>

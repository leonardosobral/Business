<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfset VARIABLES.template="/estudo/"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="X-Content-Type-Options" value="nosniff"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfcontent type="text/plain; charset=utf-8" reset="true"/>
<cfscript>
function roteiroLinha(required string valor) {
    return trim(reReplace(arguments.valor, "[[:cntrl:]]+", " ", "all"));
}
function roteiroTamanho(required numeric bytes) {
    if (arguments.bytes >= 1000000000) return replace(numberFormat(arguments.bytes / 1000000000,"0.00"),".",",") & " GB";
    if (arguments.bytes >= 1000000) return replace(numberFormat(arguments.bytes / 1000000,"0.00"),".",",") & " MB";
    if (arguments.bytes >= 1000) return replace(numberFormat(arguments.bytes / 1000,"0.00"),".",",") & " kB";
    return arguments.bytes & " B";
}

if (!isDefined("REQUEST.businessIdentity.id") || !isValid("integer", REQUEST.businessIdentity.id)) {
    cfheader(statuscode=403);
    writeOutput("Acesso administrativo necessário.");
    abort;
}
if (CGI.request_method != "GET") {
    cfheader(statuscode=405);
    cfheader(name="Allow", value="GET");
    abort;
}
if (structCount(URL) != 1 || !structKeyExists(URL, "versao") || !isSimpleValue(URL.versao)
    || len(URL.versao) > 32 || !reFind("^[0-9]{8}(_r[0-9]+)?$", URL.versao)) {
    cfheader(statuscode=400);
    writeOutput("Informe uma versão do inventário.");
    abort;
}

try {
    inventario = new estudo.includes.StudyStorage().inventory();
    versaoBase = {};
    for (itemBase in inventario.versions) {
        if (compare(itemBase.key, URL.versao) == 0) {
            versaoBase = itemBase;
            break;
        }
    }
    if (structIsEmpty(versaoBase)) {
        cfheader(statuscode=404);
        writeOutput("Versão ausente do inventário atual.");
        abort;
    }

    bloqueada = versaoBase.protect || versaoBase.latest || versaoBase.reader
        || !len(trim(inventario.reader_source)) || arrayLen(versaoBase.uses) || !arrayLen(versaoBase.tables);
    linhas = [
        "ROAD RUNNERS BUSINESS  /  ESTUDO  /  USO INTERNO",
        "Revisão de retenção pelo DBA  |  " & versaoBase.label & "  |  " & versaoBase.key,
        "Inventário de " & inventario.at & " (Brasília)  ·  https://business.roadrunners.run/estudo/bases/",
        "",
        bloqueada ? "PARE — BASE PROTEGIDA. Mantenha todos os objetos." : "EM REVISÃO — exige autorização posterior para excluir.",
        "Este roteiro é apenas para conferência. O download não executa alterações."
    ];
    for (motivoBase in versaoBase.reasons) arrayAppend(linhas, "- " & roteiroLinha(motivoBase));
    if (!len(trim(inventario.reader_source))) arrayAppend(linhas, "- Fonte do leitor sem identificação. Investigue antes de prosseguir.");
    if (!arrayLen(versaoBase.tables)) arrayAppend(linhas, "- Inventário de objetos vazio. Confira a carga.");

    arrayAppend(linhas, "");
    arrayAppend(linhas, "1  /  Escopo da versão");
    arrayAppend(linhas, "Ocupação de " & roteiroTamanho(versaoBase.bytes) & ", incluindo " & roteiroTamanho(versaoBase.indexes) & " em índices.");
    arrayAppend(linhas, "Estimativa de " & replace(numberFormat(versaoBase.rows, ","), ",", ".", "all") & " linhas na tabela de fatos.");
    arrayAppend(linhas, "A ocupação atual é uma estimativa do espaço recuperável. Views comuns não armazenam os dados.");
    for (objetoBase in versaoBase.tables) {
        arrayAppend(linhas, "- " & objetoBase.kind & "  " & roteiroLinha(objetoBase.name) & "  ·  " & roteiroTamanho(objetoBase.bytes));
    }

    arrayAppend(linhas, "");
    arrayAppend(linhas, "2  /  Referências a conferir");
    if (len(trim(inventario.reader_source))) {
        arrayAppend(linhas, "Leitor  ·  execução " & inventario.reader_run & "  ·  " & roteiroLinha(inventario.reader_source));
    }
    arrayAppend(linhas, "Dependências externas e produtos (" & arrayLen(versaoBase.uses) & ")");
    for (usoBase in versaoBase.uses) arrayAppend(linhas, "- " & roteiroLinha(usoBase));
    arrayAppend(linhas, "Referências no caderno (" & arrayLen(versaoBase.cells) & ")");
    for (celulaBase in versaoBase.cells) {
        arrayAppend(linhas, "- Célula " & celulaBase.id & "  ·  " & roteiroLinha(celulaBase.title));
        arrayAppend(linhas, "  https://business.roadrunners.run/estudo/?caderno=" & celulaBase.book & "&secao=" & celulaBase.section);
    }
    arrayAppend(linhas, "Confira as referências com os autores. Uma consulta pode precisar da base para ser executada novamente.");
    arrayAppend(linhas, "Verifique também rotinas, SQL dinâmico, cargas agendadas, BI, exportações e aliases sem data.");
    arrayAppend(linhas, "A ausência de referências detectadas não garante que a versão esteja em desuso.");

    arrayAppend(linhas, "");
    arrayAppend(linhas, "3  /  Conferência adicional no PostgreSQL, somente leitura");
    arrayAppend(linhas, "Views dependentes diretas, inclusive as internas à versão. Verifique também as demais dependências.");
    arrayAppend(linhas, "SELECT DISTINCT c.oid::regclass AS origem, r.ev_class::regclass AS dependente");
    arrayAppend(linhas, "FROM pg_catalog.pg_class c");
    arrayAppend(linhas, "JOIN pg_catalog.pg_depend d ON d.refobjid = c.oid AND d.refclassid = 'pg_catalog.pg_class'::regclass");
    arrayAppend(linhas, "JOIN pg_catalog.pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_catalog.pg_rewrite'::regclass");
    arrayAppend(linhas, "WHERE c.relnamespace = 'estudo'::regnamespace AND r.ev_class <> c.oid");
    arrayAppend(linhas, "  AND c.relname ~ '_" & versaoBase.key & "(_audit)?$'");
    arrayAppend(linhas, "ORDER BY 1, 2;");

    arrayAppend(linhas, "");
    arrayAppend(linhas, "4  /  Decisão e preservação");
    arrayAppend(linhas, "[ ] Proteja a base ativa, a última carga, a reserva de retorno e o histórico de consultas e congelamentos.");
    arrayAppend(linhas, "[ ] Registre responsável, retenção acordada, motivo e dependências pendentes. Pare diante de qualquer dúvida.");
    if (bloqueada) {
        arrayAppend(linhas, "[ ] Resolva os bloqueios com os responsáveis e gere outro roteiro. Este documento encerra a análise aqui.");
    } else {
        arrayAppend(linhas, "[ ] Após validar a substituição de todas as referências, obtenha autorização explícita para a lista exata de objetos.");
        arrayAppend(linhas, "[ ] Faça backup dos dados, definições, índices e permissões. Teste a restauração isolada e confira contagens e totais.");
        arrayAppend(linhas, "[ ] Registre local, prazo de guarda e responsável pelo backup. Combine a janela e o procedimento de retorno.");
        arrayAppend(linhas, "[ ] Gere novo inventário na janela. Interrompa se houver mudança de leitor, objetos, vínculos ou proteção.");
        arrayAppend(linhas, "[ ] Só o DBA autorizado deve preparar a exclusão em transação. Remova primeiro as views internas autorizadas, depois as tabelas. Nunca use CASCADE.");
        arrayAppend(linhas, "[ ] Em caso de erro, bloqueio ou divergência, reverta a transação. Após confirmação, use a restauração testada se necessário.");
        arrayAppend(linhas, "[ ] Confira leitor, indicadores, caderno e exportações. Registre o espaço efetivamente recuperado e a validação.");
    }
    arquivoRoteiro = charsetDecode(arrayToList(linhas, chr(13) & chr(10)) & chr(13) & chr(10), "utf-8");
} catch (any falhaRoteiro) {
    cfheader(statuscode=503);
    writeOutput("Não foi possível gerar o roteiro agora. Atualize o inventário e tente novamente.");
    abort;
}
</cfscript>
<cfheader name="Content-Disposition" value='attachment; filename="estudo-dba-#versaoBase.key#.txt"'/>
<cfcontent type="text/plain; charset=utf-8" variable="#arquivoRoteiro#" reset="true"/>

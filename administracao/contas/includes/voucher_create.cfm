<cfprocessingdirective pageencoding="utf-8"/>
<!--- Internal to the two authenticated voucher form handlers. --->
<cfif NOT structKeyExists(VARIABLES,"voucherInput") OR NOT isDefined("REQUEST.businessIdentity.id")
    OR compare(REQUEST.businessIdentity.id,VARIABLES.voucherInput.actor) NEQ 0>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>
<cfscript>
voucherInput.code = uCase(trim(voucherInput.code));
voucherInput.role = uCase(trim(voucherInput.role));
voucherInput.note = trim(voucherInput.note);
if (!listFind("ACCOUNT,PROMOTIONAL",voucherInput.scope)
    || (voucherInput.scope == "PROMOTIONAL" && len(voucherInput.account))
    || (voucherInput.scope == "ACCOUNT" && (!reFind("^[1-9][0-9]{0,18}$",voucherInput.account)
        || reFind("[^0-9]",voucherInput.account)
        || (len(voucherInput.account) == 19 && compare(voucherInput.account,"9223372036854775807") > 0)))
    || (voucherInput.context != "ads" && (voucherInput.scope != "ACCOUNT"
        || compare(voucherInput.context,"account:" & voucherInput.account) != 0)))
    throw(type="RunPro.Voucher",message="Confira a conta e o tipo de voucher.");
if (len(voucherInput.code) && (len(voucherInput.code) > 80 || reFind("[^A-Z0-9-]",voucherInput.code)
    || (voucherInput.context == "ads" && len(voucherInput.code) < 3)))
    throw(type="RunPro.Voucher",message="Confira o código. Use letras, números e hífen.");
// HTML number inputs serialize with a decimal point. Reject duplicate values, grouping,
// exponent notation and excess precision without rounding or converting to floating point.
if (!reFind("^[0-9]{1,12}([.][0-9]{1,2})?$",voucherInput.amount)
    || reFind("[^0-9.]",voucherInput.amount) || !reFind("[1-9]",voucherInput.amount))
    throw(type="RunPro.Voucher",message="Informe um crédito positivo com até duas casas decimais.");
if (!listFind("OWNER,ADMIN,OPERADOR,VISUALIZADOR",voucherInput.role) || len(voucherInput.note) > 500)
    throw(type="RunPro.Voucher",message="Confira o perfil de resgate e a observação.");
if (len(voucherInput.expires)) {
    try {
        voucherDate = createObject("java","java.time.LocalDate");
        if (len(voucherInput.expires) != 10 || voucherDate.parse(voucherInput.expires).isBefore(
            voucherDate.now(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"))))
            throw(type="RunPro.Voucher");
    } catch (any badDate) {
        throw(type="RunPro.Voucher",message="Informe uma validade a partir de hoje.");
    }
}
voucherInput.accepted = false;
</cfscript>
<!--- Consume once, before any writes. A failed submission can be retried with a fresh form. --->
<cflock scope="session" type="exclusive" timeout="5">
    <cfif structKeyExists(SESSION,"runProVoucherTickets")>
        <cfloop from="1" to="#arrayLen(SESSION.runProVoucherTickets)#" index="voucherIndex">
            <cfset voucherTicket = SESSION.runProVoucherTickets[voucherIndex]/>
            <cfif compare(voucherTicket.token,voucherInput.ticket) EQ 0 AND voucherTicket.expires GT now()
                AND compare(voucherTicket.actor,voucherInput.actor) EQ 0
                AND compare(voucherTicket.context,voucherInput.context) EQ 0>
                <cfset voucherInput.accepted = true/>
                <cfset arrayDeleteAt(SESSION.runProVoucherTickets,voucherIndex)/>
                <cfbreak/>
            </cfif>
        </cfloop>
    </cfif>
</cflock>
<cfif NOT voucherInput.accepted>
    <cfthrow type="RunPro.Voucher" message="Este formulário expirou ou já foi enviado. Confira os vouchers e atualize a página antes de criar outro."/>
</cfif>
<cfif NOT len(voucherInput.code)>
    <cfset voucherInput.code = "RUNPRO-" & left(uCase(hash(voucherInput.ticket,"SHA-256")),24)/>
</cfif>
<cftransaction isolation="read_committed">
    <cfif voucherInput.scope EQ "ACCOUNT">
        <cfquery name="qVoucherAccount" datasource="runnerhub">
            SELECT id_conta FROM public.tb_contas
            WHERE id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#voucherInput.account#"/>
            <cfif voucherInput.context EQ "ads">AND status IN ('ATIVA','PENDENTE')</cfif>
            FOR SHARE
        </cfquery>
        <cfif NOT qVoucherAccount.recordcount>
            <cfthrow type="RunPro.Voucher" message="Conta indisponível para este voucher."/>
        </cfif>
    </cfif>
    <cfquery name="qVoucherAdmin" datasource="runnerhub">
        SELECT id FROM public.tb_usuarios
        WHERE id = <cfqueryparam cfsqltype="cf_sql_integer" value="#voucherInput.actor#"/> AND is_admin = true
        FOR SHARE
    </cfquery>
    <cfif NOT qVoucherAdmin.recordcount>
        <cfthrow type="RunPro.Voucher" message="Sua permissão para criar vouchers mudou."/>
    </cfif>
    <!--- Serialize this code across both screens and accounts. The database also enforces uniqueness. --->
    <cfquery name="qVoucherCodeLock" datasource="runnerhub">
        SELECT pg_advisory_xact_lock(834021, hashtext(<cfqueryparam cfsqltype="cf_sql_varchar" value="#voucherInput.code#"/>))::text AS locked
    </cfquery>
    <cfquery name="qVoucherExisting" datasource="runnerhub">
        SELECT id_ad_voucher FROM ads.tb_ad_vouchers
        WHERE upper(btrim(codigo)) = <cfqueryparam cfsqltype="cf_sql_varchar" value="#voucherInput.code#"/> LIMIT 1
    </cfquery>
    <cfif qVoucherExisting.recordcount>
        <cfthrow type="RunPro.Voucher" message="Já existe um voucher com este código. Nenhum crédito foi alterado."/>
    </cfif>
    <cfquery name="qVoucherCreated" datasource="runnerhub">
        SELECT * FROM ads.create_voucher(
            CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#voucherInput.scope#"/> AS text),
            CAST(<cfqueryparam cfsqltype="cf_sql_bigint" value="#voucherInput.account#" null="#voucherInput.scope EQ 'PROMOTIONAL'#"/> AS bigint),
            CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#voucherInput.code#"/> AS text),
            CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#voucherInput.amount#"/> AS numeric),
            CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#voucherInput.expires#" null="#NOT len(voucherInput.expires)#"/> AS date),
            CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#voucherInput.role#"/> AS text),
            CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#voucherInput.note#" null="#NOT len(voucherInput.note)#"/> AS text),
            CAST(<cfqueryparam cfsqltype="cf_sql_integer" value="#voucherInput.actor#"/> AS integer)
        )
    </cfquery>
    <cfif qVoucherCreated.recordcount NEQ 1 OR qVoucherCreated.result_status NEQ "created">
        <cfthrow type="RunPro.Voucher" message="Não foi possível confirmar a criação do voucher."/>
    </cfif>
</cftransaction>

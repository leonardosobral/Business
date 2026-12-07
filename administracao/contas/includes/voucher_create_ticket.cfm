<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT isDefined("REQUEST.businessIdentity.id") OR NOT (
    (VARIABLES.businessAccountsCanAdminAll ?: false) OR (VARIABLES.adsAccessCanAdminVouchers ?: false))>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>
<cfif NOT structKeyExists(VARIABLES,"voucherContext")>
    <cfset VARIABLES.voucherContext = "account:" & qBusinessAccountEdit.id_conta[1]/>
</cfif>
<cfset VARIABLES.voucherCreateToken = lCase(hash(generateSecretKey("AES",256),"SHA-256"))/>
<cflock scope="session" type="exclusive" timeout="5">
    <cfif NOT structKeyExists(SESSION,"runProVoucherTickets")>
        <cfset SESSION.runProVoucherTickets = []/>
    </cfif>
    <cfif arrayLen(SESSION.runProVoucherTickets) GTE 24>
        <cfset arrayDeleteAt(SESSION.runProVoucherTickets,1)/>
    </cfif>
    <cfset arrayAppend(SESSION.runProVoucherTickets,{
        token=VARIABLES.voucherCreateToken, actor=REQUEST.businessIdentity.id,
        context=VARIABLES.voucherContext, expires=dateAdd("n",30,now())
    })/>
</cflock>

<cfprocessingdirective pageencoding="utf-8"/>
<!--- Only the events offered in this search can be added. Consume the ticket once,
      even if a previously added event is later removed. Keep recent tabs usable. --->
<cfif NOT structKeyExists(VARIABLES,"qBusinessAccountEventSearch") OR NOT VARIABLES.businessAccountsCanManageEvents>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>
<cfset VARIABLES.eventBatchToken = ""/>
<cfset VARIABLES.eventBatchIds = ""/>
<cfloop query="qBusinessAccountEventSearch">
    <cfif NOT len(trim(qBusinessAccountEventSearch.status & ""))>
        <cfset VARIABLES.eventBatchIds = listAppend(VARIABLES.eventBatchIds,qBusinessAccountEventSearch.id_evento)/>
    </cfif>
</cfloop>
<cfif len(VARIABLES.eventBatchIds)>
    <cfset VARIABLES.eventBatchToken = lCase(hash(generateSecretKey("AES",256),"SHA-256"))/>
    <cflock scope="session" type="exclusive" timeout="5">
        <cfif NOT structKeyExists(SESSION,"runProEventBatches")>
            <cfset SESSION.runProEventBatches = []/>
        </cfif>
        <cfif arrayLen(SESSION.runProEventBatches) GTE 24>
            <cfset arrayDeleteAt(SESSION.runProEventBatches,1)/>
        </cfif>
        <cfset arrayAppend(SESSION.runProEventBatches,{
            token=VARIABLES.eventBatchToken, actor=REQUEST.businessIdentity.id,
            account=qBusinessAccountEdit.id_conta[1], events=VARIABLES.eventBatchIds,
            expires=dateAdd("n",30,now())
        })/>
    </cflock>
</cfif>

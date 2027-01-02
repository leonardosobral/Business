<cfif compareNoCase(getBaseTemplatePath(),getCurrentTemplatePath()) EQ 0>
  <cfheader statuscode="404"/><cfabort/>
</cfif>
<cfset VARIABLES.vickyErrorStep="verificação do índice documental"/>
<cfquery name="qVickyKnowledgeIndex" datasource="runner_dba">
  SELECT openai_vector_store_id FROM tb_vicky_knowledge_config WHERE id_config=1
</cfquery>
<cfset VARIABLES.vectorStoreId=qVickyKnowledgeIndex.recordCount ? trim(qVickyKnowledgeIndex.openai_vector_store_id&"") : ""/>
<cfset VARIABLES.vickyKnowledgeIndexState="unconfigured"/>
<cfset VARIABLES.vickyKnowledgeIndexMessage="A configuração da base documental está incompleta."/>
<cfif qVickyKnowledgeIndex.recordCount AND structKeyExists(APPLICATION,"vickyKnowledge") AND APPLICATION.vickyKnowledge.configured>
  <cfif NOT len(VARIABLES.vectorStoreId)>
    <cfset VARIABLES.vickyKnowledgeIndexState="missing"/>
    <cfset VARIABLES.vickyKnowledgeIndexMessage="A base documental ainda precisa de um índice."/>
  <cfelse>
    <cfset VARIABLES.vickyKnowledgeIndexState="unavailable"/>
    <cfset VARIABLES.vickyKnowledgeIndexMessage="A consulta do índice à OpenAI falhou. Recarregue a página para tentar novamente."/>
    <cftry>
      <cfhttp method="get" url="https://api.openai.com/v1/vector_stores/#urlEncodedFormat(VARIABLES.vectorStoreId)#"
              result="vickyKnowledgeStoreResponse" timeout="8" throwonerror="false" redirect="false">
        <cfhttpparam type="header" name="Authorization" value="Bearer #APPLICATION.vickyKnowledge.apiKey#"/>
      </cfhttp>
      <cfset VARIABLES.knowledgeStoreHttp=val(vickyKnowledgeStoreResponse.statusCode&"")/>
      <cfif VARIABLES.knowledgeStoreHttp EQ 404>
        <cfset VARIABLES.vickyKnowledgeIndexState="missing"/>
        <cfset VARIABLES.vickyKnowledgeIndexMessage="O projeto OpenAI usado pelo Business não encontrou o índice configurado."/>
      <cfelseif VARIABLES.knowledgeStoreHttp EQ 200 AND isJSON(vickyKnowledgeStoreResponse.fileContent)>
        <cfset VARIABLES.knowledgeStorePayload=deserializeJSON(vickyKnowledgeStoreResponse.fileContent)/>
        <cfif isStruct(VARIABLES.knowledgeStorePayload)
            AND structKeyExists(VARIABLES.knowledgeStorePayload,"id")
            AND compare(VARIABLES.knowledgeStorePayload.id,VARIABLES.vectorStoreId) EQ 0
            AND structKeyExists(VARIABLES.knowledgeStorePayload,"status")>
          <cfif VARIABLES.knowledgeStorePayload.status EQ "expired">
            <cfset VARIABLES.vickyKnowledgeIndexState="expired"/>
            <cfset VARIABLES.vickyKnowledgeIndexMessage="O índice documental expirou na OpenAI."/>
          <cfelseif listFindNoCase("completed,in_progress",VARIABLES.knowledgeStorePayload.status)>
            <cfset VARIABLES.vickyKnowledgeIndexState="ready"/>
            <cfset VARIABLES.vickyKnowledgeIndexMessage=""/>
          </cfif>
        </cfif>
      </cfif>
      <cfcatch type="any"><!--- Keep the local document list available during provider or connection errors. ---></cfcatch>
    </cftry>
  </cfif>
</cfif>

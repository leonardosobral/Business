<cfsetting requesttimeout="600"/>
<cfset VARIABLES.vickySection="conhecimento"/>
<cfif NOT structKeyExists(FORM,"csrf_token") OR compare(FORM.csrf_token&"",VARIABLES.vickyAdminCsrfToken) NEQ 0>
  <cfthrow type="Vicky.InvalidCsrf" message="A sessão de segurança expirou. Recarregue a página e tente novamente."/>
</cfif>
<cfinclude template="knowledge_index_status.cfm"/>
<cfset VARIABLES.vickyErrorStep="reparação do índice documental"/>
<cfif NOT listFindNoCase("ready,missing,expired",VARIABLES.vickyKnowledgeIndexState)>
  <cfthrow type="Vicky.KnowledgeRepair" message="#VARIABLES.vickyKnowledgeIndexMessage#"/>
</cfif>

<cfset VARIABLES.previousVectorStoreId=VARIABLES.vectorStoreId/>
<cfset VARIABLES.rebuildNeedsStore=VARIABLES.vickyKnowledgeIndexState NEQ "ready"/>
<cfset VARIABLES.rebuildConfirmedIds=[]/>
<cfset VARIABLES.rebuildWarnings=0/>
<cfquery name="qVickyRebuildDocuments" datasource="runner_dba">
  SELECT id_vicky_documento, titulo, openai_file_id, status
  FROM tb_vicky_documento
  WHERE status IN ('active','processing','failed')
  ORDER BY CASE WHEN status='active' THEN 1 ELSE 0 END, updated_at, id_vicky_documento
</cfquery>

<cfif VARIABLES.rebuildNeedsStore>
  <!--- A missing store can also mean the credential belongs to another project.
        Verify the saved File IDs before changing the store used by the assistant. --->
  <cfloop query="qVickyRebuildDocuments">
    <cfset VARIABLES.rebuildFileId=trim(qVickyRebuildDocuments.openai_file_id&"")/>
    <cfset VARIABLES.rebuildFileConfirmed=false/>
    <cfif reFind("^file-[A-Za-z0-9_-]{3,200}$",VARIABLES.rebuildFileId)>
      <cfhttp method="get" url="https://api.openai.com/v1/files/#urlEncodedFormat(VARIABLES.rebuildFileId)#"
              result="vickyRebuildFileResponse" timeout="12" redirect="false" throwonerror="false">
        <cfhttpparam type="header" name="Authorization" value="Bearer #APPLICATION.vickyKnowledge.apiKey#"/>
      </cfhttp>
      <cfset VARIABLES.rebuildFileHttp=val(vickyRebuildFileResponse.statusCode&"")/>
      <cfif VARIABLES.rebuildFileHttp EQ 200 AND isJSON(vickyRebuildFileResponse.fileContent)>
        <cfset VARIABLES.rebuildFile=deserializeJSON(vickyRebuildFileResponse.fileContent)/>
        <cfset VARIABLES.rebuildFileConfirmed=isStruct(VARIABLES.rebuildFile)
            AND structKeyExists(VARIABLES.rebuildFile,"object") AND VARIABLES.rebuildFile.object EQ "file"
            AND structKeyExists(VARIABLES.rebuildFile,"id") AND compare(VARIABLES.rebuildFile.id,VARIABLES.rebuildFileId) EQ 0/>
      </cfif>
      <cfif NOT VARIABLES.rebuildFileConfirmed AND VARIABLES.rebuildFileHttp NEQ 404>
        <cfthrow type="Vicky.KnowledgeRepair" message="A OpenAI não confirmou a consulta aos arquivos. Tente reparar novamente em alguns instantes."/>
      </cfif>
    </cfif>
    <cfif VARIABLES.rebuildFileConfirmed>
      <cfset arrayAppend(VARIABLES.rebuildConfirmedIds,VARIABLES.rebuildFileId)/>
    <cfelseif qVickyRebuildDocuments.status NEQ "failed">
      <cfthrow type="Vicky.KnowledgeRepair" message="O projeto OpenAI não confirmou todos os documentos ativos ou em processamento. Confira o projeto usado pela Vicky antes de substituir o índice."/>
    <cfelse>
      <cfset VARIABLES.rebuildWarnings++/>
      <cfset arrayAppend(VARIABLES.vickyBatchResults,{file=qVickyRebuildDocuments.titulo&"",status="failed",detail="O projeto atual não confirmou o arquivo cadastrado."})/>
    </cfif>
  </cfloop>
  <cfset VARIABLES.rebuildFirstUse=NOT len(VARIABLES.previousVectorStoreId) AND NOT qVickyRebuildDocuments.recordCount/>
  <cfif NOT VARIABLES.rebuildFirstUse AND NOT arrayLen(VARIABLES.rebuildConfirmedIds)>
    <cfthrow type="Vicky.KnowledgeRepair" message="Nenhum PDF cadastrado foi confirmado no projeto OpenAI atual. Confira o projeto usado pela Vicky para recuperar a base."/>
  </cfif>

  <!--- The Files catalog and vector stores have separate identities. A known
        Vicky store may outlive a stale local pointer. Reuse only an exact set. --->
  <cfset VARIABLES.rebuildExistingStoreId=""/>
  <cfset VARIABLES.rebuildCandidateMembers=[]/>
  <cfloop list="stores,files" index="rebuildCatalogKind">
    <cfif rebuildCatalogKind EQ "files" AND NOT len(VARIABLES.rebuildExistingStoreId)><cfbreak/></cfif>
    <cfset VARIABLES.rebuildCatalogUrl="https://api.openai.com/v1/vector_stores"/>
    <cfif rebuildCatalogKind EQ "files">
      <cfset VARIABLES.rebuildCatalogUrl&="/"&urlEncodedFormat(VARIABLES.rebuildExistingStoreId)&"/files"/>
    </cfif>
    <cfset VARIABLES.rebuildCatalogCursors=[]/>
    <cfset VARIABLES.rebuildCatalogMore=true/>
    <cfloop condition="VARIABLES.rebuildCatalogMore">
      <cfset VARIABLES.rebuildPageUrl=VARIABLES.rebuildCatalogUrl&"?limit=100"/>
      <cfif arrayLen(VARIABLES.rebuildCatalogCursors)>
        <cfset VARIABLES.rebuildPageUrl&="&after="&urlEncodedFormat(VARIABLES.rebuildCatalogCursors[arrayLen(VARIABLES.rebuildCatalogCursors)])/>
      </cfif>
      <cfhttp method="get" url="#VARIABLES.rebuildPageUrl#" result="vickyRebuildCatalogResponse" timeout="12" redirect="false" throwonerror="false">
        <cfhttpparam type="header" name="Authorization" value="Bearer #APPLICATION.vickyKnowledge.apiKey#"/>
      </cfhttp>
      <cfset VARIABLES.rebuildCatalogPage={}/>
      <cfif val(vickyRebuildCatalogResponse.statusCode&"") EQ 200 AND isJSON(vickyRebuildCatalogResponse.fileContent)>
        <cfset VARIABLES.rebuildCatalogPage=deserializeJSON(vickyRebuildCatalogResponse.fileContent)/>
      </cfif>
      <cfif NOT isStruct(VARIABLES.rebuildCatalogPage) OR NOT structKeyExists(VARIABLES.rebuildCatalogPage,"data")
            OR NOT isArray(VARIABLES.rebuildCatalogPage.data) OR NOT structKeyExists(VARIABLES.rebuildCatalogPage,"has_more")
            OR NOT isBoolean(VARIABLES.rebuildCatalogPage.has_more)>
        <cfthrow type="Vicky.KnowledgeRepair" message="Não foi possível verificar os índices já disponíveis no projeto OpenAI. Tente novamente."/>
      </cfif>
      <cfloop array="#VARIABLES.rebuildCatalogPage.data#" index="rebuildItem">
        <cfif NOT isStruct(rebuildItem) OR NOT structKeyExists(rebuildItem,"id") OR NOT structKeyExists(rebuildItem,"status")>
          <cfthrow type="Vicky.KnowledgeRepair" message="A OpenAI devolveu um catálogo incompleto. Tente novamente."/>
        </cfif>
        <cfif rebuildCatalogKind EQ "files">
          <cfif NOT arrayFind(VARIABLES.rebuildConfirmedIds,rebuildItem.id) OR NOT listFindNoCase("completed,in_progress",rebuildItem.status)>
            <cfthrow type="Vicky.KnowledgeRepair" message="Já existe um índice da Vicky no projeto, mas os arquivos diferem do cadastro. Confira a correspondência antes de reparar."/>
          </cfif>
          <cfset arrayAppend(VARIABLES.rebuildCandidateMembers,rebuildItem.id)/>
        <cfelseif structKeyExists(rebuildItem,"name") AND findNoCase("Vicky",rebuildItem.name&"") AND rebuildItem.status NEQ "expired">
          <cfif len(VARIABLES.rebuildExistingStoreId) OR NOT reFind("^vs_[A-Za-z0-9_-]{3,200}$",rebuildItem.id&"")
                OR NOT listFindNoCase("completed,in_progress",rebuildItem.status)>
            <cfthrow type="Vicky.KnowledgeRepair" message="O catálogo do projeto não identifica um único índice da Vicky para reparação. Confira os índices existentes."/>
          </cfif>
          <cfset VARIABLES.rebuildExistingStoreId=rebuildItem.id/>
        </cfif>
      </cfloop>
      <cfset VARIABLES.rebuildCatalogMore=VARIABLES.rebuildCatalogPage.has_more/>
      <cfif VARIABLES.rebuildCatalogMore>
        <cfif NOT structKeyExists(VARIABLES.rebuildCatalogPage,"last_id") OR NOT len(VARIABLES.rebuildCatalogPage.last_id&"")
              OR arrayFind(VARIABLES.rebuildCatalogCursors,VARIABLES.rebuildCatalogPage.last_id)>
          <cfthrow type="Vicky.KnowledgeRepair" message="A OpenAI não confirmou a continuação do catálogo. Tente novamente."/>
        </cfif>
        <cfset arrayAppend(VARIABLES.rebuildCatalogCursors,VARIABLES.rebuildCatalogPage.last_id)/>
      </cfif>
    </cfloop>
  </cfloop>

  <cftransaction>
    <!--- Serialize concurrent repairs across app servers and check the candidate
          documents again in case an administrator changed them during preflight. --->
    <cfquery name="qVickyLockedKnowledgeConfig" datasource="runner_dba">
      SELECT openai_vector_store_id FROM tb_vicky_knowledge_config WHERE id_config=1 FOR UPDATE
    </cfquery>
    <cfif NOT qVickyLockedKnowledgeConfig.recordCount OR compare(trim(qVickyLockedKnowledgeConfig.openai_vector_store_id&""),VARIABLES.previousVectorStoreId) NEQ 0>
      <cfthrow type="Vicky.KnowledgeRepair" message="Outro reparo já atualizou a configuração. Recarregue a base para conferir o resultado."/>
    </cfif>
    <cfif VARIABLES.rebuildFirstUse>
      <!--- In a new installation there is no document row to lock. A first
            upload and initialization must agree that the complete table is empty. --->
      <cfquery datasource="runner_dba">LOCK TABLE tb_vicky_documento IN SHARE ROW EXCLUSIVE MODE</cfquery>
      <cfquery name="qVickyDocumentCount" datasource="runner_dba">
        SELECT count(*) AS total FROM tb_vicky_documento
      </cfquery>
      <cfif qVickyDocumentCount.total GT 0>
        <cfthrow type="Vicky.KnowledgeRepair" message="A base já tem documentos cadastrados. Confira o projeto OpenAI e o índice usado pela Vicky."/>
      </cfif>
    </cfif>
    <cfquery name="qVickyLockedDocuments" datasource="runner_dba">
      SELECT openai_file_id,status FROM tb_vicky_documento
      WHERE status IN ('active','processing','failed') ORDER BY id_vicky_documento FOR UPDATE
    </cfquery>
    <cfset VARIABLES.rebuildSeedIds=[]/>
    <cfloop query="qVickyLockedDocuments">
      <cfif arrayFind(VARIABLES.rebuildConfirmedIds,qVickyLockedDocuments.openai_file_id&"")>
        <!--- OpenAI accepts up to 500 file_ids when creating a store. --->
        <cfif arrayLen(VARIABLES.rebuildSeedIds) LT 500>
          <cfset arrayAppend(VARIABLES.rebuildSeedIds,qVickyLockedDocuments.openai_file_id&"")/>
        </cfif>
      <cfelseif qVickyLockedDocuments.status NEQ "failed">
        <cfthrow type="Vicky.KnowledgeRepair" message="A lista de documentos mudou durante a verificação. Recarregue a base e tente novamente."/>
      </cfif>
    </cfloop>
    <cfif NOT VARIABLES.rebuildFirstUse AND NOT arrayLen(VARIABLES.rebuildSeedIds)>
      <cfthrow type="Vicky.KnowledgeRepair" message="Os PDFs confirmados já não estão disponíveis para reparação. Recarregue a base."/>
    </cfif>
    <cfif len(VARIABLES.rebuildExistingStoreId)>
      <cfif arrayLen(VARIABLES.rebuildCandidateMembers) NEQ qVickyLockedDocuments.recordCount>
        <cfthrow type="Vicky.KnowledgeRepair" message="Já existe um índice da Vicky no projeto com outra lista de documentos. Confira a correspondência antes de reparar."/>
      </cfif>
      <cfloop query="qVickyLockedDocuments">
        <cfif NOT arrayFind(VARIABLES.rebuildCandidateMembers,qVickyLockedDocuments.openai_file_id&"")>
          <cfthrow type="Vicky.KnowledgeRepair" message="Os arquivos do índice existente não correspondem ao cadastro atual. Confira a base antes de reparar."/>
        </cfif>
      </cfloop>
      <cfset VARIABLES.rebuildTargetStoreId=VARIABLES.rebuildExistingStoreId/>
    <cfelse>
      <cfset VARIABLES.createStorePayload=structNew("ordered")/>
      <cfset VARIABLES.createStorePayload["name"]="Vicky · Base de conhecimento RunnerHub"/>
      <cfif arrayLen(VARIABLES.rebuildSeedIds)>
        <cfset VARIABLES.createStorePayload["file_ids"]=VARIABLES.rebuildSeedIds/>
      </cfif>
      <cfhttp method="post" url="https://api.openai.com/v1/vector_stores" result="vickyCreateStoreResponse"
              timeout="30" redirect="false" throwonerror="false">
        <cfhttpparam type="header" name="Authorization" value="Bearer #APPLICATION.vickyKnowledge.apiKey#"/>
        <cfhttpparam type="header" name="Content-Type" value="application/json"/>
        <cfhttpparam type="header" name="Idempotency-Key" value="vicky-rebuild-#hash(VARIABLES.previousVectorStoreId&':'&arrayToList(VARIABLES.rebuildSeedIds),'SHA-256')#"/>
        <cfhttpparam type="body" value="#serializeJSON(VARIABLES.createStorePayload)#"/>
      </cfhttp>
      <cfset VARIABLES.createStoreHttp=val(vickyCreateStoreResponse.statusCode&"")/>
      <cfif VARIABLES.createStoreHttp LT 200 OR VARIABLES.createStoreHttp GTE 300 OR NOT isJSON(vickyCreateStoreResponse.fileContent)>
        <cfthrow type="Vicky.KnowledgeRepair" message="A OpenAI não confirmou a criação do índice. Verifique a base antes de tentar novamente."/>
      </cfif>
      <cfset VARIABLES.createdStore=deserializeJSON(vickyCreateStoreResponse.fileContent)/>
      <cfif NOT isStruct(VARIABLES.createdStore) OR NOT structKeyExists(VARIABLES.createdStore,"id")
            OR NOT reFind("^vs_[A-Za-z0-9_-]{3,200}$",VARIABLES.createdStore.id&"")
            OR NOT structKeyExists(VARIABLES.createdStore,"status") OR NOT listFindNoCase("completed,in_progress",VARIABLES.createdStore.status)>
        <cfthrow type="Vicky.KnowledgeRepair" message="A OpenAI devolveu uma identificação ou um estado inesperado para o novo índice. Confira o projeto da Vicky."/>
      </cfif>
      <cfset VARIABLES.rebuildTargetStoreId=VARIABLES.createdStore.id/>
    </cfif>
    <cfquery name="qVickyPublishedStore" datasource="runner_dba">
      UPDATE tb_vicky_knowledge_config
      SET openai_vector_store_id=<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.rebuildTargetStoreId#"/>, updated_at=now()
      WHERE id_config=1 AND trim(coalesce(openai_vector_store_id,''))=<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.previousVectorStoreId#"/>
      RETURNING openai_vector_store_id
    </cfquery>
    <cfif NOT qVickyPublishedStore.recordCount>
      <cfthrow type="Vicky.KnowledgeRepair" message="A configuração foi alterada durante o reparo. Recarregue a base para consultar o índice em uso."/>
    </cfif>
    <cfif arrayLen(VARIABLES.rebuildSeedIds)>
      <cfquery datasource="runner_dba">
        UPDATE tb_vicky_documento SET status='processing',updated_at=now()
        WHERE status IN ('active','failed') AND openai_file_id IN (
          <cfqueryparam cfsqltype="cf_sql_varchar" value="#arrayToList(VARIABLES.rebuildSeedIds)#" list="true"/>
        )
      </cfquery>
    </cfif>
  </cftransaction>
  <cfset VARIABLES.vectorStoreId=VARIABLES.rebuildTargetStoreId/>
  <cfset VARIABLES.vickyKnowledgeIndexState="ready"/>
  <cfset VARIABLES.vickyKnowledgeIndexMessage=""/>
</cfif>

<!--- A retry can resume after the replacement was committed. Probe membership
      first, so an already indexed PDF never needs a duplicate attachment. --->
<cfset VARIABLES.rebuildChecked=0/>
<cfloop query="qVickyRebuildDocuments">
  <cfset VARIABLES.rebuildFileId=trim(qVickyRebuildDocuments.openai_file_id&"")/>
  <cfif VARIABLES.rebuildNeedsStore AND NOT arrayFind(VARIABLES.rebuildConfirmedIds,VARIABLES.rebuildFileId)>
    <cfcontinue/>
  </cfif>
  <cfset VARIABLES.rebuildRemoteStatus=""/>
  <cfset VARIABLES.rebuildDetail="O projeto atual não confirmou o arquivo cadastrado."/>
  <cfif reFind("^file-[A-Za-z0-9_-]{3,200}$",VARIABLES.rebuildFileId)>
    <cfset VARIABLES.rebuildFilesUrl="https://api.openai.com/v1/vector_stores/"&urlEncodedFormat(VARIABLES.vectorStoreId)&"/files"/>
    <cfhttp method="get" url="#VARIABLES.rebuildFilesUrl#/#urlEncodedFormat(VARIABLES.rebuildFileId)#"
            result="vickyRebuildMember" timeout="12" redirect="false" throwonerror="false">
      <cfhttpparam type="header" name="Authorization" value="Bearer #APPLICATION.vickyKnowledge.apiKey#"/>
    </cfhttp>
    <cfset VARIABLES.rebuildMemberHttp=val(vickyRebuildMember.statusCode&"")/>
    <cfif VARIABLES.rebuildMemberHttp EQ 404>
      <cfset VARIABLES.rebuildAttachPayload=structNew("ordered")/>
      <cfset VARIABLES.rebuildAttachPayload["file_id"]=VARIABLES.rebuildFileId/>
      <cfhttp method="post" url="#VARIABLES.rebuildFilesUrl#" result="vickyRebuildMember"
              timeout="20" redirect="false" throwonerror="false">
        <cfhttpparam type="header" name="Authorization" value="Bearer #APPLICATION.vickyKnowledge.apiKey#"/>
        <cfhttpparam type="header" name="Content-Type" value="application/json"/>
        <cfhttpparam type="header" name="Idempotency-Key" value="vicky-attach-#VARIABLES.vectorStoreId#-#VARIABLES.rebuildFileId#"/>
        <cfhttpparam type="body" value="#serializeJSON(VARIABLES.rebuildAttachPayload)#"/>
      </cfhttp>
      <cfset VARIABLES.rebuildMemberHttp=val(vickyRebuildMember.statusCode&"")/>
    </cfif>
    <cfset VARIABLES.rebuildDetail="A OpenAI não confirmou a associação. Tente verificar o documento novamente."/>
    <cfif VARIABLES.rebuildMemberHttp GTE 200 AND VARIABLES.rebuildMemberHttp LT 300 AND isJSON(vickyRebuildMember.fileContent)>
      <cfset VARIABLES.rebuildMember=deserializeJSON(vickyRebuildMember.fileContent)/>
      <cfif isStruct(VARIABLES.rebuildMember) AND structKeyExists(VARIABLES.rebuildMember,"id")
            AND compare(VARIABLES.rebuildMember.id,VARIABLES.rebuildFileId) EQ 0
            AND structKeyExists(VARIABLES.rebuildMember,"vector_store_id") AND compare(VARIABLES.rebuildMember.vector_store_id,VARIABLES.vectorStoreId) EQ 0
            AND structKeyExists(VARIABLES.rebuildMember,"status") AND listFindNoCase("completed,in_progress,failed,cancelled",VARIABLES.rebuildMember.status)>
        <cfset VARIABLES.rebuildRemoteStatus=VARIABLES.rebuildMember.status/>
      </cfif>
    </cfif>
  </cfif>
  <cfif NOT len(VARIABLES.rebuildRemoteStatus)>
    <cfset VARIABLES.rebuildWarnings++/>
    <cfset arrayAppend(VARIABLES.vickyBatchResults,{file=qVickyRebuildDocuments.titulo&"",status=qVickyRebuildDocuments.status&"",detail=VARIABLES.rebuildDetail})/>
    <cfcontinue/>
  </cfif>
  <cfif VARIABLES.rebuildRemoteStatus EQ "completed">
    <!--- Index repair does not approve a previously pending or failed PDF.
          Activation remains an explicit action in the knowledge manager. --->
    <cfset VARIABLES.rebuildLocalStatus=qVickyRebuildDocuments.status EQ "active" ? "active" : "processing"/>
    <cfset VARIABLES.rebuildDetail=VARIABLES.rebuildLocalStatus EQ "active" ? "Documento ativo e indexado." : "Documento indexado. Use a verificação em lote para ativar."/>
  <cfelseif VARIABLES.rebuildRemoteStatus EQ "in_progress">
    <cfset VARIABLES.rebuildLocalStatus="processing"/>
    <cfset VARIABLES.rebuildDetail="A indexação está em andamento."/>
  <cfelse>
    <cfset VARIABLES.rebuildLocalStatus="failed"/>
    <cfset VARIABLES.rebuildWarnings++/>
    <cfset VARIABLES.rebuildDetail="A OpenAI encerrou a indexação com falha. Confira o PDF para reenvio."/>
  </cfif>
  <cfset VARIABLES.rebuildExpectedStatus=qVickyRebuildDocuments.status&""/>
  <cfif VARIABLES.rebuildNeedsStore AND arrayFind(VARIABLES.rebuildSeedIds,VARIABLES.rebuildFileId)>
    <cfset VARIABLES.rebuildExpectedStatus="processing"/>
  </cfif>
  <cfif VARIABLES.rebuildExpectedStatus NEQ VARIABLES.rebuildLocalStatus>
    <cfquery name="qVickyReconciledDocument" datasource="runner_dba">
      UPDATE tb_vicky_documento SET status=<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.rebuildLocalStatus#"/>,updated_at=now()
      WHERE id_vicky_documento=<cfqueryparam cfsqltype="cf_sql_bigint" value="#qVickyRebuildDocuments.id_vicky_documento#"/>
        AND openai_file_id=<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.rebuildFileId#"/>
        AND status=<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.rebuildExpectedStatus#"/>
        AND EXISTS (SELECT 1 FROM tb_vicky_knowledge_config WHERE id_config=1
            AND openai_vector_store_id=<cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.vectorStoreId#"/>)
      RETURNING id_vicky_documento
    </cfquery>
    <cfif NOT qVickyReconciledDocument.recordCount>
      <cfset VARIABLES.rebuildWarnings++/>
      <cfset arrayAppend(VARIABLES.vickyBatchResults,{file=qVickyRebuildDocuments.titulo&"",status="alterado",detail="A base mudou durante a consulta. Confira o estado atualizado na lista."})/>
      <cfcontinue/>
    </cfif>
  </cfif>
  <cfset VARIABLES.rebuildChecked++/>
  <cfset arrayAppend(VARIABLES.vickyBatchResults,{file=qVickyRebuildDocuments.titulo&"",status=VARIABLES.rebuildLocalStatus,detail=VARIABLES.rebuildDetail})/>
</cfloop>

<cfset VARIABLES.vickyMessage=(VARIABLES.rebuildNeedsStore ? "Índice documental recuperado. " : "Índice documental verificado. ")
    & VARIABLES.rebuildChecked & " documento(s) com indexação consultada. "/>
<cfif VARIABLES.rebuildWarnings>
  <cfset VARIABLES.vickyMessage&=VARIABLES.rebuildWarnings & " documento(s) precisam de atenção. Confira o resultado abaixo."/>
</cfif>
<cfset VARIABLES.vickyMessageType=VARIABLES.rebuildWarnings ? "warning" : "success"/>

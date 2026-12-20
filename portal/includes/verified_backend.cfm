<cfprocessingdirective pageencoding="utf-8"/>
<!--- Included only after the normal authenticated administrator gate. --->
<cfif NOT isDefined("VARIABLES.requireAdminAllowed") OR NOT VARIABLES.requireAdminAllowed OR NOT isDefined("qPerfil") OR NOT qPerfil.recordcount OR NOT qPerfil.is_admin>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/require_real_platform_context.cfm"/>
<cfinclude template="../../includes/backend/business_internal_privileges.cfm"/>
<cfif NOT VARIABLES.businessInternalPrivilegesAllowed><cfheader statuscode="403"/><cfabort/></cfif>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset verifiedContributors=(URL.aba ?: "") EQ "colaboradores"/>
<cfset verifiedGrantSearch=(URL.aba ?: "") EQ "conceder"/>
<cflock scope="session" type="exclusive" timeout="5">
    <cfif NOT structKeyExists(SESSION,"verifiedAdminCsrfSeed")><cfset SESSION.verifiedAdminCsrfSeed=generateSecretKey("AES",256)/></cfif>
    <cfset verifiedCsrf=hmac(qPerfil.id & (verifiedContributors ? ":atleta-colaborador" : ":verified-origins"),SESSION.verifiedAdminCsrfSeed,"HmacSHA256")/>
    <cfif NOT verifiedContributors>
        <cfset revokeSigningKey=hmac(qPerfil.id & ":revoke-permanent",SESSION.verifiedAdminCsrfSeed,"HmacSHA256")/>
    </cfif>
</cflock>
<cfscript>
function verifiedProfileUrl(required struct profile) {
    return len(arguments.profile.tag) ? "https://roadrunners.run/atleta/" & urlEncodedFormat(arguments.profile.tag) & "/" : "https://roadrunners.run/atleta/?id=" & arguments.profile.profile_id;
}
</cfscript>
<cfif verifiedContributors>
    <cfset contributorService=new services.ContributorAdmin()/>
    <cfset contributorSearch=left(trim(URL.user_busca ?: ""),120)/>
    <cfset contributorHistoryOnly=(URL.historico ?: "") EQ "1"/>
    <cfset contributorPage=reFind("^[1-9][0-9]{0,5}$",URL.pagina ?: "") ? int(URL.pagina) : 1/>
    <cfset contributorUrl="/portal/verificados/?aba=colaboradores" & (contributorHistoryOnly ? "&historico=1" : "") & "&user_busca=" & urlEncodedFormat(contributorSearch) & "&pagina="/>
    <cfset contributorError=""/>
    <cfset contributorNotice=""/>
    <cfif CGI.request_method EQ "POST">
        <cfif NOT isSimpleValue(FORM.verified_csrf ?: "") OR compare(FORM.verified_csrf ?: "",verifiedCsrf) NEQ 0>
            <cfset contributorError="Sua sessão mudou. Atualize a página e tente novamente."/><cfheader statuscode="403"/>
        <cfelse>
            <cftry>
                <cfset contributorName=contributorService.submit(FORM,qPerfil.id)/>
                <cflock scope="session" type="exclusive" timeout="5">
                    <cfset SESSION.contributorNotice=contributorName & (FORM.contributor_action EQ "conceder" ? " recebeu gratuitamente o selo Atleta Colaborador." : " teve o selo Atleta Colaborador revogado.")/>
                </cflock>
                <cflocation addtoken="false" statuscode="303" url="#contributorUrl & contributorPage#"/>
                <cfcatch type="ContributorAdmin.Invalid">
                    <cfset contributorError=cfcatch.message/><cfheader statuscode="400"/>
                </cfcatch>
                <cfcatch type="ContributorAdmin.Forbidden">
                    <cfset contributorError=cfcatch.message/><cfheader statuscode="403"/>
                </cfcatch>
                <cfcatch type="ContributorAdmin.Conflict">
                    <cfset contributorError=cfcatch.message/><cfheader statuscode="409"/>
                </cfcatch>
                <cfcatch type="database">
                    <cflog type="error" file="application" text="Falha ao alterar o selo Atleta Colaborador do perfil #FORM.profile_id# (SQLSTATE #cfcatch.sqlState ?: 'n/a'#)."/>
                    <cfset contributorError="Não foi possível registrar a alteração. Confira o estado do selo e tente novamente."/><cfheader statuscode="500"/>
                </cfcatch>
            </cftry>
        </cfif>
    <cfelse>
        <cflock scope="session" type="exclusive" timeout="5">
            <cfset contributorNotice=SESSION.contributorNotice ?: ""/>
            <cfset structDelete(SESSION,"contributorNotice")/>
        </cflock>
    </cfif>
    <cfset contributorData=contributorService.overview(contributorSearch,contributorPage,contributorHistoryOnly)/>
<cfelseif verifiedGrantSearch>
    <cfif CGI.request_method EQ "POST"><cfheader statuscode="405"/><cfabort/></cfif>
    <cfset grantSearch=left(trim(URL.user_busca ?: ""),120)/>
    <cfset grantPage=reFind("^[1-9][0-9]{0,5}$",URL.pagina ?: "") ? int(URL.pagina) : 1/>
    <cfset grantSearchUrl="/portal/verificados/?aba=conceder&user_busca=" & urlEncodedFormat(grantSearch) & "&pagina="/>
    <cfset grantResults=new services.VerifiedAdmin().findAthletes(grantSearch,grantPage)/>
<cfelse>
<cfscript>
verifiedService=new services.VerifiedAdmin();
verifiedRevocations=new services.VerifiedRevocation();
verifiedRevoked=false;
verifiedGranted=false;
verifiedCategories=verifiedService.categories();
verifiedOrigins={direct_buyer="Pagantes do Atleta Verificado",manual="Concessão permanente",vip="Todo Santo Dia · VIP",upgrade="Todo Santo Dia · Upgrade VIP",annual="Atleta Verificado · pedido avulso",refunded="Com estorno no histórico",registered_vip="Todo Santo Dia · VIP/upgrade confirmado no cadastro"};
verifiedStates={active="Ativo",paid="Pagamento confirmado",refunded="Estornado",pending="Aguardando pagamento",creating="Checkout em criação",failed="Pagamento falhou",expired="Expirado",review="Em conferência"};
verifiedReviewReasons={failed_only="Somente tentativas VIP recusadas",basic_only="Pagamento confirmado somente da Básica",refunded_only="Pedido estornado; upgrade no cadastro requer revisão",no_order_found="Nenhum pedido Todo Santo Dia localizado pelos vínculos consultados"};
verifiedEvidence={vip_unconfirmed="TSD VIP/upgrade sem confirmação",historic_vip="VIP antigo · Desafio 365",basic="TSD Básica confirmada",none="Sem cadastro de desafio",bio="Com bio no perfil",social="Com Instagram público"};
verifiedFilters={evidence=lcase(trim(URL.filter_evidence ?: "")),status=lcase(trim(URL.filter_status ?: "active")),origin=lcase(trim(URL.filter_origin ?: "")),search=left(trim(URL.user_busca ?: ""),120),page=max(1,int(val(URL.pagina ?: 1))),logic=lcase(trim(URL.filter_logic ?: "any")),desafio=trim(URL.filter_desafio ?: ""),produto=trim(URL.filter_produto ?: ""),admin=(URL.filter_admin ?: "") == "true",dev=(URL.filter_dev ?: "") == "true",partner=(URL.filter_partner ?: "") == "true"};
if(verifiedFilters.origin=="direct_buyer" AND !len(trim(URL.filter_status ?: "")))verifiedFilters.status="all";
if(!listFind("active,inactive,all,unclassified,reconcile,divergent,revoked",verifiedFilters.status))verifiedFilters.status="active";
if(len(verifiedFilters.origin) AND !structKeyExists(verifiedOrigins,verifiedFilters.origin) AND !structKeyExists(verifiedCategories,verifiedFilters.origin))verifiedFilters.origin="";
if(len(verifiedFilters.evidence) AND !structKeyExists(verifiedEvidence,verifiedFilters.evidence))verifiedFilters.evidence="";
if(!listFind("any,all",verifiedFilters.logic))verifiedFilters.logic="any";
verifiedDetailId=reFind("^[1-9][0-9]{0,9}$",URL.page_id ?: "") AND val(URL.page_id)<=2147483647 ? int(URL.page_id) : 0;
verifiedError="";
verifiedSaved=false;
verifiedQuickCount=min(40,max(0,int(val(URL.classified ?: 0))));
verifiedQuickCategory=trim(FORM.category ?: "");
verifiedQuickNote=left(trim(FORM.note ?: ""),1800);
function verifiedUrl(struct changes={}) {
    var values={filter_evidence=verifiedFilters.evidence,filter_status=verifiedFilters.status,filter_origin=verifiedFilters.origin,user_busca=verifiedFilters.search,pagina=verifiedFilters.page,filter_logic=verifiedFilters.logic,filter_desafio=verifiedFilters.desafio,filter_produto=verifiedFilters.produto};
    for(var flag in ["admin","dev","partner"])if(verifiedFilters[flag])values["filter_" & flag]="true";
    structAppend(values,arguments.changes,true);
    var parts=[];
    for(var key in values)if(len(values[key] & ""))arrayAppend(parts,urlEncodedFormat(key)&"="&urlEncodedFormat(values[key] & ""));
    return "/portal/verificados/?" & arrayToList(parts,"&");
}
</cfscript>
<cfif CGI.request_method EQ "POST">
    <cfif NOT listFind("classify,quick,revoke_permanent,grant_permanent",FORM.verified_action ?: "")>
        <cfset verifiedError="Ação indisponível. Atualize a lista e abra as origens do selo."/>
        <cfheader statuscode="409"/>
    <cfelseif compare(FORM.verified_csrf ?: "",verifiedCsrf) NEQ 0>
        <cfset verifiedError="Sua sessão mudou. Reabra o perfil e tente novamente."/><cfheader statuscode="403"/>
    <cfelseif listFind("revoke_permanent,grant_permanent",FORM.verified_action)>
        <cfset verifiedGranting=FORM.verified_action EQ "grant_permanent"/>
        <cfif verifiedDetailId LTE 0 OR NOT reFind("^[1-9][0-9]{0,9}$",FORM.profile_id ?: "") OR verifiedDetailId NEQ val(FORM.profile_id)
            OR (NOT verifiedGranting AND (compare(FORM.confirm_revoke ?: "","1") NEQ 0 OR NOT reFind("^[A-F0-9]{64}$",FORM.revoke_token ?: "")))>
            <cfset verifiedError="Abra as origens do perfil e confirme a alteração do selo."/><cfheader statuscode="400"/>
        <cfelse>
            <cftry>
                <cfif verifiedGranting>
                    <cfset verifiedRevocations.grant(FORM,verifiedDetailId,qPerfil.id,revokeSigningKey)/>
                <cfelse>
                    <cfset verifiedRevocations.revoke(verifiedDetailId,qPerfil.id,trim(FORM.reason ?: ""),FORM.revoke_token,revokeSigningKey)/>
                </cfif>
                <cflock scope="session" type="exclusive" timeout="5">
                    <cfset SESSION.verifiedBadgeNotice={profileId=verifiedDetailId,granted=verifiedGranting}/>
                </cflock>
                <cflocation addtoken="false" statuscode="303" url="#verifiedUrl({page_id=verifiedDetailId})###detalhes"/>
                <cfcatch type="VerifiedRevocation.Invalid">
                    <cfset verifiedError=cfcatch.message/><cfheader statuscode="400"/>
                </cfcatch>
                <cfcatch type="VerifiedRevocation.Forbidden">
                    <cfset verifiedError=cfcatch.message/><cfheader statuscode="403"/>
                </cfcatch>
                <cfcatch type="VerifiedRevocation.Conflict">
                    <cfset verifiedError=cfcatch.message/><cfheader statuscode="409"/>
                </cfcatch>
                <cfcatch type="any">
                    <cflog type="error" file="application" text="Falha em #FORM.verified_action# do perfil #verifiedDetailId# (#cfcatch.type#)."/>
                    <cfset verifiedError="Não foi possível alterar o selo. Reabra o perfil e confira as origens."/><cfheader statuscode="500"/>
                </cfcatch>
            </cftry>
        </cfif>
    <cfelseif NOT verifiedService.classificationReady()>
        <cfset verifiedError="O cadastro de motivos ainda aguarda a preparação do banco."/><cfheader statuscode="409"/>
    <cfelseif (FORM.verified_action ?: "") EQ "quick">
        <cftry>
            <cfset verifiedQuickCount=verifiedService.classifyQuick(selection=(FORM.selection ?: ""),category=trim(FORM.category ?: ""),note=trim(FORM.note ?: ""),actorId=qPerfil.id)/>
            <cflocation addtoken="false" url="#verifiedUrl({classified=verifiedQuickCount,page_id=''})###lista-motivos"/>
            <cfcatch type="VerifiedAdmin.Validation">
                <cfset verifiedError=cfcatch.message/><cfset verifiedQuickCount=0/><cfheader statuscode="400"/>
            </cfcatch>
            <cfcatch>
                <cfset verifiedError="Nenhuma classificação deste envio foi salva. Um dos perfis mudou ou não possui concessão permanente. Confira a lista atualizada e selecione novamente."/>
                <cfset verifiedQuickCount=0/><cfheader statuscode="409"/>
            </cfcatch>
        </cftry>
    <cfelseif NOT reFind("^[1-9][0-9]{0,8}$",FORM.profile_id ?: "") OR NOT reFind("^[0-9]{1,18}$",FORM.revision ?: "")>
        <cfset verifiedError="Perfil ou versão inválidos. Reabra o perfil."/><cfheader statuscode="400"/>
    <cfelse>
        <cfset verifiedDetailId=int(FORM.profile_id)/>
        <cftry>
            <cfset verifiedService.classify(verifiedDetailId,trim(FORM.category ?: ""),trim(FORM.reason ?: ""),qPerfil.id,val(FORM.revision))/>
            <cflocation addtoken="false" url="#verifiedUrl({page_id=verifiedDetailId,saved=1})#"/>
            <cfcatch>
                <cfset verifiedError="Não foi possível salvar. Confira o motivo e reabra o perfil se ele foi alterado em outra sessão."/>
                <cfheader statuscode="409"/>
            </cfcatch>
        </cftry>
    </cfif>
</cfif>
<cfset verifiedData=verifiedService.overview(verifiedFilters)/>
<cfset verifiedFilters.page=verifiedData.page/>
<cfset verifiedDetail=verifiedDetailId GT 0 ? verifiedService.detail(verifiedDetailId) : {}/>
<cfif structKeyExists(verifiedDetail,"profile")>
    <cfset verifiedDetail.revocation=verifiedRevocations.detail(verifiedDetailId,revokeSigningKey)/>
    <cfif CGI.request_method EQ "GET">
        <cflock scope="session" type="exclusive" timeout="5">
            <cfif structKeyExists(SESSION,"verifiedBadgeNotice") AND SESSION.verifiedBadgeNotice.profileId EQ verifiedDetailId>
                <cfset verifiedGranted=SESSION.verifiedBadgeNotice.granted/>
                <cfset verifiedRevoked=NOT verifiedGranted/>
                <cfset structDelete(SESSION,"verifiedBadgeNotice")/>
            </cfif>
        </cflock>
    </cfif>
</cfif>
<cfset verifiedSaved=(URL.saved ?: "") EQ "1" AND structKeyExists(verifiedDetail,"profile")/>
<cfquery name="qVerifiedChallengeProducts">
    SELECT des.desafio,des.produto,coalesce(nullif(min(dp.nome_produto),''),des.produto) AS nome_produto
    FROM desafios des LEFT JOIN desafios_produtos dp ON dp.codigo_produto=des.produto
    WHERE trim(coalesce(des.produto,''))<>'' GROUP BY des.desafio,des.produto ORDER BY des.desafio,nome_produto
</cfquery>
</cfif>

<cfprocessingdirective pageencoding="utf-8"/>
<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="403"/><cfabort/></cfif>
<cfscript>
function eventNoticeSave(required struct fresh,required struct state) {
    return arguments.state.startNoticeService.save(fresh,arguments.state.startNoticeAccess,FORM);
}
startNoticePost=structKeyExists(FORM,"action") && isSimpleValue(FORM.action) && FORM.action=="salvar_comunicado_largada";
startNoticeAccess={};
startNoticeError="";
startNoticeEditor={};
startNoticeSuccess=0;
if (structKeyExists(URL,"id_evento") && isSimpleValue(URL.id_evento) && reFind("^[1-9][0-9]{0,9}$",URL.id_evento) && val(URL.id_evento)<=2147483647
    && isDefined("REQUEST.businessIdentity.id") && isDefined("qPerfil") && qPerfil.recordCount
    && compare(qPerfil.id[1],REQUEST.businessIdentity.id)==0
    && isDefined("VARIABLES.businessAccountSimulationActive") && !VARIABLES.businessAccountSimulationActive
    && isDefined("VARIABLES.businessActiveAccountId") && reFind("^[1-9][0-9]*$",VARIABLES.businessActiveAccountId)
    && isDefined("qEventosContaOperacao") && listFind(valueList(qEventosContaOperacao.id_evento),URL.id_evento)
    && (VARIABLES.eventDelegated || listFindNoCase("OWNER,ADMIN,OPERADOR",VARIABLES.businessCurrentAccountRole))) {
    startNoticeAccess={accountId=VARIABLES.businessActiveAccountId,eventId=URL.id_evento,
        actorId=REQUEST.businessIdentity.id,delegated=VARIABLES.eventDelegated};
}
if (startNoticePost && structIsEmpty(startNoticeAccess))
    throw(type="BusinessDelegation.Forbidden",message="Selecione a conta responsável pela edição.");
if (!structIsEmpty(startNoticeAccess)) {
    startNoticeService=new services.EventStartNotice();
    if (startNoticePost) {
        URL.sessao="percursos";
        if (CGI.request_method!="POST" || structKeyExists(URL,"action")
            || structKeyExists(FORM,"conversion_action") || structKeyExists(FORM,"evento_solicitacao_action")
            || (structKeyExists(REQUEST,"businessAccessContext") && !structKeyExists(FORM,"business_access_token")))
            throw(type="BusinessDelegation.Forbidden",message="Use o formulário do percurso.");
        for (startNoticeField in ["id_evento","id_evento_percurso","notice_csrf","notice_stamp","notice_operation"]) {
            if (!structKeyExists(FORM,startNoticeField) || !isSimpleValue(FORM[startNoticeField]))
                throw(type="BusinessDelegation.Validation",message="Reabra o percurso.");
        }
        if (compare(URL.id_evento,FORM.id_evento) || !reFind("^[1-9][0-9]{0,9}$",FORM.id_evento_percurso)
            || val(FORM.id_evento_percurso)>2147483647 || !reFindNoCase("^[a-f0-9]{64}$",FORM.notice_stamp)
            || !csrfVerifyToken(FORM.notice_csrf,startNoticeService.csrfKey(startNoticeAccess,FORM.id_evento_percurso,FORM.notice_stamp)))
            throw(type="BusinessDelegation.Forbidden",message="Acesso ao percurso expirado.");
    }
    startNoticeReady=false;
    try {
        startNoticeReady=startNoticeService.ready();
        if (!startNoticeReady) throw(type="EventStartNotice.Unavailable");
        if (startNoticePost) {
            startNoticeSuccess=eventDelegationMutation(FORM,"events.manage",{type="EVENT",id=FORM.id_evento},eventNoticeSave,VARIABLES);
        }
    } catch (EventStartNotice.Validation invalidNotice) {
        cfheader(statuscode=400);
        startNoticeError=invalidNotice.message;
    } catch (EventStartNotice.Conflict changedNotice) {
        cfheader(statuscode=409);
        startNoticeError=changedNotice.message;
    } catch (database noticeDatabase) {
        if (startNoticePost) cfheader(statuscode=503);
        startNoticeError="Não foi possível acessar os comunicados. Reabra a seção para conferir a versão atual.";
    } catch (EventStartNotice.Unavailable missingSchema) {
        if (startNoticePost) cfheader(statuscode=503);
        startNoticeError="Cadastro de comunicados indisponível até a atualização do painel.";
    }
    try {
        if (startNoticeReady) startNoticeEditor=startNoticeService.editor(startNoticeAccess);
    } catch (database noticeReadFailed) {
        startNoticeError="Não foi possível carregar os comunicados. Reabra a seção.";
    }
}
</cfscript>

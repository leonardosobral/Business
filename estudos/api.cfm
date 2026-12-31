<cfinclude template="_context.cfm"/>
<cfcontent type="application/json; charset=utf-8" reset="true"/>
<cfscript>
try {
    if(CGI.request_method!='POST') {cfheader(statuscode=405);writeOutput('{"ok":false,"message":"Use POST."}');abort;}
    if(!studyActor) {cfheader(statuscode=401);writeOutput('{"ok":false,"message":"Entre com sua conta para continuar."}');abort;}
    if(!structKeyExists(FORM,'csrf') || !isSimpleValue(FORM.csrf) || compare(FORM.csrf,SESSION.businessStudyCsrf)!=0) {cfheader(statuscode=403);writeOutput('{"ok":false,"message":"Recarregue a página para continuar."}');abort;}
    param name='FORM.action' default='dashboard';
    switch(FORM.action) {
        case 'myLicenses':
        case 'assignSeat':
        case 'revokeSeat': result=new estudos.includes.StudyLicensing().personal(studyActor,FORM); break;
        case 'dashboard': result=studyService.dashboard(studyActor); break;
        case 'annualInquiry':
            param name='FORM.message' default='';
            param name='FORM.requestId' default='0';
            param name='FORM.expectedVersion' default='0';
            result=studyService.annualInquiry(studyActor,FORM.message,FORM.requestId,FORM.expectedVersion); break;
        case 'reviewAnnualInquiry':
            param name='FORM.status' default='';
            param name='FORM.note' default='';
            param name='FORM.requestId' default='';
            param name='FORM.expectedVersion' default='';
            result=studyService.reviewAnnualInquiry(studyActor,FORM.requestId,FORM.expectedVersion,FORM.status,FORM.note); break;
        // Stale forms must not distribute the archived edition. Company vouchers
        // for the annual preview require the verified first-access workflow.
        case 'redeem':
            throw(type='StudyAccess.Conflict',message='O resgate da edição anterior foi encerrado. Para convites da ABRACEO, use o primeiro acesso da empresa.');
        case 'adminCreateVoucher':
            throw(type='StudyAccess.Conflict',message='Para emitir um convite da ABRACEO, selecione a empresa na gestão do primeiro acesso.');
        case 'requestAccess':
            throw(type='StudyAccess.Conflict',message='Os pedidos para a edição anterior foram encerrados. Você pode registrar interesse no estudo anual.');
        case 'interest': result=studyService.interest(studyActor,FORM.kind,FORM.enabled=='true'); break;
        case 'adminOverview': result=studyService.adminOverview(studyActor); break;
        case 'adminCampaign': result=studyService.adminCampaign(studyActor,FORM.campaignId,FORM.status,FORM.expectedVersion,FORM.note); break;
        case 'adminDeclineRequest': result=studyService.adminDeclineRequest(studyActor,FORM.requestId,FORM.note); break;
        case 'adminRevokeVoucher': result=studyService.adminRevokeVoucher(studyActor,FORM.voucherId,FORM.note); break;
        case 'adminRevokeAccess': result=studyService.adminRevokeAccess(studyActor,FORM.accessId,FORM.note); break;
        default: throw(type='StudyAccess.Validation',message='Ação inválida.');
    }
    writeOutput(serializeJSON({'ok':true,'data':result}));
} catch(any err) {
    status=500;message='Não foi possível concluir. Tente novamente.';
    kind=listLast(err.type,'.');
    if(kind=='Validation') status=400;
    else if(kind=='Conflict') status=409;
    else if(kind=='Access' || kind=='Forbidden') status=403;
    else if(kind=='Missing') status=404;
    if(status!=500) message=err.message;
    cfheader(statuscode=status);
    writeOutput(serializeJSON({'ok':false,'message':message}));
}
</cfscript>

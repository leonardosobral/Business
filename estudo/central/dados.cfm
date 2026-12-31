<cfinclude template="acesso.cfm"/>
<cfcontent type="application/json; charset=utf-8" reset="true"/>
<cfscript>
if (CGI.request_method!="POST") {cfheader(statuscode=405);cfheader(name="Allow",value="POST");abort;}
if(structCount(url) || !structKeyExists(session,"studyCentralToken") || !structKeyExists(form,"csrf") ||
   !isSimpleValue(form.csrf) || compare(session.studyCentralToken,form.csrf)!=0) {cfheader(statuscode=403);abort;}
try {
    for(scKey in ["operation","product","edition","packageId"]) if(!structKeyExists(form,scKey) || !isSimpleValue(form[scKey]) || len(form[scKey])>30)
        throw(type="Study.Validation",message="Confira o estudo e a edição selecionados.");
    scService=new estudo.includes.StudyControl();
    if(form.operation=="panel") scPacket=scService.panel(studyOwner,form.product,form.edition,form.packageId);
    else if(form.operation=="save") scPacket=scService.save(studyOwner,form);
    else if(form.product=="anual-2026") {
        scAccess=new estudos.includes.StudyAccess().init();
        switch(form.operation) {
            case "launchDetails":
            case "launchValidate":
                scFields=["step","release","expectedVersion"];
                if(form.operation=="launchDetails") arrayAppend(scFields,["responsible","notes","due"],true);
                else arrayAppend(scFields,"completed");
                for(scKey in scFields) if(!structKeyExists(form,scKey) || !isSimpleValue(form[scKey]))
                    throw(type="Study.Validation",message="Dados da etapa incompletos.");
                if(form.operation=="launchDetails") scPacket=scAccess.adminUpdateLaunchStepDetails(studyOwner,form.step,form.responsible,form.notes,form.expectedVersion,form.release,form.due);
                else {
                    if(!listFind("true,false",form.completed)) throw(type="Study.Validation",message="Validação inválida.");
                    scPacket=scAccess.adminValidateLaunchStep(studyOwner,form.step,form.completed=="true",form.expectedVersion,form.release);
                }
                break;
            case "inquiries": scPacket=scAccess.centralInquiries(studyOwner,form.kind,form.term,form.page,form.bucket); break;
            case "reviewInquiry": scPacket=scAccess.reviewAnnualInquiry(studyOwner,form.requestId,form.expectedVersion,form.status,form.note); break;
            case "licenses":
            case "grantLicense":
            case "revokeLicense":
                scPacket=new estudos.includes.StudyLicensing().admin(studyOwner,form);
                break;
            case "indicators": scPacket=new estudo.includes.StudyIndicators().summary(); break;
            default: throw(type="Study.Validation",message="Operação indisponível.");
        }
    } else throw(type="Study.Validation",message="Operação indisponível.");
    writeOutput(serializeJSON({"ok":true,"data":scPacket}));
} catch(any failure) {
    scKind=listLast(failure.type,".");
    scCode=listFindNoCase("Access,Forbidden",scKind)?403:scKind=="Missing"?404:(scKind=="Validation"?400:(scKind=="Conflict"?409:500));
    cfheader(statuscode=scCode);
    if(scCode==500) writeLog(file="estudo",type="error",text="Central de estudos. " & left(failure.message,180));
    scError={"ok":false,"message":scCode==500?"Não foi possível consultar a central. Tente novamente.":failure.message};
    if(scCode==409 && listFind("launchDetails,launchValidate",form.operation)) scError["data"]=scAccess.adminLaunchChecklist(studyOwner);
    writeOutput(serializeJSON(scError));
}
</cfscript>

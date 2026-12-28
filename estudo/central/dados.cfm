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
    else throw(type="Study.Validation",message="Operação indisponível.");
    writeOutput(serializeJSON({"ok":true,"data":scPacket}));
} catch(any failure) {
    scKind=listLast(failure.type,".");
    scCode=scKind=="Access"?403:(scKind=="Validation"?400:(scKind=="Conflict"?409:500));
    cfheader(statuscode=scCode);
    if(scCode==500) writeLog(file="estudo",type="error",text="Central de estudos. " & left(failure.message,180));
    writeOutput(serializeJSON({"ok":false,"message":scCode==500?"Não foi possível consultar a central. Tente novamente.":failure.message}));
}
</cfscript>

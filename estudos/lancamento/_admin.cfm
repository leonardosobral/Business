<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="../_context.cfm"/>
<cfscript>
// The page and every document share the same personal administrator check.
centralFile=listLast(getBaseTemplatePath(),'/');
if(centralFile=='_admin.cfm') {cfheader(statuscode=404);abort;}
centralAllowed=centralFile=='arquivo.cfm'?'doc':(centralFile=='maratonas.cfm'?'ano':'');
centralValid=CGI.request_method=='GET' && (!structKeyExists(CGI,'path_info') || !len(CGI.path_info));
for(centralKey in URL) if(!listFindNoCase(centralAllowed,centralKey) || !isSimpleValue(URL[centralKey])) centralValid=false;
if(centralValid && centralFile=='maratonas.cfm' && structKeyExists(URL,'ano')) centralValid=reFind('^(2025|2026)$',toString(URL.ano))==1;
if(!centralValid) {cfheader(statuscode=403);writeOutput('Requisição não permitida.');abort;}
if(!studyActor) {
    cfheader(statuscode=401);
    writeOutput('<!doctype html><html lang="pt-BR"><meta charset="utf-8"><title>Cronograma de lançamento</title><p>Material de lançamento exclusivo da equipe. <a href="/estudos/?interesse=anual##gestao">Entre no Business com sua conta de administrador</a> e abra Gestão de convites → Cronograma de lançamento.</p></html>');
    abort;
}
try {centralIdentity=studyService.dashboard(studyActor).user;}
catch(any denied) {cfheader(statuscode=403);writeOutput('Entre novamente com sua conta de administrador.');abort;}
if(!centralIdentity.is_admin) {cfheader(statuscode=403);writeOutput('<!doctype html><html lang="pt-BR"><meta charset="utf-8"><title>Cronograma de lançamento</title><p>Materiais internos disponíveis para administradores. <a href="/estudos/?interesse=anual##biblioteca">Voltar à biblioteca</a>.</p></html>');abort;}
</cfscript>

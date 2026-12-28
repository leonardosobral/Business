<cfinclude template="../../estudos/_context.cfm"/>
<cfscript>
if(listLast(getBaseTemplatePath(),'/')=='_guard.cfm'){cfheader(statuscode=404);abort;}
if(CGI.request_method!='GET'){cfheader(statuscode=405);abort;}
// Somente a página aceita parâmetros de navegação. Dados e catálogo mantêm
// a mesma autenticação e recebem apenas identificadores de edições do anual.
isAnnualPage=listLast(getBaseTemplatePath(),'/')=='index.cfm';
for(key in URL) {
    if (!isSimpleValue(URL[key])) {cfheader(statuscode=400);abort;}
    if (key=='ano' && !compare(URL[key],'2026')) continue;
    if (listFindNoCase('index.cfm,dados.cfm',listLast(getBaseTemplatePath(),'/'))) {
        if (key=='edicao' && reFind('^[1-9][0-9]{0,14}$',URL[key])) continue;
        if (key=='pacote' && structKeyExists(URL,'edicao') && reFind('^[1-9][0-9]?$',URL[key])) continue;
    }
    if (isAnnualPage) {
        if (key=='revisao' && !compare(URL[key],'1') && reFindNoCase('/estudo/anual/index\.cfm$',getBaseTemplatePath())) continue;
        if (key=='local' && reFind('^([A-Z]{2}|Sudeste|Sul|Centro-Oeste|Norte|Nordeste)$',URL[key])) continue;
        if (key=='rota' && reFind('^(organizador|marca|patrocinador|prefeitura|assessoria|imprensa)$',URL[key])) continue;
        if (key=='confronto' && reFind('^(uf|cidade|porte|km)\.[A-Z0-9]{1,9}\.[A-Z0-9]{1,9}$',URL[key])) continue;
        if (key=='selecao' && reFind('^[a-zA-Z0-9_.~-]{1,1400}$',URL[key])) continue;
    }
    cfheader(statuscode=400);abort;
}
// Evitar que a normalização da capa descarte uma referência com edição e sem ano.
if (isAnnualPage && !structKeyExists(URL,'ano') && (structKeyExists(URL,'edicao') || structKeyExists(URL,'revisao'))) URL.ano='2026';
if(!studyActor){cfheader(statuscode=401);writeOutput('Entre com sua conta de administrador no Business.');abort;}
try{annualIdentity=studyService.dashboard(studyActor).user;}catch(any e){cfheader(statuscode=403);abort;}
if(!annualIdentity.is_admin){cfheader(statuscode=403);writeOutput('Rascunho anual disponível somente para administradores.');abort;}
</cfscript>

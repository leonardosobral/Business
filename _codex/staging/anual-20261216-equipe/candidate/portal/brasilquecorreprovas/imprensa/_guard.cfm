<cfinclude template="_context.cfm"/>
<cfscript>
if(!structKeyExists(VARIABLES,'pressJson'))pressJson=false;
if(CGI.REQUEST_METHOD!='GET'){cfheader(statuscode=405);abort;}
// Old press bookmarks return to the archive. Data consumers must discard the retired scope.
if(structKeyExists(VARIABLES,'pressScope') && listFind('principal-2026-q3,maratonas-2026-q3',pressScope)){
 if(pressJson){cfheader(statuscode=410);cfcontent(type='application/json; charset=utf-8',reset=true);writeOutput('{"error":"Esta edição foi retirada de circulação."}');abort;}
 cflocation(url='/brasilquecorreprovas/imprensa/',addtoken=false,statuscode=302);abort;
}
pressReadAllowed=false;
try{pressReadAllowed=structKeyExists(VARIABLES,'pressScope')&&pressService.canRead(pressScope);}catch(any denied){pressReadAllowed=false;}
if(!pressReadAllowed){
 if(pressJson){cfheader(statuscode=403);cfcontent(type='application/json; charset=utf-8',reset=true);writeOutput('{"error":"Acesse a área de imprensa com a conta do seu convite."}');abort;}
 cflocation(url='/brasilquecorreprovas/imprensa/',addtoken=false,statuscode=302);abort;
}
</cfscript>

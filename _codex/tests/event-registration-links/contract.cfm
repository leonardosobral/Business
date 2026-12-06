<cfscript>
function checkLinks(required boolean condition,required string label) {
    if (!condition) throw(message=label);
}
checkLinks(fileExists(expandPath('/services/EventRegistrationLinks.cfc')),'Serviço de links adicionais ausente');
links=new services.EventRegistrationLinks();
ticketUrl='https://www.ticketsports.com.br/e/corrida-12345';
movUrl='https://www.movnow.com.br/eventos/402-corrida';
stored=links.parseAdditional(movUrl & chr(13) & chr(10) & movUrl & chr(10) & ticketUrl,ticketUrl);
checkLinks(arrayLen(stored)==1 && stored[1]==movUrl,'Deduplicar links adicionais e o principal');
both=links.detect(ticketUrl,serializeJSON(stored));
checkLinks(both.ticketSports && both.movNow && both.ticketSportsEventId=='12345','Identificar as duas plataformas');
ticket=links.detect('',serializeJSON([ticketUrl]));
checkLinks(ticket.ticketSports && !ticket.movNow && ticket.ticketSportsEventId=='12345','Ticket Sports em link adicional');
mov=links.detect('WWW.MOVNOW.COM.BR/eventos/402','[]');
checkLinks(!mov.ticketSports && mov.movNow,'Link legado e subdomínio MovNow');
unknown=links.detect('https://example.org/?return=movnow.com.br',serializeJSON([
    'https://ticketsports.com.br.example.org/e/corrida-12345',
    'https://falsomovnow.com.br/',
    'https://movnow.com.br@example.org/',
    'https://movnow.com.br/URL com espaços'
]));
checkLinks(!unknown.ticketSports && !unknown.movNow,'Somente domínio real');
invalidRejected=false;
try {links.parseAdditional('javascript:alert(1)','');}
catch (BusinessDelegation.Validation invalid) {invalidRejected=true;}
checkLinks(invalidRejected,'Rejeitar esquema não web');
checkLinks(arrayLen(links.parseAdditional('',''))==0,'Limpar links adicionais com campo vazio');
checkLinks(arrayLen(links.readAdditional('malformado'))==0,'Ignorar armazenamento ilegível');
writeOutput('EVENT_REGISTRATION_LINKS_PASSED');
</cfscript>

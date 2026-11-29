<cfscript>
checks=0;function check(required boolean ok,required string label){if(!ok)throw(type='Teams.Test',message=label);checks++;}
transport=new services.teams.EmailTransport();
check(isBoolean(transport.configured()),'Configuração consultável sem revelar credenciais');
check(transport.enviarEmail('Fixture','<p>Fixture</p>','one@example.org,two@example.org','Injected')=='ERRO','Múltiplos destinatários rejeitados antes da consulta à Brevo');
check(transport.enviarEmail('Fixture','<p>Fixture</p>','not-an-address','Name')=='ERRO','Destino inválido rejeitado antes da consulta à Brevo');
writeOutput('TEAMS_TRANSPORT_PASSED ' & checks & '; invalid envelopes only; no HTTP');
</cfscript>

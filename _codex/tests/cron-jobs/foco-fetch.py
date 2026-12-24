"""Emit offline CFML checks for the Foco public-source transport."""
from pathlib import Path

path = Path(__file__).resolve().parents[3] / "api/foco/jobs/official-fetch.cfm"
source = path.read_text() if path.exists() else ""
assert "function focoOfficialFetch(" in source, "Missing bounded public HTTPS fetcher"
for guard in ("setDnsResolver(", "disableRedirectHandling()", "disableCookieManagement()",
              "disableContentCompression()", "disableAutomaticRetries()", "setAuthenticationEnabled(false)",
              "setSocketTimeout(", "setConnectTimeout(", "getStatusCode() NEQ 200", "getContentLength()"):
    assert guard in source, f"Missing transport guard {guard}"

print(source[source.index("<cfscript>"):], r"""
<cfscript>
function checkTransport(required boolean ok, required string description){
    if (!arguments.ok) throw(message=arguments.description);
    variables.transportChecks++;
}
transportChecks=0;
for (address in [
    "https://www.sympla.com.br/evento/nome/1234",
    "https://cdn.focoradical.com.br/newfoco/logos/organizador-1.png",
    "https://www.focoradical.com.br/next-api/search-results/list-by-gallery?competition_id=789&gallery=all&max_per_photographer=50",
    "https://www.focoradical.com.br/next-api/search-results/list-by-gallery?competition_id=789&gallery=all&photographer_initials=ABCD&limit=500&offset=500",
    "https://fotop.com.br/fotos/webservices/eventos/nome-eventos?h=1&n=riomar%20fortaleza%20ii",
    "https://www.ticketsports.com.br/e/6%C2%AA+CORRIDA+DO+SOL-12345",
    "https://www.ticketsports.com.br/e/super-corrida-de-natal-2024-70043",
    "https://www.focoradical.com.br/evento/20250727-1a-corrida",
    "https://www.trichip.com.br/session/20261221_trichip_events.json",
    "https://www.lmdeventosesportivos.com.br/session/20261221_lmdeventosesportivos_events.json",
    "https://sportic.com.br/evento/3655/corrida_do_laion",
    "https://fotop.com.br/events/nome/e/122422?evento=122422&pag=1"
]) checkTransport(focoOfficialURL(address)==address, "Public event URL: " & address);
for (address in [
    "", "https://127.0.0.1/nome", "https://[::1]/nome", "http://www.sympla.com.br/evento/nome",
    "https://cdn.focoradical.com.br/newfoco/logos/../outra.png",
    "https://cdn.focoradical.com.br/newfoco/logos/organizador-1.png?token=123",
    "https://www.focoradical.com.br/next-api/search-results/list-by-gallery?competition_id=789&gallery=all&max_per_photographer=50&bib=3",
    "https://www.focoradical.com.br/next-api/search-results/list-by-gallery?competition_id=789&gallery=all&photographer_initials=ABCD&limit=5000&offset=500",
    "https://fotop.com.br/fotos/webservices/eventos/nome-eventos?h=1&n=teste%20abc&cpf=1",
    "https://fotop.com.br/fotos/webservices/eventos/nome-eventos?h=1&n=teste%20abc%26cpf",
    "https://fotop.com.br/fotos/webservices/eventos/nome-eventos?h=1&n=teste",
    "https://www.sympla.com.br:81/nome", "https://www.sympla.com.br./nome",
    "https://www.sympla.com.br.attacker.invalid/nome", "https://sub.sympla.com.br/nome",
    "https://user@www.sympla.com.br/nome", "https://www.sympla.com.br@localhost/nome",
    "https://www.sympla.com.br/../nome", "https://www.sympla.com.br/%2e%2e/nome",
    "https://www.sympla.com.br/evento/a?token=secret", "https://www.sympla.com.br/evento/a?evento=123&token=x",
    "https://www.sympla.com.br/evento/a?url=https://invalid", "https://www.sympla.com.br/evento/a##frag",
    "https://www.ticketsports.com.br/e/6%2f%2e%2e+FALSO-12345",
    "https://www.sympla.com.br/evento/a%0d", "https://www.sympla.com.br/" & repeatString("a",2050)
]){
    checkTransport(!len(focoOfficialURL(address)), "Unexpected URL approval: " & address);
    checkTransport(!len(focoOfficialFetch(address)), "Unsafe URL reached transport");
}
lookup="https://www.focoradical.com.br/busca-numero?type=1&competition_id=123";
cancelled="https://www.focoradical.com.br/evento/20231210-corrida-cancelada-123/resultado-de-busca?pesquisa_por=numero";
checkTransport(focoOfficialURL(lookup)==lookup, "Foco number lookup");
checkTransport(focoOfficialCancel(lookup,cancelled)=="cancelada:123", "Explicit cancellation by Foco");
checkTransport(!len(focoOfficialCancel(lookup,replace(cancelled,"-123","-1234"))), "ID suffix");
checkTransport(!len(focoOfficialCancel(lookup,replace(cancelled,"www.","other."))), "Foreign redirect");
checkTransport(!len(focoOfficialCancel(lookup,replace(cancelled,"-cancelada",""))), "Ordinary redirect");
checkTransport(!len(focoOfficialCancel("https://www.sympla.com.br/evento/123",cancelled)), "Foreign lookup");
inet=createObject("java","java.net.InetAddress");
for (ip in ["127.0.0.1","0.0.0.0","10.1.2.3","100.64.0.1","172.16.0.1","169.254.169.254","192.168.1.1",
    "203.0.113.10","224.0.0.1","::1","fc00::1","fe80::1","2001:db8::1","::ffff:127.0.0.1"])
    checkTransport(!focoOfficialPublicAddress(inet.getByName(ip)), "Non-public address: " & ip);
for (ip in ["1.1.1.1","2606:4700:4700::1111"])
    checkTransport(focoOfficialPublicAddress(inet.getByName(ip)), "Public address: " & ip);
for (mime in ["text/html; charset=utf-8","application/json","application/ld+json","application/xhtml+xml"])
    checkTransport(focoOfficialContentType(mime), "Public document: " & mime);
for (mime in ["text/htmljunk","text/plain","image/png","application/zip","application/octet-stream",""])
    checkTransport(!focoOfficialContentType(mime), "Rejected document: " & mime);
// Exercise the streaming reader without DNS, credentials or a live site.
sample="https://www.races.com.br/123";
proto=createObject("java","org.apache.http.ProtocolVersion").init("HTTP",javaCast("int",1),javaCast("int",1));
reply=createObject("java","org.apache.http.message.BasicHttpResponse").init(proto,javaCast("int",200),"OK");
chunk=createObject("java","org.apache.http.entity.BasicHttpEntity").init();
article=repeatString("São Paulo",1025);
chunk.setContentType("text/html; charset=utf-8");
chunk.setContent(createObject("java","java.io.ByteArrayInputStream").init(charsetDecode(article,"utf-8")));
reply.setEntity(chunk);
checkTransport(focoOfficialRead(reply,sample,getTickCount())==article,"UTF-8 across buffers");
chunk.setContent(createObject("java","java.io.ByteArrayInputStream").init(charsetDecode(repeatString("a",524289),"utf-8")));
checkTransport(!len(focoOfficialRead(reply,sample,getTickCount())),"Unknown content length over limit");
for(largePage in ["https://atleticogoianiense.com.br/noticias/evento.html","https://www.portaldascorridas.com.br/event-details/corrida"]){
    chunk.setContent(createObject("java","java.io.ByteArrayInputStream").init(charsetDecode(repeatString("x",524289),"utf-8")));
    checkTransport(len(focoOfficialRead(reply,largePage,getTickCount()))==524289,"Large event pages only");
    chunk.setContent(createObject("java","java.io.ByteArrayInputStream").init(charsetDecode(repeatString("x",1572865),"utf-8")));
    checkTransport(!len(focoOfficialRead(reply,largePage,getTickCount())),"New ceiling is enforced");
}
chunk.setContent(createObject("java","java.io.ByteArrayInputStream").init(charsetDecode("small","utf-8")));
chunk.setContentLength(javaCast("long",24));
checkTransport(!len(focoOfficialRead(reply,sample,getTickCount())),"Truncated reference");
reply.setStatusCode(javaCast("int",302));
reply.setHeader("Location",cancelled);
checkTransport(!len(focoOfficialRead(reply,sample,getTickCount())),"Never accept event redirects");
checkTransport(focoOfficialRead(reply,lookup,getTickCount())=="cancelada:123","Recognized cancelled redirect");
reply.setHeader("Location","https://www.focoradical.com.br/evento/20260817-corrida-do-sol/resultado-de-busca?pesquisa_por=numero");
checkTransport(focoOfficialRead(reply,lookup,getTickCount())=="evento:20260817-corrida-do-sol","Recognize path, not a cancellation");
reply.setHeader("Location","https://other.invalid/evento/20260817-corrida-do-sol/resultado-de-busca?pesquisa_por=numero");
checkTransport(!len(focoOfficialRead(reply,lookup,getTickCount())),"Extract only from Foco");
reply.setStatusCode(javaCast("int",404));
checkTransport(!len(focoOfficialRead(reply,lookup,getTickCount())),"404 is not a cancellation");
writeOutput(serializeJSON({transportChecks=transportChecks}));
</cfscript>""")

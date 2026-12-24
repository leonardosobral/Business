<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"><cfabort></cfif>
<cfscript>
// Public race data only. No private credentials, application cookies or generic URL forwarding.
function focoOfficialURL(required string address) {
    var hosts = "ticketsports.com.br,sympla.com.br,minhasinscricoes.com.br,races.com.br,tfsports.com.br,chiprun.com.br,"
        & "trichip.com.br,lmdeventosesportivos.com.br,incentivoesporte.com.br,portaldascorridas.com.br,"
        & "centralderesultados.com.br,uptempo.com.br,cronoserv.com.br,cronoschip.com.br,tvcomrunning.com.br,"
        & "catarinarun.com.br,fotop.com.br,sportic.com.br,supercrono.com.br,sportri.com.br,atletismorn.com.br,"
        & "fortaleza1918.com.br,nautico-pe.com.br,atletismope.com.br,corredoresbr.com.br,atleticogoianiense.com.br,"
        & "hsfa.org.br,trichipcronometragem.com.br,sescpr.com.br,kweventosesportivos.com.br,onsportsoficial.com.br,"
        & "esportecorrida.com.br,circuitodasestacoes.com.br,kmaisclube.com.br,cronotag.com.br,chronomax.com.br,"
        & "sporttimer.com.br,ativo.com,pfeventos.com.br,maissport.com.br,runningland.com.br,sprintcrono.com.br,"
        & "newtimecronometragem.com.br,forchip.com.br,centraldacorrida.com.br,tbfsports.com.br,doity.com.br,liverun.com.br";
    var exact = "inscricoes.focoradical.com.br,www.focoradical.com.br,rvl.focoradical.com.br,nfs.focoradical.com.br,"
        & "eventos.chiptiming.com.br,resultado.chiptiming.com.br,resultados.racetag.com.br,result.racetag.com.br,"
        & "eventos.rsfproeventos.com.br,resultados.runking.com.br,resultados.racezone.com.br,blog.portoseguro.com.br,prefeitura.poa.br";
    if (len(arguments.address)>2048) return "";
    // Only the public event logo and the site's "all photos" metadata. No bib or face queries.
    if(reFind("^https://cdn[.]focoradical[.]com[.]br/newfoco/logos/[A-Za-z0-9_-]{1,150}[.]png$",address))return address;
    if(reFind("^https://www[.]focoradical[.]com[.]br/next-api/search-results/list-by-gallery[?]competition_id=[1-9][0-9]{0,11}&gallery=all&(max_per_photographer=50|photographer_initials=[A-Za-z0-9]{2,10}&limit=500&offset=[0-9]{1,5})$",address))return address;
    // Public event search only. No generic query strings, encoded separators or athlete searches.
    if(len(address) LTE 230 AND reFind("^https://fotop[.]com[.]br/fotos/webservices/eventos/nome-eventos[?]h=1&n=[a-z0-9]+(%20[a-z0-9]+){1,10}$",address))return address;
    // Ticket Sports uses encoded ordinals in the name. Do not allow arbitrary URL escapes.
    if(reFind("^https://www[.]ticketsports[.]com[.]br/e/[0-9]{1,2}%C2%(AA|BA)[+A-Za-z0-9_-]+-[0-9]+$",address))return address;
    if (!reFind("^https://[A-Za-z0-9.-]+(:443)?/[A-Za-z0-9_./~-]+(\?[A-Za-z0-9_=&]+)?$",arguments.address)) return "";
    try {
        var uri = createObject("java","java.net.URI").init(arguments.address);
        var host = lCase(uri.getHost() ?: "");
        var path = uri.getRawPath() ?: "";
        var params = uri.getRawQuery() ?: "";
        if (!listFind(hosts,reReplace(host,"^www\.","")) && !listFind(exact,host)) return "";
        if (len(path)<2 || find("//",path) || reFind("(^|/)[.]{1,2}(/|$)",path)) return "";
        if (host=="www.focoradical.com.br" && path=="/busca-numero")
            return reFind("^type=1&competition_id=[1-9][0-9]{0,11}$",params) ? arguments.address : "";
        if (len(params) && !reFindNoCase("^(id|evento|id_evento|idevento)=[0-9]{1,12}(&pag=[0-9]{1,4})?$",params)) return "";
        return arguments.address;
    } catch (any invalidURL) { return ""; }
}

function focoOfficialContentType(required string mime) {
    return reFindNoCase("^(text/html|application/(json|ld\+json|xhtml\+xml))([ ;]|$)",arguments.mime)>0;
}

// A legacy gallery may redirect to its explicitly cancelled slug. Never follow Location.
function focoOfficialCancel(required string address, required string location) {
    if (!reFind("^https://www\.focoradical\.com\.br/busca-numero\?type=1&competition_id=[1-9][0-9]{0,11}$",arguments.address)) return "";
    var gallery = listLast(arguments.address,"=");
    if (reFind("^https://www\.focoradical\.com\.br/evento/[a-z0-9-]+-cancelada-" & gallery &
        "(/resultado-de-busca(\?pesquisa_por=numero)?|/)?$",arguments.location)) return "cancelada:" & gallery;
    return "";
}

function focoOfficialPublicAddress(required any address) {
    if (arguments.address.isAnyLocalAddress() OR arguments.address.isLoopbackAddress()
        OR arguments.address.isLinkLocalAddress() OR arguments.address.isSiteLocalAddress()
        OR arguments.address.isMulticastAddress()) return false;
    var raw = arguments.address.getAddress();
    var javaArray = createObject("java", "java.lang.reflect.Array");
    var a = bitAnd(javaArray.getByte(raw, javaCast("int", 0)), 255);
    var b = bitAnd(javaArray.getByte(raw, javaCast("int", 1)), 255);
    var c = bitAnd(javaArray.getByte(raw, javaCast("int", 2)), 255);
    var d = bitAnd(javaArray.getByte(raw, javaCast("int", 3)), 255);
    if (isInstanceOf(arguments.address, "java.net.Inet4Address")) {
        return NOT (a EQ 0 OR a EQ 10 OR a EQ 127 OR a GTE 224
            OR (a EQ 100 AND b GTE 64 AND b LTE 127)
            OR (a EQ 169 AND b EQ 254) OR (a EQ 172 AND b GTE 16 AND b LTE 31)
            OR (a EQ 192 AND (b EQ 168 OR (b EQ 0 AND listFind("0,2", c)) OR (b EQ 88 AND c EQ 99)))
            OR (a EQ 198 AND (b EQ 18 OR b EQ 19 OR (b EQ 51 AND c EQ 100)))
            OR (a EQ 203 AND b EQ 0 AND c EQ 113));
    }
    // Only global IPv6 unicast; reject special-use, transition and documentation ranges.
    return isInstanceOf(arguments.address, "java.net.Inet6Address") AND bitAnd(a, 224) EQ 32
        AND NOT (a EQ 32 AND ((b EQ 1 AND (c LTE 1 OR (c EQ 13 AND d EQ 184))) OR b EQ 2))
        AND NOT (a EQ 63 AND b EQ 255 AND c LT 16);
}


// Same DNS pinning and TLS hostname validation as RaceTagApprovedHostHttp.
function focoOfficialFetch(required string address) {
    var safe = focoOfficialURL(arguments.address);
    if (!len(safe)) return "";
    var started = getTickCount();
    var body = "";
    var response = 0;
    var client = 0;
    try {
        var uri = createObject("java", "java.net.URI").init(safe);
        var host = lCase(uri.getHost());
        var addresses = createObject("java", "java.net.InetAddress").getAllByName(host);
        if (!arrayLen(addresses)) return "";
        var pinned = addresses[1];
        for (var resolved in addresses) {
            if (!focoOfficialPublicAddress(resolved) OR !isNull(createObject("java", "java.net.NetworkInterface").getByInetAddress(resolved))) return "";
            if (isInstanceOf(resolved, "java.net.Inet4Address") AND !isInstanceOf(pinned, "java.net.Inet4Address")) pinned = resolved;
        }

        var javaArray = createObject("java", "java.lang.reflect.Array");
        var singleton = javaArray.newInstance(createObject("java", "java.lang.Class").forName("java.net.InetAddress"), javaCast("int", 1));
        javaArray.set(singleton, javaCast("int", 0), pinned);
        var resolver = createObject("java", "org.apache.http.impl.conn.InMemoryDnsResolver").init();
        resolver.add(host, singleton);

        var timeout = javaCast("int", 1800);
        var config = createObject("java", "org.apache.http.client.config.RequestConfig").custom()
            .setConnectTimeout(timeout).setConnectionRequestTimeout(timeout).setSocketTimeout(timeout)
            .setAuthenticationEnabled(false).build();
        // No system proxy, redirects, credential negotiation, cookie store,
        // or automatic retry. The original URI is retained for TLS name checks.
        if (getTickCount()-started>3500) return "";
        client = createObject("java", "org.apache.http.impl.client.HttpClients").custom()
            .setDnsResolver(resolver).setDefaultRequestConfig(config).disableRedirectHandling()
            .disableAuthCaching().disableAutomaticRetries().disableCookieManagement().disableContentCompression().build();
        var req = createObject("java", "org.apache.http.client.methods.HttpGet").init(uri);

        req.setHeader("Accept",host EQ "cdn.focoradical.com.br" ? "image/png" : "text/html, application/xhtml+xml, application/json, application/ld+json");
        req.setHeader("Accept-Encoding", "identity");
        req.setHeader("User-Agent", "RoadRunnersBusiness-OfficialEvents/1.0");
        response = client.execute(req);
        body = focoOfficialRead(response,safe,started);
    } catch (any unavailable) {
        body = "";
    }
    try { if (isObject(response)) response.close(); } catch (any closeResponse) {}
    try { if (isObject(client)) client.close(); } catch (any closeClient) {}
    return body;
}

function focoOfficialRead(required any response, required string safe, required numeric started) {
    var maximum = 524288;
    if(reFind("^https://(www[.]portaldascorridas[.]com[.]br/event-details/[a-z0-9-]+|atleticogoianiense[.]com[.]br/noticias/[a-z0-9-]+[.]html)$",safe))maximum=1572864;
    if (find("/busca-numero?",safe)) {
        var location = response.getFirstHeader("Location");
        if (!isNull(location) && listFind("301,302,303,307,308",response.getStatusLine().getStatusCode())){
            var dest=location.getValue();
            var cancelled=focoOfficialCancel(safe,dest);
            if(len(cancelled))return cancelled;
            // Extract only a public slug. The caller constructs a new URL on a fixed origin.
            if(!find("-cancelada",dest) AND reFind("^https://www[.]focoradical[.]com[.]br/evento/[0-9]{8}-[a-z0-9-]+/resultado-de-busca[?]pesquisa_por=numero$",dest))
                return "evento:" & listGetAt(dest,4,"/");
        }
        return "";
    }
    if (response.getStatusLine().getStatusCode() NEQ 200) return "";
    var entity = response.getEntity();
    var logo=find("https://cdn.focoradical.com.br/newfoco/logos/",safe) EQ 1;
    if (isNull(entity) || entity.getContentLength()>maximum || isNull(entity.getContentType())
        || (logo ? !reFindNoCase("^image/png([ ;]|$)",entity.getContentType().getValue()) : !focoOfficialContentType(entity.getContentType().getValue()))
        || (!isNull(entity.getContentEncoding()) && entity.getContentEncoding().getValue()!="identity")) return "";
    var stream = entity.getContent();
    var bytes = createObject("java","java.io.ByteArrayOutputStream").init();
    var buffer = createObject("java","java.nio.ByteBuffer").allocate(javaCast("int",8192)).array();
    while (getTickCount()-started<3500) {
        var countBytes = stream.read(buffer);
        if (countBytes LT 0) {
            if (entity.getContentLength() GTE 0 && bytes.size()!=entity.getContentLength()) return "";
            if(logo)return lCase(binaryEncode(createObject("java","java.security.MessageDigest").getInstance("SHA-256").digest(bytes.toByteArray()),"hex"));
            return charsetEncode(bytes.toByteArray(),"utf-8");
        }
        if (bytes.size()+countBytes>maximum) return "";
        bytes.write(buffer,javaCast("int",0),javaCast("int",countBytes));
    }
    return "";
}
</cfscript>

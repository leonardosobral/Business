component output="false" {
    // The queue has already validated the provider credential and technical URL. Validate the
    // transport independently and pin the address used for the HTTPS request.
    public struct function get(required string sourceUrl, required numeric seconds, required numeric maxBytes, boolean catalogue=false) {
        if (len(arguments.sourceUrl) GT 2048 OR arguments.seconds LT 1 OR arguments.seconds GT 30
            OR arguments.maxBytes LT 1 OR arguments.maxBytes GT 64 * 1024 * 1024) unavailable();

        var uri = createObject("java", "java.net.URI").init(arguments.sourceUrl);
        var host = lCase(uri.getHost() ?: "");
        var pathPattern=arguments.catalogue ? "^/(?:[A-Za-z0-9_-]+/)*data/events\.json$"
            : "^/(?:[A-Za-z0-9_-]+/)*data/[A-Za-z0-9_-]{1,128}/(?:event|results)\.json$";
        if (compare(uri.getScheme() ?: "", "https") NEQ 0 OR len(host) GT 253
            OR NOT reFind("^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z](?:[a-z0-9-]{0,61}[a-z0-9])?$", host)
            OR compare(uri.getRawAuthority() ?: "", host) NEQ 0 OR uri.getPort() NEQ -1
            OR NOT isNull(uri.getRawQuery()) OR NOT isNull(uri.getRawFragment())
            OR NOT reFind(pathPattern, uri.getRawPath() ?: "")) {
            unavailable();
        }

        var addresses = createObject("java", "java.net.InetAddress").getAllByName(host);
        if (!arrayLen(addresses)) unavailable();
        var pinned = addresses[1];
        for (var address in addresses) {
            if (!publicAddress(address) OR !isNull(createObject("java", "java.net.NetworkInterface").getByInetAddress(address))) unavailable();
            if (isInstanceOf(address, "java.net.Inet4Address") AND !isInstanceOf(pinned, "java.net.Inet4Address")) pinned = address;
        }

        var javaArray = createObject("java", "java.lang.reflect.Array");
        var singleton = javaArray.newInstance(createObject("java", "java.lang.Class").forName("java.net.InetAddress"), javaCast("int", 1));
        javaArray.set(singleton, javaCast("int", 0), pinned);
        var resolver = createObject("java", "org.apache.http.impl.conn.InMemoryDnsResolver").init();
        resolver.add(host, singleton);

        var timeout = javaCast("int", arguments.seconds * 1000);
        var config = createObject("java", "org.apache.http.client.config.RequestConfig").custom()
            .setConnectTimeout(timeout).setConnectionRequestTimeout(timeout).setSocketTimeout(timeout)
            .setAuthenticationEnabled(false).build();
        // No system proxy, redirects, credential negotiation, cookie store,
        // or automatic retry. The original URI is retained for TLS name checks.
        var client = createObject("java", "org.apache.http.impl.client.HttpClients").custom()
            .setDnsResolver(resolver).setDefaultRequestConfig(config).disableRedirectHandling()
            .disableAuthCaching().disableAutomaticRetries().disableCookieManagement().disableContentCompression().build();
        var response = 0;
        try {
            var req = createObject("java", "org.apache.http.client.methods.HttpGet").init(uri);
            req.setHeader("Accept", "application/json");
            req.setHeader("Accept-Encoding", "identity");
            req.setHeader("User-Agent", "RunnerHubBusiness-RaceTagImporter/1.0");
            response = client.execute(req);
            if (response.getStatusLine().getStatusCode() NEQ 200) unavailable();
            var entity = response.getEntity();
            if (isNull(entity) OR entity.getContentLength() GT arguments.maxBytes) unavailable();
            var data = entity.getContent().readNBytes(javaCast("int", arguments.maxBytes + 1));
            if (arrayLen(data) GT arguments.maxBytes) unavailable();
            return {statusCode = "200 OK", fileContent = charsetEncode(data, "utf-8")};
        } finally {
            try { if (isObject(response)) response.close(); } catch (any closeResponse) {}
            try { client.close(); } catch (any closeClient) {}
        }
    }

    private boolean function publicAddress(required any address) {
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

    private void function unavailable() {
        throw(type="RaceTag.ProviderUnavailable", message="O RaceTag não forneceu um arquivo JSON válido.");
    }
}

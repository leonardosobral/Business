component output="false" {
    private struct function parseUrl(required string value, boolean allowBareHost=false) {
        var address=trim(value);
        if (len(address)>512) return {};
        if (allowBareHost && reFindNoCase("^[a-z0-9-]+(?:\.[a-z0-9-]+)+(?:[/?##]|$)",address)) {
            address="https://" & address;
        }
        if (!reFindNoCase("^https?://",address)) return {};

        try {
            var uri=createObject("java","java.net.URI").init(javaCast("string",address));
            if (!isNull(uri.getRawUserInfo()) || isNull(uri.getHost())) return {};
            return {host=reReplace(lCase(uri.getHost()),"\.$",""),path=uri.getPath() ?: ""};
        } catch (java.net.URISyntaxException invalid) {
            return {};
        }
    }

    private boolean function matchesDomain(required string host,required string domain) {
        return host==domain || right(host,len(domain)+1)=="." & domain;
    }

    public array function readAdditional(required string stored) {
        if (!len(stored) || !isJSON(stored)) return [];
        var decoded=deserializeJSON(stored);
        if (!isArray(decoded)) return [];

        var links=[];
        for (var link in decoded) {
            if (isSimpleValue(link) && !structIsEmpty(parseUrl(link))) arrayAppend(links,link);
        }
        return links;
    }

    public array function parseAdditional(required any raw,required string primary) {
        if (!isSimpleValue(raw) || len(raw)>5140) {
            throw(type="BusinessDelegation.Validation",errorCode="event_registration_links",
                message="Use até 10 links adicionais, um por linha, com até 512 caracteres por endereço.");
        }

        var links=[];
        for (var line in listToArray(raw,chr(13) & chr(10))) {
            var link=trim(line);
            if (!len(link)) continue;
            if (structIsEmpty(parseUrl(link))) {
                throw(type="BusinessDelegation.Validation",errorCode="event_registration_links",
                    message="Cada link adicional precisa ser uma URL completa, começando com https:// ou http://.");
            }
            if (compare(link,trim(primary))!=0 && !arrayFind(links,link)) arrayAppend(links,link);
            if (arrayLen(links)>10) {
                throw(type="BusinessDelegation.Validation",errorCode="event_registration_links",
                    message="O evento pode ter até 10 links de inscrição adicionais.");
            }
        }
        return links;
    }

    public struct function detect(string primary="",string stored="[]") {
        var detected={ticketSports=false,movNow=false,ticketSportsEventId=""};
        var links=readAdditional(stored);
        arrayPrepend(links,primary);

        for (var link in links) {
            var address=parseUrl(link,true);
            if (structIsEmpty(address)) continue;

            if (matchesDomain(address.host,"ticketsports.com.br")) {
                detected.ticketSports=true;
                if (!len(detected.ticketSportsEventId)) {
                    var ticketCode=reFindNoCase("^/(?:e|evento|eventos)/(?:[^/]*?[-+])?([1-9][0-9]{0,19})(?:/|$)",address.path,1,true);
                    if (arrayLen(ticketCode.match)>1) detected.ticketSportsEventId=ticketCode.match[2];
                }
            }
            if (matchesDomain(address.host,"movnow.com.br")) detected.movNow=true;
        }
        return detected;
    }
}

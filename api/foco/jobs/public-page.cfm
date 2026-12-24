<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"><cfabort></cfif>
<cfscript>
// Only a database tag, encoded as one path segment. Never fetch a Location or a gallery URL.
function focoPublicUrl(required string tag) {
    var slug = trim(tag);
    if (!len(slug) || len(slug)>256 || slug=="." || slug==".." || find("/",slug) || find(chr(92),slug)) return "";
    return "https://roadrunners.run/evento/" & replace(encodeForURL(slug),"+","%20","all") & "/";
}

function focoPublicDelay(required numeric lastStart,required numeric tick) {
    return lastStart ? max(0,1250-(tick-lastStart)) : 0;
}

function focoPublicBackoff(required numeric code,required numeric slow,required numeric retryAfter) {
    if (code==429 || code==503) return max(900,min(86400,retryAfter));
    if (code>=500 || slow>=2) return 300;
    return 0;
}

function focoPublicGet(required string tag,required numeric deadline,required struct traffic) {
    var address = focoPublicUrl(tag);
    if (!len(address)) return {code=-1};
    var delay=focoPublicDelay(traffic.lastStart,getTickCount());
    if (getTickCount()+delay+5000>deadline || traffic.pause>0) return {code=-3};
    if (delay) sleep(delay);
    if (getTickCount()+5000>deadline) return {code=-3};
    var page={code=0};
    var retryAfter=0;
    traffic.lastStart=getTickCount();
    traffic.calls++;
    try {
        // A single anonymous portal session per batch. Never forward Business credentials or cookies.
        if (!structKeyExists(traffic,"client")) {
            traffic.client=createObject("java","org.jsoup.Jsoup").newSession()
                .userAgent("RoadRunnersBusiness-PhotoCheck/1.0")
                .header("Accept","text/html").followRedirects(false).ignoreHttpErrors(true)
                .timeout(javaCast("int",4500)).maxBodySize(javaCast("int",2097152));
        }
        var reply=traffic.client.newRequest().url(address).execute();
        page.code=reply.statusCode();
        if (page.code==429 || page.code==503) retryAfter=val(reply.header("Retry-After") ?: "");
        if (page.code==301) page.location=reply.header("Location") ?: "";
        if (page.code==200 && reFindNoCase("^text/html([ ;]|$)",reply.contentType() ?: "")
            && arrayLen(reply.bodyAsBytes())<2097152) page.doc=reply.parse();
    } catch(any unavailable) {
        page={code=0};
    }
    var elapsed=getTickCount()-traffic.lastStart;
    traffic.spent+=elapsed;
    if (elapsed>=2500) traffic.slow++;
    traffic.pause=focoPublicBackoff(page.code,traffic.slow,retryAfter);
    return page;
}

function focoPublicRead(required struct event,required numeric deadline,struct traffic={lastStart=0,calls=0,slow=0,spent=0,pause=0}) {
    var page = focoPublicGet(event.tag,deadline,traffic);
    if (!len(event.redirectTag)) return page;
    if (page.code!=301) return page.code==200 ? {code=-2} : page;
    var expected = focoPublicUrl(event.redirectTag);
    if (!len(expected) || (compare(page.location,expected) && compare(page.location,"/evento/" & event.redirectTag & "/"))) return page;
    return focoPublicGet(event.redirectTag,deadline,traffic);
}

// Mirrors the public URL formats in RoadRunners/evento/index.cfm.
function focoPublicGallery(required struct link) {
    var origin = "https://www.focoradical.com.br";
    var path = link.path;
    if (!len(path)) return origin & "/busca-numero?type=1&competition_id=" & link.gallery;
    if (reFind("^[a-zA-Z0-9_-]+$",path)) return origin & "/prova/" & path;
    if (reFind("^prova/[a-zA-Z0-9_-]+$",path)) return origin & "/" & path;
    if (reFind("^/prova/[a-zA-Z0-9_-]+$",path)) return origin & path;
    if (reFind("^https://(www[.])?focoradical[.]com[.]br/prova/[a-zA-Z0-9_-]+$",path)) return path;
    return "";
}

function focoPublicInspect(required struct event,required struct page) {
    if (page.code==-1) return "invalid_tag";
    if (page.code==-2 || (page.code>=300 && page.code<400)) return "redirect";
    if (page.code==404) return "not_found";
    if (page.code!=200) return "http_error";
    if (!structKeyExists(page,"doc")) return "invalid_html";
    var doc = page.doc;
    var identity = doc.select("a.event-correction-link[href]");
    if (identity.size()!=1 || !reFind("[?&]evento=" & event.pageId & "([&##]|$)",identity.first().attr("href"))) return "wrong_event";
    var buttons = doc.select("button[data-mdb-target='##modal_cupom_foco']");
    if (!event.visible) return buttons.isEmpty() ? "hidden" : "unexpected_button";
    if (doc.select("##modal_cupom_foco").size()!=1 || doc.select("##modal_cupom_foco ##linkFoco").size()!=1
        || doc.select("##modal_cupom_foco ##focoGalleryList").size()!=1) return "invalid_modal";
    if (buttons.isEmpty()) return "missing_button";
    if (buttons.size()!=1 || doc.select("##pos-prova .event-result-action-row button[data-mdb-target='##modal_cupom_foco'][data-mdb-modal-init]").size()!=1)
        return "invalid_button";
    var button = buttons.first();
    if (button.hasAttr("disabled") || button.hasClass("disabled") || button.attr("aria-disabled")=="true"
        || !len(trim(button.text()))) return "invalid_button";
    var node=button;
    while (true) {
        if (node.hasAttr("hidden") || node.hasClass("d-none") || node.hasClass("invisible")
            || node.attr("aria-hidden")=="true"
            || reFindNoCase("(^|;)\s*(display\s*:\s*none|visibility\s*:\s*hidden)\s*(!important\s*)?(;|$)",node.attr("style")))
            return "invalid_button";
        if (isNull(node.parent())) break;
        node=node.parent();
    }

    var expected = {};
    var placeholder=false;
    for (var link in event.links) {
        if (!compare(link.gallery,"0") && !len(link.path)) placeholder=true;
        else if (!reFind("^[1-9][0-9]*$",link.gallery)) return "invalid_gallery";
        var destination=focoPublicGallery(link);
        if (!len(destination)) return "invalid_path";
        expected[link.gallery]=destination;
    }
    try {
        // Jsoup already decoded the HTML attribute once.
        var data=deserializeJSON(button.attr("data-mdb-foco-galleries"));
        if (!isArray(data) || arrayLen(data)!=arrayLen(event.links)) return "wrong_gallery";
        for (var g in data) {
            var key=toString(g.id);
            if (!structKeyExists(expected,key) || compare(g.source,"vinculo") || compare(g.url,expected[key])) return "wrong_gallery";
            structDelete(expected,key);
        }
        if (!structIsEmpty(expected)) return "wrong_gallery";
        return placeholder ? "invalid_id" : "ok";
    } catch(any invalidJson) {
        return "wrong_gallery";
    }
}
</cfscript>

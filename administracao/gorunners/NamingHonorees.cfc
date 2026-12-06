component output=false {
    public any function init(required any api) {
        variables.api=arguments.api;
        variables.isoDate=createObject("java","java.time.LocalDate");
        variables.shortDate=createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy");
        return this;
    }

    public struct function load(any page="") {
        var selectedPage=isSimpleValue(arguments.page) && reFind("^[1-9][0-9]{0,3}$",arguments.page) ? val(arguments.page) : 1;
        var result={status="unavailable",page=selectedPage};
        try {
            if (!variables.api.enabled()) return result;
            var payload=variables.api.call("GET","/admin/commerce/naming-rights/honorees?page=" & selectedPage);
            if (!isArray(payload.rows) || arrayLen(payload.rows) GT 25 || countValue(payload.page) NEQ selectedPage) return result;
            result.total=countValue(payload.total);
            result.pages=countValue(payload.pages);
            result.rows=[];
            for (var entry in payload.rows) {
                var name=entry.honoree_name ?: "";
                if (!isSimpleValue(name) || !len(trim(name)) || len(name) GT 240) return result;
                arrayAppend(result.rows,{groupId=normalizeGroup(entry.group_id ?: ""),name=name,areas=countValue(entry.hex_count),
                    starts=formatDate(entry.starts_on),ends=formatDate(entry.ends_on)});
            }
            result.status="ready";
        } catch (any unavailable) {
            return {status="unavailable",page=selectedPage};
        }
        return result;
    }

    public string function normalizeGroup(required any raw) {
        if (!isSimpleValue(arguments.raw)) return "";
        var id=lCase(trim(arguments.raw));
        if (reFind("^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$",id)) return id;
        if (!reFind("^[1-9][0-9]{0,18}$",id) || (len(id)==19 && compare(id,"9223372036854775807") GT 0)) return "";
        return id;
    }

    private string function text(required struct data,required string key,required numeric maxLength) {
        if (isNull(arguments.data[arguments.key]) || !isSimpleValue(arguments.data[arguments.key])) return "";
        return left(toString(arguments.data[arguments.key]),arguments.maxLength);
    }

    public string function photoURL(required string value) {
        if (!len(arguments.value) || len(arguments.value) GT 2048) return "";
        try {
            var uri=createObject("java","java.net.URI").init(javaCast("string",arguments.value));
            if (isNull(uri.getScheme()) || compareNoCase(uri.getScheme(),"https") NEQ 0 || isNull(uri.getHost())
                || !isNull(uri.getUserInfo())) return "";
            return arguments.value;
        } catch (any invalidURL) {
            return "";
        }
    }

    public string function socialURL(required string network,required string value) {
        var social=trim(arguments.value);
        if (!len(social)) return "";
        var domains={instagram:"instagram.com",youtube:"youtube.com,youtu.be",strava:"strava.com,strava.app.link"};
        if (!structKeyExists(domains,arguments.network)) return "";
        if (reFindNoCase("^https://",social)) {
            if (!len(photoURL(social))) return "";
            var host=lCase(createObject("java","java.net.URI").init(javaCast("string",social)).getHost());
            for (var domain in listToArray(domains[arguments.network])) {
                if (host==domain || right(host,len(domain)+1)=="." & domain) return social;
            }
            return "";
        }
        var handle=reReplace(social,"^@","");
        if (arguments.network=="instagram" && reFind("^[a-zA-Z0-9._]{1,30}$",handle)) return "https://www.instagram.com/" & handle & "/";
        if (arguments.network=="youtube" && reFind("^[a-zA-Z0-9._-]{1,100}$",handle)) return "https://www.youtube.com/@" & handle;
        if (arguments.network=="strava" && reFind("^[1-9][0-9]{0,18}$",social)) return "https://www.strava.com/athletes/" & social;
        return "";
    }

    public struct function detail(required any groupId,required struct actor) {
        var id=normalizeGroup(arguments.groupId);
        if (!len(id)) return {status:"invalid"};
        if (structIsEmpty(arguments.actor)) return {status:"forbidden"};
        try {
            if (!variables.api.enabled()) return {status:"unavailable"};
            var proof=new administracao.gorunners.BusinessActorProof();
            var result=variables.api.honoreeDetail(id,proof.namingHonoreeHeaders(id,arguments.actor));
            if (result.status NEQ "ready") return result;
            var data=result.data;
            var name=text(data,"honoree_name",240);
            var revision=text(data,"revision",65);
            if (compare(normalizeGroup(data.group_id ?: ""),id) NEQ 0 || !len(name) || !reFind("^[a-f0-9]{64}$",revision)
                || isNull(data.hex_ids) || !isArray(data.hex_ids) || arrayLen(data.hex_ids) LT 1 || arrayLen(data.hex_ids) GT 200
                || countValue(data.hex_count) NEQ arrayLen(data.hex_ids)) return {status:"unavailable"};
            var seen={};
            for (var hex in data.hex_ids) {
                if (!isSimpleValue(hex) || !reFind("^89[0-9a-f]{13}$",hex) || structKeyExists(seen,hex)) return {status:"unavailable"};
                seen[hex]=true;
            }
            var socialLinks={};
            var socialURLs={};
            if (!isNull(data.social_links) && isStruct(data.social_links)) {
                for (var network in ["instagram","youtube","strava"]) {
                    var value=text(data.social_links,network,200);
                    if (len(value)) {
                        socialLinks[network]=value;
                        socialURLs[network]=socialURL(network,value);
                    }
                }
            }
            var photo=text(data,"honoree_photo_url",2048);
            return {status:"ready",record:{groupId:id,name:name,dedication:text(data,"dedication",2000),
                photo:photoURL(photo),photoInput:photo,socialLinks:socialLinks,socialURLs:socialURLs,hexIds:data.hex_ids,
                startsOn:data.starts_on,endsOn:data.ends_on,startsLabel:formatDate(data.starts_on),
                endsLabel:data.ends_on=="9999-12-31" ? "Sem data final" : formatDate(data.ends_on),revision:revision}};
        } catch (any unavailable) {
            return {status:"unavailable"};
        }
    }

    private numeric function countValue(required any raw) {
        if (!isSimpleValue(arguments.raw) || !reFind("^[0-9]{1,16}$", toString(arguments.raw)) || arguments.raw GT 9007199254740991) {
            throw(type="GoRunners.InvalidHonoreeList");
        }
        return val(arguments.raw);
    }

    private string function formatDate(required any raw) {
        if (!isSimpleValue(arguments.raw) || !reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",arguments.raw)) {
            throw(type="GoRunners.InvalidHonoreeList");
        }
        return variables.isoDate.parse(arguments.raw).format(variables.shortDate);
    }
}

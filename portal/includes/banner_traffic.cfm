<!--- The historical audit is a subset of receipts. New filters run BEFORE receipt creation. --->
<cfif NOT structKeyExists(VARIABLES,"bannerManagementIsAdmin") OR NOT VARIABLES.bannerManagementIsAdmin
   OR NOT VARIABLES.adsAccessCanReviewCampaign OR NOT VARIABLES.houseFunnelReady>
    <cfexit method="exittemplate"/>
</cfif>
<cfscript>
VARIABLES.readHouseTraffic = function(required string campaign, required string firstDate, required string lastDate) {
    var root = "/var/lib/runnerhub/house-banner-quality/";
    var uuidRule = "^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$";
    var isoRule = "^[0-9]{4}-[0-9]{2}-[0-9]{2}$";
    if (!reFindNoCase(uuidRule,campaign) || !reFind(isoRule,firstDate) || !reFind(isoRule,lastDate))
        throw(type="HouseTraffic.InvalidScope");
    var fromDay=parseDateTime(firstDate);
    var span=dateDiff("d",fromDay,parseDateTime(lastDate));
    if (span<0 || span>=120) throw(type="HouseTraffic.InvalidPeriod");
    var readObject=function(required string path) {
        var doc=deserializeJSON(fileRead(path,"utf-8"));
        if (!isStruct(doc)) throw(type="HouseTraffic.InvalidDocument");
        return doc;
    };
    var accumulate=function(required struct doc,required struct target,required boolean historical){
        if (!structKeyExists(doc,campaign)) return 0;
        var pieces=doc[campaign];
        if (!isStruct(pieces)) throw(type="HouseTraffic.InvalidPieces");
        var total=0;
        for(var piece in pieces) {
            if (!reFindNoCase(uuidRule,piece)) throw(type="HouseTraffic.InvalidCreative");
            var counts=historical ? {"audit"=pieces[piece]} : pieces[piece];
            if (!isStruct(counts)) throw(type="HouseTraffic.InvalidCounts");
            var n=0;
            for (var reason in counts) {
                if ((!historical && !listFindNoCase("known_automated_traffic,speculative_request,non_get_request",reason))
                    || !isSimpleValue(counts[reason]) || !isNumeric(counts[reason])
                    || counts[reason]<0 || int(counts[reason])!=counts[reason]) throw(type="HouseTraffic.InvalidCount");
                n+=counts[reason];
            }
            if(!structKeyExists(target,piece)) target[piece]=0;
            target[piece]+=n;
            total+=n;
        }
        return total;
    };
    var filtered={};
    var historic={};
    var days=[];
    var history={};
    var validAudit=false;
    var validDaily=directoryExists(root & "prod");
    var nFiltered=0;
    var nAudited=0;
    var reports=0;
    try {
        history=readObject(root & "audited.json");
        validAudit=true;
    } catch(any noAudit) {}
    for (var offset=0;offset<=span;offset++) {
        var day=dateFormat(dateAdd("d",offset,fromDay),"yyyy-mm-dd");
        var fileName=root & "prod/" & day & ".json";
        var row={date=day,filtered=-1,historicalBots=0};
        if(validAudit && structKeyExists(history,day)) {
            try {
                row.historicalBots=accumulate(history[day],historic,true);
                nAudited+=row.historicalBots;
            } catch(any invalidAudit) {validAudit=false;}
        }
        if(validDaily && fileExists(fileName)) {
            try {
                row.filtered=accumulate(readObject(fileName),filtered,false);
                nFiltered+=row.filtered;
                reports++;
            } catch(any invalidDaily) {validDaily=false;}
        }
        arrayAppend(days,row);
    }
    for(var item in days) {
        if(!validAudit) item.historicalBots=-1;
        if(!validDaily) item.filtered=-1;
    }
    VARIABLES.houseFunnelFiltered=validDaily && reports ? nFiltered : -1;
    VARIABLES.houseFunnelFilteredByCreative=validDaily ? filtered : {};
    VARIABLES.houseFunnelHistoricalBots=validAudit ? nAudited : -1;
    VARIABLES.houseFunnelHistoricalBotsByCreative=validAudit ? historic : {};
    VARIABLES.houseFunnelDiagnosticDays=validDaily ? reports : 0;
    VARIABLES.houseFunnelDaily=days;
};
VARIABLES.readHouseTraffic(VARIABLES.houseFunnelCampaign,VARIABLES.houseFunnelStart,VARIABLES.houseFunnelEnd);
</cfscript>

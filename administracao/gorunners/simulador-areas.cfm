<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="X-Content-Type-Options" value="nosniff"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfscript>
function presetResponse(required numeric code, required struct body) {
    cfheader(statuscode=arguments.code);
    cfcontent(type="application/json; charset=utf-8",reset=true);
    writeOutput(serializeJSON(arguments.body));
    abort;
}
if (CGI.request_method NEQ "GET") {
    cfheader(name="Allow",value="GET");
    presetResponse(405,{"error":"method_not_allowed"});
}
</cfscript>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfscript>
if (!VARIABLES.goRunnersAdminAllowed) presetResponse(403,{"error":"forbidden"});

function presetDay(required string value) {
    if (!reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",arguments.value) || left(arguments.value,4)=="0000") return false;
    try {
        createObject("java","java.time.LocalDate").parse(javaCast("string",arguments.value));
        return true;
    } catch (any invalidDate) {
        return false;
    }
}
function presetInteger(required any value, numeric minimum=1) {
    return isSimpleValue(arguments.value) && reFind("^(0|[1-9][0-9]{0,9})$",arguments.value)
        && val(arguments.value) GTE arguments.minimum && val(arguments.value) LTE 2147483647;
}

presetTarget=URL.target ?: "";
presetFields={
    areas:"bbox,mode,product,starts_on,ends_on",
    zones:"q,before_id",
    zone:"id"
};
if (!isSimpleValue(presetTarget) || !listFind("areas,zones,zone",presetTarget)) presetResponse(400,{"error":"invalid_input"});

presetParameters={};
for (presetField in URL) {
    if (compareNoCase(presetField,"target")==0) continue;
    if (!listFindNoCase(presetFields[presetTarget],presetField) || !isSimpleValue(URL[presetField])) {
        presetResponse(400,{"error":"invalid_input"});
    }
    presetParameters[lCase(presetField)]=trim(URL[presetField]);
}

if (presetTarget=="areas") {
    presetCoordinate="-?[0-9]{1,3}([.][0-9]{1,7})?";
    if (!listFind("low,mixed",presetParameters.mode ?: "")
        || !listFind("sponsor_zone,naming_right,sponsored_challenge",presetParameters.product ?: "")
        || !reFind("^" & presetCoordinate & "(," & presetCoordinate & "){3}$",presetParameters.bbox ?: "")) {
        presetResponse(400,{"error":"invalid_input"});
    }
    if (!presetDay(presetParameters.starts_on ?: "") || !presetDay(presetParameters.ends_on ?: "")
        || compare(presetParameters.ends_on,presetParameters.starts_on) LTE 0) {
        presetResponse(400,{"error":"invalid_period"});
    }
} else if (presetTarget=="zones") {
    if (len(presetParameters.q ?: "") GT 120 || (structKeyExists(presetParameters,"before_id") && !presetInteger(presetParameters.before_id))) {
        presetResponse(400,{"error":"invalid_input"});
    }
} else if (!presetInteger(presetParameters.id ?: "")) {
    presetResponse(400,{"error":"invalid_input"});
}

try {
    presetResult=new ads.gorunners.CommerceClient().pricingPresets(presetTarget,presetParameters);
} catch (any presetUnavailable) {
    presetResponse(503,{"error":"unavailable"});
}
presetStatus=presetResult.status ?: "";
presetCode=presetResult.code ?: "";
if (presetStatus=="restricted") presetResponse(403,{"error":"insufficient_scope"});
if (presetStatus=="not_found") presetResponse(404,{"error":"not_found"});
if (presetStatus=="invalid" && listFind("invalid_input,invalid_period,bbox_too_large,too_many_hexes,no_hexes,invalid_zone_geometry,days_out_of_range",presetCode)) {
    presetResponse(listFind("too_many_hexes,no_hexes,invalid_zone_geometry,days_out_of_range",presetCode) ? 422 : 400,{"error":presetCode});
}
if (presetStatus!="ready" || !isStruct(presetResult.data ?: "")) presetResponse(503,{"error":"unavailable"});
presetData=presetResult.data;

if (presetTarget=="zones") {
    if (isNull(presetData.zones) || !isArray(presetData.zones) || arrayLen(presetData.zones) GT 25) {
        presetResponse(503,{"error":"unavailable"});
    }
    presetZones=[];
    for (presetZone in presetData.zones) {
        if (!isStruct(presetZone) || !presetInteger(presetZone.id ?: "") || isNull(presetZone.cell_count)
            || !presetInteger(presetZone.cell_count,0) || !isSimpleValue(presetZone.name ?: {}) || !len(trim(presetZone.name))) {
            presetResponse(503,{"error":"unavailable"});
        }
        arrayAppend(presetZones,{"id":val(presetZone.id),"name":left(trim(presetZone.name),200),"cell_count":val(presetZone.cell_count)});
    }
    presetBody={"zones":presetZones};
    if (!isNull(presetData.next_before_id)) {
        if (!arrayLen(presetZones) || !presetInteger(presetData.next_before_id)
            || (structKeyExists(presetParameters,"before_id") && val(presetData.next_before_id) GTE val(presetParameters.before_id))) {
            presetResponse(503,{"error":"unavailable"});
        }
        presetBody["next_before_id"]=val(presetData.next_before_id);
    }
    presetResponse(200,presetBody);
}

presetLimit=presetTarget=="zone" ? 96 : (presetParameters.mode=="low" || presetParameters.product=="naming_right" ? 1 : 10);
if (isNull(presetData.hex_ids) || !isArray(presetData.hex_ids) || arrayLen(presetData.hex_ids) GT presetLimit) {
    presetResponse(503,{"error":"unavailable"});
}
if (presetTarget=="zone" && (val(presetData.id ?: "") NEQ val(presetParameters.id)
    || isNull(presetData.cell_count) || !presetInteger(presetData.cell_count,0) || presetData.cell_count NEQ arrayLen(presetData.hex_ids))) {
    presetResponse(503,{"error":"unavailable"});
}
presetHexes=[];
for (presetHex in presetData.hex_ids) {
    if (!isSimpleValue(presetHex) || !reFind("^89[0-9a-f]{13}$",presetHex) || arrayFind(presetHexes,presetHex)) {
        presetResponse(503,{"error":"unavailable"});
    }
    arrayAppend(presetHexes,presetHex);
}
if (presetTarget=="zone" && !arrayLen(presetHexes)) presetResponse(422,{"error":"no_hexes"});
presetResponse(200,{"hex_ids":presetHexes});
</cfscript>

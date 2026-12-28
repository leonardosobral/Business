<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<cfscript>
// Keep credentials in function scope. The two production sites share a ColdFusion
// host and the Road Runners OAuth app. Never copy its secret into the repository.
function userManagerStravaClient() {
    var env=createObject("java","java.lang.System").getenv();
    var clientId=trim(env.get("RR_STRAVA_CLIENT_ID") ?: "");
    var clientSecret=trim(env.get("RR_STRAVA_CLIENT_SECRET") ?: "");
    var localStravaConfig={};
    if (!len(clientId) && !len(clientSecret)
        && expandPath("/") EQ "/var/www/business.roadrunners.run/"
        && fileExists("/var/www/roadrunners.com.br/config/strava.local.cfm")) {
        include "../../../../roadrunners.com.br/config/strava.local.cfm";
        clientId=trim(localStravaConfig.clientId ?: "");
        clientSecret=trim(localStravaConfig.clientSecret ?: "");
    }
    if (!reFind("^[1-9][0-9]*$",clientId) || !len(clientSecret)) return "";
    return "Basic " & toBase64(clientId & ":" & clientSecret,"utf-8");
}

function userManagerStravaRevokeRequest(required string authorization,required string token,required string hint) {
    var reply={};
    cfhttp(method="post",url="https://www.strava.com/oauth/revoke",result="local.reply",
           redirect=false,throwOnError=false,timeout=7,charset="utf-8",getAsBinary="never") {
        cfhttpparam(type="header",name="Authorization",value=arguments.authorization);
        cfhttpparam(type="formfield",name="token",value=arguments.token);
        cfhttpparam(type="formfield",name="token_type_hint",value=arguments.hint);
    }
    // OAuth revocation is idempotent. A 200 with an empty body means accepted,
    // including tokens already invalid. It does not report available capacity.
    return reFind("^200( |$)",reply.statusCode ?: "") GT 0
        && structKeyExists(reply,"fileContent") && !isNull(reply.fileContent)
        && !len(toString(reply.fileContent));
}

// The caller holds the batch advisory lock and the account row lock until commit.
function userManagerStravaRevoke(required numeric userId,required string revision) {
    var source=queryExecute("
        SELECT u.strava_id,concat(u.id,':',u.strava_id,':',u.xmin) AS revision,
               EXISTS (SELECT 1 FROM tb_usuarios other
                       WHERE other.strava_id=u.strava_id AND other.id<>u.id) AS shared,
               coalesce(trim(u.strava_refresh_token),'') AS refresh_value,
               CASE WHEN u.strava_expires_at>extract(epoch FROM clock_timestamp())
                    THEN coalesce(trim(u.strava_access_token),'') ELSE '' END AS access_value
        FROM tb_usuarios u WHERE u.id=:uid AND u.strava_id>0 FOR UPDATE OF u",
        {uid={value=arguments.userId,cfsqltype="cf_sql_integer"}},{timeout=4});
    if (!source.recordCount || compare(source.revision[1],arguments.revision))
        throw(type="UserStrava.Unlink",message="O cadastro mudou. Recarregue a ficha e confira a conexão antes de tentar novamente.");
    if (source.shared[1])
        throw(type="UserStrava.Unlink",message="Outra conta usa o mesmo atleta do Strava. Revise os vínculos antes de revogar o acesso.");

    // The refresh token works even when the short-lived access token has expired.
    var useRefresh=len(source.refresh_value[1]) GT 0;
    var token=useRefresh ? source.refresh_value[1] : source.access_value[1];
    if (!len(token))
        throw(type="UserStrava.Unlink",message="Faltam credenciais para revogar o acesso. O atleta pode removê-lo em Meus aplicativos no Strava.");
    var authorization=userManagerStravaClient();
    if (!len(authorization))
        throw(type="UserStrava.Unlink",message="A revogação do Strava não está configurada. Os dados locais foram preservados.");
    if (!userManagerStravaRevokeRequest(authorization,token,useRefresh ? "refresh_token" : "access_token"))
        throw(type="UserStrava.Unlink",message="O Strava não confirmou a revogação. Os dados locais foram preservados. Tente novamente em instantes.");
    return source.strava_id[1];
}
</cfscript>

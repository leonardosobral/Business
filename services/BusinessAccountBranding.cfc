component output="false" {
    public struct function logos(required array accountIds) {
        var ids = [];
        for (var id in arguments.accountIds) {
            if (!isSimpleValue(id)) continue;
            var key = trim(id & "");
            if (reFind("^[1-9][0-9]{0,18}$", key) && (len(key) LT 19 || compare(key, "9223372036854775807") LTE 0)) {
                arrayAppend(ids, key);
            }
        }
        if (!arrayLen(ids)) return {};

        var profiles = queryNew("id_conta,logo_path");
        try {
            profiles = queryExecute(
                "SELECT profile.id_conta, profile.logo_path
                FROM public.tb_conta_perfis_publicos profile
                JOIN (
                    SELECT DISTINCT CAST(candidate AS bigint) AS id_conta
                    FROM json_array_elements_text(CAST(:ids AS json)) AS authorized(candidate)
                ) accounts ON accounts.id_conta = profile.id_conta
                WHERE profile.logo_path IS NOT NULL",
                {ids: {value: serializeJSON(ids), cfsqltype: "cf_sql_varchar"}},
                {datasource: "runnerhub", timeout: 3}
            );
        } catch (database unavailable) {
            return {};
        }

        var result = {};
        for (var profile in profiles) {
            var path = trim(profile.logo_path & "");
            if (reFind("^/assets/contas/abraceo/[a-z0-9-]+\.(png|jpe?g)$", path) && fileExists(expandPath(path))) {
                result[profile.id_conta & ""] = "https://business.roadrunners.run" & path & "?v=1";
            }
        }
        return result;
    }

    public string function logo(required numeric accountId) {
        return logos([arguments.accountId])[arguments.accountId] ?: "";
    }
}

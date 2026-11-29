<!DOCTYPE html>
<html lang="pt-br">

<cfprocessingdirective pageencoding="utf-8"/>

<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/config-check/"/>

<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin_dev.cfm"/>

<cfset VARIABLES.configCheckLocalConfig = {}/>
<cfset VARIABLES.configCheckLocalPath = expandPath("/config/business.local.cfm")/>
<cfset VARIABLES.configCheckLocalExists = fileExists(VARIABLES.configCheckLocalPath)/>

<cfif VARIABLES.configCheckLocalExists>
  <cfinclude template="../../config/business.local.cfm"/>
  <cfif isDefined("businessLocalConfig") AND isStruct(businessLocalConfig)>
    <cfset VARIABLES.configCheckLocalConfig = duplicate(businessLocalConfig)/>
  <cfelseif structKeyExists(VARIABLES, "businessLocalConfig") AND isStruct(VARIABLES.businessLocalConfig)>
    <cfset VARIABLES.configCheckLocalConfig = duplicate(VARIABLES.businessLocalConfig)/>
  </cfif>
</cfif>

<cfscript>
function configCheckMask(any rawValue) {
    var valueText = "";

    if (isNull(arguments.rawValue)) {
        return "ausente";
    }

    if (!isSimpleValue(arguments.rawValue)) {
        return isStruct(arguments.rawValue) ? structCount(arguments.rawValue) & " campo(s)" : "valor composto";
    }

    valueText = trim(arguments.rawValue & "");
    if (!len(valueText)) {
        return "vazio";
    }

    return "configurado · " & len(valueText) & " chars · sha256:" & left(lCase(hash(valueText, "SHA-256")), 12);
}

function configCheckLooksLikeGoogleApiKey(any rawValue) {
    if (isNull(arguments.rawValue) OR !isSimpleValue(arguments.rawValue)) {
        return false;
    }

    return reFind("^AIza[0-9A-Za-z_-]{35}$", trim(arguments.rawValue & "")) EQ 1;
}

function configCheckStructValue(required struct source, required string keyName) {
    if (structKeyExists(arguments.source, arguments.keyName) AND !isNull(arguments.source[arguments.keyName])) {
        return arguments.source[arguments.keyName];
    }

    return "";
}

function configCheckEnvValue(required any environment, required string keyName) {
    if (structKeyExists(arguments.environment, arguments.keyName) AND !isNull(arguments.environment[arguments.keyName])) {
        return trim(arguments.environment[arguments.keyName] & "");
    }

    return "";
}

function configCheckApplicationValue(required string pathName) {
    var pathParts = listToArray(arguments.pathName, ".");
    var currentValue = APPLICATION;
    var partIndex = 0;

    if (!arrayLen(pathParts)) {
        return "";
    }

    if (lCase(pathParts[1]) EQ "application") {
        arrayDeleteAt(pathParts, 1);
    }

    for (partIndex = 1; partIndex <= arrayLen(pathParts); partIndex++) {
        if (isStruct(currentValue) AND structKeyExists(currentValue, pathParts[partIndex]) AND !isNull(currentValue[pathParts[partIndex]])) {
            currentValue = currentValue[pathParts[partIndex]];
        } else {
            return "";
        }
    }

    return currentValue;
}

function configCheckSourceLabel(required any environment, required struct localConfig, required string keyName, required string envName, string applicationPath = "") {
    var applicationValue = "";

    if (len(arguments.envName) AND len(configCheckEnvValue(arguments.environment, arguments.envName))) {
        return "env";
    }

    if (structKeyExists(arguments.localConfig, arguments.keyName) AND !isNull(arguments.localConfig[arguments.keyName]) AND len(trim(arguments.localConfig[arguments.keyName] & ""))) {
        return "business.local.cfm";
    }

    applicationValue = len(arguments.applicationPath) ? configCheckApplicationValue(arguments.applicationPath) : "";
    if (len(arguments.applicationPath) AND isSimpleValue(applicationValue) AND len(trim(applicationValue & ""))) {
        return "application/default";
    }

    return "ausente";
}

function configCheckSecretSource(required struct localConfig, required string secretRef) {
    if (structKeyExists(arguments.localConfig, "cronSecrets")
        AND isStruct(arguments.localConfig.cronSecrets)
        AND structKeyExists(arguments.localConfig.cronSecrets, arguments.secretRef)
        AND len(trim(arguments.localConfig.cronSecrets[arguments.secretRef] & ""))) {
        return "business.local.cfm";
    }

    if (structKeyExists(APPLICATION, "cronJobs")
        AND isStruct(APPLICATION.cronJobs)
        AND structKeyExists(APPLICATION.cronJobs, "secrets")
        AND isStruct(APPLICATION.cronJobs.secrets)
        AND structKeyExists(APPLICATION.cronJobs.secrets, arguments.secretRef)
        AND len(trim(APPLICATION.cronJobs.secrets[arguments.secretRef] & ""))) {
        return "APPLICATION em memoria";
    }

    return "ausente";
}

function configCheckSecretValue(required struct localConfig, required string secretRef) {
    if (structKeyExists(arguments.localConfig, "cronSecrets")
        AND isStruct(arguments.localConfig.cronSecrets)
        AND structKeyExists(arguments.localConfig.cronSecrets, arguments.secretRef)) {
        return arguments.localConfig.cronSecrets[arguments.secretRef];
    }

    if (structKeyExists(APPLICATION, "cronJobs")
        AND isStruct(APPLICATION.cronJobs)
        AND structKeyExists(APPLICATION.cronJobs, "secrets")
        AND isStruct(APPLICATION.cronJobs.secrets)
        AND structKeyExists(APPLICATION.cronJobs.secrets, arguments.secretRef)) {
        return APPLICATION.cronJobs.secrets[arguments.secretRef];
    }

    return "";
}

function configCheckCfScriptString(required string rawValue) {
    var escapedValue = replace(arguments.rawValue, "##", "####", "all");

    escapedValue = replace(escapedValue, "'", "''", "all");

    return "'" & escapedValue & "'";
}

function configCheckBuildBusinessLocalFile(required struct configData) {
    var jsonText = serializeJSON(arguments.configData);

    return "<cfscript>" & chr(10)
        & "businessLocalConfig = deserializeJSON(" & configCheckCfScriptString(jsonText) & ");" & chr(10)
        & "</cfscript>" & chr(10);
}

function configCheckWriteRecoveryFile(required string fileContent) {
    var recoveryDirectory = getTempDirectory();
    var recoveryPath = "";

    if (right(recoveryDirectory, 1) NEQ "/" AND right(recoveryDirectory, 1) NEQ chr(92)) {
        recoveryDirectory &= "/";
    }

    recoveryPath = recoveryDirectory & "business.local.recovered-" & dateTimeFormat(now(), "yyyymmddHHnnss") & ".cfm";
    fileWrite(recoveryPath, arguments.fileContent, "utf-8");

    return recoveryPath;
}

configCheckEnvironment = createObject("java", "java.lang.System").getenv();
configCheckTransactionalMail = new services.TransactionalMail().configured();
configCheckExpectedKeys = [
    { label = "Evento API token", key = "eventoApiToken", env = "RR_EVENTO_API_TOKEN", app = "APPLICATION.eventoApiToken" },
    { label = "Push public key", key = "pushPublicKey", env = "RR_PUSH_PUBLIC_KEY", app = "APPLICATION.pwaPush.publicKey" },
    { label = "Push private key", key = "pushPrivateKey", env = "RR_PUSH_PRIVATE_KEY", app = "APPLICATION.pwaPush.privateKey" },
    { label = "Push subject", key = "pushSubject", env = "RR_PUSH_SUBJECT", app = "APPLICATION.pwaPush.subject" },
    { label = "Notification dispatch URL", key = "notificationDispatchUrl", env = "RR_NOTIFICATION_DISPATCH_URL", app = "APPLICATION.notificationDispatch.url" },
    { label = "Notification dispatch secret", key = "notificationDispatchSecret", env = "RR_HANDOFF_SECRET", app = "APPLICATION.notificationDispatch.secret" },
    { label = "Notification timeout", key = "notificationDispatchTimeoutSeconds", env = "RR_PUSH_DISPATCH_TIMEOUT_SECONDS", app = "APPLICATION.notificationDispatch.timeoutSeconds" },
    { label = "UptimeRobot API key", key = "uptimeRobotApiKey", env = "UPTIMEROBOT_API_KEY", app = "APPLICATION.uptimeRobot.apiKey" },
    { label = "Foco Competition API token", key = "focoApiToken", env = "", app = "" },
    { label = "YouTube Data API key", key = "youtubeApiKey", env = "", app = "" },
    { label = "Cron runner token", key = "cronRunnerToken", env = "RR_BUSINESS_CRON_RUNNER_TOKEN", app = "APPLICATION.cronJobs.runnerToken" },
    { label = "Cron timeout", key = "cronDefaultTimeoutSeconds", env = "RR_BUSINESS_CRON_TIMEOUT_SECONDS", app = "APPLICATION.cronJobs.defaultTimeoutSeconds" }
];
configCheckExpectedSecrets = listToArray("road_runners_handoff,business_internal,runnerhub_update_feed,runnerhub_youtube,business_youtube,runnerhub_ticketsports,runnerhub_foco_eventos,business_foco_eventos");
configCheckActionNotice = "";
configCheckActionError = "";

if (!structKeyExists(SESSION, "businessConfigCheckCsrf") || !len(trim(SESSION.businessConfigCheckCsrf & ""))) {
    SESSION.businessConfigCheckCsrf = lCase(hash(createUUID() & now() & getTickCount(), "SHA-256"));
}
configCheckCsrf = SESSION.businessConfigCheckCsrf;

if (structKeyExists(FORM, "acao") && FORM.acao EQ "salvar_foco_config") {
    try {
        configCheckPostedCsrf = structKeyExists(FORM, "config_check_csrf") ? trim(FORM.config_check_csrf & "") : "";
        configCheckPostedFocoApiToken = structKeyExists(FORM, "foco_api_token") ? trim(FORM.foco_api_token & "") : "";
        configCheckPostedFocoJobToken = structKeyExists(FORM, "foco_job_token") ? trim(FORM.foco_job_token & "") : "";
        configCheckCurrentFocoApiToken = configCheckStructValue(VARIABLES.configCheckLocalConfig, "focoApiToken");
        configCheckCurrentFocoJobToken = (
            structKeyExists(VARIABLES.configCheckLocalConfig, "cronSecrets")
            && isStruct(VARIABLES.configCheckLocalConfig.cronSecrets)
        ) ? configCheckStructValue(VARIABLES.configCheckLocalConfig.cronSecrets, "business_foco_eventos") : "";
        configCheckLegacyFocoJobToken = (
            structKeyExists(VARIABLES.configCheckLocalConfig, "cronSecrets")
            && isStruct(VARIABLES.configCheckLocalConfig.cronSecrets)
        ) ? configCheckStructValue(VARIABLES.configCheckLocalConfig.cronSecrets, "runnerhub_foco_eventos") : "";

        if (!len(configCheckPostedCsrf) || configCheckPostedCsrf NEQ configCheckCsrf) {
            throw(message = "A sessao do formulario expirou. Recarregue a pagina e tente novamente.");
        }
        if (!len(configCheckPostedFocoApiToken) && !len(configCheckCurrentFocoApiToken)) {
            throw(message = "Informe o token da Competition API da Foco.");
        }
        configCheckConfigToPersist = duplicate(VARIABLES.configCheckLocalConfig);
        configCheckConfigToPersist.cronSecrets = (
            structKeyExists(configCheckConfigToPersist, "cronSecrets")
            && isStruct(configCheckConfigToPersist.cronSecrets)
        ) ? duplicate(configCheckConfigToPersist.cronSecrets) : {};

        if (len(configCheckPostedFocoApiToken)) {
            configCheckConfigToPersist.focoApiToken = configCheckPostedFocoApiToken;
        }
        if (len(configCheckPostedFocoJobToken)) {
            configCheckConfigToPersist.cronSecrets.business_foco_eventos = configCheckPostedFocoJobToken;
        } else if (!len(configCheckCurrentFocoJobToken)) {
            configCheckConfigToPersist.cronSecrets.business_foco_eventos = len(configCheckLegacyFocoJobToken)
                ? configCheckLegacyFocoJobToken
                : lCase(hash(createUUID() & now() & getTickCount() & rand(), "SHA-256"));
        }

        configCheckBackupPath = VARIABLES.configCheckLocalPath & ".bak-" & dateTimeFormat(now(), "yyyymmddHHnnss");
        configCheckFileContent = configCheckBuildBusinessLocalFile(configCheckConfigToPersist);

        if (fileExists(VARIABLES.configCheckLocalPath)) {
            try {
                fileCopy(VARIABLES.configCheckLocalPath, configCheckBackupPath);
            } catch (any configCheckFocoBackupError) {
                configCheckRecoveredPath = configCheckWriteRecoveryFile(configCheckFileContent);
                throw(message = "O backup falhou e a configuracao nao foi alterada. Arquivo de recuperacao: " & configCheckRecoveredPath & ".");
            }
        }

        try {
            fileWrite(VARIABLES.configCheckLocalPath, configCheckFileContent, "utf-8");
        } catch (any configCheckFocoWriteError) {
            configCheckRecoveredPath = configCheckWriteRecoveryFile(configCheckFileContent);
            throw(message = "Nao foi possivel gravar business.local.cfm. Arquivo de recuperacao: " & configCheckRecoveredPath & ".");
        }

        VARIABLES.configCheckLocalConfig = duplicate(configCheckConfigToPersist);
        VARIABLES.configCheckLocalExists = true;
        configCheckActionNotice = "Configuracao da Foco salva. O endpoint e o cron ja podem usar os novos valores, sem reiniciar o ColdFusion.";
    } catch (any configCheckFocoPersistError) {
        configCheckActionError = configCheckFocoPersistError.message;
    }
}

if (structKeyExists(FORM, "acao") && FORM.acao EQ "salvar_youtube_config") {
    try {
        configCheckPostedCsrf = structKeyExists(FORM, "config_check_csrf") ? trim(FORM.config_check_csrf & "") : "";
        configCheckPostedYoutubeApiKey = structKeyExists(FORM, "youtube_api_key") ? trim(FORM.youtube_api_key & "") : "";
        configCheckPostedYoutubeJobToken = structKeyExists(FORM, "youtube_job_token") ? trim(FORM.youtube_job_token & "") : "";
        configCheckCurrentYoutubeApiKey = configCheckStructValue(VARIABLES.configCheckLocalConfig, "youtubeApiKey");
        configCheckCurrentYoutubeJobToken = (
            structKeyExists(VARIABLES.configCheckLocalConfig, "cronSecrets")
            && isStruct(VARIABLES.configCheckLocalConfig.cronSecrets)
        ) ? configCheckStructValue(VARIABLES.configCheckLocalConfig.cronSecrets, "business_youtube") : "";
        configCheckLegacyYoutubeJobToken = (
            structKeyExists(VARIABLES.configCheckLocalConfig, "cronSecrets")
            && isStruct(VARIABLES.configCheckLocalConfig.cronSecrets)
        ) ? configCheckStructValue(VARIABLES.configCheckLocalConfig.cronSecrets, "runnerhub_youtube") : "";

        if (!len(configCheckPostedCsrf) || configCheckPostedCsrf NEQ configCheckCsrf) {
            throw(message = "A sessao do formulario expirou. Recarregue a pagina e tente novamente.");
        }
        if (!len(configCheckPostedYoutubeApiKey) && !len(configCheckCurrentYoutubeApiKey)) {
            throw(message = "Informe a chave da YouTube Data API.");
        }
        if (len(configCheckPostedYoutubeApiKey) && !configCheckLooksLikeGoogleApiKey(configCheckPostedYoutubeApiKey)) {
            throw(message = "A chave informada nao tem o formato de uma Google API key. Ela deve iniciar com AIza e ter 39 caracteres. Nao use aqui a chave privada business_youtube.");
        }

        configCheckConfigToPersist = duplicate(VARIABLES.configCheckLocalConfig);
        configCheckConfigToPersist.cronSecrets = (
            structKeyExists(configCheckConfigToPersist, "cronSecrets")
            && isStruct(configCheckConfigToPersist.cronSecrets)
        ) ? duplicate(configCheckConfigToPersist.cronSecrets) : {};

        if (len(configCheckPostedYoutubeApiKey)) {
            configCheckConfigToPersist.youtubeApiKey = configCheckPostedYoutubeApiKey;
        }
        if (len(configCheckPostedYoutubeJobToken)) {
            configCheckConfigToPersist.cronSecrets.business_youtube = configCheckPostedYoutubeJobToken;
        } else if (!len(configCheckCurrentYoutubeJobToken)) {
            configCheckConfigToPersist.cronSecrets.business_youtube = len(configCheckLegacyYoutubeJobToken)
                ? configCheckLegacyYoutubeJobToken
                : lCase(hash(createUUID() & now() & getTickCount() & rand(), "SHA-256"));
        }

        configCheckBackupPath = VARIABLES.configCheckLocalPath & ".bak-" & dateTimeFormat(now(), "yyyymmddHHnnss");
        configCheckFileContent = configCheckBuildBusinessLocalFile(configCheckConfigToPersist);

        if (fileExists(VARIABLES.configCheckLocalPath)) {
            try {
                fileCopy(VARIABLES.configCheckLocalPath, configCheckBackupPath);
            } catch (any configCheckYoutubeBackupError) {
                configCheckRecoveredPath = configCheckWriteRecoveryFile(configCheckFileContent);
                throw(message = "O backup falhou e a configuracao nao foi alterada. Arquivo de recuperacao: " & configCheckRecoveredPath & ".");
            }
        }

        try {
            fileWrite(VARIABLES.configCheckLocalPath, configCheckFileContent, "utf-8");
        } catch (any configCheckYoutubeWriteError) {
            configCheckRecoveredPath = configCheckWriteRecoveryFile(configCheckFileContent);
            throw(message = "Nao foi possivel gravar business.local.cfm. Arquivo de recuperacao: " & configCheckRecoveredPath & ".");
        }

        VARIABLES.configCheckLocalConfig = duplicate(configCheckConfigToPersist);
        VARIABLES.configCheckLocalExists = true;
        configCheckActionNotice = "Configuracao do YouTube salva. O endpoint e o cron ja podem usar os novos valores, sem reiniciar o ColdFusion.";
    } catch (any configCheckYoutubePersistError) {
        configCheckActionError = configCheckYoutubePersistError.message;
    }
}

if (structKeyExists(FORM, "acao") AND FORM.acao EQ "persistir_cron_memory") {
    try {
        configCheckConfigToPersist = duplicate(VARIABLES.configCheckLocalConfig);
        configCheckBackupPath = VARIABLES.configCheckLocalPath & ".bak-" & dateTimeFormat(now(), "yyyymmddHHnnss");
        configCheckFileContent = "";

        if (!structKeyExists(APPLICATION, "cronJobs") OR !isStruct(APPLICATION.cronJobs)) {
            throw(message = "APPLICATION.cronJobs nao esta carregado.");
        }

        if (structKeyExists(APPLICATION.cronJobs, "runnerToken") AND len(trim(APPLICATION.cronJobs.runnerToken & ""))) {
            configCheckConfigToPersist.cronRunnerToken = trim(APPLICATION.cronJobs.runnerToken & "");
        }

        if (structKeyExists(APPLICATION.cronJobs, "defaultTimeoutSeconds") AND val(APPLICATION.cronJobs.defaultTimeoutSeconds) GT 0) {
            configCheckConfigToPersist.cronDefaultTimeoutSeconds = val(APPLICATION.cronJobs.defaultTimeoutSeconds);
        }

        configCheckConfigToPersist.cronSecrets = structKeyExists(configCheckConfigToPersist, "cronSecrets")
            AND isStruct(configCheckConfigToPersist.cronSecrets)
            ? duplicate(configCheckConfigToPersist.cronSecrets)
            : {};

        if (structKeyExists(APPLICATION.cronJobs, "secrets") AND isStruct(APPLICATION.cronJobs.secrets)) {
            for (secretRef in APPLICATION.cronJobs.secrets) {
                if (isSimpleValue(APPLICATION.cronJobs.secrets[secretRef]) AND len(trim(APPLICATION.cronJobs.secrets[secretRef] & ""))) {
                    configCheckConfigToPersist.cronSecrets[secretRef] = trim(APPLICATION.cronJobs.secrets[secretRef] & "");
                }
            }
        }

        if (!structCount(configCheckConfigToPersist.cronSecrets)) {
            throw(message = "Nenhum cron secret encontrado em APPLICATION para persistir.");
        }

        configCheckFileContent = configCheckBuildBusinessLocalFile(configCheckConfigToPersist);

        if (fileExists(VARIABLES.configCheckLocalPath)) {
            try {
                fileCopy(VARIABLES.configCheckLocalPath, configCheckBackupPath);
            } catch (any configCheckBackupError) {
                configCheckRecoveredPath = configCheckWriteRecoveryFile(configCheckFileContent);
                throw(message = "Backup falhou e nada foi gravado em config. Arquivo recuperado gerado em " & configCheckRecoveredPath & ". Erro original: " & configCheckBackupError.message);
            }
        }

        try {
            fileWrite(VARIABLES.configCheckLocalPath, configCheckFileContent, "utf-8");
        } catch (any configCheckWriteError) {
            configCheckRecoveredPath = configCheckWriteRecoveryFile(configCheckFileContent);
            throw(message = "Backup criado, mas a gravacao do arquivo local falhou. Arquivo recuperado gerado em " & configCheckRecoveredPath & ". Erro original: " & configCheckWriteError.message);
        }

        VARIABLES.configCheckLocalConfig = duplicate(configCheckConfigToPersist);
        VARIABLES.configCheckLocalExists = true;
        configCheckActionNotice = "Cron salvo em business.local.cfm com backup em " & configCheckBackupPath & ".";
    } catch (any configCheckPersistError) {
        configCheckActionError = configCheckPersistError.message;
    }
}

configCheckLocalKeys = structKeyList(VARIABLES.configCheckLocalConfig);
configCheckApplicationCronSecrets = structKeyExists(APPLICATION, "cronJobs")
    AND isStruct(APPLICATION.cronJobs)
    AND structKeyExists(APPLICATION.cronJobs, "secrets")
    AND isStruct(APPLICATION.cronJobs.secrets)
    ? structKeyList(APPLICATION.cronJobs.secrets)
    : "";
configCheckMemoryOnlySecrets = [];

for (secretRef in configCheckExpectedSecrets) {
    configCheckLocalSecretValue = structKeyExists(VARIABLES.configCheckLocalConfig, "cronSecrets")
        AND isStruct(VARIABLES.configCheckLocalConfig.cronSecrets)
        AND structKeyExists(VARIABLES.configCheckLocalConfig.cronSecrets, secretRef)
        ? trim(VARIABLES.configCheckLocalConfig.cronSecrets[secretRef] & "")
        : "";
    configCheckAppSecretValue = structKeyExists(APPLICATION, "cronJobs")
        AND isStruct(APPLICATION.cronJobs)
        AND structKeyExists(APPLICATION.cronJobs, "secrets")
        AND isStruct(APPLICATION.cronJobs.secrets)
        AND structKeyExists(APPLICATION.cronJobs.secrets, secretRef)
        ? trim(APPLICATION.cronJobs.secrets[secretRef] & "")
        : "";

    if (!len(configCheckLocalSecretValue) AND len(configCheckAppSecretValue)) {
        arrayAppend(configCheckMemoryOnlySecrets, secretRef);
    }
}
</cfscript>

<cfset qConfigCheckCronJobs = queryNew("id_cron_job,nome,projeto,ambiente,endpoint_url,auth_mode,secret_ref,ativo,last_status,last_http_status,last_error,next_run_at")/>
<cfset VARIABLES.configCheckCronJobsError = ""/>
<cftry>
  <cfquery name="qConfigCheckCronJobs">
    SELECT id_cron_job,
           nome,
           projeto,
           ambiente,
           endpoint_url,
           auth_mode,
           coalesce(secret_ref, '') AS secret_ref,
           ativo,
           coalesce(last_status, '') AS last_status,
           last_http_status,
           coalesce(last_error, '') AS last_error,
           next_run_at
    FROM tb_cron_jobs
    WHERE auth_mode <> 'none'
       OR coalesce(secret_ref, '') <> ''
    ORDER BY ativo DESC, projeto, ambiente, nome
  </cfquery>
  <cfcatch type="any">
    <cfset VARIABLES.configCheckCronJobsError = cfcatch.message/>
  </cfcatch>
</cftry>

<cfset VARIABLES.configCheckAdsPaymentStatus = {
  configured = false,
  enabled = false,
  ready = false,
  mode = "indisponivel",
  errorCode = "component_unavailable",
  endpointAllowed = false,
  webhookRegistered = false,
  checkoutEnabled = false
}/>
<cfset VARIABLES.configCheckAdsPaymentError = ""/>
<cfset qConfigCheckAdsPaymentDatabase = queryNew("database_role,functions_available,runner_execute,runner_direct_dml")/>
<cfset VARIABLES.configCheckAdsPaymentJobRegistered = false/>
<cfset VARIABLES.configCheckAdsPaymentJobActive = false/>
<cfset VARIABLES.configCheckAdsPaymentJobStatus = ""/>

<cfloop query="qConfigCheckCronJobs">
  <cfif qConfigCheckCronJobs.endpoint_url EQ
      "https://business.roadrunners.run/api/ads/payments/reconcile.cfm">
    <cfset VARIABLES.configCheckAdsPaymentJobRegistered = true/>
    <cfset VARIABLES.configCheckAdsPaymentJobActive = qConfigCheckCronJobs.ativo/>
    <cfset VARIABLES.configCheckAdsPaymentJobStatus = qConfigCheckCronJobs.last_status & ""/>
  </cfif>
</cfloop>

<cftry>
  <cfset VARIABLES.configCheckAdsPaymentClient = createObject(
    "component",
    "ads.components.PagarMeClient"
  ).init()/>
  <cfset VARIABLES.configCheckAdsPaymentStatus = VARIABLES.configCheckAdsPaymentClient.getStatus()/>

  <cfquery name="qConfigCheckAdsPaymentDatabase" datasource="runnerhub">
    WITH required_functions(signature) AS (
      VALUES
        ('ads.create_payment_intent(bigint,integer,bigint,character,text,timestamp with time zone)'),
        ('ads.attach_payment_checkout(uuid,text,text,text)'),
        ('ads.record_payment_event(text,text,text,text,text,uuid,text,timestamp with time zone)'),
        ('ads.complete_payment_event(uuid,text,text)'),
        ('ads.list_payment_intents_for_reconciliation(integer,timestamp with time zone)'),
        ('ads.transition_payment_intent(uuid,text,text,text,text,text)'),
        ('ads.confirm_payment_credit(uuid,text,text,text,bigint,character,text)'),
        ('ads.reverse_payment_credit(uuid,text,text,integer,text)')
    ),
    function_state AS (
      SELECT bool_and(to_regprocedure(required.signature) IS NOT NULL) AS functions_available,
             bool_and(coalesce(has_function_privilege(
               current_user,
               to_regprocedure(required.signature),
               'EXECUTE'
             ), false)) AS runner_execute
      FROM required_functions required
    ),
    dml_state AS (
      SELECT bool_or(
        coalesce(has_table_privilege(current_user, to_regclass(table_name), 'INSERT'), false)
        OR coalesce(has_table_privilege(current_user, to_regclass(table_name), 'UPDATE'), false)
        OR coalesce(has_table_privilege(current_user, to_regclass(table_name), 'DELETE'), false)
      ) AS runner_direct_dml
      FROM (VALUES
        ('ads.payment_intents'),
        ('ads.payment_events'),
        ('ads.account_balances'),
        ('ads.credit_ledger'),
        ('ads.account_financial_holds')
      ) sensitive(table_name)
    )
    SELECT current_user AS database_role,
           function_state.functions_available,
           function_state.runner_execute,
           dml_state.runner_direct_dml
    FROM function_state
    CROSS JOIN dml_state
  </cfquery>

  <cfcatch type="any">
    <cfset VARIABLES.configCheckAdsPaymentError = cfcatch.message/>
  </cfcatch>
</cftry>

<cfinclude template="../../includes/estrutura/head.cfm"/>

<body data-mdb-theme="dark" class="bg-dark-subtle">

  <cfinclude template="../../includes/estrutura/header.cfm"/>

  <main style="margin-top: -55px;">
    <div class="container-fluid px-4">
      <section class="py-5">
        <div class="d-flex flex-column flex-lg-row justify-content-between align-items-lg-end gap-3 mb-4">
          <div>
            <div class="text-warning text-uppercase small fw-bold">Administracao</div>
            <h1 class="h3 mb-1">Diagnostico de configuracao</h1>
            <p class="text-muted mb-0">Mostra presenca, fonte, tamanho e hash curto dos valores carregados. Segredos nao sao exibidos em texto puro.</p>
          </div>
          <div class="d-flex flex-wrap gap-2">
            <a class="btn btn-outline-light btn-sm" href="/?resetApp">Recarregar APPLICATION</a>
            <a class="btn btn-warning btn-sm" href="/administracao/cron-jobs/">Cron Jobs</a>
          </div>
        </div>

        <cfif len(configCheckActionNotice)>
          <cfoutput><div class="alert alert-success">#encodeForHTML(configCheckActionNotice)#</div></cfoutput>
        </cfif>
        <cfif len(configCheckActionError)>
          <cfoutput><div class="alert alert-danger">#encodeForHTML(configCheckActionError)#</div></cfoutput>
        </cfif>

        <div class="row g-3 mb-4">
          <div class="col-md-4">
            <div class="card shadow-0 h-100">
              <div class="card-body">
                <div class="text-muted small text-uppercase fw-bold mb-2">Arquivo local</div>
                <div class="h5 mb-1"><cfoutput>#VARIABLES.configCheckLocalExists ? "Encontrado" : "Nao encontrado"#</cfoutput></div>
                <div class="small text-muted text-break"><cfoutput>#encodeForHTML(VARIABLES.configCheckLocalPath)#</cfoutput></div>
              </div>
            </div>
          </div>
          <div class="col-md-4">
            <div class="card shadow-0 h-100">
              <div class="card-body">
                <div class="text-muted small text-uppercase fw-bold mb-2">Chaves no arquivo</div>
                <div class="h5 mb-1"><cfoutput>#structCount(VARIABLES.configCheckLocalConfig)#</cfoutput></div>
                <div class="small text-muted text-break"><cfoutput>#encodeForHTML(configCheckLocalKeys)#</cfoutput></div>
              </div>
            </div>
          </div>
          <div class="col-md-4">
            <div class="card shadow-0 h-100">
              <div class="card-body">
                <div class="text-muted small text-uppercase fw-bold mb-2">Cron em memoria</div>
                <div class="h5 mb-1">
                  <cfoutput>#structKeyExists(APPLICATION, "cronJobs") AND structKeyExists(APPLICATION.cronJobs, "enabled") AND APPLICATION.cronJobs.enabled ? "Habilitado" : "Desabilitado"#</cfoutput>
                </div>
                <div class="small text-muted text-break">Secrets: <cfoutput>#encodeForHTML(configCheckApplicationCronSecrets)#</cfoutput></div>
              </div>
            </div>
          </div>
        </div>

        <div class="card shadow-0 mb-4">
          <div class="card-body">
            <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
              <div>
                <h2 class="h5 mb-1">Pagamentos de publicidade</h2>
                <p class="text-muted small mb-0">Diagnostico sanitizado do Pagar.me, rotas, job e contrato PostgreSQL. Nenhuma chave e exibida.</p>
              </div>
              <a class="btn btn-sm btn-outline-warning" href="/ads/">Abrir Publicidade</a>
            </div>
            <div class="row g-3">
              <div class="col-6 col-xl-3">
                <div class="border rounded p-3 h-100">
                  <div class="small text-muted">Configuracao presente</div>
                  <div class="fw-bold"><cfoutput>#VARIABLES.configCheckAdsPaymentStatus.configured ? "Sim" : "Nao"#</cfoutput></div>
                </div>
              </div>
              <div class="col-6 col-xl-3">
                <div class="border rounded p-3 h-100">
                  <div class="small text-muted">Modo Pagar.me</div>
                  <div class="fw-bold"><cfoutput>#encodeForHTML(VARIABLES.configCheckAdsPaymentStatus.mode)#</cfoutput></div>
                </div>
              </div>
              <div class="col-6 col-xl-3">
                <div class="border rounded p-3 h-100">
                  <div class="small text-muted">Endpoint permitido</div>
                  <div class="fw-bold"><cfoutput>#VARIABLES.configCheckAdsPaymentStatus.endpointAllowed ? "Sim" : "Nao"#</cfoutput></div>
                </div>
              </div>
              <div class="col-6 col-xl-3">
                <div class="border rounded p-3 h-100">
                  <div class="small text-muted">Checkout habilitado</div>
                  <div class="fw-bold"><cfoutput>#VARIABLES.configCheckAdsPaymentStatus.checkoutEnabled ? "Sim" : "Nao"#</cfoutput></div>
                </div>
              </div>
              <div class="col-6 col-xl-3">
                <div class="border rounded p-3 h-100">
                  <div class="small text-muted">Webhook registrado</div>
                  <div class="fw-bold"><cfoutput>#VARIABLES.configCheckAdsPaymentStatus.webhookRegistered ? "Confirmado" : "Pendente"#</cfoutput></div>
                </div>
              </div>
              <div class="col-6 col-xl-3">
                <div class="border rounded p-3 h-100">
                  <div class="small text-muted">Job de reconciliacao</div>
                  <div class="fw-bold">
                    <cfoutput>#VARIABLES.configCheckAdsPaymentJobRegistered ? (VARIABLES.configCheckAdsPaymentJobActive ? "Ativo" : "Inativo") : "Ausente"#</cfoutput>
                  </div>
                </div>
              </div>
              <div class="col-6 col-xl-3">
                <div class="border rounded p-3 h-100">
                  <div class="small text-muted">Funcoes SQL / EXECUTE</div>
                  <div class="fw-bold">
                    <cfif qConfigCheckAdsPaymentDatabase.recordcount>
                      <cfoutput>#qConfigCheckAdsPaymentDatabase.functions_available AND qConfigCheckAdsPaymentDatabase.runner_execute ? "OK" : "Pendente"#</cfoutput>
                    <cfelse>Pendente</cfif>
                  </div>
                </div>
              </div>
              <div class="col-6 col-xl-3">
                <div class="border rounded p-3 h-100">
                  <div class="small text-muted">Role runner / DML direto</div>
                  <div class="fw-bold">
                    <cfif qConfigCheckAdsPaymentDatabase.recordcount>
                      <cfoutput>#encodeForHTML(qConfigCheckAdsPaymentDatabase.database_role)# · #qConfigCheckAdsPaymentDatabase.runner_direct_dml ? "Bloquear" : "Nenhum"#</cfoutput>
                    <cfelse>Pendente</cfif>
                  </div>
                </div>
              </div>
            </div>
            <cfif len(VARIABLES.configCheckAdsPaymentError)>
              <div class="alert alert-warning small mt-3 mb-0">Contrato de pagamentos ainda indisponivel neste ambiente.</div>
            <cfelseif len(VARIABLES.configCheckAdsPaymentStatus.errorCode)>
              <div class="small text-muted mt-3">Estado local: <cfoutput>#encodeForHTML(VARIABLES.configCheckAdsPaymentStatus.errorCode)#</cfoutput>.</div>
            </cfif>
          </div>
        </div>

        <div class="card shadow-0 mb-4">
          <div class="card-body">
            <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
              <div>
                <h2 class="h5 mb-1">Integração Foco Radical</h2>
                <p class="text-muted small mb-0">Grava os tokens no arquivo privado do Business. Os valores atuais nunca são exibidos e campos vazios preservam a configuração existente.</p>
              </div>
              <div class="small text-muted">
                API: <cfoutput>#encodeForHTML(configCheckMask(configCheckStructValue(VARIABLES.configCheckLocalConfig, "focoApiToken")))#</cfoutput><br>
                Bearer: <cfoutput>#encodeForHTML(configCheckMask(configCheckSecretValue(VARIABLES.configCheckLocalConfig, "business_foco_eventos")))#</cfoutput>
              </div>
            </div>
            <form method="post" autocomplete="off">
              <input type="hidden" name="acao" value="salvar_foco_config">
              <input type="hidden" name="config_check_csrf" value="<cfoutput>#encodeForHTMLAttribute(configCheckCsrf)#</cfoutput>">
              <div class="row g-3">
                <div class="col-lg-5">
                  <label class="form-label" for="configCheckFocoApiToken">Token da Competition API da Foco</label>
                  <input class="form-control" id="configCheckFocoApiToken" name="foco_api_token" type="password" autocomplete="new-password" placeholder="Deixe vazio para manter o atual">
                </div>
                <div class="col-lg-5">
                  <label class="form-label" for="configCheckFocoJobToken">Token Bearer do endpoint Business</label>
                  <input class="form-control" id="configCheckFocoJobToken" name="foco_job_token" type="password" autocomplete="new-password" placeholder="Vazio mantém ou gera um token seguro">
                </div>
                <div class="col-lg-2 d-flex align-items-end">
                  <button class="btn btn-warning w-100" type="submit">Salvar configuração</button>
                </div>
              </div>
            </form>
          </div>
        </div>

        <div class="card shadow-0 mb-4">
          <div class="card-body">
            <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
              <div>
                <h2 class="h5 mb-1">Integração YouTube</h2>
                <p class="text-muted small mb-0">Configura a YouTube Data API e o Bearer do importador no arquivo privado. Campos vazios preservam os valores existentes.</p>
              </div>
              <div class="small text-muted">
                API: <cfoutput>#encodeForHTML(configCheckMask(configCheckStructValue(VARIABLES.configCheckLocalConfig, "youtubeApiKey")))#</cfoutput><br>
                Formato Google:
                <cfif configCheckLooksLikeGoogleApiKey(configCheckStructValue(VARIABLES.configCheckLocalConfig, "youtubeApiKey"))>
                  <span class="text-success">válido</span>
                <cfelse>
                  <span class="text-danger">inválido</span>
                </cfif><br>
                Chave do job: <cfoutput>#encodeForHTML(configCheckMask(configCheckSecretValue(VARIABLES.configCheckLocalConfig, "business_youtube")))#</cfoutput>
              </div>
            </div>
            <form method="post" autocomplete="off">
              <input type="hidden" name="acao" value="salvar_youtube_config">
              <input type="hidden" name="config_check_csrf" value="<cfoutput>#encodeForHTMLAttribute(configCheckCsrf)#</cfoutput>">
              <div class="row g-3">
                <div class="col-lg-5">
                  <label class="form-label" for="configCheckYoutubeApiKey">Chave da YouTube Data API v3</label>
                  <input class="form-control" id="configCheckYoutubeApiKey" name="youtube_api_key" type="password" autocomplete="new-password" placeholder="Deixe vazio para manter a atual">
                </div>
                <div class="col-lg-5">
                  <label class="form-label" for="configCheckYoutubeJobToken">Chave privada do endpoint Business</label>
                  <input class="form-control" id="configCheckYoutubeJobToken" name="youtube_job_token" type="password" autocomplete="new-password" placeholder="Vazio mantém ou gera um token seguro">
                </div>
                <div class="col-lg-2 d-flex align-items-end">
                  <button class="btn btn-warning w-100" type="submit">Salvar configuração</button>
                </div>
              </div>
            </form>
          </div>
        </div>

        <div class="card shadow-0 mb-4">
          <div class="card-body">
            <h2 class="h5 mb-3">Valores principais</h2>
            <p class="small">
              <strong>API transacional da Brevo</strong> · <cfif configCheckTransactionalMail>Configurada<cfelse>Configuração privada ausente ou inválida</cfif>
            </p>
            <div class="table-responsive">
              <table class="table table-sm align-middle mb-0">
                <thead>
                  <tr>
                    <th>Item</th>
                    <th>Fonte provavel</th>
                    <th>Env</th>
                    <th>business.local.cfm</th>
                    <th>APPLICATION</th>
                  </tr>
                </thead>
                <tbody>
                  <cfloop array="#configCheckExpectedKeys#" index="configItem">
                    <cfoutput>
                      <tr>
                        <td>
                          <div class="fw-semibold">#encodeForHTML(configItem.label)#</div>
                          <div class="small text-muted">#encodeForHTML(configItem.key)#</div>
                        </td>
                        <td>#encodeForHTML(configCheckSourceLabel(configCheckEnvironment, VARIABLES.configCheckLocalConfig, configItem.key, configItem.env, configItem.app))#</td>
                        <td>
                          <div class="small text-muted">#encodeForHTML(configItem.env)#</div>
                          #encodeForHTML(configCheckMask(configCheckEnvValue(configCheckEnvironment, configItem.env)))#
                        </td>
                        <td>#encodeForHTML(configCheckMask(configCheckStructValue(VARIABLES.configCheckLocalConfig, configItem.key)))#</td>
                        <td>
                          <cfif len(configItem.app)>
                            <div class="small text-muted">#encodeForHTML(configItem.app)#</div>
                            #encodeForHTML(configCheckMask(configCheckApplicationValue(configItem.app)))#
                          <cfelse>
                            <span class="text-muted">nao armazenado em APPLICATION</span>
                          </cfif>
                        </td>
                      </tr>
                    </cfoutput>
                  </cfloop>
                </tbody>
              </table>
            </div>
          </div>
        </div>

        <div class="card shadow-0 mb-4">
          <div class="card-body">
            <h2 class="h5 mb-3">Cron secrets</h2>
            <p class="text-muted small mb-3">Estes sao os segredos esperados por jobs com <code>auth_mode = hmac_sha256</code>, bearer ou API key. O valor exibido e mascarado.</p>
            <cfif arrayLen(configCheckMemoryOnlySecrets)>
              <div class="alert alert-warning">
                <div class="d-flex flex-column flex-xl-row align-items-xl-center justify-content-between gap-3">
                  <div>
                    Existem secrets apenas em <code>APPLICATION</code>, sem valor no arquivo local:
                    <cfoutput>#encodeForHTML(arrayToList(configCheckMemoryOnlySecrets, ", "))#</cfoutput>.
                    Isso indica memoria carregada antes da ultima alteracao do arquivo ou de um reset da aplicacao.
                  </div>
                  <form method="post" class="m-0">
                    <input type="hidden" name="acao" value="persistir_cron_memory">
                    <button type="submit" class="btn btn-warning btn-sm">Salvar cron da memoria no arquivo</button>
                  </form>
                </div>
              </div>
            </cfif>
            <div class="table-responsive">
              <table class="table table-sm align-middle mb-0">
                <thead>
                  <tr>
                    <th>secret_ref</th>
                    <th>Fonte resolvida</th>
                    <th>Valor resolvido</th>
                    <th>No arquivo local</th>
                    <th>No APPLICATION em memoria</th>
                  </tr>
                </thead>
                <tbody>
                  <cfloop array="#configCheckExpectedSecrets#" index="secretRef">
                    <cfset VARIABLES.configCheckLocalSecret = structKeyExists(VARIABLES.configCheckLocalConfig, "cronSecrets") AND isStruct(VARIABLES.configCheckLocalConfig.cronSecrets) ? configCheckStructValue(VARIABLES.configCheckLocalConfig.cronSecrets, secretRef) : ""/>
                    <cfset VARIABLES.configCheckAppSecret = structKeyExists(APPLICATION, "cronJobs") AND isStruct(APPLICATION.cronJobs) AND structKeyExists(APPLICATION.cronJobs, "secrets") AND isStruct(APPLICATION.cronJobs.secrets) ? configCheckStructValue(APPLICATION.cronJobs.secrets, secretRef) : ""/>
                    <cfoutput>
                      <tr>
                        <td class="fw-semibold">#encodeForHTML(secretRef)#</td>
                        <td>#encodeForHTML(configCheckSecretSource(VARIABLES.configCheckLocalConfig, secretRef))#</td>
                        <td>#encodeForHTML(configCheckMask(configCheckSecretValue(VARIABLES.configCheckLocalConfig, secretRef)))#</td>
                        <td>#encodeForHTML(configCheckMask(VARIABLES.configCheckLocalSecret))#</td>
                        <td>#encodeForHTML(configCheckMask(VARIABLES.configCheckAppSecret))#</td>
                      </tr>
                    </cfoutput>
                  </cfloop>
                </tbody>
              </table>
            </div>
          </div>
        </div>

        <div class="card shadow-0 mb-4">
          <div class="card-body">
            <h2 class="h5 mb-3">Jobs que dependem de segredo</h2>
            <p class="text-muted small mb-3">Mostra todos os jobs com <code>auth_mode</code> diferente de <code>none</code> ou com <code>secret_ref</code> preenchido.</p>
            <cfif len(VARIABLES.configCheckCronJobsError)>
              <div class="alert alert-warning mb-0">
                Nao foi possivel consultar <code>tb_cron_jobs</code>: <cfoutput>#encodeForHTML(VARIABLES.configCheckCronJobsError)#</cfoutput>
              </div>
            <cfelseif qConfigCheckCronJobs.recordcount>
              <div class="table-responsive">
                <table class="table table-sm align-middle mb-0">
                  <thead>
                    <tr>
                      <th>Job</th>
                      <th>Auth</th>
                      <th>secret_ref</th>
                      <th>Fonte resolvida</th>
                      <th>Status</th>
                      <th>Proxima</th>
                    </tr>
                  </thead>
                  <tbody>
                    <cfoutput query="qConfigCheckCronJobs">
                      <tr>
                        <td>
                          <div class="fw-semibold">#encodeForHTML(qConfigCheckCronJobs.nome)#</div>
                          <div class="small text-muted">###qConfigCheckCronJobs.id_cron_job# · #encodeForHTML(qConfigCheckCronJobs.projeto)#/#encodeForHTML(qConfigCheckCronJobs.ambiente)# · <cfif qConfigCheckCronJobs.ativo>ativo<cfelse>inativo</cfif></div>
                        </td>
                        <td>#encodeForHTML(qConfigCheckCronJobs.auth_mode)#</td>
                        <td><cfif len(trim(qConfigCheckCronJobs.secret_ref))>#encodeForHTML(qConfigCheckCronJobs.secret_ref)#<cfelse><span class="text-muted">sem secret_ref</span></cfif></td>
                        <td>
                          <cfif len(trim(qConfigCheckCronJobs.secret_ref))>
                            #encodeForHTML(configCheckSecretSource(VARIABLES.configCheckLocalConfig, qConfigCheckCronJobs.secret_ref))#
                            <div class="small text-muted">#encodeForHTML(configCheckMask(configCheckSecretValue(VARIABLES.configCheckLocalConfig, qConfigCheckCronJobs.secret_ref)))#</div>
                          <cfelse>
                            <span class="text-muted">nao aplicavel</span>
                          </cfif>
                        </td>
                        <td>
                          <cfif len(trim(qConfigCheckCronJobs.last_status))>#encodeForHTML(qConfigCheckCronJobs.last_status)#<cfelse><span class="text-muted">sem execucao</span></cfif>
                          <cfif len(trim(qConfigCheckCronJobs.last_http_status & ""))>
                            <div class="small text-muted">HTTP #encodeForHTML(qConfigCheckCronJobs.last_http_status)#</div>
                          </cfif>
                          <cfif len(trim(qConfigCheckCronJobs.last_error))>
                            <div class="small text-danger text-break">#encodeForHTML(left(qConfigCheckCronJobs.last_error, 180))#</div>
                          </cfif>
                        </td>
                        <td><cfif len(trim(qConfigCheckCronJobs.next_run_at & ""))>#dateTimeFormat(qConfigCheckCronJobs.next_run_at, "dd/mm/yyyy HH:nn")#<cfelse><span class="text-muted">-</span></cfif></td>
                      </tr>
                    </cfoutput>
                  </tbody>
                </table>
              </div>
            <cfelse>
              <div class="text-muted">Nenhum job com autenticacao/secret_ref encontrado.</div>
            </cfif>
          </div>
        </div>

        <div class="alert alert-warning mb-0">
          Esta pagina deve ser temporaria. Se precisar compartilhar um print, confirme que ele mostra apenas hashes/tamanhos e nao valores crus.
        </div>
      </section>
    </div>
  </main>

  <cfinclude template="../../includes/estrutura/footer.cfm"/>

</body>
</html>

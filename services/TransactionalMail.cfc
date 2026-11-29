component output=false {
    private struct function settings() {
        var environment = createObject("java", "java.lang.System").getenv();
        var config = {};
        var path = "/etc/runnerhub/brevo-transactional.json";
        try {
            if (fileExists(path)) config = deserializeJSON(fileRead(path, "utf-8"));
        } catch (any unreadable) {
            config = {};
        }
        if (!isStruct(config)) config = {};
        if (structKeyExists(environment, "RR_BREVO_TRANSACTIONAL_API_KEY")) {
            config.apiKey = environment["RR_BREVO_TRANSACTIONAL_API_KEY"];
        }
        if (structKeyExists(environment, "RR_BREVO_TRANSACTIONAL_SENDER")) {
            config.sender = environment["RR_BREVO_TRANSACTIONAL_SENDER"];
        }
        return config;
    }

    private boolean function usable(required struct config) {
        return structKeyExists(config, "apiKey") && isSimpleValue(config.apiKey)
            && reFind("^[A-Za-z0-9_-]+$", trim(config.apiKey)) > 0
            && structKeyExists(config, "sender") && isSimpleValue(config.sender)
            && isValid("email", trim(config.sender));
    }

    public boolean function configured() {
        return usable(settings());
    }

    private array function addresses(required string emails) {
        var result = [];
        for (var item in listToArray(emails, ",;")) {
            var email = trim(item);
            if (!isValid("email", email) || reFind("[<>\r\n]", email)) {
                throw(type="TransactionalMail.InvalidMessage", message="Endereço transacional inválido.");
            }
            arrayAppend(result, {"email"=email});
        }
        return result;
    }

    public struct function send(required struct message, boolean sandbox=false) {
        var config = settings();
        if (!usable(config)) {
            throw(type="TransactionalMail.Configuration", message="Brevo transacional sem configuração.");
        }
        var payload = {
            "sender"={"email"=trim(config.sender), "name"="Road Runners"},
            "to"=addresses(message.to),
            "subject"=left(reReplace(message.subject, "[\r\n]", " ", "all"), 200)
        };
        if (!arrayLen(payload.to) || !len(trim(payload.subject)) || !len(trim(message.body))) {
            throw(type="TransactionalMail.InvalidMessage", message="Mensagem transacional incompleta.");
        }
        var isText = structKeyExists(message, "text") && message.text;
        payload[isText ? "textContent" : "htmlContent"] = message.body;
        for (var field in ["cc", "bcc"]) {
            if (structKeyExists(message, field) && len(trim(message[field]))) {
                payload[field] = addresses(message[field]);
            }
        }
        if (structKeyExists(message, "replyTo") && len(trim(message.replyTo))) {
            var reply = addresses(message.replyTo);
            if (arrayLen(reply) != 1) {
                throw(type="TransactionalMail.InvalidMessage", message="Resposta transacional inválida.");
            }
            payload["replyTo"] = reply[1];
        }
        if (structKeyExists(message, "attachmentPath") && len(trim(message.attachmentPath))) {
            try {
                payload["attachment"] = [{
                    "name"=getFileFromPath(message.attachmentPath),
                    "content"=binaryEncode(fileReadBinary(message.attachmentPath), "base64")
                }];
            } catch (any invalidFile) {
                throw(type="TransactionalMail.InvalidMessage", message="Anexo transacional indisponível.");
            }
        }
        if (sandbox) payload["headers"] = {"X-Sib-Sandbox"="drop"};

        var response = {};
        var status = 0;
        try {
            cfhttp(
                method="POST", url="https://api.brevo.com/v3/smtp/email", timeout=5,
                result="local.response", throwOnError=false, redirect=false, charset="utf-8"
            ) {
                cfhttpparam(type="header", name="api-key", value=trim(config.apiKey));
                cfhttpparam(type="header", name="content-type", value="application/json");
                cfhttpparam(type="header", name="accept", value="application/json");
                cfhttpparam(type="body", value=serializeJSON(payload));
            }
            status = val(response.statusCode);
            if (status == 201) {
                var receipt = deserializeJSON(response.fileContent);
                if (isStruct(receipt) && structKeyExists(receipt, "messageId") && len(receipt.messageId)) {
                    return {accepted=true, messageId=receipt.messageId};
                }
            }
        } catch (any transferFailed) {
            // Provider and transport exceptions can contain request headers and customer data.
        }
        throw(type="TransactionalMail.Brevo", message="Aceite do e-mail pela Brevo não confirmado.", detail="HTTP " & status);
    }
}

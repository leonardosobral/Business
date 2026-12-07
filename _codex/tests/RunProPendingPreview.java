import java.nio.file.*;
import java.util.regex.*;
import javax.script.ScriptEngine;

// Run from the repository root. No Application.cfc, login, SQL, or approval handlers.
// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProPendingPreview.java /tmp/runpro-pending
public class RunProPendingPreview {
    static final String STATUS = "cadastro/status.cfm";
    static final String WORKSPACE = "includes/estrutura/home_pending_account.cfm";

    static String mockQueries(String source) {
        // Substitute rows at the query boundary so the actual guards and view logic still run.
        String name = "qBusinessPending(Voucher|Campaign|Workspace)Progress";
        Matcher queries = Pattern.compile("(?is)<cfquery name=\"" + name + "\".*?</cfquery>").matcher(source);
        if (queries.results().count() != 3) throw new IllegalStateException("Review changed query fixtures");
        String result = queries.replaceAll("<cfset qBusinessPending$1Progress = mock$1/>");
        if (result.toLowerCase().contains("<cfquery")) throw new IllegalStateException("Unexpected SQL");
        return result;
    }

    static final String DATA = """
        <cfscript>
            setLocale("pt_BR");
            request.businessIdentity = {id:42,name:"Marina Almeida",email:"marina.almeida.organizacao.provas@example.test"};
            businessPendingAccountName = "Equipe da Orla & Eventos";
            if (state == "changes" || state == "refused") {
                businessPendingAccountName = repeatString("Organizacao",8) & " <script>company</script>";
            }
            businessPendingRegistrationId = 2718;
            businessPendingExistingAccountRequest = listFind("existing,joining",state) > 0;
            businessPendingAccountId = listFind("missing,pending,fallback",state) ? "" : (state == "invalid" ? "abc" : "123");
            businessPendingWorkspace = state != "fallback";
            businessPendingAccountRole = "OWNER";
            businessAccountPendingAccess = false;
            businessEffectiveAccountIds = "0";
            businessPendingRequestAccountId = state == "mismatch" ? "124" : "123";
            qBusinessPendingAccount = queryNew("id_conta,id_solicitacao,papel,origem_gestora_id","varchar,varchar,varchar,varchar",[
                {id_conta:"123",id_solicitacao:state == "wrongRequest" ? "900" : "2718",
                 papel:state == "member" ? "MEMBER" : "OWNER",origem_gestora_id:state == "agency" ? "987" : ""}
            ]);
            approvals = {approved:"APROVADA", refused:"RECUSADA", cancelled:"CANCELADA"};
            qBusinessPendingRegistration = queryNew("nome_empresa,id_solicitacao,id_conta,status_conta,nome_responsavel,email_responsavel,tipo_prestador,data_criacao,origem_gestora_id,status");
            if (state != "fallback") queryAddRow(qBusinessPendingRegistration, {
                nome_empresa:businessPendingAccountName,id_solicitacao:businessPendingRegistrationId,
                id_conta:businessPendingRequestAccountId,status_conta:businessPendingExistingAccountRequest ? "ATIVA" : "PENDENTE",
                nome_responsavel:request.businessIdentity.name,email_responsavel:request.businessIdentity.email,
                tipo_prestador:"Organizador",data_criacao:createDateTime(2026,12,1,11,15,0),
                origem_gestora_id:state == "agency" ? "987" : "",
                status:structKeyExists(approvals,state) ? approvals[state] : "PENDENTE"
            });
            qPerfil = queryNew("id,name,email","integer,varchar,varchar",[
                {id:state == "wrongUser" ? 43 : 42,name:request.businessIdentity.name,email:request.businessIdentity.email}
            ]);
            reviews = {waiting:"WAITING_PREREQUISITES",review:"PENDING_REVIEW",changes:"CHANGES_REQUESTED",cleared:"APPROVED"};
            mockWorkspace = queryNew("solicitacoes_evento_pendentes","integer",[
                {solicitacoes_evento_pendentes:listFind("new,provisional,reserved",state) ? 0 : 1}
            ]);
            mockCampaign = queryNew("campaign_count,review_status,review_reason","integer,varchar,varchar",[
                {campaign_count:structKeyExists(reviews,state) || state == "draft" ? 1 : 0,
                 review_status:structKeyExists(reviews,state) ? reviews[state] : "",
                 review_reason:"Revise a imagem <script>feedback</script> antes de enviar."}
            ]);
            mockVoucher = queryNew("status,credito","varchar,decimal");
            if (state == "reserved" || state == "applied") queryAddRow(mockVoucher, {status:ucase(state),credito:125.50});
        </cfscript>
        """;

    static String wrapWorkspace(String view) {
        return """
            <!doctype html>
            <html lang="pt-BR"><head>
            <meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
            <link rel="stylesheet" href="/assets/css/mdb.min.css">
            <link rel="stylesheet" href="/assets/plugins/css/all.min.css">
            <link rel="stylesheet" href="/assets/css/style.css">
            <link rel="stylesheet" href="/assets/css/cores_admin.css">
            <link rel="stylesheet" href="/assets/css/business-ui.css">
            <link rel="stylesheet" href="/assets/css/business-shell.css">
            <link rel="stylesheet" href="/assets/css/runpro-main-width.css">
            </head><body class="bg-dark-subtle" data-mdb-theme="dark">
            <header class="business-shell-header"><nav id="main-sidenav"></nav></header>
            <main><div class="runpro-main-content"><div class="row g-3"><div class="col-12">
            """ + view + "</div></div></div></main></body></html>";
    }

    public static void main(String[] args) {
        try {
            Path dir = Path.of(args[0]).toAbsolutePath();
            Path root = dir.resolve("fixture");
            Files.createDirectories(dir.resolve("public"));
            Files.createDirectories(root.resolve(STATUS).getParent());
            Files.createDirectories(root.resolve(WORKSPACE).getParent());
            Files.copy(Path.of(STATUS), root.resolve(STATUS), StandardCopyOption.REPLACE_EXISTING);
            Files.writeString(root.resolve(WORKSPACE), mockQueries(Files.readString(Path.of(WORKSPACE))));
            System.setProperty("lucee.cli.contextRoot", root.toString());
            System.setProperty("lucee.base.dir", dir.resolve("engine").toString());
            ScriptEngine engine = new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            for (String path : new String[]{WORKSPACE,STATUS}) {
                String states = path.equals(WORKSPACE)
                    ? "new existing missing invalid event reserved applied draft waiting review changes cleared"
                    : "pending fallback agency approved refused cancelled provisional provisionalEvent mismatch joining member wrongUser wrongRequest";
                for (String state : states.split(" ")) {
                    engine.eval("<cfset state='" + state + "'>" + DATA
                        + "<cfsavecontent variable='markup'><cfinclude template='/" + path + "'></cfsavecontent>");
                    String html = String.valueOf(engine.get("markup"));
                    if (path.equals(WORKSPACE)) html = wrapWorkspace(html);
                    Files.writeString(dir.resolve("public/" + state + ".html"), html);
                    System.out.println("Rendered " + state);
                }
            }
            System.exit(0);
        } catch (Throwable error) {
            error.printStackTrace();
            System.exit(1);
        }
    }
}

import java.nio.file.*;
import javax.script.ScriptEngine;

// Run from repository root with Java 21 and Lucee. Never copies the real backend or Application.cfc.
// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProCadastroPreview.java /tmp/runpro-cadastro-preview
public class RunProCadastroPreview {
    public static void main(String[] args) {
        try {
            Path dir = Path.of(args[0]).toAbsolutePath();
            Path fixture = dir.resolve("fixture");
            Files.createDirectories(dir.resolve("public"));
            for (String path : new String[]{"cadastro/index.cfm", "cadastro/home.cfm", "cadastro/includes/form.cfm",
                    "includes/estrutura/business_html.cfm", "includes/estrutura/theme_head.cfm"}) {
                Files.createDirectories(fixture.resolve(path).getParent());
                Files.copy(Path.of(path), fixture.resolve(path), StandardCopyOption.REPLACE_EXISTING);
            }
            Files.writeString(fixture.resolve("cadastro/includes/backend.cfm"), """
                <cfscript>
                    session.businessLoginNonce = "preview-nonce";
                    session.businessLoginCsrf = "preview-login-csrf";
                    session.cadastroGoogleCsrf = "preview-registration-csrf";
                    session.cadastroGoogleIdentity = {
                        name: "Maria de Souza e Silva", email: "maria.souza.silva.assessoria.corrida@example.test"
                    };
                    variables.cadastroGoogleClientId = "preview.apps.googleusercontent.com";
                    variables.cadastroGoogleAuthenticated = previewState != "anonymous";
                    variables.cadastroSucesso = previewState == "success" ? "Solicitação recebida. Protocolo: 123." : "";
                    variables.cadastroSolicitacaoId = previewState == "success" ? 123 : 0;
                    variables.cadastroErro = previewState == "error" ? "Verifique o documento informado." : "";
                    variables.cadastroSolicitacaoTablesReady = previewState != "disabled";
                    variables.cadastroExistingAccountConfirmationRequired = previewState == "existing";
                    variables.cadastroExistingAccountName = "Clube da Orla";
                    variables.cadastroTipoPrestadorList = "Organizador,Cronometragem,Assessoria,Marca/Patrocinador,Midia/Criador,Fornecedor,Agencia,Outro";
                    form.nome_responsavel = session.cadastroGoogleIdentity.name;
                    form.email_responsavel = session.cadastroGoogleIdentity.email;
                    form.tipo_titular = "PJ";
                    for (field in listToArray("nome_empresa,documento,tipo_prestador,site,telefone_responsavel,cidade,estado,mensagem")) form[field] = "";
                    if (previewState == "existing" || previewState == "error") {
                        form.nome_empresa = "Equipe da Orla";
                        form.documento = "11222333000181";
                        form.tipo_prestador = "Assessoria";
                        form.mensagem = "Aulas & eventos";
                    }
                </cfscript>
                """);
            System.setProperty("lucee.cli.contextRoot", fixture.toString());
            System.setProperty("lucee.base.dir", dir.resolve("engine").toString());
            ScriptEngine engine = new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            for (String state : new String[]{"anonymous","identity","error","existing","success","disabled"}) {
                engine.eval("<cfapplication name='runproCadastroPreview' sessionmanagement='true'>"
                    + "<cfset variables.previewState='" + state + "'>"
                    + "<cfsavecontent variable='markup'><cfinclude template='/cadastro/index.cfm'></cfsavecontent>");
                String html = String.valueOf(engine.get("markup"));
                if (!html.contains("</html>")) throw new Exception("Incomplete HTML: " + state);
                Files.writeString(dir.resolve("public/" + state + ".html"), html);
                System.out.println(state + " rendered");
            }
            System.exit(0);
        } catch (Throwable error) {
            error.printStackTrace();
            System.exit(1);
        }
    }
}

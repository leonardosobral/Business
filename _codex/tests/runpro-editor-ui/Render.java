import java.nio.file.*;
import java.util.*;
import java.util.regex.*;
import javax.script.ScriptEngine;

// All replacements are confined to the temporary webroot. No Application.cfc,
// credentials, editor backend or HTTP listener is needed.
class Render {
    static final Pattern QUERY = Pattern.compile(
        "<cfquery name=\"(\\w+)\"[^>]*>.*?</cfquery>", Pattern.DOTALL);

    static String result(String name) {
        switch (name) {
            case "qBadges":
                return "queryNew('badge,percurso,valor_badge,complemento_badge','varchar,varchar,varchar,varchar',"
                    + "[{badge='largada',percurso='10',valor_badge='ABC',complemento_badge='prova'}])";
            case "qEstados":
                return "queryNew('uf','varchar',[{uf='SC'}])";
            case "qCidades":
                return "queryNew('cod_cidade,nome_cidade','varchar,varchar',[{cod_cidade='1',nome_cidade='São José'}])";
            case "qModalidades":
                return "modalidades";
            default:
                return "queryNew('id,total,valor_badge')";
        }
    }

    static void write(Path target, String content) throws Exception {
        Files.createDirectories(target.getParent());
        Files.writeString(target, content);
    }

    static void prepare(Path web) throws Exception {
        List<String> views = new ArrayList<>(List.of("includes/estrutura/head.cfm",
            "eventos/home.cfm", "eventos/runpro_editor.cfm", "eventos/runpro_filters.cfm",
            "eventos/runpro_list.cfm", "eventos/solicitacoes_eventos.cfm",
            "eventos/includes/enriquecimento_confirmado.cfm", "eventos/includes/event_location_fields.cfm",
            "eventos/includes/localizacoes_confirmadas.cfm"));
        try (DirectoryStream<Path> forms = Files.newDirectoryStream(Path.of("eventos"), "form_edicao*.cfm")) {
            for (Path form : forms) views.add(form.toString());
        }
        for (String name : views) {
            String code = QUERY.matcher(Files.readString(Path.of(name))).replaceAll(m ->
                "<cfset " + m.group(1) + "=" + result(m.group(1)) + ">");
            if (code.toLowerCase().contains("<cfquery") || code.toLowerCase().contains("queryexecute("))
                throw new IllegalStateException("Unexpected SQL in " + name);
            code = code.replaceAll("\\bURL(?=[.\\[,])", "mockUrl")
                .replace("new services.EventFactReviewService()", "{isSchemaReady=function(){return false;}}")
                .replace("new services.EventRegistrationAvailabilityService().isSchemaReady()", "false");
            write(web.resolve(name), code);
        }
        write(web.resolve("includes/backend/require_admin.cfm"), "<cfif NOT VARIABLES.adminIsAdmin><cfthrow/></cfif>");
        write(web.resolve("includes/parts/business_delegation_form.cfm"),
            "<cfif state EQ 'delegated'><input type='hidden' name='delegated' value='true'></cfif>");
        for (String name : List.of("EventRegistrationLinks", "EventRegistrationAvailability",
                "EventLocationPolicy", "geocoding/Policy", "geocoding/RegionNames")) {
            Path file = Path.of("services", name + ".cfc");
            write(web.resolve(file), Files.readString(file));
        }
    }

    public static void main(String[] args) {
        try {
            Path out = Path.of(args[0]).toAbsolutePath();
            Path web = Files.createDirectory(out.resolve("web"));
            prepare(web);
            System.setProperty("lucee.cli.contextRoot", web.toString());
            System.setProperty("lucee.base.dir", out.resolve("engine").toString());
            ScriptEngine engine = new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            String fixture = Files.readString(Path.of("_codex/tests/runpro-editor-ui/fixture.txt"));
            String[] states = "globalNew owner delegated longName global globalConversion".split(" ");
            for (String state : states) {
                engine.eval("<cfapplication name='runProEditorTests'><cfset state='" + state + "'/>" + fixture);
                Files.writeString(out.resolve(state + ".html"), String.valueOf(engine.get("markup")));
            }
            System.out.println(states.length + " synthetic states rendered.");
            System.exit(0);
        } catch (Throwable e) {
            e.printStackTrace();
            System.exit(1);
        }
    }
}

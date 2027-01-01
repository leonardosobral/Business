import java.nio.file.*;
import java.util.*;
import javax.script.ScriptEngine;

// From the repository root, with a fresh temporary directory as the last argument:
// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/runpro-events-ui/Render.java /tmp/events-preview
class Render {
    public static void main(String[] args) {
        try {
            Path out=Path.of(args[0]).toAbsolutePath();
            Path web=Files.createDirectories(out.resolve("web"));
            System.setProperty("lucee.cli.contextRoot",web.toString());
            System.setProperty("lucee.base.dir",out.resolve("engine").toString());
            ScriptEngine engine=new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            for(String file: List.of("includes/estrutura/head.cfm","includes/estrutura/theme_head.cfm",
                    "includes/estrutura/business_html.cfm","includes/parts/business_delegation_form.cfm",
                    "eventos/includes/variaveis.cfm","eventos/home.cfm","eventos/onboarding_eventos.cfm","eventos/solicitacoes_eventos.cfm",
                    "eventos/guia_cliente_eventos.cfm","eventos/runpro_workspace.cfm",
                    "eventos/runpro_filters.cfm","eventos/runpro_list.cfm")) {
                String code=Files.readString(Path.of(file));
                if(code.toLowerCase().contains("<cfquery"))throw new IllegalStateException("Unexpected SQL");
                Files.createDirectories(web.resolve(file).getParent());
                // JSR-223 has no HTTP URL scope.
                Files.writeString(web.resolve(file),code.replaceAll("\\bURL(?=[.\\[])", "mockUrl"));
            }
            String fixture=Files.readString(Path.of("_codex/tests/runpro-events-ui/fixture.txt"));
            String[] states="owner viewer delegated global first firstViewer pending results filtered longName many globalMany all future unavailable notice".split(" ");
            for(String state:states){
                engine.eval("<cfapplication name='runProEventTests'><cfset state='"+state+"'/>"+fixture);
                Files.writeString(out.resolve(state+".html"),String.valueOf(engine.get("markup")));
            }
            System.out.println(states.length+" synthetic states rendered.");
            System.exit(0);
        }catch(Throwable e){e.printStackTrace();System.exit(1);}
    }
}

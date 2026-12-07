// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/runpro-inscricoes-ui/Render.java /tmp/insc-preview
import java.nio.file.*;
import javax.script.ScriptEngine;
class Render {
    public static void main(String[] args) {
        try {
            Path out=Path.of(args[0]).toAbsolutePath();
            Path web=Files.createDirectories(out.resolve("web"));
            System.setProperty("lucee.cli.contextRoot", web.toString());
            System.setProperty("lucee.base.dir", out.resolve("engine").toString());
            ScriptEngine engine=new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            String fixture=Files.readString(Path.of("_codex/tests/runpro-inscricoes-ui/fixture.txt"));
            String page=Files.readString(Path.of("inscricoes/home.cfm"))
                .replace("<cfinclude template=\"includes/backend.cfm\"/>","")
                .replaceAll("(?s)<cfquery name=\"qInscricoesLabels\".*?</cfquery>","<cfset qInscricoesLabels=mockLabels/>")
                .replace("URL.","mockUrl.");
            if(page.contains("<cfquery")) throw new IllegalStateException("Unexpected SQL");
            Files.writeString(web.resolve("head.cfm"),Files.readString(Path.of("includes/estrutura/head.cfm")));
            Files.writeString(web.resolve("home.cfm"),page);
            for(String state:"admin account unlinked noData emptyGroup viewerEdit operatorEdit".split(" ")){
                engine.eval("<cfapplication name='runproInscTests'><cfset state='"+state+"'/>"+fixture);
                Files.writeString(out.resolve(state+".html"),String.valueOf(engine.get("markup")));
            }
            System.exit(0);
        } catch(Throwable e){e.printStackTrace();System.exit(1);}
    }
}

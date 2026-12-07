import java.nio.file.*;
import javax.script.ScriptEngine;

class Render {
    public static void main(String[] args) {
        try {
            Path out = Path.of(args[0]);
            System.setProperty("lucee.cli.contextRoot", out.resolve("web").toString());
            System.setProperty("lucee.base.dir", out.resolve("engine").toString());
            ScriptEngine engine = new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            String fixture = Files.readString(Path.of(args[1]));
            for (int i = 2; i < args.length; i++) {
                String state = args[i];
                if (!state.matches("[a-z]+")) throw new IllegalArgumentException();
                engine.eval("<cfapplication name='specialTest'><cfset state='" + state + "'/>" + fixture);
                Files.writeString(out.resolve(state + ".html"), String.valueOf(engine.get("markup")));
            }
            System.exit(0);
        } catch (Throwable e) {
            e.printStackTrace();
            System.exit(1);
        }
    }
}

import java.nio.file.*;
import java.util.*;
import javax.script.ScriptEngine;

/**
 * Offline. From the repository root, with Java 21 and Lucee 5.4:
 * java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProAccessMetricsCheck.java
 *
 * Read totals in the private CFML log directory (include rotated logs for longer periods):
 * grep -ohE 'event=[a-z_]+ device=[a-z]+' runpro_access.log | sort | uniq -c
 *
 * Counts successful Google authentications marked by the home, and newly submitted
 * access requests from /cadastro/ regardless of origin. These are events, not unique
 * users, approvals or conversion rates. The source flag and user agent are client
 * supplied. Devices are estimates (e.g. iPads may report Macintosh). Log failures
 * are deliberately ignored. The metrics contain no raw agent or account identifiers.
 */
public class RunProAccessMetricsCheck {
    static String hook(ScriptEngine engine, String path, String after) throws Exception {
        String code = Files.readString(Path.of(path));
        engine.eval("<cfif false>" + code + "</cfif>");
        int call = code.indexOf("services.RunProAccessMetrics");
        if (code.indexOf(after) < 0 || call < code.indexOf(after)) throw new AssertionError(path);
        return code.substring(code.lastIndexOf("<cftry>", call), code.indexOf("</cftry>", call) + 8)
            .replace("CGI.HTTP_USER_AGENT", "fixtureAgent");
    }

    public static void main(String[] args) throws Exception {
        Path temp = Files.createTempDirectory("runpro-access-");
        Path service = Path.of("services/RunProAccessMetrics.cfc");
        Files.createDirectories(temp.resolve("services"));
        Files.copy(service, temp.resolve(service));
        System.setProperty("lucee.cli.contextRoot", temp.toString());
        System.setProperty("lucee.base.dir", temp.resolve("engine").toString());
        try {
            ScriptEngine engine = new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            String login = hook(engine, "includes/backend/business_google_callback.cfm", "INSERT INTO tb_log");
            String sent = hook(engine, "cadastro/includes/backend.cfm", "</cftransaction>");
            engine.eval("<cfset fixtureAgent='Android Mobile PRIVATE_STRING'>" + login
                + "<cfset FORM.runpro_home='0'>" + login
                + "<cfset FORM.runpro_home='1'>" + login + sent
                + "<cfset fixtureAgent='Macintosh'>" + login + sent
                + "<cfset fixtureAgent='iPad Mobile'>" + sent
                + "<cfset fixtureAgent=''>" + sent
                + "<cfset createObject('component','services.RunProAccessMetrics').record('PRIVATE_STRING','Mobile')>"
                + login.replace("RunProAccessMetrics","MissingService")
                + sent.replace("RunProAccessMetrics","MissingService"));
            try (var paths = Files.walk(temp)) {
                Path log = paths.filter(p -> p.endsWith("runpro_access.log")).findFirst().orElseThrow();
                String result = Files.readString(log);
                if (result.contains("PRIVATE_STRING") || result.split("event=").length != 7)
                    throw new AssertionError("Unexpected log entries");
                for (String expected : List.of("login_success device=mobile", "login_success device=desktop",
                        "request_sent device=mobile", "request_sent device=desktop",
                        "request_sent device=tablet", "request_sent device=unknown"))
                    if (!result.contains("event=" + expected)) throw new AssertionError(expected);
            }
            System.out.println("PASS: Synthetic login and registration metrics, no raw data, fail-open");
            System.exit(0);
        } catch (Throwable e) {
            e.printStackTrace();
            System.exit(1);
        }
    }
}

import java.nio.file.*;
import java.util.regex.*;
import javax.script.ScriptEngine;

// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProAccountPreview.java /tmp/runpro-account [baseline.cfm]
// Renders the isolated direct-account view. No Application.cfc, authentication or SQL.
public class RunProAccountPreview {
    static final String VIEW = "includes/estrutura/home_conta_dashboard.cfm";

    static String mockQueries(String source) {
        String name = "qBusinessHome(Accounts|Summary|UpcomingEvents|ContentAttention|MarketingSummary|AdCampaigns)";
        Matcher queries = Pattern.compile("(?is)<cfquery name=\"" + name + "\".*?</cfquery>").matcher(source);
        if (queries.results().count() != 6) throw new IllegalStateException("Review changed dashboard queries");
        String mock = queries.replaceAll("<cfset qBusinessHome$1 = mock$1/>");
        if (mock.toLowerCase().contains("<cfquery")) throw new IllegalStateException("Unexpected SQL");
        return mock.replace("<cfset qBusinessHomeAccounts = mockAccounts/>",
            "<cfif state EQ 'unavailable'><cfthrow message='Synthetic database error'/></cfif>"
            + "<cfset qBusinessHomeAccounts = mockAccounts/>");
    }

    static final String DATA = """
        <cfscript>
            setLocale("pt_BR");
            businessEffectiveAccountIds = state == "multiple" ? "123,125" : "123";
            businessAccountSimulationActive = state == "simulation";
            businessEffectiveIsAdmin = false;
            businessRealIsAdmin = businessAccountSimulationActive;
            businessCurrentAccountRole = listFind("admin,operador,visualizador",state) ? uCase(state) : "OWNER";
            if (state == "viewerempty") businessCurrentAccountRole = "VISUALIZADOR";
            accountName = state == "long" ? repeatString("Organizacao",12) & " <script>company</script>" : "Equipe da Orla";
            mockAccounts = queryNew("id_conta,nome_conta,status","integer,varchar,varchar",
                [{id_conta:123,nome_conta:accountName,status:"ATIVA"}]);
            if (state == "multiple") queryAddRow(mockAccounts,{id_conta:125,nome_conta:"Corridas do Centro",status:"ATIVA"});
            hasEvents = !listFind("empty,pending,viewerempty", state);
            hasUpcoming = hasEvents && state != "past";
            hasIncomplete = hasUpcoming && state != "ready";
            hasCampaigns = hasEvents && state != "ready";
            mockSummary = queryNew("eventos_ativos,eventos_proximos,eventos_pendentes,usuarios_ativos,solicitacoes_pendentes",
                "integer,integer,integer,integer,integer",[{
                    eventos_ativos:hasEvents ? 6 : 0, eventos_proximos:hasUpcoming ? 4 : 0,
                    eventos_pendentes:state == "pending" ? 1 : 0, usuarios_ativos:3,solicitacoes_pendentes:0
                }]);
            eventNames = ["Corrida da Orla", "Meia Maratona da Ilha", "Circuito das Pontes", "Corrida do Parque"];
            mockUpcomingEvents = queryNew("id_evento,nome_evento,tag,data_inicial,data_final,cidade,estado,status_vinculo,missing_count");
            mockContentAttention = queryNew("id_evento,nome_evento,tag,data_inicial,data_final,cidade,estado,has_descricao,has_inscricao,has_categorias,has_organizador,has_local,has_imagem,missing_count");
            if (hasUpcoming) {
                for (i=1; i<=4; i++) {
                    eventDate = createDate(2027,3+i,18);
                    record = {id_evento:100+i, nome_evento:state == "long" ? accountName : eventNames[i], tag:"prova-" & i,
                        data_inicial:eventDate, data_final:eventDate, cidade:"Florianópolis", estado:"SC", status_vinculo:"ATIVO",
                        missing_count:hasIncomplete && i > 1 ? 2 : 0};
                    queryAddRow(mockUpcomingEvents,record);
                    if (record.missing_count) {
                        structDelete(record,"status_vinculo");
                        structAppend(record,{has_descricao:1,has_inscricao:0,has_categorias:1,has_organizador:1,has_local:1,has_imagem:0});
                        queryAddRow(mockContentAttention,record);
                    }
                }
            }
            mockMarketingSummary = queryNew("saldo_ads,vouchers_resgatados,ads_total,ads_ativos,ads_budget_total,ads_daily_limit");
            mockAdCampaigns = queryNew("id_ad_evento,nome_evento,status,cpc_max,limite_diario,limite_ad,inicio_ad,final_ad,budget_exhausted");
            if (hasCampaigns) {
                queryAddRow(mockMarketingSummary,{saldo_ads:1350.75, vouchers_resgatados:2, ads_total:5, ads_ativos:2, ads_budget_total:3800, ads_daily_limit:120});
                statuses = ["ACTIVE","ACTIVE","PAUSED","DRAFT","ENDED"];
                for (i=1; i<=5; i++) {
                    campaignName = i == 5 ? "Desafio da Serra" : eventNames[i];
                    queryAddRow(mockAdCampaigns, {
                        id_ad_evento:200+i, nome_evento:state == "long" ? accountName : campaignName, status:statuses[i],
                        cpc_max:0.45, limite_diario:i == 4 ? "" : 60, limite_ad:950,
                        inicio_ad:i == 4 ? "" : createDate(2027,2,2), final_ad:i == 4 ? "" : createDate(2027,3,15),
                        budget_exhausted:i == 2
                    });
                }
            }
        </cfscript>
        """;

    static String wrap(String view) {
        return """
            <!doctype html><html lang="pt-BR"><head>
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
            Files.createDirectories(root);
            System.setProperty("lucee.cli.contextRoot", root.toString());
            System.setProperty("lucee.base.dir", dir.resolve("engine").toString());
            ScriptEngine engine = new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            for (String version : args.length > 1 ? new String[]{"baseline", "current"} : new String[]{"current"}) {
                Path source = Path.of(version.equals("baseline") ? args[1] : VIEW);
                Files.writeString(root.resolve(version + ".cfm"), mockQueries(Files.readString(source)));
                String states = "owner admin operador visualizador simulation empty pending viewerempty ready past multiple long unavailable";
                for (String state : states.split(" ")) {
                    engine.eval("<cfset state='" + state + "'>" + DATA
                        + "<cfsavecontent variable='markup'><cfinclude template='/" + version + ".cfm'></cfsavecontent>");
                    String html = wrap(String.valueOf(engine.get("markup")));
                    Files.writeString(dir.resolve("public/" + version + "-" + state + ".html"), html);
                }
                System.out.println("Rendered " + version);
            }
            System.exit(0);
        } catch (Throwable error) {
            error.printStackTrace();
            System.exit(1);
        }
    }
}

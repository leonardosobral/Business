import java.nio.file.*;
import java.util.*;
import javax.script.ScriptEngine;

// Run at repo root. No database, real authentication, or writes to production.
// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProShellPreview.java /tmp/runpro-shell [baseline-root] [candidate-root]
// Baseline and candidate roots need includes/estrutura/{header,navbar,sidenav}.cfm.
public class RunProShellPreview {
    static final String[] STATES = ("global direct owner admin operator viewer medical guest pending existing "
        + "manager delegateAll delegateAds delegateEvents delegateNeither simulation developer partner support").split(" ");
    static final String DATA = """
        <cfscript>
            variables.template = state=="owner" ? "/" : "/eventos/";
            request.businessIdentity = {id:123,name:"Marina Almeida",email:"marina@example.test"};
            if(state == "guest") structDelete(request,"businessIdentity");
            businessCurrentAccountIsMedical = state == "medical";
            businessAccountSimulationActive = state == "simulation";
            businessEffectiveIsAdmin = state == "global";
            businessDirectCompanyContext = state == "direct";
            businessRealIsAdmin = state == "global" || state == "direct" || state == "simulation";
            businessPendingExistingAccountRequest = state == "existing";
            businessPendingWorkspace = listFind("pending,existing",state) > 0;
            roles = {direct:"OWNER",owner:"OWNER",admin:"ADMIN",operator:"OPERADOR",viewer:"VISUALIZADOR",
                medical:"MEDICO",simulation:"OWNER",manager:"OWNER",pending:"OWNER"};
            businessCurrentAccountRole = roles[state] ?: "";
            businessEffectiveAccountIds = listFind("guest,global,pending,existing",state) ? "0" : "12";
            businessEffectiveAccountOperatorIds = listFind("owner,admin,operator",state) ? "12" : "0";
            businessActiveAccountId = businessEffectiveAccountIds;
            businessActiveAccountName = businessActiveAccountId == "0" ? "" : "Equipe da Orla & Eventos";
            if (state == "owner") businessActiveAccountName = "Equipe da Orla";
            if (state == "manager") businessActiveAccountName = repeatString("Assessoria", 7) & " <script>empresa</script>";
            businessPendingAccountName = businessPendingWorkspace ? "Equipe em análise" : "";
            businessAccountSwitchAvailable = listFind("global,simulation,operator",state) > 0;
            request.businessDelegationEnabled = state == "manager" || state == "global";
            request.businessAccessContext = {accessMode:"DIRECT",capabilities:[]};
            if(left(state,8) == "delegate") {
                request.businessAccessContext.accessMode = "DELEGATED";
                request.businessDelegationService = createObject("component","Service");
                if(state == "delegateAds" || state == "delegateAll") arrayAppend(request.businessAccessContext.capabilities,"ads.campaigns.view");
                if(state == "delegateEvents" || state == "delegateAll") arrayAppend(request.businessAccessContext.capabilities,"events.view");
            }
            structDelete(request,"businessSupportContext");
            structDelete(request,"businessSupportBannerRendered");
            if(state == "support") request.businessSupportContext = {
                ended:false, identity:request.businessIdentity, expiresAt:now(), stopToken:"demo-support"
            };
            qPerfil = queryNew("id,name,nome,email,is_admin,is_dev,is_partner,imagem_usuario");
            if (state != "guest") queryAddRow(qPerfil, {id:123,name:"Marina Almeida",nome:"Marina Almeida",email:"marina@example.test",
                is_admin:businessRealIsAdmin,is_dev:state=="developer",is_partner:state=="partner",imagem_usuario:""});
            businessAccountContextCsrf = "demo-account";
            qBusinessAccountContextAccounts = queryNew("id_conta,nome_conta,status,papel");
            queryAddRow(qBusinessAccountContextAccounts,{id_conta:12,nome_conta:"Equipe da Orla",status:"ATIVA",papel:"OPERADOR"});
            qBusinessAccountContextOptions = duplicate(qBusinessAccountContextAccounts);
            queryAddRow(qBusinessAccountContextOptions,{id_conta:15,nome_conta:"Em análise",status:"PENDENTE",papel:"OWNER"});
            roadRunnersBaseUrl = "https://roadrunners.run";
            qNotificacoesNaoLidas = queryNew("total");
            qNotificacoes = queryNew("id_notifica,link,icone,conteudo_notifica");
            businessNotificationCsrf = "demo-notification";
            if (state != "guest") {
                queryAddRow(qNotificacoesNaoLidas,{total:103});
                queryAddRow(qNotificacoes,{id_notifica:456,link:"/atleta/",icone:"",conteudo_notifica:"Prova atualizada"});
            }
            businessHeaderInbox = {chatInbox:function(uid,isAdmin){return variables.inbox;}};
            inbox = queryNew("kind,item_id,title,description,unread,total_unread,event_link");
            for(kind in ["event","direct","group"]) queryAddRow(inbox,{
                kind:kind,item_id:777,title:"Equipe da Orla",description:"Aviso",unread:1,total_unread:3,event_link:"/eventos/"
            });
            session.businessHeaderChatInbox = {userId:123,globalAdmin:businessEffectiveIsAdmin,expiresAt:dateAdd("h",1,now()),loaded:true,items:inbox};
            session.businessDashboardPendingFronts = {userId:123,count:3};
            goRunnersAdminAllowed = state=="global";
            adsAccessHasAccount = businessEffectiveAccountIds != "0";
            adsAccessCanViewZones = state == "global" || state == "owner";
            businessHasPermission = function(name) {
                return variables.state == "global" || (variables.state == "owner" && name == "result_imports.view");
            };
            mockChallenges = queryNew("tag,titulo");
            queryAddRow(mockChallenges,{tag:"catarinensecorridaderua",titulo:"Catarinense"});
        </cfscript>
        """;
    static void stage(Path dest, Path src) throws Exception {
        Files.createDirectories(dest.resolve("includes/backend"));
        Files.createDirectories(dest.resolve("includes/estrutura"));
        for(String name : List.of("header","navbar","sidenav","head","footer","sidenav_gorunners","sidenav_gorunners_admin","account_context_modal","business_support_banner")) {
            String path = "includes/estrutura/"+name+".cfm";
            Path file = src.resolve(path);
            if (!Files.exists(file) && !List.of("header","navbar","sidenav").contains(name)) file = Path.of(path);
            if (!Files.exists(file) && name.equals("sidenav_gorunners_admin")) continue;
            String code = Files.readString(file);
            if(name.equals("sidenav")) code = code.replaceFirst("(?si)<cfquery name=\"qDesafiosBusinessAtivos\".*?</cfquery>","<cfset qDesafiosBusinessAtivos = mockChallenges/>");
            if(code.toLowerCase().contains("<cfquery")) throw new Exception("Unexpected queries in "+path);
            Files.writeString(dest.resolve(path),code);
        }
        Files.writeString(dest.resolve("includes/backend/gorunners_admin_access.cfm"),"");
        for(String name : List.of("business_internal_privileges","catarinense_challenge_access","brasil_gigante_challenge_access")){
            String path="includes/backend/"+name+".cfm";
            Files.copy(Path.of(path),dest.resolve(path),StandardCopyOption.REPLACE_EXISTING);
        }
        Files.writeString(dest.resolve("index.cfm"),"""
            <!doctype html><html lang="pt-BR">
            <cfinclude template="includes/estrutura/head.cfm"/>
            <body data-mdb-theme="dark" class="bg-dark-subtle">
                <cfinclude template="includes/estrutura/header.cfm"/>
                <main style="margin-top:-55px"><div class="runpro-main-content"><h1>Eventos da conta</h1></div></main>
                <cfinclude template="includes/estrutura/footer.cfm"/>
            </body></html>
            """);
    }
    public static void main(String[] args) {
        try {
            Path dir=Path.of(args[0]).toAbsolutePath(), root=dir.resolve("fixture");
            Files.createDirectories(root);
            Files.createDirectories(root.resolve("services"));
            Files.writeString(root.resolve("services/BusinessAccountBranding.cfc"),
                "component { function logos(ids){return {};} }");
            Files.copy(Path.of("services/BusinessAccountDelegation.cfc"),root.resolve("Service.cfc"),StandardCopyOption.REPLACE_EXISTING);
            System.setProperty("lucee.cli.contextRoot", root.toString());
            System.setProperty("lucee.base.dir", dir.resolve("engine").toString());
            ScriptEngine engine = new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            for(String variant : args.length > 1 ? List.of("old","new") : List.of("new")){
                stage(root.resolve(variant),Path.of(variant.equals("old") ? args[1] : args.length>2 ? args[2] : "."));
                Files.createDirectories(dir.resolve(variant));
                for (String state : STATES) {
                    engine.eval("<cfapplication name='runproShell' sessionmanagement='true'><cfset state='"+state+"'/>"+DATA+
                        "<cfsavecontent variable='markup'><cfinclude template='/"+variant+"/index.cfm'/></cfsavecontent>");
                    Files.writeString(dir.resolve(variant+"/"+state+".html"), String.valueOf(engine.get("markup")));
                }
                System.out.println("Rendered "+STATES.length+" profiles: "+variant);
            }
            System.exit(0);
        } catch(Throwable e){e.printStackTrace();System.exit(1);}
    }
}

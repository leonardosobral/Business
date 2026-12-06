import java.nio.file.*;
import java.util.*;
import javax.script.ScriptEngine;

// From the repo: java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProSwitchPreview.java /tmp/switch-test baseline-dir [candidate-dir]
// Isolated CFML rendering with synthetic accounts, CSRF and account services. No real backend.
public class RunProSwitchPreview {
    static final String[] STATES = ("optional admin simulated longModal emptyModal shortModal legacyDelegation "
            + "required requiredAdmin requiredUnsafe requiredLoop requiredEmpty "
            + "access accessAdmin accessGlobal accessDirect accessLong accessEmpty accessSingle accessInvalid accessSupport").split(" ");
    static final String SETUP = """
        <cfscript>
            variables.template="/eventos/";
            businessAccountModalRequired=false;
            businessAccountSelectionRequired=true;
            businessAccountContextCsrf="token&test";
            mockScript="/eventos/index.cfm";
            mockQuery="nome=prova%20A&ano=2027";
            mockRedirect = state=="requiredUnsafe" ? "//evil.test/" : state=="requiredLoop" ? "/selecionar-conta/" : "/eventos/?prova=12&ano=2027";
            qPerfil=queryNew("id,nome,email","integer,varchar,varchar",[{id:123,nome:"Marina Almeida",email:"marina@example.test"}]);
            businessRealIsAdmin=listFind("admin,simulated,requiredAdmin",state) > 0;
            businessAccountSimulationActive=state=="simulated";
            businessActiveAccountId=state=="admin" || left(state,8)=="required" ? "" : "1";
            names=["Maratona da Orla","Circuito São José","Corrida das Pontes","Vale & Serra","Equipe Zona Sul","Centro Esportivo"];
            roles=["OWNER","ADMIN","OPERADOR","MEDICO","VISUALIZADOR","OPERADOR"];
            labels=["Titular","Administrador","Operador","Médico","Auditor","Operador"];
            longText=repeatString("Organização",14) & " <script>unsafe()</script>";
            if(state=="accessLong" || state=="longModal") names[1]=longText;
            qBusinessAccountContextAccounts=queryNew("id_conta,nome_conta,status,papel","integer,varchar,varchar,varchar");
            choices=[];
            limit= listFind("accessEmpty,emptyModal,requiredEmpty",state) ? 0 : state=="accessSingle" ? 1 : state=="shortModal" ? 4 : 6;
            for(i=1;i<=limit;i++) {
                queryAddRow(qBusinessAccountContextAccounts,{id_conta:i,nome_conta:names[i],status:"ATIVA",papel:roles[i]});
                mode=i==3 || i==5 ? "DELEGATED" : state=="accessAdmin" && i==6 ? "INTERNAL_SIMULATION" : "DIRECT";
                if(state=="accessDirect") mode="DIRECT";
                account=i==3 && mode=="DELEGATED" ? 1 : i;
                arrayAppend(choices, {
                    selection:{accountId:account,accessMode:mode,managerAccountId:mode=="DELEGATED"?8:0,relationshipId:mode=="DELEGATED"?50+i:0},
                    accountName:names[account],managerName:mode=="DELEGATED" ? (state=="accessLong" ? longText : "Gestora Horizonte") : "",
                    roleLabel:mode=="DIRECT" ? roles[i] : labels[i]
                });
            }
            qBusinessAccountContextOptions=duplicate(qBusinessAccountContextAccounts);
            queryAddRow(qBusinessAccountContextOptions,{id_conta:9,nome_conta:"Equipe Central",status:"PENDENTE",papel:"OWNER"});
            queryAddRow(qBusinessAccountContextOptions,{id_conta:10,nome_conta:"Equipe Norte",status:"INATIVA",papel:"OWNER"});
            request.businessDelegationEnabled=(left(state,6)=="access" && state!="accessInvalid") || state=="legacyDelegation";
            request.businessAccessInvalid=state=="accessInvalid";
            request.businessDelegationIdentity={id:listFind("accessAdmin,accessGlobal",state)?1:123,name:"Marina Almeida",email:"marina@example.test"};
            request.businessDelegationService={listAccess:function(identity){ return variables.choices; }};
            request.businessRequestBoundary={selectionFields:function(context){
                return {business_selection_csrf:"csrf-demo",business_selection_expected:"snapshot&test"};
            }};
            session.businessAccessSelection=limit>2 && state!="accessGlobal" ? duplicate(choices[3].selection) : {};
            request.businessAccessContext=duplicate(session.businessAccessSelection);
            structDelete(request,"businessSupportContext");
            structDelete(request,"businessSupportBannerRendered");
            if(state=="accessSupport") request.businessSupportContext={
                ended:false,identity:request.businessDelegationIdentity,expiresAt:now(),stopToken:"stop-demo"
            };
        </cfscript>
        """;
    static final String MODAL_PAGE = """
        <!doctype html><html lang="pt-BR">
        <cfinclude template="includes/estrutura/head.cfm"/>
        <body data-mdb-theme="dark" class="bg-dark-subtle">
        <link rel="stylesheet" href="/assets/css/business-shell.css"/>
        <link rel="stylesheet" href="/assets/css/runpro-navbar.css"/>
        <link rel="stylesheet" href="/assets/css/runpro-sidenav.css"/>
        <header class="business-shell-header">
            <nav id="main-navbar" class="d-flex justify-content-end p-2"><button type="button" class="btn business-navbar-account-switch" data-business-account-modal-open>Trocar conta</button></nav>
            <cfinclude template="includes/estrutura/account_context_modal.cfm"/>
        </header>
        <main></main>
        <script src="/assets/js/business-shell.js"></script>
        <cfinclude template="includes/estrutura/footer.cfm"/>
        </body></html>
        """;
    static void file(Path root, String name, String body) throws Exception{
        Path dest=root.resolve(name);
        Files.createDirectories(dest.getParent());
        Files.writeString(dest,body);
    }
    public static void main(String[] args){
        try {
            Path out=Path.of(args[0]).toAbsolutePath(), root=out.resolve("fixture");
            file(root,"services/accountDelegation/Store.cfc",
                "component { function init(db){return this;} function actor(id){return {is_admin:id==1};} }");
            file(root,"services/BusinessAccountBranding.cfc",
                "component { function logos(ids){return {'1':'/sample-logo.svg','2':'/missing-logo.svg'};} }");
            System.setProperty("lucee.cli.contextRoot",root.toString());
            System.setProperty("lucee.base.dir",out.resolve("engine").toString());
            ScriptEngine engine=new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            for(String version:List.of("old","new")){
                Path source=Path.of(version.equals("old") ? args[1] : args.length>2 ? args[2] : ".");
                Path stage=root.resolve(version);
                for(String name:List.of("selecionar-conta/index.cfm","includes/estrutura/account_context_modal.cfm")){
                    String code=Files.readString(source.resolve(name));
                    if(code.toLowerCase().contains("<cfquery")) throw new IllegalStateException("Unexpected query");
                    file(stage,name,code.replace("CGI.SCRIPT_NAME","mockScript").replace("CGI.QUERY_STRING","mockQuery").replace("URL.redirect","VARIABLES.mockRedirect"));
                }
                file(stage,"includes/backend/backend_login.cfm","");
                for(String name:List.of("business_support_banner","head","footer")){
                    String rel="includes/estrutura/"+name+".cfm";
                    file(stage,rel,Files.readString(Path.of(rel)));
                }
                file(stage,"modal.cfm",MODAL_PAGE);
                for(String state:STATES){
                    String view=state.startsWith("access") || state.startsWith("required") ? "selecionar-conta/index.cfm" : "modal.cfm";
                    engine.eval("<cfapplication name='runproSwitch' sessionmanagement='true'><cfset state='"+state+"'>"+SETUP+
                        "<cfsavecontent variable='markup'><cfinclude template='/"+version+"/"+view+"'/></cfsavecontent>");
                    file(out,version+"/"+state+".html",String.valueOf(engine.get("markup")));
                }
                System.out.println("Rendered "+STATES.length+" states: "+version);
            }
            System.exit(0);
        } catch(Throwable e){e.printStackTrace();System.exit(1);}
    }
}

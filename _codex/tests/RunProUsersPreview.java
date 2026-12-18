import java.nio.file.*;
import java.util.*;
import javax.script.ScriptEngine;

// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProUsersPreview.java /tmp/users-test old-root [candidate-root]
// Isolated renderer. No authentication, SQL, credentials, or mail.
public class RunProUsersPreview {
    static final String[] STATES = ("owner admin operator viewer medical simulation directAdmin directViewer manager search pending none empty longName alerts "
            +"global globalEdit globalNew globalNewSelected globalPermissions globalAgency").split(" ");
    static final String LOGIN = """
        <cfscript>
            setLocale("pt_BR");
            globalAccess=left(state,6)=="global";
            directAccess=left(state,6)=="direct";
            roleMap={admin:"ADMIN",operator:"OPERADOR",viewer:"VISUALIZADOR",medical:"MEDICO",directAdmin:"ADMIN",directViewer:"VISUALIZADOR"};
            businessCurrentAccountRole=globalAccess?"":(roleMap[state] ?: "OWNER");
            businessEffectiveIsAdmin=globalAccess;
            businessRealIsAdmin=globalAccess || state=="simulation" || directAccess;
            businessDirectCompanyContext=directAccess;
            structDelete(request,"businessAccessContext");
            if(directAccess) request.businessAccessContext={accountId:12,accessMode:"DIRECT",managerAccountId:0,relationshipId:0};
            businessAccountSimulationActive=state=="simulation";
            businessEffectiveAccountIds=globalAccess?"0":"12";
            businessEffectiveAccountManagerIds=listFind("OWNER,ADMIN",businessCurrentAccountRole)?"12":"0";
            businessEffectiveAccountOperatorIds=listFind("OWNER,ADMIN,OPERADOR",businessCurrentAccountRole)?"12":"0";
            businessAccountContextCsrf="demo&csrf";
            mockUrl={tab:"usuarios",busca:"",user_busca:"",evento_busca:"",conta_nova:state=="globalNew" || state=="globalNewSelected",pagina:1,conta_id:12,editar_conta:false};
            if (state=="globalPermissions" || state=="operator") mockUrl.tab="acessos";
            if (state=="manager" || state=="globalAgency") mockUrl.tab="gestoras";
            if (state=="search" || state=="globalEdit") mockUrl.user_busca="Paula";
            if (state=="globalEdit") { mockUrl.busca="Orla"; mockUrl.evento_busca="Prova"; mockUrl.tab="eventos"; }
            if (state=="globalPermissions") mockUrl.evento_busca="Pontes";
        </cfscript>
        """;
    static final String DATA = """
        <cfscript>
            businessAccountsTablesReady=true;
            businessMedicalAccessTableReady=true;
            businessAccountRegistrationTableReady=true;
            businessAccountVoucherColumnsReady=true;
            businessAccountAccessTablesReady=true;
            businessDelegationAdminReady=state=="manager" || globalAccess;
            businessDelegationCanSeeClientManagers=state=="manager";
            businessDelegationTabIdentity={accessMode:"DIRECT"};
            businessDelegationTabError="";
            businessDelegationClientManagers=[{managerName:"Gestora Horizonte",classification:"AGENCIA",relationshipId:33,status:"ATIVO",version:1}];
            businessDelegationAgencyQueue=queryNew("id_solicitacao,gestora_nome,nome_empresa,capacidades_propostas,version");
            if(globalAccess) queryAddRow(businessDelegationAgencyQueue,{id_solicitacao:71,gestora_nome:"Gestora Horizonte",nome_empresa:"Circuito das Pontes",capacidades_propostas:'["events.view"]',version:2});
            businessDelegationInternalManagers=queryNew("managerName");
            businessDelegationManagerConfig=queryNew("classificacao,habilitada,version");
            for(key in listToArray("NoticeMessage,SaveErrorMessage,UserSaveErrorMessage,EventSaveErrorMessage,RegistrationSaveErrorMessage,VoucherSaveErrorMessage,AccessSaveErrorMessage,MedicalAccessErrorMessage")) variables["accounts" & key]="";
            if(state=="alerts") accountsUserSaveErrorMessage="Confira o e-mail informado.";
            if(state=="globalEdit") accountsEventSaveErrorMessage="O vínculo mudou. Confira o status atual.";
            if(state=="globalPermissions") accountsVoucherSaveErrorMessage="O voucher mudou. Confira o status atual.";
            longLabel=repeatString("Organização",11) & " <script>unsafe()</script>";
            longEmail=repeatString("corredores",8) & "@example.test";
            accountName=state=="longName"?longLabel:"Maratona da Orla";
            accountsTotal=18; accountsActiveTotal=16; accountsPendingTotal=2;
            accountsLinkedEventsTotal=29; accountsLinkedUsersTotal=78;
            accountsFilteredTotal=globalAccess?18:1; accountsPage=1; accountsTotalPages=globalAccess?2:1;
            qBusinessAccountUsers=queryNew("id_usuario,id_conta_usuario,email,is_admin,is_partner,name,papel,status");
            names=["Marina Almeida","Victor Nunes","Sofia Martins","Daniel Lima","Carolina Prado"];
            statuses=["ATIVO","ATIVO","CONVIDADO","INATIVO","BLOQUEADO"];
            if(!listFind("empty,none",state)) for(i=1;i<=5;i++){
                queryAddRow(qBusinessAccountUsers,{id_usuario:100+i,id_conta_usuario:900+i,email:state=="longName"?longEmail:lCase(listFirst(names[i]," ")) & "@example.test",
                    is_admin:i==2,is_partner:i==3,name:state=="longName"?longLabel:names[i],papel:listGetAt(accountUserPapelList,i),status:statuses[i]});
            }
            qBusinessAccountUserSearch=queryNew("email,id,name,papel,status");
            queryAddRow(qBusinessAccountUserSearch,{id:201,email:"paula@example.test",name:"Paula Reis",papel:"",status:""});
            qBusinessAccountList=queryNew("documento,email_principal,eventos_ativos,id_conta,nome_conta,nome_titular,status,telefone_principal,tipo_titular,total_eventos,total_usuarios,usuarios_ativos");
            account={documento:"00000000000000",email_principal:"contato@example.test",eventos_ativos:2,id_conta:12,nome_conta:accountName,nome_titular:names[1],
                status:state=="pending"?"PENDENTE":"ATIVA",telefone_principal:"0000000000",tipo_titular:"PJ",total_eventos:3,total_usuarios:qBusinessAccountUsers.recordCount,usuarios_ativos:state=="empty"?0:2};
            qBusinessAccountEdit=duplicate(qBusinessAccountList);
            if(state!="none") queryAddRow(qBusinessAccountList,account);
            if(!listFind("none,global,globalNew",state)) queryAddRow(qBusinessAccountEdit,account);
            if(globalAccess) { account.id_conta=13; account.nome_conta="Circuito do Vale"; queryAddRow(qBusinessAccountList,account); }
            qBusinessAccountRegistrationAccountOptions=duplicate(qBusinessAccountList);
            qBusinessMedicalAccessRequests=queryNew("id_solicitacao,id_evento,usuario_nome,nome_evento,nome_conta,usuario_email,mensagem,data_criacao");
            qBusinessAccountRegistrationRequests=queryNew("cidade,data_criacao,documento,email_responsavel,estado,id_solicitacao,mensagem,nome_empresa,nome_responsavel,site,status_conta,telefone_responsavel,tipo_prestador,tipo_titular,voucher_codigo,voucher_credito");
            if(businessAccountsCanReviewExistingRequests && !listFind("none,empty,simulation,alerts,manager,search,pending",state)){
                queryAddRow(qBusinessMedicalAccessRequests,{id_solicitacao:17,id_evento:44,usuario_nome:"Isabela Lins",nome_evento:"Corrida das Pontes",nome_conta:accountName,
                    usuario_email:"isa@example.test",mensagem:"Acesso para acompanhamento médico da prova.",data_criacao:createDateTime(2026,12,6,8,15,0)});
                reg={cidade:"Florianópolis",data_criacao:createDateTime(2026,12,5,13,30,0),documento:"00000000000000",
                    email_responsavel:state=="longName"?longEmail:"paula@example.test",estado:"SC",id_solicitacao:18,mensagem:"Organização das provas da temporada.",
                    nome_empresa:accountName,nome_responsavel:"Paula Reis",site:"example.test",status_conta:"ATIVA",telefone_responsavel:"0000000000",tipo_prestador:"Organização",tipo_titular:"PJ",voucher_codigo:"",voucher_credito:0};
                queryAddRow(qBusinessAccountRegistrationRequests,reg);
                if(globalAccess){reg.id_solicitacao=19;reg.nome_empresa="Circuito Pirâmide";reg.status_conta="PENDENTE";reg.voucher_codigo="EXEMPLO";reg.voucher_credito=75;queryAddRow(qBusinessAccountRegistrationRequests,reg);}
            }
            accountsMedicalAccessPendingTotal=qBusinessMedicalAccessRequests.recordCount;
            accountsRegistrationPendingTotal=qBusinessAccountRegistrationRequests.recordCount;
            accountsRegistrationTotal=accountsRegistrationPendingTotal;
            qBusinessAccountPermissionCatalog=queryNew("codigo,descricao,id_permissao");
            queryAddRow(qBusinessAccountPermissionCatalog,{codigo:"result_imports.view",descricao:"Consultar importações",id_permissao:22});
            qBusinessAccountPermissionGrants=queryNew("id_permissao,papel");
            queryAddRow(qBusinessAccountPermissionGrants,{id_permissao:22,papel:"OWNER"});
            qBusinessAccountResultIntegrations=queryNew("ativo");
            voucherCreateToken=repeatString("c",64);
            qBusinessAccountVouchers=queryNew("id_ad_voucher,codigo,credito,credito_disponivel,status,data_expiracao,id_usuario_resgate,data_resgate,usuario_resgate_nome,usuario_resgate_email,observacao,voucher_version,is_reserved,is_expired,status_locked");
            voucherStatuses=[1,3,1,2,3,1,1];
            if(globalAccess) for(i=1;i<=arrayLen(voucherStatuses);i++) {
                queryAddRow(qBusinessAccountVouchers,{id_ad_voucher:80+i,codigo:i==4?repeatString("A",80):"PROVA-" & i,
                    credito:100,credito_disponivel:i==7?50:100,status:voucherStatuses[i],
                    data_expiracao:listFind("5,6",i)?createDate(2024,1,1):"",id_usuario_resgate:i==4?101:"",
                    data_resgate:i==4?createDate(2025,1,1):"",usuario_resgate_nome:names[1],usuario_resgate_email:longEmail,
                    observacao:"Exemplo",voucher_version:5100+i,is_reserved:i==3,is_expired:i==5 || i==6,
                    status_locked:i>=3 && i!=6});
            }
            qBusinessAccountEvents=queryNew("cidade,data_inicial,estado,id_evento,nome_evento,status,tag,id_conta_evento,event_version");
            eventBatchToken=state=="globalEdit" ? repeatString("b",64) : "";
            for (i=1;i<=3;i++) {
                queryAddRow(qBusinessAccountEvents,{cidade:"Florianópolis",data_inicial:createDate(2026+i,5,10),estado:"SC",
                    id_evento:43+i,nome_evento:"Corrida das Pontes " & (2026+i),status:listGetAt(accountEventStatusList,i),
                    tag:"pontes",id_conta_evento:743+i,event_version:5000043+i});
            }
            qBusinessAccountEventSearch=duplicate(qBusinessAccountEvents);
            if(state=="globalEdit") for(i=47;i<=48;i++) {
                queryAddRow(qBusinessAccountEventSearch,{cidade:"Florianópolis",data_inicial:createDate(2027,6,i-40),
                    estado:"SC",id_evento:i,nome_evento:"Prova Circuito das Ilhas " & i,status:"",tag:"ilhas"});
            }
        </cfscript>
        """;
    static void file(Path root,String name,String body)throws Exception{
        Path dest=root.resolve(name);
        Files.createDirectories(dest.getParent());
        Files.writeString(dest,body);
    }
    public static void main(String[] args){
        try{
            String base="administracao/contas/";
            Path out=Path.of(args[0]).toAbsolutePath(),root=out.resolve("fixture");
            String labels="services/accountDelegation/WorkspaceView.cfc";
            file(root,labels,Files.readString(Path.of(labels)));
            System.setProperty("lucee.cli.contextRoot",root.toString());
            System.setProperty("lucee.base.dir",out.resolve("engine").toString());
            ScriptEngine engine=new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
            for(String version:List.of("old","new")){
                Path src=Path.of(version.equals("old")?args[1]:args.length>2?args[2]:".");
                Path stage=root.resolve(version);
                Path backendPath=Path.of(base+"includes/backend.cfm");
                String backend=Files.readString(Files.exists(src.resolve(backendPath))?src.resolve(backendPath):backendPath);
                String roles=backend.substring(0,backend.indexOf("<cfquery name=\"qBusinessAccountTableCheck"));
                if(roles.toLowerCase().contains("<cfquery")) throw new IllegalStateException("Review role initialization");
                for(String rel:List.of(base+"index.cfm",base+"home.cfm",base+"delegation_home.cfm",base+"delegation_queue.cfm","includes/estrutura/head.cfm","includes/estrutura/footer.cfm","ads/includes/workspace_admin_vouchers.cfm")){
                    Path source=src.resolve(rel);
                    if(!Files.exists(source) && !rel.equals(base+"home.cfm")) source=Path.of(rel);
                    String code=Files.readString(source);
                    if(code.toLowerCase().contains("<cfquery"))throw new IllegalStateException("Unexpected SQL in "+rel);
                    file(stage,rel,code.replace("URL.","VARIABLES.mockUrl."));
                }
                file(stage,"includes/backend/backend_login.cfm",LOGIN);
                file(stage,base+"includes/backend.cfm",roles.replace("URL.user_busca","VARIABLES.mockUrl.user_busca")+DATA);
                file(stage,base+"includes/perfil_publico.cfm","<p>Sem dados públicos.</p>");
                file(stage,"includes/estrutura/header.cfm",version.equals("new") ? "<link rel=\"stylesheet\" href=\"/assets/css/runpro-main-width.css\"><!--users-fixture-header--><header class=\"business-shell-header\"><nav id=\"main-sidenav\"></nav></header>" : "<!--users-fixture-header-->");
                for(String state:STATES){
                    engine.eval("<cfapplication name='runproUsers'><cfset state='"+state+"'/>"+
                        "<cfsavecontent variable='markup'><cfinclude template='/"+version+"/"+base+"index.cfm'/></cfsavecontent>"+
                        (version.equals("new") ? "<cfset cacheHeader=getPageContext().getResponse().getHeader('Cache-Control')/>" : ""));
                    if(version.equals("new") && !"no-store, private".equals(engine.get("cacheHeader")))
                        throw new IllegalStateException("Missing private Cache-Control response header for "+state);
                    file(out,version+"/"+state+".html",String.valueOf(engine.get("markup")));
                }
                System.out.println("Rendered "+STATES.length+" states: "+version);
            }
            for (boolean admin : List.of(true,false)){
                engine.eval("<cfset adsAccessCanAdminVouchers="+admin+"/>" + """
                    <cfscript>
                        adsV1CanAdminVoucherMutate=adsAccessCanAdminVouchers;
                        adsV1AdminVoucherApiReady=true;
                        adsV1Csrf="ads&csrf";
                        voucherCreateToken=repeatString("d",64);
                        qAdsV1AdminVouchers=queryNew("codigo");
                        qAdsV1AdminVoucherAccounts=queryNew("id_conta,nome_conta,status");
                        queryAddRow(qAdsV1AdminVoucherAccounts,{id_conta:12,nome_conta:"Maratona da Orla",status:"ATIVA"});
                        template="/ads/";
                    </cfscript>
                    <cfsavecontent variable="markup">
                    <!DOCTYPE html><html lang="pt-br"><cfinclude template="/new/includes/estrutura/head.cfm"/>
                    <body data-mdb-theme="dark" class="bg-dark-subtle">
                      <link rel="stylesheet" href="/assets/css/runpro-main-width.css">
                      <header class="business-shell-header"><nav id="main-sidenav"></nav></header>
                      <main><div class="runpro-main-content">
                        <cfinclude template="/new/ads/includes/workspace_admin_vouchers.cfm"/>
                      </div></main>
                    </body></html>
                    </cfsavecontent>
                    """);
                file(out,admin?"new/adsGlobal.html":"new/adsRestricted.html",String.valueOf(engine.get("markup")));
            }
            System.exit(0);
        }catch(Throwable e){e.printStackTrace();System.exit(1);}
    }
}

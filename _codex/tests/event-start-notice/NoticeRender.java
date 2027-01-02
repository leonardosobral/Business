import java.nio.file.*;
import javax.script.ScriptEngine;

class NoticeRender {
 public static void main(String[] args) {
  try {
    Path output=Path.of(args[0]).toAbsolutePath();
    Path site=Files.createDirectories(output.resolve("web"));
    Path business=Path.of(args[1]);
    System.setProperty("lucee.cli.contextRoot",site.toString());
    System.setProperty("lucee.base.dir",output.resolve("engine").toString());
    ScriptEngine engine=new lucee.runtime.script.CFMLTagEngineFactoryImpl().getScriptEngine();
    for(String path:new String[]{"services/EventStartNotice.cfc","services/accountDelegation/Policy.cfc","eventos/includes/backend/event_delegation.cfm","eventos/includes/backend/event_start_notice.cfm","eventos/includes/event_start_notice_form.cfm"}) {
     String code=Files.readString(Path.of(path)).replaceAll("\\bURL(?=[.\\[])","request.query");
     if(path.endsWith(".cfm")) code=code.replace("getBaseTemplatePath() EQ getCurrentTemplatePath()","false");
     Files.createDirectories(site.resolve(path).getParent());
     Files.writeString(site.resolve(path),code);
    }
    Path delegation=Path.of("includes/parts/business_delegation_form.cfm");
    Files.createDirectories(site.resolve(delegation).getParent());
    Files.copy(business.resolve(delegation),site.resolve(delegation),StandardCopyOption.REPLACE_EXISTING);
    String tests=Files.readString(Path.of("_codex/tests/event-start-notice/contract.cfm"));
    String init="<cfapplication name='runProNoticeTests' sessionmanagement='true'/>";
    String demo=Files.readString(Path.of("_codex/tests/event-start-notice/fixture.txt"));
    engine.eval(init+"<cfsavecontent variable='result'>"+tests+"</cfsavecontent>"+demo);
    System.out.println(engine.get("result"));
    for(String state:new String[]{"confirmed","pending","draft","expired","blocked"}){
      Files.writeString(output.resolve(state+".html"),String.valueOf(engine.get(state+"Markup")));
    }
    System.out.println("Rendering OK");
    System.exit(0);
  } catch(Throwable e){e.printStackTrace();System.exit(1);}
 }
}

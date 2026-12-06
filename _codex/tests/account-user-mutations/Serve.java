import io.undertow.Undertow;
import io.undertow.servlet.Servlets;
import io.undertow.server.handlers.resource.PathResourceManager;
import java.nio.file.*;
public class Serve {
 public static void main(String[] args) throws Exception{
  var root=Path.of("").toAbsolutePath();
  System.setProperty("lucee.server.dir",root+"/engine");
  var deployment=Servlets.deployment().setClassLoader(Serve.class.getClassLoader()).setContextPath("/").setDeploymentName("fixture")
     .setResourceManager(new PathResourceManager(root.resolve("site")))
     .addServlets(Servlets.servlet("cfml",lucee.loader.servlet.CFMLServlet.class).addMapping("*.cfm").setLoadOnStartup(1));
  var manager=Servlets.defaultContainer().addDeployment(deployment);manager.deploy();
  var handler=manager.start();
  String secret=Files.readString(root.resolve("token")).trim();
  var app=Undertow.builder().addHttpListener(Integer.parseInt(args[0]),"127.0.0.1").setHandler(ex->{
    if(!secret.equals(ex.getRequestHeaders().getFirst("X-Fixture-Token"))){ex.setStatusCode(403);ex.endExchange();return;}
    handler.handleRequest(ex);
  }).build();
  app.start();
 }
}

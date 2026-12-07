"""PG_BIN=/path/to/pg/bin python3 -B _codex/tests/event-link-review/check.py

Uses the private HTTP/PostgreSQL fixture from access-review. The entry point
replaces authentication with synthetic identities and omits unrelated editors.
"""
from concurrent.futures import ThreadPoolExecutor
from html import unescape
from http.client import HTTPConnection
from importlib.util import module_from_spec, spec_from_file_location
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from urllib.parse import urlencode

spec = spec_from_file_location("reviews", Path(__file__).parents[1] / "access-review/check.py")
reviews = module_from_spec(spec)
spec.loader.exec_module(reviews)


def prepare(work, port):
    reviews.prepare(work, port)
    site = work / "site"
    for name in ("event_link_review", "backend_evento_solicitacoes", "event_mutations", "event_delegation"):
        dst = site / "eventos/includes/backend" / (name + ".cfm")
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(reviews.REPO / dst.relative_to(site), dst)
    shutil.copytree(reviews.REPO / "services", site / "services")
    shutil.copytree(reviews.REPO / "includes/parts", site / "includes/parts")
    shutil.copy(reviews.REPO / "eventos/solicitacoes_eventos.cfm", site / "eventos")
    app = (site / "Application.cfc").read_text()
    (site / "Application.cfc").write_text(app.replace("this.datasource=", "this.datasources.runner_dba=this.datasources.runnerhub; this.datasource="))
    index = (reviews.REPO / "eventos/index.cfm").read_text()
    entry = index.split('<cfinclude template="../includes/backend/backend_login.cfm"/>')[1].split('<cfinclude template="includes/variaveis.cfm"/>')[0]
    (site / "eventos/index.cfm").write_text('''<cfscript>
    request.businessIdentity={id:val(url.actor ?: 9)};
    qPerfil=queryNew('id','Integer',[[url.profile ?: request.businessIdentity.id]]);
    businessAccountContextCsrf=repeatString('A',64);
    businessRealIsAdmin=!!val(url.admin ?: (request.businessIdentity.id==9 ? 1 : 0));
    businessEffectiveIsAdmin=businessRealIsAdmin;
    businessAccountSimulationActive=!!val(url.simulation ?: 0);
    businessEffectiveAccountIds=url.scope ?: "0";
    businessPendingAccountId=url.pending ?: "";
    if(structKeyExists(url,'context'))request.businessAccessContext={accessMode=url.context};
    </cfscript>''' + entry + '''
    <cftry>
      <cfinclude template="includes/backend/backend_evento_solicitacoes.cfm"/>
      <cfinclude template="solicitacoes_eventos.cfm"/>
      <cfcatch type="BusinessDelegation"><cfheader statuscode="409"/><cfoutput>#cfcatch.message#</cfoutput></cfcatch>
    </cftry>''')
    ddl = (reviews.REPO / "_codex/sql/ddl.sql").read_text()
    req = re.search(r"create table public\.tb_conta_evento_solicitacoes\s*\([^;]+;", ddl)[0]
    file = site / "schema.sql"
    file.write_text(file.read_text().replace("CREATE TABLE tb_conta_evento_solicitacoes(id_conta bigint);",req) + '''
    ALTER TABLE tb_evento_corridas ADD ativo boolean DEFAULT true, ADD tag text, ADD cidade text,
        ADD estado text, ADD data_inicial date, ADD data_final date;
    CREATE FUNCTION unaccent(text) RETURNS text LANGUAGE SQL AS $$ SELECT $1 $$;
    CREATE TABLE tb_log(log_item text,log_item_id text,log_user text,site text);
    ''')
    file = site / "fixture.sql"
    file.write_text(file.read_text().replace("TRUNCATE ", "TRUNCATE tb_conta_evento_solicitacoes,tb_log,") + '''
    INSERT INTO tb_conta_eventos(id_conta,id_evento,status,usuario_cadastro) VALUES (2,2,'PENDENTE',5);
    INSERT INTO tb_conta_evento_solicitacoes(id_conta,id_evento,status,id_usuario_solicitante) VALUES (2,2,'PENDENTE',5);
    ''')
    file = site / "fixture.cfm"
    file.write_text(file.read_text().replace("writeOutput(queryExecute(", '''
    if(structKeyExists(url,'changed'))queryExecute("UPDATE tb_conta_eventos SET status='ATIVO' WHERE id_conta=2 AND id_evento=2");
    if(structKeyExists(url,'removed'))queryExecute("DELETE FROM tb_conta_eventos WHERE id_conta=2 AND id_evento=2");
    writeOutput(queryExecute(''').replace("'users',", """
    'events',(select json_agg(e order by id_conta_evento) from tb_conta_eventos e),
    'requests',(select json_agg(r order by id_solicitacao) from tb_conta_evento_solicitacoes r),
    'logs',(select count(*) from tb_log),
    'users',"""))


def check(work, port):
    key = (work / "token").read_text()
    def http(path, data=None):
        conn = HTTPConnection("127.0.0.1", port, timeout=40)
        conn.request("GET" if data is None else "POST", path, urlencode(data or {}, doseq=True),
                     {"X-Fixture-Token":key, "Content-Type":"application/x-www-form-urlencoded"})
        r = conn.getresponse()
        result = r.status, r.read().decode().strip()
        conn.close()
        if r.status >= 500:
            raise RuntimeError(re.sub(r"\s+", " ", re.sub("<.*?>"," ",result[1]))[:1600])
        return result

    def view(data=None, **identity):
        return http("/eventos/index.cfm?" + urlencode(identity), data)

    def state(reset=False, flag=""):
        return json.loads(http("/fixture.cfm?" + flag, {} if reset else None)[1])

    def form(**context):
        body = view(**context)[1]
        posted = [part for part in re.findall(r'<form method="post"[^>]*>(.*?)</form>',body,re.S)
                  if 'evento_solicitacao_action' in part]
        assert posted, body[-800:]
        return {name:unescape(value) for name,value in re.findall(r'type="hidden" name="([^"]+)" value="([^"]*)"',posted[-1])}

    def deny(desc, data, **identity):
        before=state()
        status,body=view(data,**identity)
        assert body and status in (200,400,403,405,409) and before==state(), (desc,status,body[-300:])
        print("PASS",desc)

    def accept(desc,data,**identity):
        status,body=view(data,**identity)
        assert status in (302,303), (desc,status,body[-700:])
        print("PASS",desc)
        return state()

    action, token = "evento_solicitacao_action", "business_account_access_csrf"
    state(True)
    for decision in ("aprovar","negar"):
        f=form() | {action:decision}
        deny("GET "+decision,None,**f)
        deny("wrong token "+decision,f|{token:"a"*64})
        deny("missing token "+decision,{k:v for k,v in f.items() if k!=token})
        deny("mixed editor "+decision,f|{"action":"editar_evento_configuracoes"})
        deny("mixed URL "+decision,f,**{action:"solicitar"})
        deny("wrong identity "+decision,f,profile=1)
        deny("simulation "+decision,f,simulation=1)
        deny("direct "+decision,f,context="DIRECT")
        deny("delegated "+decision,f,context="DELEGATED")
        deny("revoked admin "+decision,f,actor=1,admin=1)
        deny("stale revision "+decision,f|{"event_request_version":"1"})
        deny("duplicate actions "+decision,f|{action:["negar","aprovar"]})
        s=accept(decision,f)
        assert len(s["effects"])==1 and s["requests"][0]["id_usuario_revisor"]==9
        assert s["events"][-1]["status"]==("ATIVO" if decision=="aprovar" else "INATIVO")
        deny("replay",f)
        state(True)

    for flag in ("changed","removed"):
        old=form()
        links=state(flag=flag+"=1")["events"]
        deny("stale "+flag,old|{action:"negar"})
        current=form()
        deny("cannot overwrite "+flag,current|{action:"aprovar"})
        assert accept("close conflict "+flag,current|{action:"negar"})["events"]==links
        state(True)

    old=form()
    with ThreadPoolExecutor(2) as workers:
        results=list(workers.map(lambda a:view(old|{action:a})[0],["aprovar","negar"]))
    assert sorted(results)==[302,409] and len(state()["effects"])==1
    print("PASS simultaneous decisions")

    for context in ({"actor":6,"pending":3},{"actor":1,"scope":1}):
        state(True)
        f=form(evento_referencia='2',**context)
        assert f[action]=="solicitar" and f["event_previous_request"]=="0"
        deny("forged solicitation",f|{token:"A"},**context)
        deny("wrong account",f|{"id_conta_solicitacao":"2"},**context)
        s=accept("request "+str(context),f,**context)
        assert s["logs"]==1 and s["requests"][-1]["id_usuario_solicitante"]==context["actor"]
        deny("duplicate request",f,**context)
        accept("decline",form()|{action:"negar"})
        deny("request replay after decline",f,**context)
        fresh=form(evento_referencia="2",**context)
        assert fresh["event_previous_request"]!="0"
        accept("new request after decline",fresh,**context)
        result=accept("approve",form()|{action:"aprovar"})
        if "pending" in context:
            assert result["accounts"][2]["status"]=="PENDENTE"
            assert result["events"][-1]["usuario_cadastro"]==context["actor"]
    state(True)
    context={"actor":1,"scope":1}
    f=form(evento_referencia='2',**context)
    deny("blocked membership",f,actor=4,scope=1)
    deny("membership removed",f,actor=7,scope=1)
    deny("mismatched account status",f,actor=1,pending=1)
    with ThreadPoolExecutor(2) as workers:
        results=list(workers.map(lambda _:view(f,**context)[0],range(2)))
    assert sorted(results)==[302,409] and state()["logs"]==1 and len(state()["requests"])==2
    print("PASS simultaneous requests")
    print("PASS event requests and decisions")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="event-review-") as directory:
        work=Path(directory)
        pg=reviews.free_port()
        prepare(work,pg)
        subprocess.run(["javac","-proc:none","-cp",reviews.CLASSES,"-d",work,reviews.HARNESS/"Serve.java"], check=True)
        subprocess.run([reviews.PG/"initdb","-D","data","--auth=scram-sha-256","--pwfile=secret",
                        "-U","runpro_fixture","--no-locale","-E","UTF8"],cwd=work,check=True)
        with reviews.serve(work,pg,[reviews.PG/"postgres","-D","data","-h","127.0.0.1","-p",str(pg),"-k",""]):
            port=reviews.free_port()
            with reviews.serve(work,port,["java","-Djava.io.tmpdir="+directory,"-cp",".:"+reviews.CLASSES,"Serve",str(port)]):
                check(work,port)

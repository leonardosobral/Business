"""Test the real CFML event handlers with real session cookies over loopback."""
from concurrent.futures import ThreadPoolExecutor
from http.client import HTTPConnection
from pathlib import Path
from threading import Barrier
from urllib.parse import urlencode
import json
import re
import sys
import time

fixture_secret = Path("token").read_text().strip()
csrf = "business_account_access_csrf"
action = "account_event_action"
batch_token = "event_batch_token"


class Client:
    def __init__(self):
        # Spoof a different admin. Audit and authority must come from the trusted identity.
        self.cookies = {"id": "10"}

    def request(self, path, data=None):
        cookies = "; ".join(k + "=" + v for k, v in self.cookies.items())
        conn = HTTPConnection("127.0.0.1", int(sys.argv[1]), timeout=30)
        conn.request("POST" if data is not None else "GET", path, urlencode(data or {}, doseq=True),
                     {"X-Fixture-Token": fixture_secret, "Cookie": cookies,
                      "Content-Type": "application/x-www-form-urlencoded"})
        res = conn.getresponse()
        raw = res.read().decode().strip()
        conn.close()
        if res.status >= 500:
            error = re.sub(r"<(script|style)\b.*?</\1>", "", raw, flags=re.I|re.S)
            raise RuntimeError(re.sub(r"\s+", " ", re.sub("<.*?>", " ", error))[:2000])
        for key, value in res.getheaders():
            if key.lower() == "set-cookie":
                k, v = value.split(";", 1)[0].split("=", 1)
                self.cookies[k] = v
        return res.status, raw, res.getheader("location", "")

    def mutate(self, data, **context):
        query = {"conta_id": (data or {}).get("id_conta", 1)} | context
        return self.request("/index.cfm?" + urlencode(query), data)

    def batch(self, events, status="ATIVO", acct=1, actor=9, **context):
        code, token, _ = self.mutate(None, issue=1, conta_id=acct, actor=actor, **context)
        assert code == 200 and len(token) >= 16 and not re.search(r"[\s<>]", token)
        return {csrf: "A"*64, action: "vincular", "id_conta": acct, "id_evento": events,
                "status": status, batch_token: token}


client = Client()


def snapshot(reset=False):
    code, data, _ = client.request("/fixture.cfm", {} if reset else None)
    assert code == 200
    return {(row["id_conta"],row["id_evento"]): row for row in json.loads(data)}


def row_form(s, acct=1, event=1, op="salvar", status="INATIVO"):
    row = s[acct,event]
    return {csrf: "A"*64, action: op, "id_conta": acct, "id_evento": event,
            "event_version": row["event_version"], "id_conta_evento": row["id_conta_evento"], "status": status}


def deny(desc, data, expected=None, session=client, **context):
    before = snapshot()
    code, body, url = session.mutate(data, **context)
    assert code in (200,400,403,405,409) and body and not url, (desc,code,body[:200],url)
    assert expected is None or code == expected, (desc,code,body[:200])
    assert snapshot() == before, (desc,"mutation")
    print("PASS", desc, code)


def accept(desc, data, **context):
    code, body, url = client.mutate(data, **context)
    assert code in (302,303) and "tab=eventos" in url and "sucesso=" in url, (desc,code,body[:220],url)
    print("PASS", desc, code)
    return snapshot()


def guards():
    old = snapshot(True)
    edit = row_form(old)
    remove = row_form(old,op="remover")
    add = client.batch([4,5])
    for data in (edit,remove,add):
        name = data[action]
        deny(name+" GET", None, 405, account_event_action=name, id_evento=1)
        deny(name+" CSRF missing", {k:v for k,v in data.items() if k != csrf}, 403)
        deny(name+" CSRF invalid", data | {csrf:"a"*64}, 403)
        deny(name+" CSRF duplicate", data | {csrf:[data[csrf]]*2}, 403)
        deny(name+" URL action", data, 400, account_event_action=name)
        deny(name+" mixed action", data | {"account_user_action":"salvar"},400)
        deny(name+" duplicated action", data | {action:[name,name]},400)
        deny(name+" account mismatch", data, 400, conta_id=2)
        deny(name+" no permission", data, 403, manage=0)
        deny(name+" no global access", data, 403, globalAdmin=0)
        deny(name+" simulation", data, 403, simulation=1)
        deny(name+" delegated access", data, 403, context="DELEGATED")
        deny(name+" direct access", data, 403, context="DIRECT")
        deny(name+" identity mismatch", data, 403, profile=10)
    for actor in (1,2,3,4,5,6,7):
        # Even a stale global flag in application memory cannot bypass the DB check.
        deny("role/blocked/unaffiliated "+str(actor), edit, actor=actor)
    for key in ("id_evento","id_conta","id_conta_evento","event_version"):
        for bad in ("0","-1","01","1.0","1e0",[1,1],"999999999999999999999"):
            deny("bad "+key+" "+str(bad), edit | {key:bad}, conta_id=1)
    deny("no row id", {k:v for k,v in remove.items() if k!="id_conta_evento"})
    deny("no version", {k:v for k,v in remove.items() if k!="event_version"})
    deny("other event", remove | {"id_evento":2})
    deny("other link", remove | {"id_conta_evento":old[2,1]["id_conta_evento"]})
    deny("invalid status", edit | {"status":"INVALID"})
    deny("no status change", edit | {"status":"ATIVO"})
    deny("old batch form", {csrf:edit[csrf],action:"salvar","status":"ATIVO","id_conta":1,"id_evento":[2,4]})


def lifecycle():
    old = snapshot(True)
    add = client.batch([4,5,5], "PENDENTE")
    s = accept("add deduplicated batch", add)
    assert len(s) == len(old)+2 and all(s[k] == v for k,v in old.items())
    assert all(s[1,i]["usuario_cadastro"] == 9 and s[1,i]["status"] == "PENDENTE" for i in (4,5))
    deny("replay same batch", add)
    deny("replay with different eligible selection", add | {"id_evento":6})
    edit = row_form(s,event=2,status="ATIVO")
    updated = accept("explicitly activate inactive row",edit)
    assert updated[1,2]["status"] == "ATIVO" and updated[1,2]["usuario_cadastro"] == 10
    assert updated[1,2]["event_version"] != s[1,2]["event_version"]
    deny("stale edit", edit | {"status":"PENDENTE"})
    deny("stale removal", edit | {action:"remover"})
    remove = row_form(updated,event=4,op="remover")
    deleted = accept("remove row", remove)
    assert (1,4) not in deleted and deleted[2,1] == old[2,1]
    deny("duplicate delete",remove)
    deny("replayed batch cannot restore deleted row",add | {"id_evento":4})
    new = accept("relink after fresh search",client.batch(4))
    assert new[1,4]["id_conta_evento"] != remove["id_conta_evento"]
    deny("stale delete after relink",remove | {"event_version":new[1,4]["event_version"]})
    for acct in (3,4):
        s = accept("manage pending/suspended workspace "+str(acct),client.batch(4,acct=acct))
        assert s[acct,4]["status"] == "ATIVO"


def batch_guards():
    snapshot(True)
    add = client.batch(4)
    deny("no batch token", {k:v for k,v in add.items() if k!=batch_token})
    deny("bad batch token", add | {batch_token:"X"*64})
    deny("batch token from another session",add,session=Client())
    deny("batch from other account",client.batch(4) | {"id_conta":2})
    deny("batch from other admin",client.batch(4),actor=10)
    deny("expired batch",client.batch(4,expire=1))
    deny("too many selections",client.batch([4]*51),400)
    prior = client.batch(4)
    for _ in range(24):
        client.batch(4)
    deny("older search token falls out of bounded session cache",prior)
    for bad in ([],[2,4],[3,4],[4,8],[4,11],[4,999],[4,"2e0"],[4,"2147483648"]):
        deny("ineligible/malformed batch "+str(bad),client.batch(bad))
    stale = client.batch([4,5])
    accept("parallel UI view links inactive event",client.batch(5,"INATIVO"))
    deny("stale batch must roll back all",stale)


def simultaneous(desc, a, b):
    gate = Barrier(2)

    def run(data):
        gate.wait()
        return client.mutate(data)

    with ThreadPoolExecutor(2) as pool:
        results = list(pool.map(run,[a,b]))
    winners = [i for i,(code,_,_) in enumerate(results) if code in (302,303)]
    assert len(winners) == 1, (desc,results)
    print("PASS",desc,"only one commit")
    return winners[0],snapshot()


def races():
    old = snapshot(True)
    i,s = simultaneous("concurrent edit/delete",row_form(old),row_form(old,op="remover"))
    assert ((1,1) not in s) if i else (s[1,1]["status"] == "INATIVO")
    old = snapshot(True)
    batch = client.batch([4,5])
    i,s = simultaneous("same token, different selections",batch,batch | {"id_evento":[6,7]})
    assert set(s)-set(old) == ({(1,6),(1,7)} if i else {(1,4),(1,5)})
    old = snapshot(True)
    i,s = simultaneous("distinct tokens, overlapping batches",client.batch([4,5]),client.batch([6,5],"INATIVO"))
    assert set(s)-set(old) == ({(1,6),(1,5)} if i else {(1,4),(1,5)})
    assert s[1,5]["status"] == ("INATIVO" if i else "ATIVO")


def wait(kind):
    deadline = time.monotonic()+2
    while time.monotonic() < deadline:
        if int(client.request("/race.cfm")[1].split(",")[kind]):
            return True
        time.sleep(.015)
    return False


def changed_during_transaction(op):
    old = snapshot(True)
    data = row_form(old,op="remover") if op=="row" else client.batch([4,5])
    with ThreadPoolExecutor(2) as pool:
        change = pool.submit(client.request,"/race.cfm",{"op":op})
        assert wait(0),("change not running",op,change.result())
        apply = pool.submit(client.mutate,data)
        assert wait(1),("no DB lock",op,apply.result())
        assert change.result()[0] == 200
        code,body,url = apply.result()
        assert code in (200,403,409) and body and not url, (op,code,body,url)
    s = snapshot()
    if op=="row":
        assert s[1,1]["status"] == "PENDENTE"
        old[1,1] = s[1,1]
    if op=="link":
        assert s[1,5]["status"] == "INATIVO"
        old[1,5] = s[1,5]
    assert s == old
    print("PASS",op,"lock observed, stale operation refused")


guards()
lifecycle()
batch_guards()
races()
for op in ("admin","event","row","link"):
    changed_during_transaction(op)

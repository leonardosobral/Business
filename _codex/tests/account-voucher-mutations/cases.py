"""Test the real CFML voucher handlers with real session cookies over loopback."""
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
action = "account_voucher_action"
ticket = "voucher_create_token"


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

    def create(self, acct=1, ads=False, **context):
        query = {"ads":1} if ads else {}
        code, token, _ = self.mutate(None,issue=1,conta_id=acct,**query,**context)
        assert code == 200 and len(token) >= 16 and not re.search(r"[\s<>]", token)
        if ads:
            return {"ads_v1_action":"create_admin_voucher","ads_v1_csrf":"B"*64,
                    ticket:token,"voucher_scope":"PROMOTIONAL","voucher_amount":"57.03",
                    "voucher_redemption_role":"ADMIN"}
        return {csrf:"A"*64,action:"salvar","id_conta":acct,"codigo":"",
                "credito":"123.45","data_expiracao":"2099-01-31","papel_resgate":"OWNER",
                "observacao":"Synthetic",ticket:token}


client = Client()


def snapshot(reset=False):
    code, data, _ = client.request("/fixture.cfm", {} if reset else None)
    assert code == 200
    return {v["codigo"]: v for v in json.loads(data)}


def row_form(s, code, op=None):
    row = s[code]
    return {csrf:"A"*64,action:op or ("cancelar" if row["status"] == 1 else "reativar"),
            "id_conta":row["id_conta"],"id_ad_voucher":row["id_ad_voucher"],
            "voucher_version":row["voucher_version"]}


def post(data, session=client, **context):
    if data and "ads_v1_action" in data:
        context["ads"] = 1
    return session.mutate(data, **context)


def deny(desc, data, expected=None, **context):
    before = snapshot()
    code, body, url = post(data, **context)
    assert code in (200,400,403,405,409) and body and not url, (desc,code,body[:200],url)
    assert expected is None or code == expected, (desc,code,body[:200])
    assert snapshot() == before, (desc,"unexpected mutation")
    print("PASS", desc, code)


def accept(desc, data, **context):
    code, body, url = post(data, **context)
    assert code in (302,303) and "vouchers" in url, (desc,code,body[:220],url)
    print("PASS", desc, code)
    return snapshot()


def guards():
    before = snapshot(True)
    cancel, restore = row_form(before,"ACTIVE"), row_form(before,"OFF")
    for data in (cancel,restore,client.create(),client.create(ads=True)):
        ads = "ads_v1_action" in data
        key = "ads_v1_action" if ads else action
        name = data[key]
        code = "ads_v1_csrf" if ads else csrf
        deny(name+" GET",None,405,**({key:name,"ads":1} if ads else {key:name}))
        deny(name+" no CSRF",{k:v for k,v in data.items() if k!=code},403)
        deny(name+" invalid CSRF",data | {code:data[code].lower()},403)
        deny(name+" duplicate CSRF",data | {code:[data[code]]*2},403)
        deny(name+" URL action",data,400,**{key:name})
        deny(name+" mixed action",data | {"account_user_action":"salvar"},400)
        deny(name+" duplicate action",data | {key:[name,name]},400)
        if not ads:
            deny(name+" account mismatch",data,400,conta_id=2)
        deny(name+" no global access",data,403,globalAdmin=0)
        deny(name+" simulation",data,403,simulation=1)
        deny(name+" delegated access",data,403,context="DELEGATED")
        deny(name+" direct access",data,403,context="DIRECT")
        deny(name+" identity mismatch",data,403,profile=10)
    for actor in (1,2,3,4,5,6,7):
        deny("non-global actor "+str(actor),cancel,actor=actor)
    for key in ("id_ad_voucher","id_conta","voucher_version"):
        for bad in ("0","-1","01","1.0","1e0",[1,1],"999999999999999999999"):
            deny("bad "+key+" "+str(bad),cancel | {key:bad},conta_id=1)
    deny("no voucher revision",{k:v for k,v in cancel.items() if k!="voucher_version"})
    deny("other account's voucher",row_form(before,"OTHER") | {"id_conta":1})
    deny("unrecognized action",cancel | {action:"resgatar"})
    deny("not a credit editor",cancel | {"credito":"999"},400)
    for key in ("REDEEMED","USED-DATE","USED-USER","EXPIRED","RESERVED","SPENT","LEDGER","APPLIED","UNKNOWN",
                "PROMO-ASSIGNED","ZERO-CREDIT"):
        deny("immutable "+key,row_form(before,key))
    deny("repeat cancel",row_form(before,"OFF","cancelar"))
    deny("repeat activate",row_form(before,"ACTIVE","reativar"))


def validation():
    snapshot(True)
    for field,invalid in {
        "credito":["", "0", "-1", "1,5", "1e3", "1.234", "5suffix", ["1","5"], "1000000000000"],
        "codigo":["foo/bar","A"*81,"dot.code","ACTIVE","other"],
        "papel_resgate":["MEDICO","FAKE",["OWNER","ADMIN"]],
        "data_expiracao":["2000-02-01","2030-02-30","2099-13-02","bob","02/03/2099"],
        "observacao":["X"*501],
    }.items():
        for bad in invalid:
            deny("invalid "+field+" "+str(bad)[:25],client.create() | {field:bad})
    deny("missing ticket",{k:v for k,v in client.create().items() if k!=ticket})
    deny("wrong ticket",client.create() | {ticket:"x"*64})
    deny("expired ticket",client.create(expire=1))
    deny("cross-session ticket",client.create(),session=Client())
    deny("cross-admin ticket",client.create(),actor=10)
    deny("cross-account ticket",client.create() | {"id_conta":2})
    deny("database authority changed",client.create(actor=2),actor=2)
    prior = client.create()
    for _ in range(24):
        client.create()
    deny("older ticket removed from cache",prior)
    deny("cross-screen Ads to account",client.create() | {ticket:client.create(ads=True)[ticket]})
    deny("cross-screen account to Ads",client.create(ads=True) | {ticket:client.create()[ticket]})


def lifecycle():
    old = snapshot(True)
    data = client.create()
    s = accept("automatic voucher",data)
    generated, = set(s) - set(old)
    v = s[generated]
    assert v["id_conta"]==1 and v["status"]==1 and v["voucher_scope"]=="ACCOUNT"
    assert v["credito"]==v["credito_disponivel"]==123.45 and v["data_expiracao"]=="2099-01-31"
    assert v["papel_resgate"]=="OWNER" and v["observacao"]=="Synthetic"
    deny("generated code replay",data)
    deny("replay with new code",data | {"codigo":"NEW"})
    for role in ("ADMIN","OPERADOR","VISUALIZADOR"):
        s = accept("account role "+role,client.create(acct=3) | {"codigo":"new-"+role,"papel_resgate":role,
                                                                 "credito":"250.01","data_expiracao":""})
        assert s["NEW-"+role]["papel_resgate"] == role and s["NEW-"+role]["id_conta"]==3
    cancel = row_form(s,generated)
    before = s[generated]
    s = accept("cancel available voucher",cancel)
    assert s[generated]["status"]==3 and before["voucher_version"]!=s[generated]["voucher_version"]
    deny("replay cancel",cancel)
    deny("stale restore",cancel | {action:"reativar"})
    restore = row_form(s,generated)
    s = accept("reactivate fresh revision",restore)
    assert s[generated]["status"]==1
    for key,val in before.items():
        if key not in ("voucher_version","data_atualizacao"):
            assert val==s[generated][key], (key,val)
    assert all(s[key]==row for key,row in old.items())
    deny("stale cancel after restoring",cancel)
    deny("duplicate reactivation",restore)
    amount = "999999999999.99"
    accept("exact cents at numeric(14,2) limit",client.create() | {"credito":amount,"codigo":"LIMIT"})
    exact = json.loads(client.request("/fixture.cfm")[1],parse_float=str)
    row = next(v for v in exact if v["codigo"]=="LIMIT")
    assert row["credito"]==row["credito_disponivel"]==amount


def ads_form():
    old = snapshot(True)
    data = client.create(ads=True)
    for field in ("voucher_amount","voucher_redemption_role","voucher_scope",ticket):
        deny("Ads missing "+field,{k:v for k,v in data.items() if k != field},400)
    deny("Ads account without id",data | {"voucher_scope":"ACCOUNT"},400)
    deny("Ads promotional with id",data | {"voucher_account_id":"1"},400)
    deny("Ads invalid scope",data | {"voucher_scope":"global"},400)
    deny("Ads duplicate id",data | {"voucher_scope":"ACCOUNT","voucher_account_id":[1,1]},400)
    deny("Ads invalid amount",data | {"voucher_amount":"100.222"})
    deny("Ads non-admin",client.create(ads=True,actor=2),actor=2)
    deny("Ads suspended account",client.create(ads=True) | {"voucher_scope":"ACCOUNT","voucher_account_id":4})
    s = accept("Ads promotional",data)
    name, = set(s) - set(old)
    v = s[name]
    assert v["id_conta"] is None and v["voucher_scope"]=="PROMOTIONAL" and v["papel_resgate"]=="ADMIN"
    assert v["credito"]==v["credito_disponivel"]==57.03 and not v["data_expiracao"]
    deny("Ads replay",data)
    s = accept("Ads restricted",client.create(ads=True) | {"voucher_scope":"ACCOUNT",
               "voucher_account_id":2,"voucher_code":"ADS-TEST","voucher_note":"Note"})
    assert s["ADS-TEST"]["voucher_scope"]=="ACCOUNT" and s["ADS-TEST"]["id_conta"]==2
    deny("duplicate Ads code in account",client.create() | {"codigo":"ads-test"})


def parallel(desc, a, b):
    gate = Barrier(2)
    def run(data):
        gate.wait()
        return post(data)
    with ThreadPoolExecutor(2) as pool:
        results = list(pool.map(run,[a,b]))
    winners = [i for i,(code,_,_) in enumerate(results) if code in (302,303)]
    assert len(winners) == 1,(desc,results)
    print("PASS",desc,"only one commit")
    return winners[0],snapshot()


def races():
    old = snapshot(True)
    for code in ("ACTIVE","OFF"):
        f = row_form(old,code)
        _,s = parallel("concurrent "+f[action],f,f)
        assert s[code]["status"] == (1 if code=="OFF" else 3)
        assert s[code]["credito"]==s[code]["credito_disponivel"]==old[code]["credito"]
    for ads in (False,True):
        old = snapshot(True)
        data = client.create(ads=ads)
        _,s = parallel("concurrent automatic voucher "+("Ads" if ads else "account"),data,data)
        assert len(s)==len(old)+1
    old = snapshot(True)
    i,s = parallel("same code across Ads and accounts",
                   client.create() | {"codigo":"shared"},client.create(ads=True) | {"voucher_code":"SHARED"})
    assert len(s)==len(old)+1 and s["SHARED"]["voucher_scope"]==("PROMOTIONAL" if i else "ACCOUNT")
    assert s["SHARED"]["credito"]==s["SHARED"]["credito_disponivel"]==(57.03 if i else 123.45)


def wait(kind):
    until=time.monotonic()+2
    while time.monotonic()<until:
        if int(client.request("/race.cfm")[1].split(",")[kind]):
            return True
        time.sleep(.015)
    return False


def changed_during_transaction(op, creation=False):
    before = snapshot(True)
    data = client.create() if creation else row_form(before,"ACTIVE")
    with ThreadPoolExecutor(2) as pool:
        change=pool.submit(client.request,"/race.cfm",{"op":op})
        assert wait(0),("change not running",op,change.result())
        attempt=pool.submit(post,data)
        assert wait(1),("no lock",op,attempt.result())
        assert change.result()[0]==200
        status,msg,loc=attempt.result()
        assert status in (200,403,409) and msg and not loc,(op,status,msg,loc)
    s=snapshot()
    if op in ("credit","row","status"):
        before["ACTIVE"]["voucher_version"]=s["ACTIVE"]["voucher_version"]
        before["ACTIVE"].update({"credit":{"credito_disponivel":50.25},"row":{"observacao":"modified"},
                                 "status":{"status":3}}[op])
    assert before==s,(op,"stale write")
    print("PASS",op,"creation" if creation else "status","lock observed, stale action blocked")


guards()
validation()
lifecycle()
ads_form()
races()
for op in ("admin","credit","row","status","reservation"):
    changed_during_transaction(op)
changed_during_transaction("admin",creation=True)

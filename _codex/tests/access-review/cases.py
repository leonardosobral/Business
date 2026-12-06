"""Exercise both decision handlers over loopback. No live identities or integrations."""
from concurrent.futures import ThreadPoolExecutor
from http.client import HTTPConnection
from pathlib import Path
from threading import Barrier
from urllib.parse import urlencode
import json
import re
import sys
import time

secret = Path("token").read_text().strip()
global_admin = {"actor": 9, "globalAdmin": 1}
token = "business_account_access_csrf"
actions = {"reg": "account_registration_action", "med": "medical_access_action"}
ids = {"reg": "id_solicitacao", "med": "id_solicitacao_medica"}


def http(url, data=None):
    conn = HTTPConnection("127.0.0.1", int(sys.argv[1]), timeout=30)
    conn.request("POST" if data is not None else "GET", url, urlencode(data or {}, doseq=True),
                 {"X-Fixture-Token": secret, "Cookie": "id=9", "Content-Type": "application/x-www-form-urlencoded"})
    r = conn.getresponse()
    raw = r.read().decode().strip()
    conn.close()
    if r.status >= 500:
        raise RuntimeError(re.sub(r"\s+", " ", re.sub("<.*?>", " ", raw))[-2000:])
    return r.status, raw, r.getheader("location", "")


def snapshot(reset=False):
    status, body, _ = http("/fixture.cfm", {} if reset else None)
    assert status == 200
    return json.loads(body)


def review(data, **context):
    return http("/index.cfm?" + urlencode(context), data)


def form(kind, req=1, action="aprovar", **fields):
    return {token: "A" * 64, actions[kind]: action, ids[kind]: req} | fields


def link(s, acct, user):
    return next((v for v in s["links"] if v["id_usuario"] == user and v["id_conta"] == acct), None)


def effects(s):
    return [(v["action"], v["target"], v["actor"]) for v in s["effects"] or []]


def deny(desc, data, expected=None, **context):
    old = snapshot()
    status, msg, redirect = review(data, **context)
    assert status in (200, 400, 403, 405, 409) and msg and not redirect, (desc, status, msg[:220], redirect)
    assert expected is None or status == expected, (desc, status, msg[:220])
    assert old == snapshot(), (desc, "mutation")
    print("PASS", desc, status, msg[:100])


def accept(desc, data, **context):
    status, msg, redirect = review(data, **context)
    assert status in (302, 303) and "sucesso=" in redirect, (desc, status, msg[:250], redirect)
    print("PASS", desc, status)
    return snapshot()


def guard(kind):
    snapshot(True)
    field = actions[kind]
    rid = ids[kind]
    for action in ("aprovar", "recusar"):
        f = form(kind, action=action)
        desc = kind + " " + action
        deny(desc + " GET", None, 405, **f)
        deny(desc + " no token", {k:v for k,v in f.items() if k != token}, 403)
        deny(desc + " wrong token", f | {token:"a" * 64}, 403)
        deny(desc + " duplicated token", f | {token:[f[token],f[token]]}, 403)
        deny(desc + " action in URL", f, 400, **{field:action})
        deny(desc + " identity mismatch", f, 403, profile=9)
        deny(desc + " missing permission", f, 403, review=0)
        deny(desc + " another account", f, scope=2)
        deny(desc + " simulated global admin", f, actor=9, simulation=1)
        deny(desc + " forged global admin", f, actor=2, globalAdmin=1)
    f = form(kind)
    for actor in (2,3,4,5,6,11,12):
        deny(kind + " non-owner " + str(actor), f, actor=actor)
    deny(kind + " duplicate action", f | {field:["aprovar","recusar"]}, 400)
    deny(kind + " mixed reviews", form("med") | form("reg"), 400)
    deny(kind + " mixed user change", f | {"account_user_action":"salvar"}, 400)
    deny(kind + " mixed account change", f | {"account_action":"salvar"}, 400, **global_admin)
    deny(kind + " token in URL", f, 400, **{token:f[token]})
    for bad in ("01", "0", "-1", "1.0", "1e0", [1,1], "9999999999999999999999"):
        deny(kind + " invalid id " + str(bad), f | {rid:bad}, 400)
    deny(kind + " wrong account", form(kind,3))
    deny(kind + " suspended target", form(kind,6), **global_admin)
    deny(kind + " blocked link", form(kind,4), **global_admin)
    deny(kind + " owner link", form(kind,5), **global_admin)
    deny(kind + " no such request", form(kind,999))


def registration():
    old = snapshot(True)
    p = form("reg",2)
    deny("provisional self-approval", p, actor=6,scope=3)
    deny("provisional invalid token", p | {token:"bad"}, 403, **global_admin)
    deny("ordinary reviewer of provisional", p)
    deny("agency request cannot become legacy owner", form("reg",8), **global_admin)
    deny("owner escalation", form("reg",papel_solicitacao="OWNER"))
    deny("retarget existing access to different account", form("reg",id_conta_existente=2), **global_admin)
    deny("invalid legacy role", form("reg",7,id_conta_existente=2,papel_solicitacao="OWNER"), **global_admin)
    deny("duplicate target account", form("reg",2,id_conta_existente=[1,2]), 400, **global_admin)
    s = accept("owner approval", form("reg",papel_solicitacao="VISUALIZADOR",observacao_revisor="Nota"))
    assert link(s,1,7)["papel"] == "VISUALIZADOR" and link(s,1,7)["status"] == "ATIVO"
    assert s["reg"][0]["id_usuario_revisor"] == 1 and s["reg"][0]["observacao_revisor"] == "Nota"
    deny("duplicate request to same account", form("reg",9,papel_solicitacao="ADMIN"))
    deny("refusal after approval", form("reg",action="recusar"))
    s = accept("owner refusal", form("reg",3, "recusar"), actor=5,scope=2)
    assert s["reg"][2]["status"] == "RECUSADA" and not link(s,2,8)
    assert s["accounts"] == old["accounts"] and not effects(s)
    s = accept("provisional approval", p, **global_admin)
    assert s["reg"][1]["status"] == "APROVADA" and s["accounts"][2]["status"] == "ATIVA"
    assert link(old,3,6) == link(s,3,6)
    assert effects(s) == [("apply",2,9),("refresh",3,9)]
    deny("duplicate provisional approval", p, **global_admin)
    snapshot(True)
    s = accept("provisional refusal", form("reg",2,"recusar"), **global_admin)
    assert s["accounts"][2]["status"] == "CANCELADA" and link(s,3,6)["status"] == "INATIVO"
    assert effects(s) == [("release",2,9),("cancel",3,9)]
    deny("late provisional approval", p, **global_admin)
    snapshot(True)
    move = form("reg",2,id_conta_existente=2,papel_solicitacao="ADMIN")
    s = accept("provisional reassignment", move, **global_admin)
    assert s["reg"][1]["id_conta"] == 2 and link(s,2,6)["papel"] == "ADMIN"
    assert all(a["id_conta"] != 3 for a in s["accounts"]) and not link(s,3,6)
    assert effects(s) == [("reassign",2,9),("apply",2,9),("refresh",2,9)]
    snapshot(True)
    http("/race.cfm", {"op":"conflictingTarget"})
    deny("reassignment conflict rolls back", move, **global_admin)
    http("/race.cfm", {"op":"changedEmail"})
    deny("stale applicant email", form("reg"))
    http("/race.cfm", {"op":"blockedOwner"})
    deny("blocked provisional owner", p, **global_admin)
    s = accept("legacy new account and person", form("reg",7), **global_admin)
    req = s["reg"][6]
    assert link(s,req["id_conta"],req["id_usuario"])["papel"] == "OWNER"


def medical():
    snapshot(True)
    deny("medical inactive event", form("med",2))
    deny("medical would overwrite active operator", form("med",7))
    s = accept("medical owner approval", form("med",observacao_revisor_medica="Nota"))
    assert s["med"][0]["observacao_revisor"] == "Nota" and s["med"][0]["id_usuario_revisor"] == 1
    assert link(s,1,7)["papel"] == "MEDICO" and len(s["notices"]) == 1
    deny("duplicate medical approval", form("med"))
    deny("late medical refusal", form("med",action="recusar"))
    s = accept("medical global refusal", form("med",3,"recusar"), **global_admin)
    assert s["med"][2]["status"] == "RECUSADA" and not link(s,2,8) and len(s["notices"]) == 2
    deny("late medical approval", form("med",3), **global_admin)


def simultaneous(kind, req, decisions):
    snapshot(True)
    barrier = Barrier(2)

    def run(action):
        barrier.wait()
        return review(form(kind,req,action), **global_admin)

    with ThreadPoolExecutor(2) as pool:
        responses = list(pool.map(run, decisions))
    winners = [decision for decision, (status,_,_) in zip(decisions,responses) if status in (302,303)]
    assert len(winners) == 1, responses
    approved = winners[0] == "aprovar"
    s = snapshot()
    assert s[kind][req-1]["status"] == ("APROVADA" if approved else "RECUSADA")
    if req == 2:
        assert effects(s) == ([("apply",2,9),("refresh",3,9)] if approved else [("release",2,9),("cancel",3,9)])
        assert link(s,3,6)["status"] == ("ATIVO" if approved else "INATIVO")
        assert s["accounts"][2]["status"] == ("ATIVA" if approved else "CANCELADA")
    else:
        assert bool(link(s,1,7)) == approved
        assert len(s["notices"] or []) == int(kind == "med")
    print("PASS", kind, req, decisions, "only one committed", winners[0])


def wait(kind):
    end = time.perf_counter() + 2
    while time.perf_counter() < end:
        if int(http("/race.cfm")[1].split(",")[kind]):
            return True
        time.sleep(0.015)
    return False


def changed_permission(kind, op):
    before = snapshot(True)
    with ThreadPoolExecutor(2) as pool:
        task = pool.submit(http, "/race.cfm", {"op":op})
        assert wait(0), ("missing sleep", op, task.result())
        attempt = pool.submit(review, form(kind), **(global_admin if op == "admin" else {}))
        assert wait(1), ("no row lock", kind, op, attempt.result())
        assert task.result()[0] == 200
        status, msg, redirect = attempt.result()
        assert status in (200,403,409) and not redirect and msg, (status,msg,redirect)
    s = snapshot()
    assert s[kind] == before[kind] and not link(s,1,7) and not s["effects"] and not s["notices"]
    print("PASS", kind, op, "lock observed, mutation refused")


def account_guard():
    before = snapshot(True)
    for op in ("salvar", "excluir"):
        data = {"account_action":op, "id_conta":3}
        deny(op + " missing token", data, 403, **global_admin)
        deny(op + " incorrect token", data | {token:"wrong"}, 403, **global_admin)
        deny(op + " non-global admin", data | {token:"A"*64}, 403)
        status, body, redirect = review(data | {token:"A" * 64}, **global_admin)
        # The account save/delete handlers are downstream and outside this isolated fixture.
        assert status == 200 and not body and not redirect and before == snapshot(), (status,body,redirect)
        print("PASS", op, "valid token passed guard")
    assert review({"account_action":"salvar","id_conta":"",token:"A"*64}, **global_admin) == (200,"","")
    print("PASS", "new account form passed guard")


for kind in ("reg","med"):
    guard(kind)
account_guard()
registration()
medical()
for kind, req in (("reg",1),("reg",2),("med",1)):
    for decisions in (("aprovar","aprovar"),("recusar","recusar"),("aprovar","recusar")):
        simultaneous(kind, req, decisions)
for kind in ("reg","med"):
    for op in ("admin","revoked","suspended"):
        changed_permission(kind, op)
changed_permission("med", "event")

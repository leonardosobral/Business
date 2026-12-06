"""Run by check.py in its private directory against the temporary servlet."""
from http.client import HTTPConnection
from urllib.parse import urlencode
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from threading import Barrier
import json, re, time, sys
secret = Path('token').read_text().strip()

# Deliberately spoof the owner cookie. Identity must come from the trusted request.
def request(url, data=None):
    conn = HTTPConnection('127.0.0.1', int(sys.argv[1]), timeout=30)
    conn.request('POST' if data is not None else 'GET', url, urlencode(data, doseq=True) if data is not None else '', {'X-Fixture-Token': secret, 'Cookie': 'id=1', 'Content-Type': 'application/x-www-form-urlencoded'})
    r = conn.getresponse()
    raw = r.read().decode().strip()
    conn.close()
    if r.status >= 500 or "Não foi possível concluir a alteração" in raw:
        raise RuntimeError(re.sub('\\s+', ' ', re.sub('<.*?>', ' ', raw))[:1600])
    return (r.status, raw, r.getheader('location', ''))

def snapshot(reset=False):
    (status, b, l) = request('/fixture.cfm', {} if reset else None)
    assert status == 200
    return json.loads(b)

def mutate(data=None, **query):
    return request('/index.cfm?' + urlencode(dict(conta_id=1) | query), data)

def form(action='salvar', **kwargs):
    return dict(business_account_access_csrf='A' * 64, account_user_action=action, id_conta=1) | kwargs

def link(s, id, acct=1):
    return next((v for v in s['links'] if v['id_usuario'] == id and v['id_conta'] == acct), None)

def deny(desc, data=None, expected=None, **args):
    old = snapshot()
    (status, msg, l) = mutate(data, **args)
    assert status in (200, 400, 403, 405) and msg and not l, (desc, status, msg[:120], l)
    assert expected is None or status == expected, (desc, status, msg[:120], l)
    assert old == snapshot(), (desc, 'mutation!')
    print('PASS', desc, status, msg[:110])
    return msg

def ok(desc, data, **args):
    (status, msg, l) = mutate(data, **args)
    assert status == 302 and 'tab=usuarios' in l, (desc, status, msg[:220], l)
    print('PASS', desc, status, l)
    return snapshot()

def race(desc, a, b):
    barrier = Barrier(2)

    def run(data):
        barrier.wait()
        return mutate(data)
    with ThreadPoolExecutor(2) as p:
        responses = list(p.map(run, [a, b]))
    assert sum((status == 302 for (status, _, _) in responses)) == 1, (desc, responses)
    print('PASS', desc, 'only one accepted')
    return snapshot()

def test():
    old = snapshot(True)
    edit = form(id_usuario=3, id_conta_usuario=3, papel='MEDICO', status='ATIVO')
    remove = form('remover', id_usuario=3, id_conta_usuario=3)
    invite = form('convidar', email_usuario='new@example.test', nome_usuario='New user', papel='OPERADOR')
    add = form('vincular', id_usuario=6, papel='VISUALIZADOR', status='ATIVO')
    deny('legacy GET removal', account_user_action='remover', id_usuario=3, expected=405)
    for f in [edit, remove, invite, add]:
        deny(f['account_user_action'] + ' missing csrf', {k: v for (k, v) in f.items() if k != 'business_account_access_csrf'}, 403)
        deny(f['account_user_action'] + ' invalid csrf', f | {'business_account_access_csrf': 'a' * 64}, 403)
    deny('read-only profile', edit, 403, manage=0)
    deny('identity mismatch', edit, 403, profile=3)
    deny('scope mismatch', edit, 403, scope=2)
    deny('account mismatch', edit, conta_id=2)
    deny('other account link', edit | dict(id_conta_usuario=5))
    deny('fake admin', edit, globalAdmin=1)
    deny('fake simulation', edit, simulation=1)
    deny('blocked manager', edit, actor=4)
    deny('suspended account', add | dict(id_conta=3), conta_id=3, scope=3)
    deny('assign owner', edit | dict(papel='OWNER'))
    deny('alter owner', edit | dict(id_usuario=1, id_conta_usuario=1))
    deny('remove owner', remove | dict(id_usuario=1, id_conta_usuario=1))
    deny('self demotion', edit | dict(id_usuario=2, id_conta_usuario=2))
    deny('remove self', remove | dict(id_usuario=2, id_conta_usuario=2))
    deny('duplicate owner by email', invite | dict(email_usuario='Person1@example.test'))
    deny('reactivate blocked by email', invite | dict(email_usuario='person4@example.test'))
    deny('reactivate blocked by id', add | dict(id_usuario=4))
    assert 'Usuário não encontrado' in deny('unknown user ID', add | dict(id_usuario=999))
    deny('invalid email', invite | dict(email_usuario='not-an-email'))
    deny('invalid status', edit | dict(status='INVALID'))
    deny('duplicate action fields', remove | dict(account_user_action=['salvar', 'remover']))
    deny('duplicate id', remove | dict(id_usuario=[3, 3]))
    deny('no link id for remove', form('remover', id_usuario=3))
    deny('never invite unauthorized role', invite | dict(papel='OWNER'))
    s = ok('edit valid target', edit)
    assert link(s, 3)['papel'] == 'MEDICO' and link(s, 3, 2) == link(old, 3, 2)
    s = ok('remove valid target', remove)
    assert link(s, 3) is None and link(s, 3, 2) == link(old, 3, 2)
    s = ok('relink valid target', add | dict(id_usuario=3))
    assert link(s, 3)['papel'] == 'VISUALIZADOR' and link(s, 3)['usuario_convite'] == 2
    deny('stale remove ignored', remove)
    deny('stale edit ignored', edit)
    s = ok('new user', invite)
    added = next((x for x in s['users'] if x['email'] == 'new@example.test'))
    assert link(s, added['id'])['status'] == 'ATIVO' and link(s, added['id'])['usuario_convite'] == 2
    s = ok('existing unlinked user by email', invite | dict(email_usuario='person8@example.test'))
    assert s['users'][7] == old['users'][7] and link(s, 8)['status'] == 'ATIVO'
    s = ok('internal simulation', add | dict(id_usuario=10), actor=9, simulation=1)
    deny('simulated admin cannot remove owner', remove | dict(id_usuario=1, id_conta_usuario=1), actor=9, simulation=1)
    s = ok('global admin may assign owner', add | dict(id_usuario=7, papel='OWNER'), actor=9, globalAdmin=1)
    assert link(s, 7)['papel'] == 'OWNER'
    for i in range(4):
        r = invite | dict(email_usuario='race' + str(i) + '@example.test')
        s = race('concurrent new email', r, r | dict(papel='MEDICO'))
        assert sum((x['email'] == r['email_usuario'] for x in s['users'])) == 1
    s = race('concurrent email and id', invite | dict(email_usuario='person6@example.test'), add)
    assert sum((x['id_usuario'] == 6 for x in s['links'])) == 1

# Poll pg_stat_activity to prove both requests overlapped while holding a row lock.
def wait(kind):
    end = time.perf_counter() + 2
    while time.perf_counter() < end:
        (status, out, _) = request('/race.cfm')
        if int(out.split(',')[kind]):
            return True
        time.sleep(0.015)
    return False
test()
a = form(id_usuario=3, id_conta_usuario=3, papel='MEDICO', status='ATIVO')
for op in ['revoked', 'promoted', 'admin', 'suspended']:
    old = snapshot(True)
    with ThreadPoolExecutor(2) as p:
        task = p.submit(request, '/race.cfm', {'op': op})
        assert wait(0), ('missing sleep', op, task.result())
        attempt = p.submit(mutate, a, **{'globalAdmin': 1, 'actor': 9} if op == 'admin' else {})
        assert wait(1), ('no lock', op, attempt.result())
        assert task.result()[0] == 200
        (status, msg, l) = attempt.result()
        assert status == 200 and msg and (not l)
    s = snapshot()
    target = link(old, 3)
    if op == 'promoted':
        target['papel'] = 'OWNER'
    assert link(s, 3) == target
    print('PASS', op, 'Lock confirmed, request prevented:', msg)
snapshot(True)
invite = form('convidar', email_usuario='person6@example.test', nome_usuario='New user', papel='OPERADOR')
request('/race.cfm', dict(op='ambiguous'))
deny('ambiguous legacy emails', invite)
deny('leading zero id', a | dict(id_usuario='03'), 400)
deny('mixed actions', a | dict(account_action='salvar'), 400)
deny('URL and POST', a, 400, account_user_action='salvar')
deny('missing name', invite | dict(nome_usuario=''))
s = ok('owner may manage', a, actor=1)
assert link(s, 3)['papel'] == 'MEDICO'
s = ok('activation of blocked only via edit', a | dict(id_usuario=4, id_conta_usuario=4))
assert link(s, 4)['status'] == 'ATIVO'
s = ok('internal global admin suspended account', form('vincular', id_usuario=10, id_conta=3, papel='OWNER', status='CONVIDADO'), actor=9, globalAdmin=1, conta_id=3)
assert link(s, 10, 3)['data_aceite'] is None

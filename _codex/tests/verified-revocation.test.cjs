// node --test _codex/tests/verified-revocation.test.cjs (requer @electric-sql/pglite)
// Só SQL em PostgreSQL isolado. Nenhum acesso a ColdFusion, provedor ou banco do portal.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { PGlite } = require('@electric-sql/pglite');
const { unaccent } = require('@electric-sql/pglite/contrib/unaccent');
const classifyFunction = readFileSync(join(__dirname, '../sql/2026-11-24_verified_elite.sql'), 'utf8')
    .match(/CREATE OR REPLACE FUNCTION rr_verified\.classify_permanent_badge\([\s\S]*?\$function\$;/)[0];

const fixture = `
CREATE SCHEMA rr_verified;
CREATE EXTENSION unaccent;
CREATE TABLE public.tb_usuarios (
    id integer PRIMARY KEY, name text, is_admin boolean NOT NULL DEFAULT false, email text
);
CREATE TABLE public.tb_paginas (
    id_pagina integer PRIMARY KEY, id_usuario_cadastro integer NOT NULL REFERENCES public.tb_usuarios,
    tag_prefix text NOT NULL DEFAULT 'atleta', tag text UNIQUE, nome text, verificado boolean NOT NULL DEFAULT false
);
CREATE TABLE public.tb_paginas_usuarios (
    id_pagina integer NOT NULL REFERENCES public.tb_paginas, id_usuario integer NOT NULL REFERENCES public.tb_usuarios
);
CREATE TABLE public.tb_usuarios_gestao (id_usuario integer PRIMARY KEY REFERENCES public.tb_usuarios, ativo boolean, excluido boolean);
CREATE TABLE public.tb_paginas_gestao (id_pagina integer PRIMARY KEY REFERENCES public.tb_paginas, ativo boolean, excluido boolean);
CREATE TABLE public.desafios (
    id_usuario integer NOT NULL REFERENCES public.tb_usuarios, desafio text, produto text NOT NULL, status text NOT NULL,
    num_pedido text, obs_pedido text, data_inscricao timestamp DEFAULT now(), PRIMARY KEY(id_usuario,produto)
);
CREATE TABLE public.tb_usuarios_gestao_auditoria (
    id_auditoria bigserial PRIMARY KEY, id_usuario_alvo integer REFERENCES public.tb_usuarios,
    id_pagina_alvo integer REFERENCES public.tb_paginas, id_usuario_autor integer REFERENCES public.tb_usuarios,
    acao varchar(64) NOT NULL, dados_anteriores jsonb, dados_novos jsonb,
    endereco_ip varchar(64), user_agent varchar(512), data_criacao timestamp NOT NULL DEFAULT now()
);
CREATE TABLE rr_verified.admin_classifications (
    revision bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, profile_id integer NOT NULL REFERENCES public.tb_paginas,
    actor_id integer NOT NULL REFERENCES public.tb_usuarios, category text NOT NULL, reason text NOT NULL,
    recorded_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE rr_verified.orders (
    id uuid PRIMARY KEY, profile_id integer NOT NULL REFERENCES public.tb_paginas, user_id integer NOT NULL REFERENCES public.tb_usuarios,
    product_code text NOT NULL DEFAULT 'rr_selo_verificado_anual', state text NOT NULL, paid_at timestamptz
);
CREATE TABLE rr_verified.challenge_pending (
    provider_order_id text PRIMARY KEY, profile_id integer NOT NULL REFERENCES public.tb_paginas,
    user_id integer NOT NULL REFERENCES public.tb_usuarios, product_code text NOT NULL,
    state text NOT NULL CHECK(state IN ('pending','complete','review'))
);

-- Contratos do RR, _codex/sql/2026-11-04_verified_production.sql
CREATE TABLE rr_verified.grants (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, profile_id integer NOT NULL REFERENCES public.tb_paginas(id_pagina),
 origin text NOT NULL CHECK(origin IN('legacy','paid')), order_id uuid UNIQUE REFERENCES rr_verified.orders(id),
 starts_at timestamptz NOT NULL, ends_at timestamptz, revoked_at timestamptz, reason text NOT NULL,
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 CHECK((origin='legacy' AND order_id IS NULL AND ends_at IS NULL AND revoked_at IS NULL)
 OR (origin='paid' AND order_id IS NOT NULL AND ends_at IS NOT NULL AND ends_at>starts_at))
);
CREATE UNIQUE INDEX verified_legacy_profile ON rr_verified.grants(profile_id) WHERE origin='legacy';

-- Tabelas e função originais do RR, _codex/sql/2026-11-22_verified_tsd_transition.sql
CREATE TABLE rr_verified.legacy_reclassifications(
 profile_id integer PRIMARY KEY REFERENCES public.tb_paginas(id_pagina),
 legacy_grant_id bigint NOT NULL UNIQUE REFERENCES rr_verified.grants(id),
 approved_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 reason text NOT NULL DEFAULT 'Origem exclusiva Todo Santo Dia; lista aprovada pelo proprietario em 22/11/2026'
);
CREATE FUNCTION rr_verified.challenge_end(p_paid_at timestamptz)
RETURNS timestamptz LANGUAGE sql IMMUTABLE STRICT SET search_path=pg_catalog AS $f$
 SELECT CASE WHEN p_paid_at < timestamptz '2026-01-01 00:00:00 America/Sao_Paulo'
 THEN timestamptz '2027-01-01 00:00:00 America/Sao_Paulo'
 ELSE ((p_paid_at AT TIME ZONE 'America/Sao_Paulo')+interval '1 year') AT TIME ZONE 'America/Sao_Paulo' END;
$f$;
CREATE TABLE rr_verified.challenge_orders(
 provider_order_id text PRIMARY KEY CHECK(provider_order_id ~ '^or_[A-Za-z0-9_-]+$'),
 profile_id integer NOT NULL REFERENCES public.tb_paginas(id_pagina),
 user_id integer NOT NULL REFERENCES public.tb_usuarios(id),
 product_code text NOT NULL CHECK(product_code IN('todosantodiavip','todosantodiaupg')),
 amount_cents integer NOT NULL CHECK(amount_cents>0),
 state text NOT NULL CHECK(state IN('paid','refunded','review')),
 paid_at timestamptz NOT NULL,
 ends_at timestamptz GENERATED ALWAYS AS(rr_verified.challenge_end(paid_at)) STORED,
 last_checked_at timestamptz NOT NULL,
 next_check_at timestamptz NOT NULL DEFAULT now(),last_error text,
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 CHECK(ends_at>paid_at)
);
CREATE OR REPLACE FUNCTION rr_verified.profile_status(p_profile_id integer,p_at timestamptz DEFAULT now())
RETURNS TABLE(active boolean,permanent boolean,status text,valid_until timestamptz)
LANGUAGE sql STABLE SET search_path=pg_catalog,rr_verified AS $f$
 WITH permanent_right AS (
  SELECT coalesce((SELECT verificado FROM public.tb_paginas WHERE id_pagina=p_profile_id),false)
    OR EXISTS(SELECT 1 FROM rr_verified.grants g WHERE g.profile_id=p_profile_id AND g.origin='legacy' AND g.starts_at<=p_at
      AND NOT EXISTS(SELECT 1 FROM rr_verified.legacy_reclassifications r WHERE r.profile_id=g.profile_id)) AS permanent
 ), periods AS (
  SELECT starts_at,ends_at FROM rr_verified.grants WHERE profile_id=p_profile_id AND origin='paid' AND revoked_at IS NULL
  UNION ALL
  SELECT paid_at,ends_at FROM rr_verified.challenge_orders WHERE profile_id=p_profile_id AND state='paid'
 ), rights AS (
  SELECT coalesce(bool_or(starts_at<=p_at AND ends_at>p_at),false) AS annual,max(ends_at) AS last_end FROM periods
 )
 SELECT permanent OR annual,permanent,
  CASE WHEN permanent THEN 'permanent' WHEN annual THEN 'active' WHEN last_end<=p_at THEN 'expired' ELSE 'inactive' END,
  CASE WHEN permanent THEN NULL::timestamptz ELSE last_end END FROM rights CROSS JOIN permanent_right;
$f$;

INSERT INTO public.tb_usuarios (id,name,is_admin) VALUES (1,'Admin',true),(2,'Corredora',false),(3,'Outro atleta',false);
UPDATE public.tb_usuarios SET email='pessoa'||id||'@example.test';
INSERT INTO public.tb_paginas(id_pagina,id_usuario_cadastro,tag,nome,verificado)
    VALUES(102,2,'corredora','Corredora',true),(103,3,'outro','Outro atleta',false);
INSERT INTO public.tb_paginas_usuarios VALUES (102,2),(103,3);
-- Legado já reclassificado por Todo Santo Dia, em um perfil diferente.
INSERT INTO rr_verified.grants(profile_id,origin,starts_at,reason)
    VALUES(103,'legacy',now()-interval '3 years','Legado');
INSERT INTO rr_verified.legacy_reclassifications(profile_id,legacy_grant_id)
    SELECT profile_id,id FROM rr_verified.grants WHERE profile_id=103;
INSERT INTO rr_verified.challenge_orders
    (provider_order_id,profile_id,user_id,product_code,amount_cents,state,paid_at,last_checked_at)
    VALUES('or_outro',103,3,'todosantodiavip',5000,'paid',now()-interval '1 day',now());
`;

const legacy = `
    INSERT INTO rr_verified.grants(profile_id,origin,starts_at,reason)
    VALUES(102,'legacy',now()-interval '2 years','Legado do perfil')`;
const classification = `
    INSERT INTO rr_verified.admin_classifications(profile_id,actor_id,category,reason)
    VALUES(102,1,'cortesia','Cortesia da equipe')`;
const unmark = 'UPDATE public.tb_paginas SET verificado=false WHERE id_pagina=102';
const order = state => `
    INSERT INTO rr_verified.orders(id,profile_id,user_id,state,paid_at)
    VALUES('00000000-0000-4000-8000-000000000102',102,2,'${state}',${state === 'paid' ? "now()-interval '1 day'" : 'NULL'})`;
const annual = start => `
    ${order('paid')};
    INSERT INTO rr_verified.grants(profile_id,origin,order_id,starts_at,ends_at,reason)
    SELECT profile_id,'paid',id,now()+interval '${start}',now()+interval '${start}'+interval '1 year','Compra'
    FROM rr_verified.orders WHERE profile_id=102`;
const challenge = (product, state = 'paid') => `
    INSERT INTO rr_verified.challenge_orders
        (provider_order_id,profile_id,user_id,product_code,amount_cents,state,paid_at,last_checked_at)
    VALUES('or_vip',102,2,'${product}',5000,'${state}',now()-interval '1 day',now())`;
const pending = state => `
    INSERT INTO rr_verified.challenge_pending(provider_order_id,profile_id,user_id,product_code,state)
    VALUES('or_fila',102,2,'todosantodiavip','${state}')`;
const registration = `
    INSERT INTO public.desafios(id_usuario,desafio,produto,status)
    VALUES(2,'todosantodia','todosantodiavip','C')`;

// Converte parâmetros nomeados do queryExecute em parâmetros nativos do PostgreSQL.
async function query(db, sql, params = {}) {
    const values = [];
    const text = sql.replace(/(?<![:a-zA-Z0-9_]):(\w+)/g, (_, key) => {
        assert.ok(Object.hasOwn(params, key), 'Parâmetro ausente: ' + key);
        return '$' + values.push(params[key]);
    });
    return (await db.query(text, values)).rows;
}

async function status(db, id = 102) {
    const [row] = await query(db, 'SELECT * FROM rr_verified.profile_status(:id)', { id });
    return row;
}

const component = readFileSync(join(__dirname, '../../services/VerifiedRevocation.cfc'), 'utf8');
const searchSql = readFileSync(join(__dirname, '../../services/VerifiedAdmin.cfc'), 'utf8')
    .match(/variables\.grantSearchSql\s*=\s*"([^"]+)"/)[1];
const stateSql = component.match(/variables\.stateSql\s*=\s*"([^"]+)"/)[1];
const statements = [...component.matchAll(/queryExecute\("([^"]+)"/g)].map(m => m[1]);
const [history, paymentLock, classificationLock, administrator, pageLock, linkSql, reclassify, clearFlag, check, audit,
    grantSql, classifySql, checkGrant, auditGrant] = statements;
const reason = 'Fim da cortesia';
const state = async (db, id = 102) => (await query(db, stateSql, { id }))[0];

async function protectedData(db) {
    const result = {};
    for (const table of ['grants','orders','challenge_orders','challenge_pending','admin_classifications']) {
        result[table] = await query(db, 'SELECT * FROM rr_verified.' + table + ' ORDER BY 1');
    }
    result.other = await query(db, 'SELECT * FROM rr_verified.legacy_reclassifications WHERE profile_id=103');
    return result;
}

// Mesmas consultas e ordem de execução do CFC. A assinatura e a sessão são verificações do runtime.
async function lockedState(db, actor, id) {
    await query(db, paymentLock, { id });
    await query(db, classificationLock, { id });
    const admins = await query(db, administrator, { actor });
    if (admins.length !== 1) return null;
    await query(db, pageLock, { id });
    return state(db, id);
}

async function revoke(db, actor = 1, id = 102, linkedUser = 0) {
    const row = await lockedState(db, actor, id);
    if (!row) return 'forbidden';
    if (row.decision !== 'eligible') return row.decision;
    if (linkedUser && !(await query(db, linkSql, { id, linkedUser })).length) return 'unlinked';
    const legacy = row.legacy_id;
    if (legacy) await query(db, reclassify, { id, legacy });
    if (row.manual) await query(db, clearFlag, { id });
    assert.deepEqual(await query(db, check, { id }), [{ active:false, permanent:false }]);
    await query(db, audit, {
        id, legacy, actor, reason, manual: row.manual, target: row.user_id,
        source: linkedUser ? 'usuarios' : 'verificados', ip: '192.0.2.1', agent: 'Teste'
    });
    return 'revoked';
}

async function grant(db, { actor = 1, id = 102, linkedUser = 0, reason = 'Cortesia aprovada', revision } = {}) {
    const row = await lockedState(db, actor, id);
    if (!row) return 'forbidden';
    if (!row.enabled) return 'disabled';
    if (row.permanent || row.manual || row.legacy_id) return 'permanent';
    if (row.decision !== 'inactive' || row.active) return row.decision;
    if (linkedUser && !(await query(db, linkSql, { id, linkedUser })).length) return 'unlinked';
    assert.deepEqual(await query(db, grantSql, { id }), [{ id_pagina:id }]);
    const [result] = await query(db, classifySql, { id, actor, reason, revision: revision ?? row.revision });
    assert.ok(result.revision > 0);
    assert.deepEqual(await query(db, checkGrant, { id }), [{ active:true, permanent:true }]);
    await query(db, auditGrant, {
        id, actor, reason, target:row.user_id, revision:result.revision,
        source: linkedUser ? 'usuarios' : 'verificados', ip:'192.0.2.1', agent:'Teste'
    });
    return 'granted';
}

test('Concessão e revogação de Atleta Verificado • SQL do Business', async t => {
    assert.equal(statements.length, 14);
    const db = new PGlite({ extensions:{ unaccent } });
    t.after(() => db.close());
    await db.exec(fixture);
    await db.exec(classifyFunction);

    // Cada cenário parte da mesma base, inclusive se uma asserção falhar.
    const scenario = (name, fn) => t.test(name, () => db.transaction(async tx => {
        await fn(tx);
        await tx.rollback();
    }));

    await t.test('as duas operações validam o vínculo antes da gravação e a origem é derivada no serviço', () => {
        for (const [method, mutation] of [['revoke', reclassify], ['grant', grantSql]]) {
            const body = component.split('public void function ' + method + '(')[1].split('public void function')[0];
            assert.match(body.split(mutation)[0], /requireManagedLink\(id,\s*arguments\.managedUser\)/);
            assert.match(body, /source=\{value=arguments\.managedUser\s*>\s*0\s*\?\s*"usuarios"\s*:\s*"verificados"/);
        }
    });

    await scenario('exige administrador e perfil de atleta', async tx => {
        assert.equal(await revoke(tx, 2), 'forbidden');
        assert.equal(await revoke(tx, 2, 102, 2), 'forbidden');
        await tx.exec("UPDATE tb_paginas SET tag_prefix='evento' WHERE id_pagina=102");
        assert.equal(await revoke(tx), 'profile');
        assert.equal(await revoke(tx, 1, 102, 2), 'profile');
        assert.equal((await status(tx)).permanent, true);
        assert.deepEqual(await query(tx, history, { id:102 }), []);
    });

    for (const [name, manual, oldGrant] of [
        ['apenas marcação manual', true, false],
        ['apenas concessão legada', false, true],
        ['marcação manual e concessão legada', true, true]
    ]) {
        await scenario(name + ' • preserva as concessões e audita uma única vez', async tx => {
            if (!manual) await tx.exec(unmark);
            if (oldGrant) await tx.exec(legacy);
            await tx.exec(classification);
            const before = await protectedData(tx);
            const row = await state(tx);
            assert.equal(row.decision, 'eligible');
            assert.equal(row.manual, manual);
            assert.equal(row.legacy_id > 0, oldGrant);
            assert.equal(await revoke(tx), 'revoked');
            assert.equal(await revoke(tx), 'inactive');
            assert.equal((await status(tx)).status, 'inactive');
            assert.equal((await status(tx, 103)).status, 'active');
            assert.deepEqual(await protectedData(tx), before);
            const reclassified = await query(tx, 'SELECT * FROM rr_verified.legacy_reclassifications WHERE profile_id=102');
            assert.equal(reclassified.length, Number(oldGrant));
            if (oldGrant) {
                assert.equal(reclassified[0].legacy_grant_id, row.legacy_id);
                assert.match(reclassified[0].reason, /^Revogação administrativa/);
            }
            const logs = await query(tx, 'SELECT * FROM tb_usuarios_gestao_auditoria');
            assert.equal(logs.length, 1);
            const [log] = logs;
            assert.deepEqual([log.id_usuario_autor, log.id_usuario_alvo, log.id_pagina_alvo], [1,2,102]);
            assert.deepEqual(log.dados_anteriores, { verificado:manual, legacy_grant_id:row.legacy_id || null, permanente:true });
            assert.deepEqual(log.dados_novos, { permanente:false, motivo:reason, origem:'verificados' });
            const [item] = await query(tx, history, { id:102 });
            assert.equal(item.actor, 'Admin');
            assert.equal(item.reason, reason);
            assert.equal(item.source, 'verificados');
        });
    }

    for (const [where, linkedUser] of [['titular',2],['segundo vínculo',3]]) {
        await scenario('Usuários • revoga a marca e o legado pelo ' + where + ', preservando o titular', async tx => {
            if (linkedUser === 3) await tx.exec('INSERT INTO tb_paginas_usuarios VALUES(102,3)');
            await tx.exec(legacy);
            const before = await protectedData(tx);
            const old = await state(tx);
            assert.equal(await revoke(tx, 1, 102, linkedUser), 'revoked');
            assert.equal(await revoke(tx, 1, 102, linkedUser), 'inactive');
            assert.equal((await status(tx)).active, false);
            assert.equal((await status(tx,103)).active, true);
            assert.notEqual((await state(tx)).version_key, old.version_key);
            assert.deepEqual(await protectedData(tx), before);
            const logs = await query(tx, 'SELECT * FROM tb_usuarios_gestao_auditoria');
            assert.equal(logs.length, 1);
            const [log] = logs;
            assert.deepEqual([log.id_usuario_autor,log.id_usuario_alvo,log.id_pagina_alvo], [1,2,102]);
            assert.equal(log.dados_anteriores.legacy_grant_id, old.legacy_id);
            assert.deepEqual(log.dados_novos, { permanente:false, motivo:reason, origem:'usuarios' });
            assert.equal((await query(tx, history, { id:102 }))[0].source, 'usuarios');
            assert.deepEqual(await query(tx, history, { id:103 }), []);
        });
    }

    await scenario('Usuários • exige vínculo válido no envio, inclusive para o titular', async tx => {
        await tx.exec(legacy);
        const before = await state(tx);
        await tx.exec('DELETE FROM tb_paginas_usuarios WHERE id_pagina=102');
        assert.equal(await revoke(tx, 1, 102, 2), 'unlinked');
        assert.equal(await revoke(tx, 1, 102, 3), 'unlinked');
        await tx.exec('INSERT INTO tb_paginas_usuarios VALUES(102,3); INSERT INTO tb_usuarios_gestao VALUES(3,false,false)');
        assert.equal(await revoke(tx, 1, 102, 3), 'unlinked');
        await tx.exec('UPDATE tb_usuarios_gestao SET ativo=true, excluido=true WHERE id_usuario=3');
        assert.equal(await revoke(tx, 1, 102, 3), 'unlinked');
        assert.deepEqual(await state(tx), before);
        assert.deepEqual(await query(tx, history, { id:102 }), []);
    });

    await scenario('histórico anterior à tela Usuários mantém a origem Verificados e o motivo', async tx => {
        await tx.exec(`INSERT INTO tb_usuarios_gestao_auditoria
            (id_usuario_alvo,id_pagina_alvo,id_usuario_autor,acao,dados_novos)
            VALUES (2,102,1,'atleta_verificado_revogar','{"permanente":false,"motivo":"Registro anterior"}')`);
        assert.equal(await revoke(tx, 1, 102, 2), 'revoked');
        assert.equal(await grant(tx, { linkedUser:2 }), 'granted');
        assert.deepEqual((await query(tx, history, { id:102 })).map(r => [r.action_code,r.source,r.reason]), [
            ['atleta_verificado_conceder','usuarios','Cortesia aprovada'],
            ['atleta_verificado_revogar','usuarios',reason],
            ['atleta_verificado_revogar','verificados','Registro anterior']
        ]);
    });

    for (const [name, setup, expected] of [
        ['pagamento em vigor', annual('-1 day'), 'annual'],
        ['renovação agendada', annual('10 days'), 'annual'],
        ['pagamento sem concessão vinculada', order('paid'), 'review'],
        ['pedido em criação', order('creating'), 'review'],
        ['pedido pendente', order('pending'), 'review'],
        ['pedido em revisão', order('review'), 'review'],
        ['VIP pago', challenge('todosantodiavip'), 'vip'],
        ['upgrade pago', challenge('todosantodiaupg'), 'vip'],
        ['VIP em revisão', challenge('todosantodiavip','review'), 'review'],
        ['VIP aguardando conciliação', pending('pending'), 'review'],
        ['fila VIP em revisão', pending('review'), 'review'],
        ['VIP confirmado por vínculo adicional',
            `INSERT INTO tb_paginas_usuarios VALUES(102,3);
             INSERT INTO desafios(id_usuario,desafio,produto,status) VALUES(3,'todosantodia','todosantodiaupg','C')`, 'review'],
        ['inscrição VIP confirmada sem pedido conciliado', registration, 'review']
    ]) {
        await scenario('bloqueia ' + name + ' mesmo com marcação permanente', async tx => {
            await tx.exec(setup);
            const before = await protectedData(tx);
            assert.equal((await status(tx)).status, 'permanent');
            assert.equal(await revoke(tx), expected);
            assert.equal(await revoke(tx, 1, 102, 2), expected);
            assert.equal((await status(tx)).permanent, true);
            assert.deepEqual(await protectedData(tx), before);
            assert.deepEqual(await query(tx, history, { id:102 }), []);
        });
        await scenario('não concede cortesia com ' + name, async tx => {
            await tx.exec(unmark);
            await tx.exec(setup);
            const before = await protectedData(tx);
            assert.equal(await grant(tx), expected);
            assert.equal((await status(tx)).permanent, false);
            assert.deepEqual(await protectedData(tx), before);
            assert.deepEqual(await query(tx, history, { id:102 }), []);
        });
    }

    await scenario('compra expirada não impede retirar a cortesia e mantém o histórico financeiro', async tx => {
        await tx.exec(annual('-2 years'));
        await tx.exec("UPDATE rr_verified.orders SET paid_at=now()-interval '2 years' WHERE profile_id=102");
        const before = await protectedData(tx);
        assert.equal(await revoke(tx), 'revoked');
        assert.equal((await status(tx)).status, 'expired');
        assert.deepEqual(await protectedData(tx), before);
    });

    await scenario('não altera reclassificação TSD existente', async tx => {
        const before = await protectedData(tx);
        assert.equal(await revoke(tx, 1, 103), 'vip');
        assert.deepEqual(await protectedData(tx), before);
        await tx.exec("UPDATE rr_verified.challenge_orders SET state='refunded' WHERE profile_id=103");
        assert.equal(await revoke(tx, 1, 103), 'inactive');
        await tx.exec("UPDATE tb_paginas SET verificado=true WHERE id_pagina=103");
        const afterRefund = await protectedData(tx);
        assert.equal(await revoke(tx, 1, 103), 'revoked');
        assert.deepEqual(await protectedData(tx), afterRefund);
        assert.deepEqual(afterRefund.other, before.other);
    });

    await scenario('mudar a classificação invalida a versão da confirmação aberta', async tx => {
        const old = await state(tx);
        await tx.exec(classification);
        assert.notEqual((await state(tx)).version_key, old.version_key);
    });

    for (const [screen, linkedUser] of [['Verificados',0],['Usuários',2]]) {
        await t.test(screen + ' • falha na auditoria desfaz a reclassificação e a alteração da página', async () => {
            const before = await protectedData(db);
            await assert.rejects(db.transaction(async tx => {
                await tx.exec(legacy);
                await tx.exec("ALTER TABLE tb_usuarios_gestao_auditoria ADD CHECK(acao <> 'atleta_verificado_revogar')");
                await revoke(tx, 1, 102, linkedUser);
            }), { code:'23514' });
            assert.equal((await status(db)).permanent, true);
            assert.deepEqual(await protectedData(db), before);
            assert.deepEqual(await query(db, 'SELECT * FROM rr_verified.legacy_reclassifications WHERE profile_id=102'), []);
            assert.deepEqual(await query(db, history, { id:102 }), []);
        });
    }

    await scenario('edição comum preserva a marca do atleta e não permite migrar um selo ativo entre tipos', async tx => {
        const editor = readFileSync(join(__dirname, '../../administracao/usuarios/includes/backend.cfm'), 'utf8');
        const update = editor.match(/<cfquery name="qUserManagerUpdatedPage">([\s\S]*?)<\/cfquery>/)[1];
        // Exercita as expressões da edição que afetam o selo sem depender dos demais campos pessoais.
        const assignment = update.match(/verificado = CASE[\s\S]+? END,/)[0];
        const where = update.slice(update.indexOf('WHERE id_pagina ='));
        const sql = ('UPDATE tb_paginas SET ' + assignment + ' tag_prefix=:prefix ' + where)
            .replace(/<cfqueryparam [^>]*value="#VARIABLES\.(\w+)#"\/>/g, ':$1');
        const edit = (prefix, checked) => query(tx, sql, {
            prefix, userManagerPageIsAthlete:prefix==='atleta',
            userManagerActionPageId:102, userManagerPageVerified:prefix!=='atleta' && checked
        });
        assert.equal((await edit('atleta', false)).length, 1);
        assert.equal((await status(tx)).permanent, true);
        assert.deepEqual(await edit('evento', false), []);
        await tx.exec(unmark);
        assert.equal((await edit('atleta', true)).length, 1);
        assert.equal((await status(tx)).active, false);
        await tx.exec(annual('-1 day'));
        assert.deepEqual(await edit('evento', true), []);
        assert.equal((await status(tx)).permanent, false);
    });

    await scenario('busca por perfil, titular e vínculo, incluindo acentos, sem misturar outros tipos', async tx => {
        await tx.exec(`
            UPDATE tb_paginas SET nome='Lúcia Almeida' WHERE id_pagina=102;
            INSERT INTO tb_paginas_usuarios VALUES(102,3);
            INSERT INTO tb_paginas(id_pagina,id_usuario_cadastro,tag_prefix,tag,nome)
              VALUES(104,2,'evento','corredora-evento','Lúcia Almeida')`);
        const search = (term, startRow = 0) => query(tx, searchSql, {
            search:term, tag:term.replace(/^@/,''), identity:Number(term) || 0, startRow
        });
        for (const term of ['102','2','@CORREDORA','lucia','pessoa2@example.test']) {
            assert.deepEqual((await search(term)).map(row => row.profile_id), [102]);
        }
        for (const term of ['3','PESSOA3@EXAMPLE.TEST']) {
            const found = await search(term);
            assert.deepEqual(found.map(row => [row.profile_id,row.user_id,row.active,row.permanent]),
                [[102,2,true,true],[103,3,true,false]]);
        }
        assert.deepEqual(await search('%'), []);
        assert.deepEqual(await search('102', 20), []);
        await tx.exec(unmark);
        assert.equal((await search('102'))[0].active, false);
    });

    for (const [name, linkedUser] of [['Portal',0],['Usuários, titular',2],['Usuários, vínculo adicional',3]]) {
        await scenario(name + ' • concede uma única cortesia sem criar compra ou concessão legada', async tx => {
            await tx.exec(unmark);
            if (linkedUser === 3) await tx.exec('INSERT INTO tb_paginas_usuarios VALUES(102,3)');
            const before = await protectedData(tx);
            const old = await state(tx);
            assert.equal(await grant(tx, { linkedUser }), 'granted');
            assert.equal(await grant(tx, { linkedUser }), 'permanent');
            assert.deepEqual(await query(tx, grantSql, { id:102 }), []);
            assert.notEqual((await state(tx)).version_key, old.version_key);
            const after = await protectedData(tx);
            const [entry] = after.admin_classifications;
            assert.deepEqual([entry.actor_id,entry.profile_id,entry.category,entry.reason], [1,102,'cortesia','Cortesia aprovada']);
            assert.deepEqual({ ...before, admin_classifications:[entry] }, after);
            const logs = await query(tx, 'SELECT * FROM tb_usuarios_gestao_auditoria');
            assert.equal(logs.length, 1);
            const [log] = logs;
            assert.deepEqual([log.id_usuario_autor,log.id_usuario_alvo,log.id_pagina_alvo], [1,2,102]);
            assert.deepEqual(log.dados_anteriores, { verificado:false, permanente:false });
            assert.deepEqual(log.dados_novos, {
                verificado:true, permanente:true, categoria:'cortesia', motivo:entry.reason,
                origem:linkedUser ? 'usuarios' : 'verificados', revisao:entry.revision
            });
        });
    }

    await scenario('revoga e concede de novo sem apagar histórico, classificações ou reclassificação do legado', async tx => {
        await tx.exec(legacy);
        await tx.exec(classification);
        assert.equal(await revoke(tx), 'revoked');
        const reclassified = await query(tx, 'SELECT * FROM rr_verified.legacy_reclassifications ORDER BY profile_id');
        assert.equal(await grant(tx, { linkedUser:2 }), 'granted');
        assert.equal(await revoke(tx), 'revoked');
        assert.equal(await grant(tx, { reason:'Nova decisão' }), 'granted');
        assert.deepEqual(await query(tx, 'SELECT * FROM rr_verified.legacy_reclassifications ORDER BY profile_id'), reclassified);
        assert.deepEqual((await query(tx, history, { id:102 })).map(r => [r.action_code,r.source,r.reason]), [
            ['atleta_verificado_conceder','verificados','Nova decisão'],
            ['atleta_verificado_revogar','verificados',reason],
            ['atleta_verificado_conceder','usuarios','Cortesia aprovada'],
            ['atleta_verificado_revogar','verificados',reason]
        ]);
        assert.deepEqual((await protectedData(tx)).admin_classifications.map(row => row.reason),
            ['Cortesia da equipe','Cortesia aprovada','Nova decisão']);
    });

    await scenario('recusa operador sem privilégio, vínculo removido ou inativo e outros tipos de página', async tx => {
        await tx.exec(unmark);
        assert.equal(await grant(tx, { actor:2 }), 'forbidden');
        assert.equal(await grant(tx, { linkedUser:3 }), 'unlinked');
        await tx.exec('INSERT INTO tb_paginas_usuarios VALUES(102,3); INSERT INTO tb_usuarios_gestao VALUES(3,false,false)');
        assert.equal(await grant(tx, { linkedUser:3 }), 'unlinked');
        await tx.exec("UPDATE tb_paginas SET tag_prefix='evento' WHERE id_pagina=102");
        assert.equal(await grant(tx), 'profile');
        assert.deepEqual(await query(tx, history, { id:102 }), []);
    });

    for (const [table, id] of [['tb_paginas_gestao',102],['tb_usuarios_gestao',2]]) {
        await scenario('recusa página ou titular inativo e excluído em ' + table, async tx => {
            await tx.exec(unmark);
            await tx.exec(`INSERT INTO ${table} VALUES(${id},false,false)`);
            assert.equal(await grant(tx), 'disabled');
            await tx.exec(`UPDATE ${table} SET excluido=true`);
            assert.equal(await grant(tx), 'disabled');
            assert.equal((await status(tx)).active, false);
        });
    }

    // Começar sem selo e confirmar que as duas etapas podem falhar sem deixar a página marcada.
    await db.exec(unmark);
    for (const [step, code] of [['classificação','40001'],['auditoria','23514']]) {
        await t.test('falha de ' + step + ' reverte a concessão inteira', async () => {
            await assert.rejects(db.transaction(async tx => {
                if (step === 'auditoria') {
                    await tx.exec("ALTER TABLE tb_usuarios_gestao_auditoria ADD CHECK(acao <> 'atleta_verificado_conceder')");
                }
                await grant(tx, { revision:step === 'classificação' ? 999 : 0 });
            }), { code });
            assert.equal((await status(db)).active, false);
            assert.deepEqual(await query(db, 'SELECT * FROM rr_verified.admin_classifications'), []);
            assert.deepEqual(await query(db, history, { id:102 }), []);
        });
    }
});

// node --test _codex/tests/usuarios/deletion.test.cjs with @electric-sql/pglite available.
// Only synthetic data and in-memory PostgreSQL. The mail service is never called.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { PGlite } = require('@electric-sql/pglite');

const read = file => fs.readFileSync(path.join(__dirname, '../../..', file), 'utf8');
const source = read('administracao/usuarios/includes/backend.cfm');
const ddl = read('_codex/sql/ddl.sql');
const action = source.match(/<cfcase\s+value="excluir_usuario">([\s\S]*?)<\/cfcase>/i)[1];
const transaction = action.match(/<cftransaction\b[^>]*>([\s\S]*?)<\/cftransaction>/i);

test('A exclusão e sua auditoria formam uma transação anterior ao envio', () => {
    assert.ok(transaction);
    const body = transaction[1];
    assert.match(body, /userManagerMutationAccess\([^)]*\blockTarget\s*=\s*true/i);
    assert.match(body, /INSERT INTO tb_usuarios_gestao\b[\s\S]+RETURNING id_usuario/i);
    assert.match(body, /<cfif\s+NOT\s+qUserManagerDeleted\.recordcount>\s*<cfthrow/i);
    assert.match(body, /INSERT INTO tb_paginas_gestao\b[\s\S]+userManagerAudit\(\s*"usuario_excluido"/i);
    const mail = action.search(/userManagerSendDeletionMail\s*\(|new\s+services\.TransactionalMail\s*\(/i);
    assert.ok(mail >= transaction.index + transaction[0].length, 'o envio deve aguardar o commit');
});

function queryFor(table) {
    const queries = [...transaction[1].matchAll(/<cfquery\b[^>]*>([\s\S]*?)<\/cfquery>/gi)];
    const sql = queries.map(m => m[1]).find(s => new RegExp('INSERT INTO ' + table + '\\b', 'i').test(s));
    assert.ok(sql, table);
    let n = 0;
    // DISTINCT resolves otherwise untyped SELECT parameters as text. Preserve CF's JDBC types.
    return sql.replace(/<cfqueryparam\b[^>]*cfsqltype="cf_sql_(integer|varchar)"[^>]*\/>/gi,
        (_, type) => '$' + ++n + '::' + type);
}

test('Exclusão lógica no PostgreSQL', async t => {
    const db = new PGlite();
    t.after(() => db.close());
    const user = queryFor('tb_usuarios_gestao');
    const pages = queryFor('tb_paginas_gestao');
    const auditSQL = source.match(/function\s+userManagerAudit\([\s\S]*?queryExecute\(\s*"([^"]+)"/i)[1];
    const keys = [];
    const audit = auditSQL.replace(/(?<!:):(\w+)/g, (_, key) => '$' + keys.push(key));
    const data = {
        target_user_id: 11, target_page_id: null, actor_user_id: 7, action_name: 'usuario_excluido',
        before_json: '{}', after_json: '{"excluido":true,"preservou_historico":true}',
        remote_ip: null, user_agent: 'teste'
    };
    await db.exec('CREATE TABLE tb_usuarios(id integer PRIMARY KEY); CREATE TABLE tb_paginas(id_pagina integer PRIMARY KEY)');
    for (const name of ['tb_paginas_usuarios', 'tb_usuarios_gestao', 'tb_paginas_gestao', 'tb_usuarios_gestao_auditoria']) {
        const table = ddl.match(new RegExp('create table public\\.' + name + '\\s*\\([\\s\\S]*?\\);', 'i'));
        assert.ok(table, name);
        await db.exec(table[0]);
    }
    await db.exec(
        'INSERT INTO tb_usuarios VALUES (7),(8),(11),(12);' +
        'INSERT INTO tb_paginas VALUES (21),(22),(23);' +
        'INSERT INTO tb_paginas_usuarios(id_usuario,id_pagina) VALUES (11,21),(11,21),(11,22),(12,23);' +
        'INSERT INTO tb_paginas_gestao(id_pagina) VALUES (21),(23);'
    );
    const rows = async (sql, params) => (await db.query(sql, params)).rows;
    async function deleteAccount(tx) {
        assert.deepEqual((await tx.query(user, [11, 'teste', 7, 7])).rows, [{id_usuario: 11}]);
        await tx.query(pages, ['teste', 7, 7, 11]);
        await tx.query(audit, keys.map(key => data[key]));
    }
    const states = () => rows('SELECT id_pagina,ativo,excluido,id_usuario_exclusao FROM tb_paginas_gestao ORDER BY id_pagina');
    const original = await states();

    await t.test('Falha na auditoria desfaz a exclusão da conta e de todas as páginas', async () => {
        await assert.rejects(db.transaction(async tx => {
            await tx.exec("ALTER TABLE tb_usuarios_gestao_auditoria ADD CONSTRAINT falha_auditoria CHECK (acao <> 'usuario_excluido')");
            await deleteAccount(tx);
        }), {code: '23514', constraint: 'falha_auditoria'});
        assert.deepEqual(await rows('SELECT * FROM tb_usuarios_gestao'), []);
        assert.deepEqual(await states(), original);
        assert.deepEqual(await rows('SELECT * FROM tb_usuarios_gestao_auditoria'), []);
    });

    await t.test('Vínculos repetidos afetam cada página uma vez e preservam as de outra conta', async () => {
        await db.transaction(deleteAccount);
        assert.deepEqual(await states(), [
            {id_pagina: 21, ativo: false, excluido: true, id_usuario_exclusao: 7},
            {id_pagina: 22, ativo: false, excluido: true, id_usuario_exclusao: 7},
            {id_pagina: 23, ativo: true, excluido: false, id_usuario_exclusao: null}
        ]);
        assert.equal((await rows('SELECT * FROM tb_paginas_usuarios')).length, 4);
        assert.deepEqual(await rows('SELECT id_usuario,ativo,excluido,id_usuario_exclusao FROM tb_usuarios_gestao'),
            [{id_usuario: 11, ativo: false, excluido: true, id_usuario_exclusao: 7}]);
        assert.deepEqual(await rows('SELECT acao,id_usuario_alvo FROM tb_usuarios_gestao_auditoria'),
            [{acao: 'usuario_excluido', id_usuario_alvo: 11}]);
    });

    await t.test('Repetir a exclusão não substitui o autor ou a data da primeira', async () => {
        await db.exec('INSERT INTO tb_usuarios_gestao(id_usuario) VALUES (12)');
        const params = [12, 'primeira', 7, 7];
        assert.deepEqual(await rows(user, params), [{id_usuario: 12}]);
        const before = await rows('SELECT * FROM tb_usuarios_gestao WHERE id_usuario=12');
        assert.equal(before.length, 1);
        assert.deepEqual(await rows(user, [12, 'segunda', 8, 8]), []);
        assert.deepEqual(await rows('SELECT * FROM tb_usuarios_gestao WHERE id_usuario=12'), before);
    });
});

test('Reenvio considera somente as tentativas da exclusão atual e preserva os registros', async t => {
    const db = new PGlite();
    t.after(() => db.close());
    const sql = source.match(/function userManagerDeletionMailState\([^]*?queryExecute\(\s*"([^"]+)"/i)[1]
        .replace(/:userId\b/g, '$1');
    assert.doesNotMatch(source, /UPDATE\s+tb_usuarios_gestao_auditoria\b/i);
    await db.exec(`
        CREATE TABLE tb_usuarios_gestao (id_usuario int, excluido boolean, data_exclusao timestamp);
        CREATE TABLE tb_usuarios_gestao_auditoria (
            id_auditoria bigint PRIMARY KEY, id_usuario_alvo int, acao text, dados_novos jsonb,
            data_criacao timestamp
        );
        INSERT INTO tb_usuarios_gestao VALUES (1, true, now() - interval '10 minutes');
    `);
    const status = async () => (await db.query(sql, [1])).rows[0];
    const record = async (id, time, data, action = 'usuario_exclusao_email') => db.query(
        "INSERT INTO tb_usuarios_gestao_auditoria VALUES ($1,1,$2,$3,now() - $4 * interval '1 minute')",
        [id, action, JSON.stringify(data), time]
    );
    const attempt = (id, time) => record(id, time, {status:'enviando'}, 'usuario_exclusao_email_tentativa');
    assert.equal(await status(), undefined);
    await attempt(1, 15);
    await record(2, 8, {STATUS:'falhou'});
    assert.equal((await status()).status, 'falhou');
    await attempt(3, 6);
    assert.equal((await status()).status, 'enviando');
    assert.equal((await status()).expired, true);
    await attempt(4, 1);
    assert.equal((await status()).status, 'enviando');
    assert.equal((await status()).expired, false);
    await record(5, 0, {status:'aceito', tentativa_id:'1'});
    assert.equal((await status()).status, 'enviando', 'aceite tardio de exclusão anterior');
    await record(6, 0, {status:'falhou', tentativa_id:'4'});
    assert.equal((await status()).status, 'falhou');
    await record(7, 0, {STATUS:'aceito', TENTATIVA_ID:'3'});
    assert.equal((await status()).status, 'aceito', 'aceite anterior da mesma exclusão impede duplicação');
    await attempt(8, 0);
    await record(9, 0, {STATUS:'devolvido', RESULTADO_ID:'7'}, 'usuario_exclusao_email_entrega');
    assert.equal((await status()).status, 'enviando', 'a devolução anterior não libera uma tentativa ainda em andamento');
    await record(10, 0, {status:'aceito', mensagem:'reenvio', tentativa_id:'8'});
    assert.equal((await status()).status, 'aceito', 'um novo envio tem seu próprio resultado');
    await record(11, 0, {status:'devolvido', resultado_id:'10'}, 'usuario_exclusao_email_entrega');
    assert.equal((await status()).status, 'devolvido', 'a devolução da tentativa vigente libera o reenvio');
    await record(12, 0, {status:'aceito', message_id:'<legado@brevo.test>'});
    assert.equal((await status()).message_id, '<legado@brevo.test>');
    await record(13, 0, {status:'entregue', resultado_id:'12'}, 'usuario_exclusao_email_entrega');
    assert.equal((await status()).status, 'entregue', 'entrega confirmada mantém o reenvio bloqueado');
    await db.exec('UPDATE tb_usuarios_gestao SET excluido=false, data_exclusao=null');
    assert.equal(await status(), undefined);
});

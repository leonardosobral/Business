// node --test _codex/tests/contributor-admin.test.cjs (requer @electric-sql/pglite)
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { PGlite } = require('@electric-sql/pglite');

const fixture = `
  CREATE TABLE tb_usuarios (id integer PRIMARY KEY, name text, email text, is_admin boolean);
  CREATE TABLE tb_paginas (
    id_pagina integer PRIMARY KEY, id_usuario_cadastro integer REFERENCES tb_usuarios,
    nome text, apelido text, tag text UNIQUE, tag_prefix text, verificado boolean,
    cidade text, uf varchar(2), path_imagem text
  );
  CREATE TABLE tb_usuarios_gestao (id_usuario integer PRIMARY KEY REFERENCES tb_usuarios, ativo boolean, excluido boolean);
  CREATE TABLE tb_paginas_gestao (id_pagina integer PRIMARY KEY REFERENCES tb_paginas, ativo boolean, excluido boolean);
  CREATE TABLE tb_paginas_badges (
    id_pagina_badge serial, id_pagina integer NOT NULL, badge varchar NOT NULL, valor varchar,
    contador integer, meta integer, data_atualizacao date NOT NULL DEFAULT now(), UNIQUE (badge,id_pagina)
  );
  CREATE TABLE tb_usuarios_gestao_auditoria (
    id_auditoria bigserial PRIMARY KEY, id_usuario_alvo integer REFERENCES tb_usuarios,
    id_pagina_alvo integer REFERENCES tb_paginas, id_usuario_autor integer REFERENCES tb_usuarios,
    acao varchar(64) NOT NULL, dados_anteriores jsonb, dados_novos jsonb,
    endereco_ip varchar(64), user_agent varchar(512), data_criacao timestamp NOT NULL DEFAULT now()
  );
  INSERT INTO tb_usuarios SELECT n, 'Pessoa '||n, 'pessoa'||n||'@example.test', n=8 FROM generate_series(1,8) n;
  INSERT INTO tb_paginas (id_pagina, id_usuario_cadastro, nome, apelido, tag, tag_prefix, verificado)
    SELECT n+100, n, CASE n WHEN 1 THEN 'Ana Souza' WHEN 2 THEN 'José Lima' ELSE 'Perfil '||n END,
      NULL, 'corredor'||n, CASE WHEN n=7 THEN 'evento' ELSE 'atleta' END, n=1 FROM generate_series(1,7) n;
  INSERT INTO tb_usuarios_gestao VALUES (1,true,false), (3,false,false), (4,false,true);
  INSERT INTO tb_paginas_gestao VALUES (101,true,false), (105,false,false), (106,false,true);
  INSERT INTO tb_paginas_badges (id_pagina,badge,valor)
    VALUES (101,'atleta_colaborador',NULL), (102,'outro_selo','preservar');
`;

// Executa as consultas do serviço sem uma instância de ColdFusion ou um banco externo.
const source = readFileSync(join(__dirname, '../../services/ContributorAdmin.cfc'), 'utf8');
const profiles = source.match(/variables\.profiles\s*=\s*"([^"]+)"/)[1];
const [list, byId, search] = [...source.matchAll(/sql\s*&=\s*"([^"]+)"/g)].map(m => m[1]);
const pageSize = Number(source.match(/variables\.pageSize\s*=\s*(\d+)/)[1]);
const limit = source.match(/queryExecute\(sql & "([^"]+)"/)[1].replace('#variables.pageSize + 1#', pageSize + 1);
const current = profiles + source.match(/queryExecute\(variables\.profiles & "([^"]+)"/)[1];
const [lock, grant, revoke, audit] = [...source.matchAll(/queryExecute\("([^"]+)"/g)].map(m => m[1]);

async function query(db, sql, params) {
  const values = [];
  const text = sql.replace(/(?<!:):(\w+)/g, (_, key) => {
    assert.ok(Object.hasOwn(params, key), 'Parâmetro ausente: ' + key);
    return '$' + values.push(params[key]);
  });
  return (await db.query(text, values)).rows;
}

test('ContributorAdmin • SQL do gerenciador', async t => {
  const db = new PGlite();
  t.after(() => db.close());
  await db.exec(fixture);
  const overview = (suffix, params) => query(db, profiles + suffix + limit, { startRow: 0, ...params });
  const byTag = (tag, name = tag) => overview(search, { name, tag, exact: tag });
  const ids = rows => rows.map(row => row.profile_id);
  const history = async () => (await db.query('SELECT * FROM tb_usuarios_gestao_auditoria ORDER BY id_auditoria')).rows;
  const change = (sql, badgeId, actor = 8) => db.transaction(async tx => {
    const profile = 102;
    assert.equal((await query(tx, lock, { profile })).length, 1);
    const [before] = await query(tx, current, { profile });
    const rows = await query(tx, sql, { profile, badgeId });
    if (!rows.length) return null;
    assert.equal(rows.length, 1);
    await query(tx, audit, {
      target: before.user_id, profile, actor, action: sql === grant ? 'atleta_colaborador_conceder' : 'atleta_colaborador_revogar',
      beforeJson: JSON.stringify({ id_pagina_badge: before.badge_id }),
      afterJson: JSON.stringify({ id_pagina_badge: sql === grant ? rows[0].id_pagina_badge : 0, motivo: 'Resultados' }),
      ip: '192.0.2.1', agent: 'Teste'
    });
    return rows[0].id_pagina_badge;
  });

  await t.test('lista só os contemplados e encontra atletas elegíveis por ID, nome e @tag', async () => {
    assert.deepEqual(ids(await overview(list)), [101]);
    assert.deepEqual(ids(await overview(byId, { profile: 102 })), [102]);
    assert.deepEqual(ids(await byTag('LIMA')), [102]);
    assert.deepEqual(ids(await byTag('CORREDOR2', '@CORREDOR2')), [102]);
    assert.deepEqual(ids(await byTag('corredor')), [101, 102]);
    assert.deepEqual(ids(await byTag('%')), []);
    for (const profile of [103, 104, 105, 106, 107]) assert.deepEqual(await query(db, current, { profile }), []);
  });

  await t.test('concessão e revogação repetidas não duplicam nem removem outros selos', async () => {
    const id = await change(grant);
    assert.ok(id > 0);
    assert.equal(await change(grant), null);
    assert.deepEqual(ids(await overview(list)), [102, 101]);
    assert.equal(await change(revoke, id + 1), null);
    assert.equal(await change(revoke, id), id);
    assert.equal(await change(revoke, id), null);
    assert.deepEqual(ids(await overview(list)), [101]);
    assert.deepEqual((await db.query('SELECT badge, valor FROM tb_paginas_badges WHERE id_pagina=102')).rows,
      [{ badge: 'outro_selo', valor: 'preservar' }]);
    assert.deepEqual((await db.query('SELECT verificado FROM tb_paginas WHERE id_pagina IN (101,102) ORDER BY id_pagina')).rows,
      [{ verificado: true }, { verificado: false }]);
    const log = await history();
    assert.deepEqual(log.map(row => [row.acao, row.dados_anteriores.id_pagina_badge, row.dados_novos.id_pagina_badge]),
      [['atleta_colaborador_conceder', 0, id], ['atleta_colaborador_revogar', id, 0]]);
    for (const row of log) {
      assert.deepEqual([row.id_usuario_alvo, row.id_pagina_alvo, row.id_usuario_autor, row.dados_novos.motivo],
        [2, 102, 8, 'Resultados']);
    }
    assert.equal((await query(db, current, { profile: 102 }))[0].revision, log[1].id_auditoria);
  });

  await t.test('falha real na FK do autor da auditoria desfaz a mudança de selo', async () => {
    await assert.rejects(change(grant, 0, 999), { code: '23503' });
    assert.deepEqual(ids(await overview(list)), [101]);
    assert.equal((await history()).length, 2);
  });

  await t.test('mantém um selo anterior revogável mesmo com o perfil desativado', async () => {
    await db.exec('UPDATE tb_paginas_gestao SET ativo=false WHERE id_pagina=101');
    const [profile] = await query(db, current, { profile: 101 });
    assert.ok(profile.badge_id > 0);
    assert.equal((await query(db, revoke, { profile: 101, badgeId: profile.badge_id })).length, 1);
    assert.deepEqual(await query(db, current, { profile: 101 }), []);
  });
});

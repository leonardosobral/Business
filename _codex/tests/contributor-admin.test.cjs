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
  CREATE TABLE tb_paginas_usuarios (id_pagina integer REFERENCES tb_paginas, id_usuario integer REFERENCES tb_usuarios);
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
  INSERT INTO tb_paginas_usuarios SELECT id_pagina, id_usuario_cadastro FROM tb_paginas;
  INSERT INTO tb_paginas_usuarios VALUES (102,1),(102,3),(102,4);
  INSERT INTO tb_usuarios_gestao VALUES (1,true,false), (3,false,false), (4,false,true);
  INSERT INTO tb_paginas_gestao VALUES (101,true,false), (105,false,false), (106,false,true);
  INSERT INTO tb_paginas_badges (id_pagina,badge,valor)
    VALUES (101,'atleta_colaborador',NULL), (102,'outro_selo','preservar');
`;

// SQL real do serviço. O teste não depende de um runtime CFML ou de banco externo.
const source = readFileSync(join(__dirname, '../../services/ContributorAdmin.cfc'), 'utf8');
const profiles = source.match(/variables\.profiles\s*=\s*"([^"]+)"/)[1];
const [withHistory, recent, list, byId, search] = [...source.matchAll(/sql\s*&=\s*"([^"]+)"/g)].map(m => m[1]);
const pageSize = Number(source.match(/variables\.pageSize\s*=\s*(\d+)/)[1]);
const limit = source.match(/queryExecute\(sql & "([^"]+)"/)[1].replace('#variables.pageSize + 1#', pageSize + 1);
const [forUser, current] = [...source.matchAll(/queryExecute\(variables\.profiles & "([^"]+)"/g)].map(m => profiles + m[1]);
const [history, admin, lock, link, grant, revoke, audit] = [...source.matchAll(/queryExecute\("([^"]+)"/g)].map(m => m[1]);
const [, fromUsers, fromPortal] = source.match(/"origem"\s*=\s*arguments\.managedUser\s*>\s*0\s*\?\s*"([^"]+)"\s*:\s*"([^"]+)"/);

// Suporta o parâmetro list=true do histórico e preserva o formato HH24:MI.
async function query(db, sql, params = {}) {
  const values = [];
  const text = sql.replace(/(?<![:a-zA-Z0-9_]):(\w+)/g, (_, key) => {
    assert.ok(Object.hasOwn(params, key), 'Parâmetro ausente: ' + key);
    return [params[key]].flat().map(value => '$' + values.push(value)).join(',');
  });
  return (await db.query(text, values)).rows;
}

const ids = rows => rows.map(row => row.profile_id);
const overview = (db, suffix, params, historical = false) =>
  query(db, profiles + (historical ? withHistory : '') + suffix + limit, { startRow: 0, ...params });
const byTag = (db, tag, name = tag, historical = false) => overview(db, search, { name, tag, exact: tag }, historical);
const auditRows = db => query(db, 'SELECT * FROM tb_usuarios_gestao_auditoria ORDER BY id_auditoria');

// O alvo da auditoria é o titular do perfil. A conta vinculada serve para validar o acesso pela tela Usuários.
async function change(tx, sql, { badgeId = 0, actor = 8, linkedUser = 0, profile = 102 } = {}) {
  if (!(await query(tx, admin, { actor })).length) return 'forbidden';
  assert.equal((await query(tx, lock, { profile })).length, 1);
  if (linkedUser && !(await query(tx, link, { profile, linkedUser })).length) return 'unlinked';
  const [before] = await query(tx, current, { profile });
  assert.ok(before);
  const rows = await query(tx, sql, { profile, badgeId });
  if (!rows.length) return null;
  assert.equal(rows.length, 1);
  const id = rows[0].id_pagina_badge;
  await query(tx, audit, {
    target: before.user_id, profile, actor, action: sql === grant ? 'atleta_colaborador_conceder' : 'atleta_colaborador_revogar',
    beforeJson: JSON.stringify({ id_pagina_badge: before.badge_id }),
    afterJson: JSON.stringify({ id_pagina_badge: sql === grant ? id : 0, motivo: 'Resultados',
      origem: linkedUser ? fromUsers : fromPortal }),
    ip: '192.0.2.1', agent: 'Teste'
  });
  return id;
}

test('ContributorAdmin • SQL do gerenciador', async t => {
  const db = new PGlite();
  t.after(() => db.close());
  await db.exec(fixture);
  const scenario = (name, fn) => t.test(name, () => db.transaction(async tx => {
    await fn(tx);
    await tx.rollback();
  }));

  await scenario('lista só os contemplados e encontra atletas elegíveis por ID, nome e @tag', async tx => {
    assert.deepEqual(ids(await overview(tx, list)), [101]);
    assert.deepEqual(ids(await overview(tx, byId, { profile: 102 })), [102]);
    assert.deepEqual(ids(await byTag(tx, 'LIMA')), [102]);
    assert.deepEqual(ids(await byTag(tx, 'CORREDOR2', '@CORREDOR2')), [102]);
    assert.deepEqual(ids(await byTag(tx, 'corredor')), [101, 102]);
    assert.deepEqual(ids(await byTag(tx, '%')), []);
    for (const profile of [103, 104, 105, 106, 107]) assert.deepEqual(await query(tx, current, { profile }), []);
  });

  await scenario('concessão e revogação repetidas não duplicam nem removem outros selos', async tx => {
    const badgeId = await change(tx, grant);
    assert.ok(badgeId > 0);
    assert.equal(await change(tx, grant), null);
    assert.deepEqual(ids(await overview(tx, list)), [102, 101]);
    assert.equal(await change(tx, revoke, { badgeId: badgeId + 1 }), null);
    assert.equal(await change(tx, revoke, { badgeId }), badgeId);
    assert.equal(await change(tx, revoke, { badgeId }), null);
    assert.deepEqual(ids(await overview(tx, list)), [101]);
    assert.deepEqual(await query(tx, 'SELECT badge, valor FROM tb_paginas_badges WHERE id_pagina=102'),
      [{ badge: 'outro_selo', valor: 'preservar' }]);
    assert.deepEqual(await query(tx, 'SELECT verificado FROM tb_paginas WHERE id_pagina IN (101,102) ORDER BY id_pagina'),
      [{ verificado: true }, { verificado: false }]);
    const log = await auditRows(tx);
    assert.deepEqual(log.map(row => [row.acao, row.dados_anteriores.id_pagina_badge, row.dados_novos.id_pagina_badge]),
      [['atleta_colaborador_conceder', 0, badgeId], ['atleta_colaborador_revogar', badgeId, 0]]);
    for (const row of log) {
      assert.deepEqual([row.id_usuario_alvo, row.id_pagina_alvo, row.id_usuario_autor, row.dados_novos.motivo],
        [2, 102, 8, 'Resultados']);
    }
    assert.equal((await query(tx, current, { profile: 102 }))[0].revision, log[1].id_auditoria);
  });

  await scenario('aceita apenas administradores e vínculos existentes com conta ativa', async tx => {
    assert.equal(await change(tx, grant, { actor: 1 }), 'forbidden');
    assert.equal(await change(tx, grant, { actor: 999 }), 'forbidden');
    assert.deepEqual(ids(await query(tx, forUser, { linkedUser: 1 })).sort(), [101,102]);
    await tx.exec('DELETE FROM tb_paginas_usuarios WHERE id_pagina=102 AND id_usuario=1');
    assert.deepEqual(ids(await query(tx, forUser, { linkedUser: 1 })), [101]);
    for (const linkedUser of [1,3,4]) assert.equal(await change(tx, grant, { linkedUser }), 'unlinked');
    assert.deepEqual(await auditRows(tx), []);
    assert.deepEqual(ids(await overview(tx, list)), [101]);
  });

  await scenario('página compartilhada registra o titular e conserva histórico e origem após a revogação', async tx => {
    const [page] = await query(tx, forUser, { linkedUser: 2 });
    assert.equal(page.user_id, 2);
    const badgeId = await change(tx, grant, { linkedUser: 1 });
    assert.equal((await auditRows(tx))[0].id_usuario_alvo, 2);
    assert.equal(await change(tx, revoke, { badgeId }), badgeId);
    assert.deepEqual(ids(await overview(tx, list)), [101]);
    assert.deepEqual(ids(await overview(tx, recent, {}, true)), [102]);
    assert.deepEqual(ids(await overview(tx, byId, { profile: 102 }, true)), [102]);
    assert.deepEqual(ids(await byTag(tx, 'corredor2', '@corredor2', true)), [102]);
    assert.deepEqual(ids(await byTag(tx, 'Lima', 'Lima', true)), [102]);
    assert.deepEqual(ids(await byTag(tx, 'Ana', 'Ana', true)), []);
    const [result] = await query(tx, forUser, { linkedUser: 2 });
    assert.equal(result.badge_id, 0);
    assert.ok(result.revision > 0);
    const rows = await query(tx, history, { ids: [102] });
    assert.deepEqual(rows.map(r => [r.profile_id,r.action_code,r.actor,r.reason,r.source]), [
      [102,'atleta_colaborador_revogar','Pessoa 8','Resultados','verificados'],
      [102,'atleta_colaborador_conceder','Pessoa 8','Resultados','usuarios']
    ]);
  });

  await scenario('isola páginas e ações, lê motivo antigo em maiúsculas e tolera motivo ausente', async tx => {
    await tx.exec(`
      INSERT INTO tb_usuarios_gestao_auditoria(id_pagina_alvo,id_usuario_autor,acao,dados_novos) VALUES
        (101,NULL,'atleta_colaborador_conceder',NULL),
        (102,8,'atleta_colaborador_revogar','{"MOTIVO":"Encerrado","ORIGEM":"usuarios"}'),
        (101,8,'atleta_verificado_revogar','{"motivo":"Outra ação"}'),
        (107,8,'atleta_colaborador_conceder','{"motivo":"Fora da seleção"}')`);
    const rows = await query(tx, history, { ids: [101,102] });
    assert.deepEqual(rows.map(r => [r.profile_id,r.actor,r.reason,r.source]),
      [[102,'Pessoa 8','Encerrado','usuarios'],[101,'Administrador','','']]);
    assert.deepEqual(ids(await query(tx, history, { ids: [101] })), [101]);
    const historic = await overview(tx, recent, {}, true);
    assert.deepEqual(ids(historic), [102,101]);
    assert.equal(historic[1].revision, (await auditRows(tx))[0].id_auditoria);
  });

  for (const [context, disable] of [
    ['perfil inativo', 'UPDATE tb_paginas_gestao SET ativo=false WHERE id_pagina=101'],
    ['titular inativo', 'UPDATE tb_usuarios_gestao SET ativo=false WHERE id_usuario=1']
  ]) {
    await scenario(context + ' permite revogar e consultar o histórico, mas impede nova concessão', async tx => {
      await tx.exec(disable);
      const [profile] = await query(tx, current, { profile: 101 });
      assert.ok(profile.badge_id > 0);
      assert.equal(profile.can_grant, false);
      assert.equal(await change(tx, revoke, { profile: 101, badgeId: profile.badge_id }), profile.badge_id);
      assert.deepEqual(await query(tx, current, { profile: 101 }), []);
      assert.deepEqual(ids(await overview(tx, list)), []);
      const historic = await overview(tx, recent, {}, true);
      assert.deepEqual(ids(historic), [101]);
      assert.deepEqual(ids(await byTag(tx, 'Ana', 'Ana', true)), [101]);
      const linkedProfile = (await query(tx, forUser, { linkedUser: 1 })).find(row => row.profile_id === 101);
      for (const row of [historic[0], linkedProfile]) {
        assert.equal(row.can_grant, false);
        assert.equal(row.badge_id, 0);
        assert.ok(row.revision > 0);
      }
      const rows = await query(tx, history, { ids: [101] });
      assert.deepEqual(rows.map(row => row.action_code), ['atleta_colaborador_revogar']);
    });
  }

  await t.test('falha real de FK na auditoria desfaz a concessão', async () => {
    await assert.rejects(db.transaction(async tx => {
      // Uma FK temporária força falha no registro do autor, mesmo com permissão administrativa válida.
      await tx.exec('ALTER TABLE tb_usuarios_gestao_auditoria ADD FOREIGN KEY(id_usuario_autor) REFERENCES tb_usuarios_gestao');
      await change(tx, grant);
    }), { code: '23503' });
    assert.deepEqual(ids(await overview(db, list)), [101]);
    assert.deepEqual(await auditRows(db), []);
  });
});

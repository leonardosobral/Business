// Run with @electric-sql/pglite on NODE_PATH. No external requests or persistent data.
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { PGlite } = require('@electric-sql/pglite');

const importer = fs.readFileSync(path.resolve(__dirname, '../../api/youtube/jobs/import.cfm'), 'utf8');
const processChannel = importer.split('<cffunction name="processChannel"')[1].split('</cffunction>')[0];
const queries = [...processChannel.matchAll(/<cfquery\b[^>]*>([\s\S]*?)<\/cfquery>/gi)].map(m => m[1].trim());
const db = new PGlite();
before(async () => db.exec(`
  CREATE TABLE tb_media (
    id_media serial PRIMARY KEY, media_url text UNIQUE, media_tipo text, media_titulo text,
    media_descricao text, data_publicacao timestamp, media_canal_nome text, media_canal_slug text,
    youtube_duration_iso text, youtube_duration_seconds integer, youtube_scheduled_start_at timestamptz,
    pub_status boolean NOT NULL DEFAULT true, is_featured boolean NOT NULL DEFAULT false, id_evento integer
  );
  CREATE TABLE tb_paginas_feed (
    id_pagina int, titulo text, descricao text, referencia text, id_referencia bigint,
    publico boolean, data_atualizacao timestamp, id_usuario int, UNIQUE(id_pagina, referencia, id_referencia)
  );
`));
after(() => db.close());

// Exercise the actual SQL for each CFML branch. Unknown template conditions must fail the test.
async function sync(videoId, seconds, scheduled = true) {
  const publishStatus = !(seconds > 0 && seconds < 210);
  const data = {
    videoId, publishStatus, durationSeconds: seconds || null, durationIso: seconds ? 'PT' + seconds + 'S' : null,
    title:'Prova', description:'', publishedAt:'2026-01-01', channelName:'Corrida', channelSlug:'corrida',
    'schedule.utc':'2026-11-11T09:00:00Z', 'arguments.channel.idPagina':42, 'arguments.channel.idUsuario':1
  };
  const conditions = {
    'VARIABLES.hasYoutubeScheduleColumn AND schedule.authoritative':scheduled,
    'VARIABLES.hasYoutubeScheduleColumn':scheduled, 'durationSeconds GT 0':seconds > 0,
    'NOT publishStatus':!publishStatus, 'VARIABLES.hasYoutubeFeaturedColumn':true,
    'feedConfigured':true
  };
  for (const prefix of ['UPDATE tb_media','INSERT INTO tb_media','INSERT INTO tb_paginas_feed']) {
    let sql = queries.find(q => q.startsWith(prefix));
    assert.ok(sql, prefix);
    while (sql.includes('<cfif ')) {
      const previous = sql;
      sql = sql.replace(/<cfif ([^>]+)>((?:(?!<cfif )[\s\S])*?)<\/cfif>/g, (_, condition, body) => {
        assert.ok(Object.hasOwn(conditions, condition), condition);
        return conditions[condition] ? body : '';
      });
      assert.notEqual(sql, previous, 'unsupported CFML branch');
    }
    const params = [];
    sql = sql.replace(/<cfqueryparam\b[^>]*value="#([^#]+)#"[^>]*>/g, (_, key) => {
      assert.ok(Object.hasOwn(data, key), key);
      return '$' + params.push(data[key]);
    });
    await db.query(sql, params);
  }
}

const state = async id => (await db.query(`
  SELECT m.*, (SELECT count(*)::int FROM tb_paginas_feed WHERE id_referencia=m.id_media) AS posts
  FROM tb_media m WHERE media_url=$1`, [id])).rows[0];

test('Ocultar survives repeated imports, missing details and duration changes until Exibir', async () => {
  const id = 'videoHide01';
  await sync(id, 510);
  const first = await state(id);
  assert.equal(first.pub_status, true);
  assert.equal(first.posts, 1);
  await db.query("UPDATE tb_media SET pub_status=false, is_featured=false, id_evento=8, media_canal_nome='Antigo' WHERE media_url=$1", [id]);
  for (const duration of [600, 0, 209, 210, 900]) {
    await sync(id, duration);
    const row = await state(id);
    assert.equal(row.pub_status, false, 'still hidden at ' + duration + 's');
    assert.equal(row.id_media, first.id_media);
    assert.equal(row.id_evento, 8);
    assert.equal(row.media_canal_nome, 'Corrida');
    assert.equal(row.youtube_duration_seconds, duration || 600);
    assert.equal(row.posts, 1);
  }
  await db.query('UPDATE tb_media SET pub_status=true WHERE media_url=$1', [id]);
  await sync(id, 210);
  assert.equal((await state(id)).pub_status, true);
});

test('A hidden video without a feed entry does not create a public post on refresh', async () => {
  await db.exec("INSERT INTO tb_media(media_url,pub_status) VALUES ('videoHide02',false)");
  await sync('videoHide02', 0, false);
  assert.equal((await state('videoHide02')).posts, 0);
  assert.equal((await state('videoHide02')).pub_status, false);
});

test('The initial duration rule still applies and a short video loses its highlight', async () => {
  await sync('videoNew001', 209);
  assert.equal((await state('videoNew001')).pub_status, false);
  assert.equal((await state('videoNew001')).posts, 0);
  await sync('videoNew002', 210, false);
  assert.equal((await state('videoNew002')).pub_status, true);
  await db.exec("UPDATE tb_media SET is_featured=true WHERE media_url='videoNew002'");
  await sync('videoNew002', 0);
  assert.equal((await state('videoNew002')).is_featured, true);
  assert.equal((await state('videoNew002')).youtube_duration_seconds, 210);
  await sync('videoNew002', 180);
  assert.equal((await state('videoNew002')).pub_status, false);
  assert.equal((await state('videoNew002')).is_featured, false);
  await sync('videoNew003', 0);
  assert.equal((await state('videoNew003')).pub_status, true);
});

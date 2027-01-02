// node --test _codex/tests/story-campaigns.test.cjs (PGlite em memória)
const { test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { readFileSync } = require('node:fs');
const { PGlite } = require('@electric-sql/pglite');
const read = file => readFileSync(path.resolve(__dirname, '../..', file), 'utf8');
const query = name => read('portal/funil/campanhas/queries/' + name + '.sql');
const bellMigration = read('_codex/sql/2027-01-01_story_campaign_bell.sql');
const ddl = read('_codex/sql/2027-01-01_story_campaigns.sql') + '\n' + bellMigration;
const register = read('_codex/sql/2027-01-01_missao_lua_campaign.sql');
const service = read('../RoadRunners/services/StoryCampaign.cfc');
const [open, action, bell] = Array.from(service.matchAll(/queryExecute\("([^"]+)"/g), m => m[1]
    .replace(':actor', '$1').replace(':notice', '$2').replace(':campaign', '$2').replace(':action', '$3').replace(':visible','$2'));
const slug = 'missao-lua-2026';
const visits = `
    CREATE SCHEMA crm_interno;
    CREATE TABLE crm_interno.access_daily(user_id int, environment text, day date,
                                         first_at timestamptz, last_at timestamptz);`;

test('Cadastro de campanhas e ações únicas, sem modificar o sino', async () => {
    const db = new PGlite();
    const report = async key => (await db.query(query('report').replace(':slug', '$1'), [key])).rows[0];
    try {
        await db.exec(visits + `
            CREATE TABLE tb_notifica (id_notifica int PRIMARY KEY,id_usuario int,link text,
                                      data_publicacao timestamp, data_leitura timestamp);
            INSERT INTO tb_notifica
            SELECT i, least(i,3), '/desafios/todosantodia/?tsd_missao=lua-2026',
                   (now() AT TIME ZONE 'America/Sao_Paulo') - interval '1 day', now() FROM generate_series(1,4) i;
        `);
        const notices = async () => (await db.query('SELECT * FROM tb_notifica ORDER BY id_notifica')).rows;
        const before = await notices();
        for (let i=0; i<2; i++) await db.exec(ddl + '\n' + register);
        assert.equal((await report(slug)).sent, 3);
        assert.equal((await report(slug)).opened, 0); // leitura em massa
        await db.query(open, [2,1]); // destinatário errado
        await db.query(action, [1,slug,'view']); // medição desativada
        assert.equal((await db.query('SELECT * FROM story_campaign_events')).rows.length, 0);
        await db.exec(`
            INSERT INTO story_campaigns (slug, title, asset_label, notification_link, starts_at)
              VALUES ('outra','Outra','Story','/outra/',now());
            INSERT INTO story_campaign_recipients VALUES(5,'outra',1);
            UPDATE story_campaigns SET tracking_started_at=now();`);
        assert.equal((await db.query(query('campaigns'))).rows.length, 2);
        const fire = (id, event) => db.query(action, [id,slug,event]);
        for (let i=0; i<2; i++) {
            await db.query(open, [1,1]);
            await db.query(open, [3,3]);
            for (const event of ['view','shuffle','copy','download','share','share_done']) await fire(1,event);
            await fire(2,'share'); // desistiu do compartilhamento
            await fire(2,'view');
            await fire(99,'view'); // fora do público
        }
        await assert.rejects(fire(1,'open'));
        assert.deepEqual(await report(slug), {
            sent:3, visited:3, opened:2, viewed:2, shuffled:1, downloaded:1, shared:2, share_done:1,
            bell_opened:0, bell_visible:0, monitored_unclicked:1, bell_unclicked:0, visible_unclicked:0,
            copied:1, converted:2, both:1, opened_viewed:1, opened_converted:1
        });
        assert.equal((await report('outra')).opened,0);
        assert.equal((await report('outra')).converted,0);
        assert.equal((await report('inexistente')).sent,0);
        assert.deepEqual(await notices(), before);
        await db.exec('TRUNCATE tb_notifica'); // expiração simulada, apenas em memória
        assert.equal((await report(slug)).sent,3);
    } finally { await db.close(); }
});

test('Sino distingue menu, impressão e clique, sem marcar avisos ou inferir o passado', async () => {
    const db = new PGlite();
    const emit = (uid,ids=[]) => db.query(bell,[uid,'{'+ids.join(',')+'}']);
    const report = async () => (await db.query(query('report').replace(':slug','$1'),[slug])).rows[0];
    try {
        await db.exec(visits + `
            CREATE TABLE tb_notifica (id_notifica int PRIMARY KEY, id_usuario int, link text,
                      data_publicacao timestamp, data_leitura timestamp, data_expiracao timestamp);
            INSERT INTO tb_notifica
            SELECT id, id, '/desafios/todosantodia/?tsd_missao=lua-2026',
              (now() AT TIME ZONE 'America/Sao_Paulo') - interval '2 days', NULL, NULL
            FROM generate_series(1,6) id;
            INSERT INTO crm_interno.access_daily(user_id,environment,day,last_at)
            SELECT 5,'prod',(now() AT TIME ZONE 'America/Sao_Paulo')::date,now()-interval '1 hour';
        ` + read('_codex/sql/2027-01-01_story_campaigns.sql') + register + bellMigration + bellMigration);
        await emit(1,[1]);
        assert.equal((await report()).bell_visible,0);
        await db.exec(`
            UPDATE story_campaigns SET bell_started_at=now();
            UPDATE tb_notifica SET data_expiracao=timestamp '2000-01-01' WHERE id_notifica=4;
            UPDATE tb_notifica SET link='/outra/' WHERE id_notifica=6;
        `);
        const before = (await db.query('SELECT * FROM tb_notifica ORDER BY 1')).rows;
        await emit(1); // abriu mas não rolou
        await emit(2,[2,3,6]); // só vale a notificação da própria conta
        await emit(3,[2]); // a notificação de outro usuário não recebe impressão
        await emit(4,[4]);
        await emit(6,[6]);
        const stamp = async () => (await db.query('SELECT bell_opened_at,bell_visible_at FROM story_campaign_recipients WHERE id_notifica=2')).rows[0];
        const first = await stamp();
        await emit(2,[2]);
        assert.deepEqual(await stamp(),first);
        assert.deepEqual((await db.query('SELECT * FROM tb_notifica ORDER BY 1')).rows,before);
        let r=await report();
        assert.deepEqual([r.visited,r.bell_opened,r.bell_visible,r.visible_unclicked,r.monitored_unclicked,r.opened],[4,3,1,1,3,0]);
        await emit(1,[1]);
        await db.query(open,[2,2]);
        await db.query(open,[5,5]); // aviso flutuante sem uso do menu
        r=await report();
        assert.deepEqual([r.visited,r.bell_opened,r.bell_visible,r.bell_unclicked,r.visible_unclicked,r.monitored_unclicked,r.opened],[4,3,2,2,1,2,2]);
    } finally { await db.close(); }
});

test('Conta acessos web após cada envio e preserva o primeiro clique individual', async () => {
    const db = new PGlite();
    try {
        await db.exec(ddl + visits + `
            CREATE TABLE tb_notifica (id_notifica int PRIMARY KEY,id_usuario int,link text,
                                      data_publicacao timestamp, data_leitura timestamp);
            INSERT INTO tb_notifica
            SELECT id, id, '/desafios/todosantodia/?tsd_missao=lua-2026',
              timestamp '2026-01-02 12:00', NULL FROM generate_series(1,8) id;
            UPDATE tb_notifica SET data_publicacao='2026-01-02 15:00' WHERE id_notifica=6;
            UPDATE tb_notifica SET data_leitura='2026-01-02 14:00' WHERE id_notifica IN (2,3);
            INSERT INTO crm_interno.access_daily(user_id,environment,day,last_at) VALUES
              (1,'prod','2026-01-02','2026-01-02 14:59:59+00'),
              (2,'prod','2026-01-02','2026-01-02 15:00+00'),
              (2,'prod','2026-01-03','2026-01-03 17:00+00'),
              (3,'dev','2026-01-02','2026-01-02 16:00+00'),
              (4,'prod','2026-01-02','2026-01-02 16:00+00'),
              (6,'prod','2026-01-02','2026-01-02 16:00+00'),
              (7,'prod','2026-01-02','2026-01-02 22:00+00'),
              (99,'prod','2026-01-02','2026-01-02 18:00+00');` + register);
        const report = async () => (await db.query(query('report').replace(':slug','$1'),[slug])).rows[0];
        assert.equal((await report()).visited,3);
        assert.equal((await report()).opened,0);
        const click = async id => (await db.query(open,[id,id])).rows.length;
        assert.equal(await click(2),1); // já marcado em lote
        assert.equal(await click(2),1);
        assert.equal(await click(5),1); // sem visita registrada no CRM
        assert.equal((await report()).visited,4);
        assert.equal((await report()).opened,2);
        assert.equal((await db.query("SELECT data_leitura::text AS ts FROM tb_notifica WHERE id_notifica=2")).rows[0].ts, '2026-01-02 14:00:00');
        assert.equal((await db.query("SELECT data_leitura IS NOT NULL AS ok FROM tb_notifica WHERE id_notifica=5")).rows[0].ok,true);
        await db.exec("UPDATE tb_notifica SET link='/outro/' WHERE id_notifica=1");
        assert.equal(await click(1),0);
        await db.exec("ALTER TABLE story_campaign_events ADD CONSTRAINT test_fail CHECK (id_notifica <> 8)");
        await assert.rejects(click(8));
        assert.equal((await db.query("SELECT data_leitura IS NULL AS ok FROM tb_notifica WHERE id_notifica=8")).rows[0].ok,true);
        assert.equal((await report()).opened,2);
    } finally { await db.close(); }
});

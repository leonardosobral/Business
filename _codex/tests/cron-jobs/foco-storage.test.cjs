// Run with node --test and @electric-sql/pglite on NODE_PATH. In memory only.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {PGlite} = require('@electric-sql/pglite');

const read = name => fs.readFileSync(path.join(__dirname, '../../../api/foco/jobs', name), 'utf8');
const schema = read('foco_match_schema.sql').split('INSERT INTO public.tb_evento_foco_vinculos')[0];
const source = read('match-events.cfm');
const queries = (name, end) => [...source.slice(source.indexOf('function ' + name), source.indexOf(end, source.indexOf('function ' + name)))
    .matchAll(/queryExecute\("([^"]+)",params\)/g)].map(m => m[1]);
const [lock, claim, context] = queries('focoContext', 'function focoAttach');
const [detach, restoreBadge, removeBadge, attach, addBadge, release] = queries('focoAttach', '</cfscript>');

test('Foco Radical — vínculos, marcadores e revisão', async t => {
    const db = new PGlite();
    t.after(() => db.close());
    const params = {officialManual: 0, officialStage: 0, src: 11, dst: 22, gallery: '50', mode: 'auto_conflict_verified',
        previousBadge: '', replacement: '', eventId: 22, galleryIds: '["50","51","52"]'};
    async function run(sql, overrides = {}) {
        const bind = {...params, ...overrides};
        const values = [];
        const query = sql.replace(/:([a-zA-Z]+)/g, (_, key) => {
            assert.ok(Object.hasOwn(bind, key), key);
            return '$' + values.push(bind[key]);
        });
        return (await db.query(query, values)).rows;
    }
    const active = () => run("SELECT id_evento,competition_id FROM tb_evento_foco_vinculos WHERE status='active' ORDER BY 1,2");
    const badges = () => run("SELECT id_evento,valor_badge FROM tb_badges ORDER BY 1");
    async function scenario(name, action) {
        await t.test(name, async () => {
            await db.exec('BEGIN');
            try { await action(); } finally { await db.exec('ROLLBACK'); }
        });
    }
    await db.exec(`
        CREATE TABLE tb_evento_corridas(id_evento int PRIMARY KEY, nome_evento text, nome_simplificado text,
            estado text DEFAULT 'PE', cidade text DEFAULT 'Recife', data_inicial date DEFAULT '2026-01-20',
            data_final date DEFAULT '2026-01-20', ativo boolean DEFAULT true, pais text DEFAULT 'BR',
            tipo_corrida text DEFAULT 'rua', data_ultima_alteracao timestamp, info_duplicado text,
            url_inscricao text,url_resultado text,url_hotsite text);
        CREATE TABLE tb_badges(id_evento int,percurso int,badge text,valor_badge text,
            complemento_badge text,badge_raw jsonb,PRIMARY KEY(id_evento,percurso,badge));
        CREATE TABLE tb_evento_duplicidade_descartes(id_evento_a int,id_evento_b int);
        CREATE TABLE tb_resultados_resumo(id_evento int,concluintes int);
        ${schema}
        INSERT INTO tb_evento_corridas(id_evento,nome_evento) VALUES(11,'Porto'),(22,'Serra');
        INSERT INTO tb_foco_event_match_state(id_evento,status,matched_competition_id,processing_until)
            VALUES (11,'linked','50',NULL),(22,'processing',NULL,now()+interval '1 minute');
        INSERT INTO tb_evento_foco_vinculos(id_evento,competition_id,status,match_mode) VALUES
            (11,'50','active','legacy_badge'), (22,'51','unlinked','manual_review');
        INSERT INTO tb_badges(id_evento,percurso,badge,valor_badge) VALUES(11,0,'foco','50');
        INSERT INTO tb_foco_event_match_candidates
          (id_evento,competition_id,status,exact_date,exact_uf,exact_place,payload) VALUES
            (22,'50','active',true,true,true,'{"competition_path":"serra","identification_by_face":1}'),
            (22,'51','active',true,true,true,'{}'),(22,'52','ignored',true,true,true,'{}');
    `);
    const original = await active();
    const originalBadges = await badges();
    await scenario('proíbe reativação e respeita candidato ignorado', async () => {
        await run(lock);
        assert.deepEqual((await run(claim)).map(row => row.id_evento), [11,22]);
        const facts = JSON.parse((await run(context))[0].facts);
        assert.deepEqual(facts.blocked, {'51':true, '52':true});
        assert.equal(facts.owners['50'].id,11);
        for (const gallery of ['50','51','52']) assert.equal((await run(attach,{gallery})).length,0);
    });
    await scenario('uma decisão manual posterior impede a retirada', async () => {
        await db.exec("UPDATE tb_evento_foco_vinculos SET reviewed_by=42 WHERE id_evento=11");
        assert.equal((await run(detach)).length,0);
        assert.deepEqual(await active(), original);
    });
    await scenario('exige etapas confirmadas para mover o único legado com estado revisado', async () => {
        await db.exec("UPDATE tb_foco_event_match_state SET match_mode='manual_review', reviewed_by=42, reviewed_at=now() WHERE id_evento=11");
        assert.equal((await run(detach)).length,0);
        await db.exec("UPDATE tb_foco_event_match_state SET review_note='conferido' WHERE id_evento=11");
        assert.equal((await run(detach,{officialStage:1})).length,0);
        await db.exec("UPDATE tb_foco_event_match_state SET review_note=NULL WHERE id_evento=11");
        assert.equal((await run(detach,{officialStage:1})).length,1);
        await run(removeBadge);
        assert.equal((await run(attach,{mode:'auto_official_transfer'})).length,1);
        await run(addBadge);
        assert.equal((await run(release)).length,1);
        const [owner]=await run('SELECT * FROM tb_foco_event_match_state WHERE id_evento=11');
        assert.equal(owner.reviewed_by,42);
        assert.ok(owner.reviewed_at);
        assert.equal(owner.matched_competition_id,null);
        assert.equal(owner.status,'dismissed');
        assert.deepEqual(await active(),[{id_evento:22,competition_id:'50'}]);
        assert.deepEqual(await badges(),[{id_evento:22,valor_badge:'50'}]);
    });
    assert.deepEqual(await active(),original);
    assert.deepEqual(await badges(),originalBadges);
    await scenario('exige uma decisão oficial e mantém o histórico da escolha manual sem nota', async () => {
        await db.exec(`
            UPDATE tb_evento_foco_vinculos SET reviewed_by=42,match_mode='manual_review';
            UPDATE tb_foco_event_match_state SET reviewed_by=42,match_mode='manual_review' WHERE id_evento=11;
        `);
        const prior=JSON.parse((await run(context))[0].facts);
        assert.equal(prior.owners['50'].cleanmanual,true);
        assert.equal((await run(detach)).length,0);
        await db.exec("UPDATE tb_evento_foco_vinculos SET review_note='preservar'");
        assert.equal((await run(detach,{officialManual:1})).length,0);
        await db.exec("UPDATE tb_evento_foco_vinculos SET review_note=NULL");
        assert.equal((await run(detach,{officialManual:1})).length,1);
        assert.equal((await run("SELECT reviewed_by FROM tb_evento_foco_vinculos WHERE id_evento=11"))[0].reviewed_by,42);
    });
    await scenario('sincroniza a galeria que continua ativa após a transferência confirmada', async () => {
        await db.exec(`
            UPDATE tb_evento_foco_vinculos SET reviewed_by=42,match_mode='manual_review' WHERE id_evento=11;
            UPDATE tb_foco_event_match_state SET reviewed_by=42,match_mode='manual_review' WHERE id_evento=11;
            INSERT INTO tb_evento_foco_vinculos(id_evento,competition_id,competition_name,status,match_mode)
                VALUES(11,'70','Porto','active','auto_high_score');
            UPDATE tb_badges SET valor_badge='70' WHERE id_evento=11;
        `);
        assert.equal((await run(detach,{officialManual:1})).length,1);
        const [sync]=queries('focoSyncOwner','function focoRetireLegacy');
        assert.equal((await run(sync,{replacement:'70'})).length,1);
        const state=(await run("SELECT * FROM tb_foco_event_match_state WHERE id_evento=11"))[0];
        assert.equal(state.status,'linked');
        assert.equal(state.matched_competition_id,'70');
        assert.equal(state.reviewed_by,42);
    });
    await scenario('a reversão recupera a origem mesmo após a retirada', async () => {
        assert.equal((await run(detach)).length,1);
        await run(removeBadge);
        assert.deepEqual(await active(),[]);
        assert.deepEqual(await badges(),[]);
    });
    assert.deepEqual(await active(), original);
    assert.deepEqual(await badges(), originalBadges);
    await scenario('transfere, espelha o reconhecimento facial e permite nova busca na origem pendente', async () => {
        await db.exec("UPDATE tb_foco_event_match_state SET status='conflict' WHERE id_evento=11");
        await run(detach);
        await run(restoreBadge);
        await run(removeBadge);
        assert.equal((await run(attach)).length,1);
        await run(addBadge);
        await run(release);
        assert.deepEqual(await active(), [{id_evento:22, competition_id:'50'}]);
        assert.deepEqual(await badges(), [{id_evento:22,valor_badge:'50'}]);
        assert.equal((await run('SELECT complemento_badge FROM tb_badges'))[0].complemento_badge,'serra');
        assert.equal((await run('SELECT status FROM tb_foco_event_match_state WHERE id_evento=11'))[0].status,'pending');
        assert.equal((await run(attach)).length,0);
    });
    await scenario('mantém a segunda galeria escolhida manualmente na origem', async () => {
        await db.exec(`
            INSERT INTO tb_evento_foco_vinculos(id_evento,competition_id,status,match_mode,reviewed_by)
                VALUES(11,'70','active','manual_review',42);
            UPDATE tb_foco_event_match_state SET matched_competition_id='70' WHERE id_evento=11;
        `);
        await run(detach);
        await run(restoreBadge,{replacement:'70'});
        await run(removeBadge);
        await run(attach);
        await run(addBadge);
        await run(release);
        assert.deepEqual(await badges(),[{id_evento:11,valor_badge:'70'},{id_evento:22,valor_badge:'50'}]);
        assert.equal((await run('SELECT status FROM tb_foco_event_match_state WHERE id_evento=11'))[0].status,'linked');
    });
});

test('Foco — only an explicitly retired legacy link may lose its own badge', async t=>{
    const sql=queries('focoRetireLegacy', 'function focoContext');
    assert.equal(sql.length,2);
    const db=new PGlite();
    t.after(()=>db.close());
    await db.exec(`
        CREATE TABLE tb_evento_corridas(id_evento int PRIMARY KEY);
        CREATE TABLE tb_badges(id_evento int,percurso int,badge text,valor_badge varchar);
        ${schema}
        INSERT INTO tb_evento_corridas VALUES(1);
        INSERT INTO tb_evento_foco_vinculos(id_evento,competition_id,match_mode,status) VALUES(1,'91','legacy_badge','active');
        INSERT INTO tb_badges VALUES(1,0,'foco','91'),(1,1,'foco','92'),(1,0,'outro','91');
    `);
    const run=async index=>(await db.query(sql[index].replaceAll(':dst','$1').replaceAll(':gallery','$2'),[1,'91'])).rows;
    await db.exec("UPDATE tb_evento_foco_vinculos SET reviewed_by=42");
    assert.equal((await run(0)).length,0);
    await db.exec("UPDATE tb_evento_foco_vinculos SET reviewed_by=NULL");
    assert.equal((await run(0)).length,1);
    assert.equal((await run(1)).length,1);
    assert.equal((await run(0)).length,0);
    assert.equal((await db.query("SELECT count(*) n FROM tb_badges")).rows[0].n,2);
});

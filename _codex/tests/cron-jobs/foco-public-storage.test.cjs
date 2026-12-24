// node --test with @electric-sql/pglite on NODE_PATH. In-memory PostgreSQL only.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {PGlite} = require('@electric-sql/pglite');

const read = name => fs.readFileSync(path.join(__dirname, '../../../api/foco/jobs', name), 'utf8');
const schema = read('foco_match_schema.sql').split('INSERT INTO public.tb_evento_foco_vinculos')[0];
const source = read('public-audit.cfm');
const queueSQL = source.match(/function focoPublicQueue\b[^]*?queryExecute\(\s*"(WITH [^"]+)"/i)[1];
const snapshotSQL = source.match(/function focoPublicSnapshot\b[^]*?queryExecute\(\s*"(SELECT [^"]+)"/i)[1];
const repairs = [...source.slice(source.indexOf('function focoPublicRepair'))
    .matchAll(/^\s*sql\s*=\s*"((?:UPDATE|WITH) [^"]+)";/gmi)].map(match => match[1]);
const [tagSQL, placeholderSQL, pathSQL] = repairs;

test('Foco Radical — auditoria das fichas públicas', async t => {
    assert.equal(repairs.length, 3);
    const db = new PGlite();
    t.after(() => db.close());

    async function run(sql, params) {
        const values = [];
        const text = sql.replace(/(?<!:):([a-z]\w*)/gi, (_, key) => {
            assert.ok(Object.hasOwn(params, key), 'Parâmetro desconhecido ' + key);
            return '$' + values.push(params[key]);
        });
        return (await db.query(text, values)).rows;
    }
    async function queue(rows, id=0, maximum=20) {
        // CF can write integral values as decimals. JSON.stringify alone drops the .0.
        const progress = '[' + rows.map(row => '[' + row.map(n => n.toFixed(1)).join(',') + ']').join(',') + ']';
        return (await run(queueSQL, {progress, id, maximum})).map(row => row.id_evento);
    }
    const snapshot = id => run(snapshotSQL, {id});
    const fixTag = id => run(tagSQL, {id, oldtag:'prova-' + id + '\r', clean:'prova-' + id});
    const fixPath = () => run(pathSQL, {id:5});
    const retireZero = () => run(placeholderSQL, {id:8});
    async function scenario(name, check) {
        await t.test(name, async () => {
            await db.exec('BEGIN');
            try { await check(); } finally { await db.exec('ROLLBACK'); }
        });
    }

    await db.exec(`
        SET TIME ZONE 'UTC';
        CREATE TABLE tb_evento_corridas(id_evento int PRIMARY KEY, tag text UNIQUE, tag_301 text,
            data_inicial date DEFAULT current_date-5, data_final date DEFAULT current_date-5,
            ativo boolean DEFAULT true, status_evento text, cidade text DEFAULT 'Cidade',
            data_ultima_alteracao timestamp DEFAULT localtimestamp-interval '7 days',
            estado text DEFAULT 'SC', pais text DEFAULT 'BR', tipo_corrida text DEFAULT 'rua',
            url_hotsite text DEFAULT 'https://example.org/prova');
        CREATE TABLE tb_badges(id_evento int, percurso int, badge text, valor_badge text,
            PRIMARY KEY(id_evento,percurso,badge));
        ${schema}
        INSERT INTO tb_evento_corridas(id_evento, tag, ativo)
            SELECT i,'prova-'||i,i<>6 FROM generate_series(1,9) i;
        UPDATE tb_evento_corridas SET tag=tag||chr(13) WHERE id_evento IN (1,2);
        UPDATE tb_evento_corridas SET tag_301='prova-2' WHERE id_evento=9;
        UPDATE tb_evento_corridas SET data_final=current_date+4 WHERE id_evento=3;
        UPDATE tb_evento_corridas SET status_evento=' Cancelado ' WHERE id_evento=4;
        UPDATE tb_evento_corridas SET tag_301='prova-7' WHERE id_evento=6;
        INSERT INTO tb_evento_foco_vinculos
            (id_evento_foco_vinculo,id_evento,competition_id,competition_path,competition_date,
             match_mode,payload,status,place,uf)
            SELECT i,i,(100+i)::text,'edicao-'||i,current_date-5,'auto_high_score',
                jsonb_build_object('id',(100+i)::text,'competition_path','edicao-'||i),
                CASE WHEN i=7 THEN 'unlinked' ELSE 'active' END,'Cidade','SC'
            FROM generate_series(1,8) i;
        UPDATE tb_evento_foco_vinculos SET competition_path='https://www.focoradical.com.br/evento/edicao-5'
            WHERE id_evento=5;
        INSERT INTO tb_evento_foco_vinculos(id_evento_foco_vinculo,id_evento,competition_id,match_mode)
            VALUES (88,8,'0','legacy_badge');
        INSERT INTO tb_badges VALUES (8,0,'foco','108');
        INSERT INTO tb_foco_event_match_state(id_evento,status,matched_competition_id)
            VALUES (8,'linked','108');
        UPDATE tb_evento_foco_vinculos SET data_atualizacao=localtimestamp-interval '5 days';
    `);

    const ids = [1,2,3,4,5,6,8];
    const [{now}] = await run('SELECT floor(extract(epoch FROM now()))::int AS now', {});
    await scenario('fila por prova, com vínculo ativo mesmo na ficha redirecionada', async () => {
        assert.deepEqual((await queue([])).sort((a,b) => a-b), ids);
        assert.deepEqual(await queue([], 7), []); // Único vínculo desativado.
        assert.deepEqual(await queue([], 9), []); // Sem vínculo.
        assert.deepEqual(await queue([], 8), [8]); // Duas galerias, uma visita.
        assert.deepEqual(await queue([], 6), [6]); // Redirecionada para a 7.
    });

    await scenario('respeita o prazo, antecipa alterações e aceita uma verificação dirigida', async () => {
        const rows = ids.map(id => [id,now-3600,id===6 ? now-60 : now+3600,0,0]);
        assert.deepEqual(await queue(rows), [6]);
        assert.deepEqual(await queue(rows, 5, 1), [5]);
        await db.exec(`
            UPDATE tb_evento_foco_vinculos SET data_atualizacao=localtimestamp WHERE id_evento=4;
            UPDATE tb_evento_corridas SET data_ultima_alteracao=localtimestamp WHERE id_evento=5;
        `);
        assert.deepEqual((await queue(rows)).sort((a,b) => a-b), [4,5,6]);
    });

    await scenario('intercala prioridade, repetição e rotação mesmo com lote pequeno', async () => {
        // O vínculo zero (8), CR (1) e LF (2) têm prioridade. As provas 3 e 4 aguardam nova tentativa.
        await db.exec("UPDATE tb_evento_corridas SET tag='prova-2'||chr(10) WHERE id_evento=2");
        const rows = ids.map(id => [id,id===8 ? now-7200 : now-3600+id,now-60,[3,4].includes(id) ? 1 : 0,0]);
        assert.deepEqual(await queue(rows), [8,3,5,1,4,6,2]);
        const first = await queue(rows, 0, 3);
        assert.deepEqual(first, [8,3,5]);
        for (const row of rows) if (first.includes(row[0])) row[2] = now+3600;
        const second = await queue(rows, 0, 3);
        assert.deepEqual(second, [1,4,6]);
        for (const row of rows) if (second.includes(row[0])) row[2] = now+3600;
        assert.deepEqual(await queue(rows), [2]);
    });

    await scenario('prioriza a prova antes oculta no primeiro dia após seu término em São Paulo', async () => {
        await db.exec(`UPDATE tb_evento_corridas
            SET data_final=(now() AT TIME ZONE 'America/Sao_Paulo')::date-1 WHERE id_evento=5`);
        const rows = ids.map(id => [id,now-(id===5 ? 86400 : 3600),now-60,0,id===5 ? 1 : 0]);
        assert.deepEqual(await queue(rows, 0, 1), [5]);
    });

    await scenario('lê todos os vínculos ativos, redirecionamento, data e suspensão da página', async () => {
        assert.deepEqual((await snapshot(8)).map(row => row.gallery), ['108','0']);
        assert.deepEqual(await snapshot(7), []);
        const [redirect] = await snapshot(6);
        assert.equal(redirect.page_id, 7);
        assert.equal(redirect.dest_tag, 'prova-7');
        assert.equal(redirect.gallery, '106');
        const [future] = await snapshot(3);
        assert.ok(future.last_day > future.today);
        assert.equal((await snapshot(4))[0].suspended, true);
        await db.exec("UPDATE tb_evento_corridas SET status_evento='Adiado' WHERE id_evento=7");
        assert.equal((await snapshot(6))[0].suspended, true);
    });

    await scenario('confere em conjunto as galerias da página principal e de uma duplicata autorizada', async () => {
        await db.exec("UPDATE tb_evento_foco_vinculos SET status='active' WHERE id_evento=7");
        for (const id of [6,7]) assert.deepEqual((await snapshot(id)).map(row=>row.gallery), ['106','107']);
        for (const change of [
            "UPDATE tb_evento_corridas SET cidade='Outro local' WHERE id_evento=6",
            "UPDATE tb_evento_corridas SET url_hotsite='https://example.org/outra' WHERE id_evento=6",
            "UPDATE tb_evento_foco_vinculos SET competition_date=current_date WHERE id_evento=6",
            "INSERT INTO tb_evento_foco_vinculos(id_evento_foco_vinculo,id_evento,competition_id,match_mode,status) VALUES (77,7,'106','manual','unlinked')",
        ]) {
            await db.exec('SAVEPOINT original; '+change);
            assert.deepEqual((await snapshot(7)).map(row=>row.gallery), ['107'],change);
            await db.exec('ROLLBACK TO original; RELEASE original');
        }
    });

    await scenario('corrige a tag uma vez e mantém os dados necessários à reversão', async () => {
        const [before] = await snapshot(1);
        assert.deepEqual(await run(tagSQL, {id:1,oldtag:'prova-1\n',clean:'prova-1'}), []);
        assert.deepEqual(await run(tagSQL, {id:1,oldtag:before.tag,clean:'outra-prova'}), []);
        assert.deepEqual(await fixTag(1), [{item:{kind:'tag',before:'prova-1\r',after:'prova-1'}}]);
        const [after] = await snapshot(1);
        assert.equal(after.tag, 'prova-1');
        assert.notEqual(after.event_version, before.event_version);
        assert.equal(after.link_version, before.link_version);
        assert.deepEqual(await fixTag(1), []);
    });

    await scenario('impede colisão com redirecionamento ou tag de outra prova', async () => {
        assert.deepEqual(await fixTag(2), []);
        await db.exec("UPDATE tb_evento_corridas SET tag=' PROVA-1'||chr(9) WHERE id_evento=9");
        assert.deepEqual(await fixTag(1), []);
        assert.equal((await snapshot(1))[0].tag, 'prova-1\r');
    });

    await scenario('recupera o caminho comprovado pela API e preserva o titular', async () => {
        const [before] = await snapshot(5);
        assert.deepEqual(await fixPath(), [{item:{kind:'path',link:5,before:before.path,after:'edicao-5'}}]);
        const [after] = await snapshot(5);
        assert.equal(after.path, 'edicao-5');
        assert.equal(after.gallery, '105');
        assert.notEqual(after.link_version, before.link_version);
        assert.deepEqual(await fixPath(), []);
    });

    await scenario('uma revisão posterior muda a versão e bloqueia a escrita', async () => {
        const [before] = await snapshot(5);
        await db.exec('UPDATE tb_evento_foco_vinculos SET reviewed_by=42 WHERE id_evento=5');
        assert.notEqual((await snapshot(5))[0].link_version, before.link_version);
        assert.deepEqual(await fixPath(), []);
        await db.exec(`
            UPDATE tb_evento_foco_vinculos SET reviewed_by=NULL WHERE id_evento=5;
            INSERT INTO tb_foco_event_match_state(id_evento,status,review_note) VALUES (5,'linked','manter');
        `);
        assert.deepEqual(await fixPath(), []);
    });

    await scenario('recusa caminho externo, ID divergente, local e data incompatíveis', async () => {
        for (const change of [
            "competition_path='https://example.org/evento/edicao-5'",
            "payload=payload||'{\"id\":\"777\"}'::jsonb",
            "place='Outra cidade'", "uf='SP'", "competition_date=current_date",
        ]) {
            await db.exec("SAVEPOINT original; UPDATE tb_evento_foco_vinculos SET " + change + " WHERE id_evento=5");
            assert.deepEqual(await fixPath(), [], change);
            await db.exec('ROLLBACK TO original; RELEASE original');
        }
    });

    await scenario('não escolhe entre duas galerias que precisam de correção', async () => {
        await db.exec(`
            INSERT INTO tb_evento_foco_vinculos
                (id_evento_foco_vinculo,id_evento,competition_id,competition_path,competition_date,
                 match_mode,payload,place,uf)
            VALUES (55,5,'155','/evento/segunda',current_date-5,'auto_high_score',
                '{"id":"155","competition_path":"segunda"}','Cidade','SC');
        `);
        assert.deepEqual(await fixPath(), []);
        assert.equal((await snapshot(5)).length, 2);
    });

    await scenario('retira somente o vínculo legado vazio, mantendo a galeria comprovada', async () => {
        const [valid] = await snapshot(8);
        assert.deepEqual(await retireZero(), [{item:{kind:'placeholder',link:88,before:'active',after:'unlinked'}}]);
        assert.deepEqual(await snapshot(8), [valid]);
        assert.deepEqual(await retireZero(), []);
    });

    await scenario('protege o marcador em uso, a revisão e evidências contraditórias', async () => {
        for (const change of [
            "UPDATE tb_badges SET valor_badge='0'",
            "INSERT INTO tb_badges VALUES (8,5,'foco','0')",
            "UPDATE tb_foco_event_match_state SET matched_competition_id='777'",
            'UPDATE tb_foco_event_match_state SET reviewed_by=42',
            "UPDATE tb_evento_foco_vinculos SET review_note='manter' WHERE competition_id='0'",
            "UPDATE tb_evento_foco_vinculos SET place='Outra cidade' WHERE competition_id='108'",
            "UPDATE tb_evento_foco_vinculos SET status='unlinked' WHERE competition_id='108'",
        ]) {
            await db.exec('SAVEPOINT original; ' + change);
            assert.deepEqual(await retireZero(), [], change);
            await db.exec('ROLLBACK TO original; RELEASE original');
        }
    });
});

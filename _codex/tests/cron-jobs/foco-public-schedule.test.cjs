// Run the actual installer only against an in-memory PostgreSQL instance.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {PGlite} = require('@electric-sql/pglite');

const read = name => fs.readFileSync(path.join(__dirname, '../../../administracao/cron-jobs', name), 'utf8');
const mainURL = 'https://business.roadrunners.run/api/foco/jobs/match-events.cfm';
const auditURL = mainURL + '?publicAuditOnly=1';

test('Agendamento complementar de fotos da Foco Radical', async t => {
    const db = new PGlite();
    t.after(() => db.close());
    await db.exec(`
        SET TIME ZONE 'America/Sao_Paulo';
        ${read('cron_jobs_schema.sql').split('CREATE TABLE IF NOT EXISTS public.tb_cron_job_runs')[0]}
        INSERT INTO tb_cron_jobs (nome,endpoint_url,ativo)
        VALUES ('Outro job','https://business.roadrunners.run/api/eventos/geolocalizar.cfm',true);
        ${read('foco_event_match_job.sql')}
        UPDATE tb_cron_jobs SET ativo=true, interval_minutes=60,
            next_run_at=(now() AT TIME ZONE 'UTC')+interval '40 minutes',
            last_status='success', last_duration_ms=75798
        WHERE endpoint_url='${mainURL}';
    `);
    const sql = read('foco_public_audit_job.sql');
    const install = async () => (await db.query(sql)).rows;
    const snapshot = async () => (await db.query('SELECT * FROM tb_cron_jobs ORDER BY id_cron_job')).rows;
    const audit = async () => (await db.query('SELECT * FROM tb_cron_jobs WHERE endpoint_url=$1', [auditURL])).rows;
    async function scenario(title, check) {
        await t.test(title, async () => {
            await db.exec('BEGIN');
            try { await check(); } finally { await db.exec('ROLLBACK'); }
        });
    }
    async function unchanged() {
        const before = await snapshot();
        assert.deepEqual(await install(), []);
        assert.deepEqual(await snapshot(), before);
    }

    for (const secret of ['business_foco_eventos', 'runnerhub_foco_eventos']) {
        await scenario('preserva os demais agendamentos e usa a referência ' + secret, async () => {
            await db.query('UPDATE tb_cron_jobs SET secret_ref=$1 WHERE endpoint_url=$2', [secret, mainURL]);
            const before = await snapshot();
            assert.equal(before.length, 2);
            const inserted = await install();
            const rows = await audit();
            assert.equal(rows.length, 1);
            const job = rows[0];
            assert.deepEqual(inserted, [{id_cron_job: job.id_cron_job}]);
            assert.deepEqual((await snapshot()).filter(row => row.id_cron_job !== job.id_cron_job), before);
            assert.equal(job.projeto, 'business');
            assert.equal(job.ambiente, 'prod');
            assert.equal(job.http_method, 'POST');
            assert.equal(job.content_type, 'application/json');
            assert.equal(job.auth_mode, 'bearer');
            assert.equal(job.secret_ref, secret);
            assert.deepEqual(job.headers_json, {});
            assert.deepEqual(JSON.parse(job.request_body), {
                publicAuditOnly: true, autoLink: true, dryRun: false, limit: 12,
            });
            assert.equal(job.interval_minutes, 2);
            assert.equal(job.timeout_seconds, 45);
            assert.equal(job.max_runtime_seconds, 45);
            assert.equal(job.retry_limit, 0);
            assert.equal(job.ativo, true);
            const timing = await db.query(`SELECT next_run_at = (now() AT TIME ZONE 'UTC') + interval '1 minute' AS utc
                FROM tb_cron_jobs WHERE endpoint_url=$1`, [auditURL]);
            assert.equal(timing.rows[0].utc, true);
            await unchanged();
        });
    }

    await scenario('respeita a pausa manual do auxiliar e mantém sua configuração', async () => {
        assert.equal((await install()).length, 1);
        await db.query('UPDATE tb_cron_jobs SET ativo=false, interval_minutes=30 WHERE endpoint_url=$1', [auditURL]);
        await unchanged();
    });
    await scenario('não duplica uma auditoria existente com parâmetro equivalente', async () => {
        await db.query(`INSERT INTO tb_cron_jobs (nome,endpoint_url) VALUES ('Auditoria anterior',$1)`,
            [mainURL + '?publicAuditOnly=true']);
        await unchanged();
    });
    await scenario('a instalação original do vinculador não troca a função do auxiliar', async () => {
        assert.equal((await install()).length, 1);
        const before = await audit();
        await db.exec(read('foco_event_match_job.sql'));
        assert.deepEqual(await audit(), before);
    });

    for (const change of [
        'ativo=false', "projeto='outro'", "ambiente='dev'", "http_method='GET'",
        "auth_mode='none'", "secret_ref='outra_integracao'", 'secret_ref=NULL',
        "endpoint_url='https://runnerhub.run/api/foco/jobs/match-events.cfm'",
    ]) {
        await scenario('recusa origem com ' + change, async () => {
            await db.query('UPDATE tb_cron_jobs SET ' + change + ' WHERE endpoint_url=$1', [mainURL]);
            await unchanged();
        });
    }
    await scenario('recusa duas origens válidas', async () => {
        await db.query(`INSERT INTO tb_cron_jobs (nome,endpoint_url,http_method,auth_mode,secret_ref,request_body)
            SELECT nome,endpoint_url,http_method,auth_mode,secret_ref,request_body
            FROM tb_cron_jobs WHERE endpoint_url=$1`, [mainURL]);
        await unchanged();
    });
});

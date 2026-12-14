// Run with @electric-sql/pglite 0.6.3 and Node 22+. Always uses a new in-memory database.
// node _codex/scripts/test-recap.mjs [path/to/report.cfm]
import { strict as assert } from 'node:assert';
import { readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';

const source = await readFile(process.argv[2] ?? new URL('../../portal/funil/retrospectiva/report.cfm', import.meta.url), 'utf8');
const statement = source.match(/\/\* begin-recap \*\/([\s\S]+?)\/\* end-recap \*\//)?.[1];
assert.ok(statement, 'Expected the marked SQL in report.cfm');
const defaults = { de: '2026-02-27', ate: '2026-03-02', ano: 2026, ambiente: 'prod', selo: 'todos', internos: 0 };
const names = Object.keys(defaults);
const sql = statement.replace(/(?<!:):(de|ate|ano|ambiente|selo|internos)\b/g, (_, name) => '$' + (names.indexOf(name) + 1));
const db = new PGlite();

const metrics = 'athletes opened previews started completed cached ready downloaded shared converted abandoned pending attempts success failed cancelled downloads shares shareok sharecancel shareerror previewerror cachehits'.split(' ');
const zero = Object.fromEntries(metrics.map(key => [key, 0]));
function check(row, expected, label) {
    assert.ok(row, label + ' missing');
    for (const [key, value] of Object.entries(expected)) {
        assert.equal(row[key], value, label + '.' + key + ' expected ' + value + ', got ' + row[key]);
    }
}

async function report(filters = {}) {
    const params = { ...defaults, ...filters };
    const result = await db.query(sql, names.map(name => params[name]));
    assert.equal(result.rows.length, 1);
    const data = JSON.parse(result.rows[0].payload);
    const days = [];
    for (let t = Date.parse(params.de); t <= Date.parse(params.ate); t += 86400000) {
        days.push(new Date(t).toISOString().slice(0, 10));
    }
    assert.deepEqual(data.daily.map(row => row.day), days, 'All calendar days in order, including empty days');
    for (const row of [data.summary, ...data.daily, ...data.badges, ...data.devices]) {
        for (const key of metrics) assert.ok(Number.isSafeInteger(row[key]) && row[key] >= 0, key + ' must be a non-negative integer');
        assert.equal(row.ready + row.pending + row.abandoned, row.opened, 'Opening states must partition the cohort');
        assert.ok(row.converted <= row.ready && row.ready <= row.opened, 'Conversion requires a ready video');
        assert.ok(row.success + row.failed + row.cancelled <= row.attempts, 'At most one outcome per generation');
    }
    return data;
}

const uuid = n => '00000000-0000-4000-8000-' + String(n).padStart(12, '0');
const open = 'modal_open', preview = 'preview_ready', close = 'modal_close:0:close';
const start = 'generate_start:1', complete = 'generate_complete:1', cached = 'cache_hit:1';
const download = 'download_click:1', share = 'share_click:1';
const desktop = { badge: 'sem', device: 'DESKTOP', browser: 'safari', os: 'macos' };

// One second between actions unless the fixture specifies a different arrival time.
// The client sequence, not insertion order, identifies an action within a flow.
async function flow(id, time, actions, {
    athlete = id, year = 2026, environment = 'prod', internal = false, badge = 'com',
    device = 'MOBILE', browser = 'chrome', os = 'android', entry = 'home',
    family = 'retrospective', kind = 'content_open', type = 'retrospective'
} = {}) {
    const epoch = typeof time === 'number' ? time : Date.parse(time + '-03:00');
    let inserted = 0;
    for (const [i, event] of actions.entries()) {
        const [seconds, action] = Array.isArray(event) ? event : [i, event];
        const [name, attempt = '0', reason = 'none'] = action.split(':');
        const record = await db.query(`
            INSERT INTO audience.events (page_view_id, event_key, event_kind, occurred_at, visitor_id, session_id,
                site_host, environment, is_internal, page_family, page_path, content_type, content_id, device_class, geo_source)
            VALUES ($1,$2,$3,$4,$5,$6,'roadrunners.run',$7,$8,$9,'/',$10,$11,$12,'unknown')
            ON CONFLICT (page_view_id, event_key) DO NOTHING RETURNING event_key`,
            [uuid(id), 'recap1:' + year + ':' + (i + 1), kind, new Date(epoch + seconds * 1000).toISOString(),
             uuid(1000 + athlete), uuid(2000 + id), environment, internal, family, type,
             [name, attempt, reason, badge, browser, os, entry].join(':'), device]);
        inserted += record.rows.length;
    }
    return inserted;
}

try {
    // Relevant columns and key from RoadRunners/_codex/sql/2026-09-07_audience_inventory.sql.
    // Keep the database in UTC so the report has to apply Brasilia boundaries itself.
    await db.exec(`
        SET TIME ZONE 'UTC';
        CREATE SCHEMA audience;
        CREATE TABLE audience.events (
            page_view_id uuid NOT NULL, event_key text NOT NULL, event_kind text NOT NULL,
            received_at timestamptz NOT NULL DEFAULT clock_timestamp(), occurred_at timestamptz NOT NULL,
            visitor_id uuid NOT NULL, session_id uuid NOT NULL, site_host text NOT NULL,
            environment text NOT NULL, is_internal boolean NOT NULL, page_family text NOT NULL,
            page_path text NOT NULL, content_type text NOT NULL, content_id text NOT NULL,
            device_class text NOT NULL, geo_source text NOT NULL,
            PRIMARY KEY (page_view_id, event_key)
        )`);
    check((await report()).summary, zero, 'Empty period');

    const day = '2026-02-28T00:00:00';
    const retries = [
        open, 'preview_error:0:load', 'preview_error:0:load', preview,
        start, 'generate_error:1:encode', 'generate_start:2', 'generate_cancel:2:hidden',
        [9, 'generate_start:3'], [8, 'generate_complete:3'], // seq 9 and 10 arrive in reverse
        'download_click:3', 'download_click:3', 'share_click:3', 'share_cancel:3:cancel',
        'share_click:3', 'share_error:3:share', 'share_click:3', 'share_success:3', 'modal_close:3:close'
    ];
    assert.equal(await flow(1, day, retries), retries.length);
    assert.equal(await flow(1, day, retries), 0, 'Identical transport replay');
    await flow(2, '2026-02-28T23:59:58', [open, preview, cached, share, 'share_cancel:1:cancel', 'modal_close:1:close'],
        { athlete: 1, entry: 'profile' });
    await flow(3, '2026-03-01T00:00:00', [open, preview, start, complete, 'modal_close:1:close'], desktop);
    await flow(4, '2026-03-01T23:59:58', [open, 'preview_error:0:session', close], desktop);
    await flow(5, '2026-03-01T12:00:00', [open, preview],
        { athlete: 4, badge: 'sem', device: 'TABLET', browser: 'safari', os: 'ios' });

    // These flows must not leak into the default cohort, even across midnight.
    await flow(6, '2026-02-26T23:59:59', [open, preview, cached, download]);
    await flow(7, '2026-03-03T00:00:00', [open]);
    await flow(8, day, [open, close], { environment: 'dev' });
    await flow(9, day, [open, preview, cached, download], { environment: 'dev', internal: true });
    await flow(10, day, [open, close], { internal: true });
    await flow(11, day, [open, close], { year: 2025 });
    await flow(12, day, [open], { family: 'home' });
    await flow(13, day, [open], { kind: 'page_view' });
    await flow(14, day, [open], { type: 'video' });
    await flow(15, day, [preview, start, complete, download]);

    const all = await report();
    check(all.summary, {
        athletes: 3, opened: 5, previews: 4, started: 2, completed: 2, cached: 1, ready: 3,
        downloaded: 1, shared: 2, converted: 2, abandoned: 2, pending: 0,
        attempts: 4, success: 2, failed: 1, cancelled: 1, downloads: 2,
        shares: 4, shareok: 1, sharecancel: 2, shareerror: 1, previewerror: 3, cachehits: 1
    }, 'All flows');
    assert.equal(all.firstday, '2026-02-28');
    const verified = { athletes: 1, opened: 2, ready: 2, started: 1, attempts: 3, converted: 2, downloads: 2, shares: 4 };
    const unverified = { athletes: 2, opened: 3, ready: 1, started: 1, attempts: 1, converted: 0, abandoned: 2 };
    check(all.daily[0], zero, 'Day before');
    check(all.daily[1], verified, 'First day');
    check(all.daily[2], unverified, 'Second day');
    check(all.daily[3], zero, 'Day after');
    assert.equal(all.badges.length, 2);
    check(all.badges.find(row => row.badge === 'com'), verified, 'With badge');
    check(all.badges.find(row => row.badge === 'sem'), unverified, 'Without badge');
    assert.equal(all.devices.length, 3);
    check(all.devices.find(row => row.device === 'MOBILE'), { ...verified, browser: 'chrome', os: 'android', failed: 1 }, 'Mobile');
    check(all.devices.find(row => row.device === 'DESKTOP'), { browser: 'safari', os: 'macos', opened: 2, previewerror: 1 }, 'Desktop');
    check(all.devices.find(row => row.device === 'TABLET'), { browser: 'safari', os: 'ios', opened: 1, abandoned: 1 }, 'Tablet');
    assert.deepEqual(all.errors.map(row => [row.kind, row.reason, row.total]).sort(), [
        ['generate_error', 'encode', 1], ['preview_error', 'load', 2], ['preview_error', 'session', 1], ['share_error', 'share', 1]
    ]);
    check((await report({ de: '2026-02-28', ate: '2026-02-28' })).summary, verified, 'Cross-midnight actions attributed to opening day');
    check((await report({ de: '2026-03-01', ate: '2026-03-01' })).summary, unverified, 'No spillover');
    check((await report({ selo: 'com' })).summary, verified, 'Badge filter');
    check((await report({ selo: 'sem' })).summary, unverified, 'Without badge filter');
    check((await report({ ano: 2025 })).summary, { opened: 1, abandoned: 1, ready: 0 }, 'Video season');
    check((await report({ internos: 1 })).summary, { opened: 6, athletes: 4, converted: 2 }, 'Include staff');
    check((await report({ ambiente: 'dev' })).summary, { opened: 1, converted: 0 }, 'DEV');
    check((await report({ ambiente: 'dev', internos: 1 })).summary, { opened: 2, converted: 1 }, 'DEV including staff');
    check((await report({ ambiente: 'beta' })).summary, zero, 'Empty environment');

    await db.exec('TRUNCATE audience.events');
    await flow(20, day, [open, preview, start, 'generate_complete:2', 'download_click:2']);
    await flow(21, day, [open, preview, complete, start, download]);
    await flow(22, day, [open, preview, start, download, complete]);
    await flow(23, day, [open, preview, cached, 'share_click:2']);
    check((await report()).summary, {
        opened: 4, started: 3, completed: 1, success: 1, cached: 1, ready: 2, abandoned: 2,
        downloaded: 0, shared: 0, converted: 0
    }, 'Only results and clicks in sequence for the same attempt');

    await db.exec('TRUNCATE audience.events');
    const now = Date.now();
    const minute = 60000;
    await flow(31, now - minute, [open, close]);
    await flow(32, now - 31 * minute, [open]);
    await flow(33, now - 29 * minute, [open]);
    await flow(34, now - 32 * minute, [open, [31 * 60, preview]]);
    await flow(35, now - minute, [open, preview, start]);
    const date = epoch => new Date(epoch - 3 * 3600000).toISOString().slice(0, 10);
    check((await report({ de: date(now - 86400000), ate: date(now) })).summary,
        { opened: 5, ready: 0, abandoned: 2, pending: 3, attempts: 1, failed: 0 }, 'Inactivity measured from last action');
    console.log('Retrospective PostgreSQL contract passed for cohorts, retries, cache, conversions, breakdowns, filters and inactivity.');
} finally {
    await db.close();
}

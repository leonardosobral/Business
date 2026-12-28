// Both SQL paths run in a disposable PostgreSQL database. No OAuth requests.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {join} = require('node:path');
const {PGlite} = require('@electric-sql/pglite');

const read = name => readFileSync(join(__dirname, '../../..', name), 'utf8');
const backend = read('administracao/usuarios/includes/backend.cfm');
const helper = read('administracao/usuarios/includes/strava_inativos.cfm');
const status = read('includes/backend/business_strava_status_sql.cfm')
    .match(/<cfsavecontent[^>]*>([^]*?)<\/cfsavecontent>/i)[1].replace(/<\/?cfif[^>]*>/gi, '');
const sql = helper.match(/return queryExecute\("([^]+?)",\s*params,/)[1]
    .replace('" & VARIABLES.businessStravaStatusSql & "', status);
const priority = {desafios:'sem',go:'sem',atividade:'sem6',cadastro:'antigo',vinculo:'regular'};
const any = {desafios:'todos',go:'todos',atividade:'todos',cadastro:'todos',vinculo:'todos',busca:'',pageNumber:1};
function query(db, options, id) {
    const values = {...any,...options,targetId:id};
    const args = [];
    const statement = sql.replace('" & target & "', id ? helper.match(/target = "([^"]+:targetId)"/)[1] : '')
        .replace('" & requireEligible & "', id ? helper.match(/requireEligible = "( AND eligible)"/)[1] : '')
        .replace(/:(desafios|go|atividade|cadastro|vinculo|busca|pageNumber|targetId)\b/g, (_,key) =>
            '$' + args.push(values[key]) + (['pageNumber','targetId'].includes(key) ? '::integer' : '::varchar'));
    return db.query(statement,args).then(result=>result.rows);
}

test('Lote restrito à aba interna, com confirmação, revalidação sob trava e auditoria', () => {
    assert.match(backend, /userManagerStravaBatchAllowed = [^\n]*businessInternalPrivilegesAllowed AND VARIABLES.userManagerHasStravaBatch/);
    assert.match(backend, /NOT VARIABLES.userManagerInactiveTab OR NOT VARIABLES.userManagerStravaBatchAllowed/);
    assert.match(backend, /CGI.request_method NEQ "POST"[^]*?compare\(userManagerFormValue\("user_manager_csrf"\),VARIABLES.userManagerCsrf\)[^]*?userManagerFormValue\("batch_id"\)[^]*?userManagerStravaReadView\([^]*?userManagerStravaPreview\([^]*?cfabort[^]*?isValid\("integer",userManagerFormValue\("user_id"\)\)[^]*?userManagerFormValue\("strava_ticket"\),userManagerStravaTicket\([^]*?cfabort/);
    assert.match(helper, /requestedPage=allPages \? 0 : arguments.view.pageNumber/);
    assert.match(helper, /if \(!userManagerBoolean\(row.eligible\)\) continue/);
    let action = backend.match(/<cfcase value="desvincular_strava,desvincular_strava_lote">([^]*?)<\/cfcase>/)[1];
    for (const token of ['"strava_confirmed"', '<cfabort', '<cflock', '<cftransaction>', 'lockTarget=true',
        'userManagerStravaInactive(VARIABLES.userManagerActionUserId,VARIABLES.siView.filters)', 'qEligibleStrava.recordCount NEQ 1',
        'compare(qEligibleStrava.strava_revision', 'UserStrava.Skip', 'userManagerStravaRevoke(',
        'UPDATE tb_usuarios', 'unlinkAudit.lote_id', 'userManagerAudit(', '</cftransaction>', 'unlinkStatus = "ok"',
        'unlinkStatus = "skipped"', 'unlinkStatus = "uncertain"', 'serializeJSON(VARIABLES.unlinkReply)']) {
        const offset = action.indexOf(token);
        assert.ok(offset >= 0, token);
        action = action.slice(offset + token.length);
    }
});

test('Lista e revalidação usam os mesmos critérios para cada conta', async t => {
    const db = new PGlite();
    t.after(() => db.close());
    await db.exec("SET TIME ZONE 'America/Sao_Paulo';" +
        "CREATE TABLE tb_usuarios(id int primary key, name text, email text, strava_id int, data_criacao timestamp DEFAULT current_date - interval '7 months', " +
        "strava_scope text DEFAULT 'activity:read_all', strava_access_token text DEFAULT 'access', strava_refresh_token text DEFAULT 'refresh',strava_expires_at bigint);" +
        "CREATE TABLE tb_usuarios_gestao(id_usuario int primary key, ativo boolean, excluido boolean);" +
        "CREATE TABLE tb_strava_batch_attempts(id_usuario int primary key,last_error text);" +
        "CREATE TABLE desafios(id_usuario int,status text);" +
        "CREATE SCHEMA gorunners; CREATE TABLE gorunners.users(rr_user_id int,strava_id bigint,deleted_at timestamp);" +
        "CREATE TABLE tb_strava_activities(athlete_id bigint, activity_date date, start_date timestamp, activity_source text DEFAULT 'strava');" +
        "INSERT INTO tb_usuarios(id,strava_id) VALUES(1,101),(2,102)");
    const fetch = id => query(db,priority,id);
    const original = (await fetch(1))[0];
    assert.equal(original.id, 1);
    assert.match(original.strava_revision, /^1:101:\d+$/);
    assert.ok(original.eligible);
    assert.doesNotMatch(Object.keys(original).join(','), /token|secret|scope/i);
    const identity = ({id,strava_revision,eligible}) => ({id,strava_revision,eligible});
    const scenarios = [
        ['conta com seis meses exatos', "UPDATE tb_usuarios SET data_criacao=current_date-interval '6 months' WHERE id=1"],
        ['desativada', 'INSERT INTO tb_usuarios_gestao VALUES(1,false,false)'],
        ['excluída', 'INSERT INTO tb_usuarios_gestao VALUES(1,true,true)',false,'deleted'],
        ['vínculo repetido, mesmo com outra conta desativada', 'INSERT INTO tb_usuarios(id,strava_id) VALUES(3,101); INSERT INTO tb_usuarios_gestao VALUES(3,false,false)',false,'shared'],
        ['sem token utilizável', "UPDATE tb_usuarios SET strava_refresh_token='' WHERE id=1",false,'credentials'],
        ['somente token de acesso válido', "UPDATE tb_usuarios SET strava_refresh_token='',strava_expires_at=extract(epoch from now())::bigint+600 WHERE id=1"],
        ['sem permissão', "UPDATE tb_usuarios SET strava_scope='read' WHERE id=1"],
        ['reconexão pendente', "INSERT INTO tb_strava_batch_attempts VALUES(1,'strava_reconnect_required: invalid_refresh_token')"],
        ['inscrição pendente', "INSERT INTO desafios VALUES(1,'I')"],
        ['inscrição confirmada', "INSERT INTO desafios VALUES(1,'C')"],
        ['Go Runners por RR', 'INSERT INTO gorunners.users VALUES(1,NULL,NULL)'],
        ['Go Runners por Strava', 'INSERT INTO gorunners.users VALUES(NULL,101,NULL)'],
        ['Go Runners excluído', 'INSERT INTO gorunners.users VALUES(1,101,now())', true],
        ['atividade no primeiro dia', "INSERT INTO tb_strava_activities VALUES(101,current_date-interval '6 months',NULL)"],
        ['atividade hoje', 'INSERT INTO tb_strava_activities VALUES(101,current_date,NULL)'],
        ['registro sem activity_date', 'INSERT INTO tb_strava_activities VALUES(101,NULL,now())'],
        ['aviso no limite', "INSERT INTO tb_strava_activities VALUES(101,NULL,current_date-interval '6 months')"],
        ['antes do limite', "INSERT INTO tb_strava_activities VALUES(101,NULL,current_date-interval '6 months 1 second')", true],
        ['outra fonte', "INSERT INTO tb_strava_activities VALUES(101,current_date,NULL,'manual')", true],
        ['reconexão muda a revisão', "UPDATE tb_usuarios SET strava_refresh_token='novo' WHERE id=1", true]
    ];
    for (const [label,change,eligible=false,reason=''] of scenarios) await t.test(label, async () => {
        await db.exec('BEGIN');
        try {
            await db.exec(change);
            const users = await fetch();
            assert.deepEqual(users.map(row => row.id), eligible ? [1,2] : [2]);
            assert.deepEqual((await fetch(1)).map(identity), users.filter(row => row.id === 1).map(identity));
            assert.deepEqual((await fetch(2)).map(identity), users.filter(row => row.id === 2).map(identity));
            const general = (await query(db,{})).find(row=>row.id===1);
            assert.equal(general.block_reason, reason);
            assert.equal(general.eligible, !reason);
            assert.equal((await query(db,{},1)).length, reason ? 0 : 1, 'a revalidação respeita os filtros amplos');
            if (label.startsWith('reconexão muda')) assert.notEqual(users[0].strava_revision, original.strava_revision);
        } finally { await db.exec('ROLLBACK'); }
    });
    await t.test('Combina as duas inscrições, janelas de atividade, cadastro e busca literal',async () => {
        await db.exec("INSERT INTO tb_usuarios(id,strava_id) SELECT i,100+i FROM generate_series(3,9) i;" +
            "INSERT INTO desafios VALUES(2,'I'),(2,'C'),(4,'C');" +
            "INSERT INTO gorunners.users VALUES(3,NULL,NULL),(NULL,104,NULL),(5,105,now());" +
            "INSERT INTO tb_strava_activities VALUES(105,current_date-89,NULL),(106,NULL,current_date-90),(107,current_date-91,NULL);" +
            "UPDATE tb_usuarios SET name='Teste % nome' WHERE id=5;" +
            "UPDATE tb_usuarios SET data_criacao=current_date WHERE id=8;" +
            "UPDATE tb_usuarios SET strava_access_token=NULL WHERE id=9;");
        const ids = async options => (await query(db,options)).map(row=>row.id).sort((a,b)=>a-b);
        const none = {desafios:'sem',go:'sem'};
        assert.deepEqual(await ids(none),[1,5,6,7,8,9]);
        assert.deepEqual(await ids({...none,atividade:'sem90'}),[1,6,7,8,9]);
        assert.deepEqual(await ids({...none,atividade:'sem6'}),[1,8,9]);
        assert.deepEqual(await ids({...none,atividade:'com6'}),[5,6,7]);
        assert.deepEqual(await ids({...none,atividade:'com90'}),[5]);
        assert.deepEqual(await ids({...none,cadastro:'recente'}),[8]);
        assert.deepEqual(await ids({...none,busca:'TESTE %'}),[5]);
        assert.deepEqual(await ids({...none,busca:'%'}),[5]);
        assert.deepEqual(await ids({desafios:'com',go:'sem'}),[2]);
        assert.deepEqual(await ids({desafios:'sem',go:'com'}),[3]);
        assert.deepEqual(await ids({desafios:'com',go:'com'}),[4]);
        assert.deepEqual(await ids(priority),[1]);
        assert.equal((await query(db,{})).filter(row=>row.eligible).length,9);
        for (const options of [none,{...none,atividade:'sem90'},{atividade:'com6',cadastro:'antigo'},
            {desafios:'com',go:'com'},{busca:'teste %'},{cadastro:'recente'},{vinculo:'regular'}]) {
            const shown = await ids(options);
            for (let id=1;id<=9;id++) assert.equal((await query(db,options,id)).length,shown.includes(id)?1:0);
        }
    });
    await t.test('Inscrição nova entre revisão e execução elimina a conta apenas quando o filtro exige ausência',async () => {
        const options = {desafios:'sem',go:'sem',atividade:'com90'};
        assert.equal((await query(db,options,5)).length,1);
        await db.exec("INSERT INTO desafios VALUES(5,'I')");
        assert.equal((await query(db,options,5)).length,0);
        assert.equal((await query(db,{...options,desafios:'todos'},5)).length,1);
    });
    await t.test('Paginação estável e ajuste da última página após reduzir os resultados', async () => {
        await db.exec('INSERT INTO tb_usuarios(id,strava_id) SELECT i,100+i FROM generate_series(10,305) i');
        const first = await query(db,{});
        const last = await query(db,{pageNumber:99});
        assert.equal(first.length,300);
        assert.equal(last.length,5);
        assert.equal(Number(last[0].page_no),2);
        assert.equal(Number(last[0].total_rows),305);
        assert.equal(Number(last[0].eligible_total),305);
        assert.equal(new Set([...first,...last].map(row=>row.id)).size,305);
        const preview = await query(db,{pageNumber:0});
        assert.deepEqual(preview.map(row=>row.id),[...first,...last].map(row=>row.id));
    });
});

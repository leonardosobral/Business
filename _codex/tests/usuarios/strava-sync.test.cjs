// NODE_PATH must contain @electric-sql/pglite. All data stays in memory.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { PGlite } = require('@electric-sql/pglite');

function challengeQuery() {
    const file = path.join(__dirname, '../../../administracao/usuarios/includes/strava_sync.cfm');
    const source = fs.readFileSync(file, 'utf8')
        .replace(/"\s*&\s*VARIABLES\.businessStravaStatusSql\s*&\s*"/gi, 'usr.status_teste');
    const match = source.match(/function\s+userManagerStravaChallenges\b[^]*?queryExecute\(\s*"(WITH\b[^"]+)"\s*,/i);
    assert.ok(match, 'Consulta do Business não encontrada');
    assert.match(match[1], /usr\.status_teste/);
    assert.match(match[1], /:userId\b/i);
    return match[1].replace(/:userId\b/gi, '$1');
}

test('Edição da conta — desafios com sincronização do Strava', async t => {
    const sql = challengeQuery();
    const db = new PGlite();
    t.after(() => db.close());

    await db.exec(`
        SET TIME ZONE 'America/Sao_Paulo';
        CREATE TABLE tb_usuarios (
            id int PRIMARY KEY, status_teste text DEFAULT 'ativo',
            strava_expires_at int DEFAULT extract(epoch FROM now())::int + 600);
        CREATE TABLE tb_usuarios_gestao (
            id_usuario int PRIMARY KEY, ativo boolean DEFAULT true, excluido boolean DEFAULT false);
        CREATE TABLE desafios (
            id_usuario int, desafio text, status text DEFAULT 'C', data_inscricao timestamp DEFAULT now(),
            body jsonb, num_pedido text);
        CREATE TABLE desafios_eventos (
            id_desafio serial PRIMARY KEY, tag text, titulo text, ativo boolean DEFAULT true,
            flg_strava boolean DEFAULT true, data_inicio date, data_fim date);
        INSERT INTO tb_usuarios (id) VALUES (1), (2);
        INSERT INTO desafios_eventos (tag, titulo) VALUES
            ('todosantodia', 'Todo Santo Dia'), ('foco', 'Foco'), ('outro', 'Outro desafio');
        INSERT INTO desafios (id_usuario, desafio) VALUES (1, 'todosantodia');
    `);

    const challenges = async (user = 1) => (await db.query(sql, [user])).rows;
    const tags = async () => (await challenges()).map(row => row.tag);
    async function scenario(name, check) {
        await t.test(name, async () => {
            await db.exec('BEGIN');
            try { await check(); } finally { await db.exec('ROLLBACK'); }
        });
    }

    await scenario('exige inscrição confirmada da própria conta sem exigir atividades anteriores', async () => {
        assert.deepEqual(await challenges(), [{tag: 'todosantodia', titulo: 'Todo Santo Dia'}]);
        assert.deepEqual(await challenges(2), []);
        await db.exec("UPDATE desafios SET status='I'");
        assert.deepEqual(await tags(), []);
        await db.exec("UPDATE desafios SET status='P'");
        assert.deepEqual(await tags(), []);
    });

    await scenario('bloqueia contas inativas ou excluídas', async () => {
        await db.exec('INSERT INTO tb_usuarios_gestao VALUES (1, false, false)');
        assert.deepEqual(await tags(), []);
        await db.exec('UPDATE tb_usuarios_gestao SET ativo=true, excluido=true');
        assert.deepEqual(await tags(), []);
        await db.exec('UPDATE tb_usuarios_gestao SET excluido=false');
        assert.deepEqual(await tags(), ['todosantodia']);
    });

    await scenario('requer integração ativa com permissão para atividades', async () => {
        for (const status of ['sem_vinculo', 'sem_permissao', 'reconectar']) {
            await db.query('UPDATE tb_usuarios SET status_teste=$1 WHERE id=1', [status]);
            assert.deepEqual(await tags(), [], status);
        }
    });

    await scenario('permite renovar o acesso expirado mas protege um cadastro incompleto', async () => {
        await db.exec('UPDATE tb_usuarios SET strava_expires_at=extract(epoch FROM now())::int-60');
        assert.deepEqual(await tags(), ['todosantodia']);
        await db.exec('UPDATE tb_usuarios SET strava_expires_at=NULL');
        assert.deepEqual(await tags(), []);
    });

    await scenario('respeita a data de inscrição do atleta mesmo com o desafio aberto', async () => {
        await db.exec('UPDATE desafios SET data_inscricao=current_date+1');
        assert.deepEqual(await tags(), []);
        await db.exec('UPDATE desafios SET data_inscricao=current_date');
        assert.deepEqual(await tags(), ['todosantodia']);
    });

    await scenario('usa a flag Strava e o período inclusivo do desafio', async () => {
        await db.exec("UPDATE desafios SET desafio='outro'");
        assert.deepEqual(await tags(), ['outro']);
        for (const change of ['flg_strava=false', 'ativo=false', 'data_inicio=current_date+1', 'data_fim=current_date-1']) {
            await db.exec("SAVEPOINT original; UPDATE desafios_eventos SET " + change + " WHERE tag='outro'");
            assert.deepEqual(await tags(), [], change);
            await db.exec('ROLLBACK TO original; RELEASE original');
        }
        await db.exec('UPDATE desafios_eventos SET data_inicio=current_date, data_fim=current_date');
        assert.deepEqual(await tags(), ['outro']);
    });

    await scenario('não duplica produtos ou edições do mesmo desafio', async () => {
        await db.exec(`
            INSERT INTO desafios (id_usuario, desafio) VALUES (1, 'todosantodia');
            INSERT INTO desafios_eventos (tag, titulo) VALUES ('todosantodia', 'Nova edição');
        `);
        assert.deepEqual(await challenges(), [{tag: 'todosantodia', titulo: 'Nova edição'}]);
        await db.exec("UPDATE desafios_eventos SET ativo=false WHERE titulo='Nova edição'");
        assert.deepEqual(await tags(), [], 'uma edição anterior não pode reativar a atual');
    });

    await scenario('prioriza a retomada confirmada do Foco para também enfileirar pontos', async () => {
        await db.exec(`
            INSERT INTO desafios (id_usuario, desafio, status) VALUES (1, 'foco', 'I'), (1, 'desafiofoco', 'C');
            INSERT INTO desafios_eventos (tag, titulo) VALUES ('desafiofoco', 'Fase inicial');
        `);
        assert.deepEqual(await tags(), ['todosantodia']);
        await db.exec("UPDATE desafios SET status='C' WHERE desafio='foco'");
        assert.deepEqual(await tags(), ['foco', 'todosantodia']);
    });

    await scenario('exclui circuitos pontuados por resultados mesmo com a flag padrão', async () => {
        await db.exec(`
            INSERT INTO desafios_eventos (tag, titulo) VALUES ('catarinensecorridaderua', 'Rua'),
                ('catarinensetrailrun', 'Trail'), ('circuitobrasilgigante', 'Brasil Gigante');
            INSERT INTO desafios (id_usuario, desafio)
                SELECT 1, tag FROM desafios_eventos WHERE id_desafio > 3;
        `);
        assert.deepEqual(await tags(), ['todosantodia']);
    });

    async function receipt(state, first, last, priorStatus) {
        await db.query(`
            UPDATE desafios SET num_pedido='or_2027', body=jsonb_build_object('tsd_checkout_2027',
                jsonb_strip_nulls(jsonb_build_object('product','todosantodia2027','edition','2027',
                    'state',$1::text, 'providerOrder','or_2027', 'priorStatus',$4::text,
                    'validFrom',to_char(current_date+$2::int,'YYYY-MM-DD'),
                    'validUntil',to_char(current_date+$3::int,'YYYY-MM-DD'))))
            WHERE id_usuario=1 AND desafio='todosantodia'
        `, [state, first, last, priorStatus]);
    }

    for (const state of ['paid', 'courtesy']) {
        await scenario(`Todo Santo Dia 2027 (${state}) exige vigência e preserva a edição anterior`, async () => {
            await receipt(state, 0, 365, 'I');
            assert.deepEqual(await tags(), ['todosantodia'], 'primeiro dia');
            await receipt(state, 1, 366, 'I');
            assert.deepEqual(await tags(), [], 'inscrição nova no futuro');
            await receipt(state, 1, 366, 'C');
            assert.deepEqual(await tags(), ['todosantodia'], 'renovação de participante');
            await receipt(state, -365, 0, 'I');
            assert.deepEqual(await tags(), [], 'fim exclusivo da vigência');
            await receipt(state, null, null, 'I');
            assert.deepEqual(await tags(), [], 'recibo sem vigência');
        });
    }

    await scenario('pagamento sem priorStatus distingue inscrição nova da renovação antiga', async () => {
        await receipt('paid', 1, 366, null);
        assert.deepEqual(await tags(), []);
        await db.exec("UPDATE desafios SET num_pedido='or_anterior' WHERE id_usuario=1");
        assert.deepEqual(await tags(), ['todosantodia']);
    });
});

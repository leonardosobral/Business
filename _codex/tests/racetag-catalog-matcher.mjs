// Pass a temporary npm prefix containing @electric-sql/pglite and
// @electric-sql/pglite-socket. Uses the real PostgreSQL extensions.
import { execFile } from "node:child_process";
import { copyFile, mkdir, mkdtemp, rm } from "node:fs/promises";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const dependencyPrefix = process.argv[2];
if (!dependencyPrefix) throw new Error("Pass the isolated npm prefix");
const require = createRequire(join(resolve(dependencyPrefix), "package.json"));
const { PGlite } = require("@electric-sql/pglite");
const { pg_trgm } = require("@electric-sql/pglite/contrib/pg_trgm");
const { unaccent } = require("@electric-sql/pglite/contrib/unaccent");
const { PGLiteSocketServer } = require("@electric-sql/pglite-socket");
const root = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
const scratch = await mkdtemp(join(tmpdir(), "rr-racetag-catalog-matcher-"));
const testRoot = join(scratch, "web");
const abort = new AbortController();
const signals = ["SIGINT", "SIGTERM", "SIGHUP"];
const interrupt = () => abort.abort();
for (const signal of signals) process.once(signal, interrupt);

let database;
let socketServer;
try {
    await mkdir(join(testRoot, "services"), {recursive: true});
    await copyFile(join(root, "services/RaceTagCatalogMatcher.cfc"), join(testRoot, "services/RaceTagCatalogMatcher.cfc"));
    await copyFile(join(root, "_codex/tests/racetag-catalog-matcher.cfm"), join(testRoot, "fixture.cfm"));
    database = await PGlite.create({extensions: { pg_trgm, unaccent }});
    await database.exec(`
        CREATE EXTENSION pg_trgm WITH SCHEMA public;
        CREATE EXTENSION unaccent WITH SCHEMA public;
        CREATE TABLE public.tb_evento_corridas (id_evento integer PRIMARY KEY,
            nome_evento text, cidade text, estado text, data_inicial date, data_final date, ativo boolean);
        INSERT INTO public.tb_evento_corridas VALUES
            (42337, '5ª Corrida Rústica No Limite', 'Curvelo', 'MG', '2026-11-29', '2026-11-29', true),
            (52167, '10 anos Centro de Treinamento Sena Fight Team', 'Mateus Leme', 'MG', '2026-11-29', '2026-11-29', true);
    `);
    socketServer = new PGLiteSocketServer({db: database, host: "127.0.0.1", port: 0, maxConnections: 4});
    await socketServer.start();
    const port = socketServer.getServerConn().split(":").at(-1);
    const javaPackages = ["sun.nio.ch", "java.util", "java.io", "java.nio", "java.lang", "java.net", "java.lang.reflect"];
    const jar = process.env.COMMANDBOX_JAR || "/Users/Shared/Projects/ColdFusion Certification/box";
    const args = [
        ...javaPackages.map(name => "--add-opens=java.base/" + name + "=ALL-UNNAMED"),
        "-Dfile.encoding=UTF-8", "-Djava.awt.headless=true", "-Xmx512m", "-cp", jar,
        "cliloader.LoaderCLIMain", "-CommandBox_home=" + join(scratch, "commandbox"), "execute", "fixture.cfm"
    ];
    const fixture = promisify(execFile)(process.env.RACETAG_FIXTURE_JAVA || "java", args, {
        cwd: testRoot, encoding: "utf8", timeout: 65000, signal: abort.signal, maxBuffer: 2_000_000,
        env: {PATH: process.env.PATH, TMPDIR: scratch, RACETAG_FIXTURE_PORT: port, RUNNERHUB_OFFLINE_CFML_TESTS: "1"}
    });
    console.log("Local matcher fixture", {port, javaPid: fixture.child.pid, scratch});
    const result = await fixture;
    if (!result.stdout.includes("RACETAG_CATALOG_MATCHER_OK")) throw new Error(result.stdout + result.stderr);
    console.log("RACETAG_CATALOG_MATCHER_OK");
} catch (failure) {
    console.error(failure.stdout || failure.message, failure.stderr || "");
    process.exitCode = 1;
} finally {
    try {
        await socketServer?.stop();
    } finally {
        try {
            await database?.close();
        } finally {
            await rm(scratch, {recursive: true, force: true});
            for (const signal of signals) process.removeListener(signal, interrupt);
        }
    }
}

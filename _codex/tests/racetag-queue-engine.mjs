// Use a temporary npm prefix containing @electric-sql/pglite and
// @electric-sql/pglite-socket. Pass that prefix as the first argument.
// Run with Java 17 and an existing CommandBox JAR (COMMANDBOX_JAR).
import { execFile } from "node:child_process";
import { copyFile, mkdir, mkdtemp, readFile, rm } from "node:fs/promises";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const dependencyPrefix = process.argv[2];
if (!dependencyPrefix) throw new Error("Pass the temporary npm prefix for the database test");
const require = createRequire(join(resolve(dependencyPrefix), "package.json"));
const { PGlite } = require("@electric-sql/pglite");
const { pg_trgm } = require("@electric-sql/pglite/contrib/pg_trgm");
const { unaccent } = require("@electric-sql/pglite/contrib/unaccent");
const { PGLiteSocketServer } = require("@electric-sql/pglite-socket");
const root = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
const scratch = await mkdtemp(join(tmpdir(), "rr-racetag-engine-"));
const testRoot = join(scratch, "web");
const abort = new AbortController();
const signals = ["SIGINT", "SIGTERM", "SIGHUP"];
const interrupt = () => abort.abort();
for (const signal of signals) process.once(signal, interrupt);

let database;
let socketServer;
try {
    const runtimeFiles = [
        "services/RaceTagQueueProcessor.cfc",
        "services/RaceTagRecoveryService.cfc",
        "services/RaceTagRecoverySource.cfc",
        "services/RaceTagRecoveryBatch.cfc",
        "services/RaceTagRecoveryBulk.cfc",
        "services/RaceTagRecoveryAudit.cfc",
        "services/RaceTagCatalogMatcher.cfc",
        "services/RaceTagReviewSuggestionService.cfc",
        "services/ResultImportQueueService.cfc",
        "services/EventLocationPolicy.cfc",
        "services/geocoding/Policy.cfc",
        "services/geocoding/RegionNames.cfc",
        "services/queries/racetag_automatic_origins.json",
        "services/queries/result_import_context.sql",
        "services/queries/result_import_archive.sql",
        "racetag/parse.cfm",
        "_legado/racetag/parse.cfm"
    ];
    for (const source of runtimeFiles) {
        const destination = join(testRoot, source);
        await mkdir(dirname(destination), {recursive: true});
        await copyFile(join(root, source), destination);
    }
    // Only replace the transport inside the disposable, offline CFML root.
    await copyFile(join(root, "_codex/tests/racetag-provider-fixture.cfc"), join(testRoot, "services/RaceTagApprovedHostHttp.cfc"));
    await copyFile(join(root, "_codex/tests/racetag-queue-engine.cfm"), join(testRoot, "fixture.cfm"));
    for (const test of ["racetag-recovery-batch.cfm", "racetag-recovery-source.cfm", "racetag-recovery-large.cfm"]) {
        await copyFile(join(root, "_codex/tests", test), join(testRoot, test));
    }
    database = await PGlite.create({extensions: { pg_trgm, unaccent }});
    await database.exec("CREATE EXTENSION pg_trgm WITH SCHEMA public; CREATE EXTENSION unaccent WITH SCHEMA public");
    await database.exec(await readFile(join(root, "_codex/tests/racetag-queue-engine.sql"), "utf8"));
    await database.exec(await readFile(join(root, "_codex/sql/2026-11-28_result_import_manual_links.sql"), "utf8"));
    await database.exec("ALTER TABLE public.tb_resultados_importacoes_vinculos ADD CONSTRAINT fixture_express_link_failure CHECK (vinculado_por<>999002)");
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
        cwd: testRoot,
        encoding: "utf8",
        timeout: 65000,
        signal: abort.signal,
        maxBuffer: 2_000_000,
        env: {PATH: process.env.PATH, TMPDIR: scratch, RACETAG_FIXTURE_PORT: port, RUNNERHUB_OFFLINE_CFML_TESTS: "1"}
    });
    console.log("Local fixture", {port, javaPid: fixture.child.pid, scratch});
    const result = await fixture;
    if (!result.stdout.includes("RACETAG_QUEUE_ENGINE_OK")) throw new Error(result.stdout + result.stderr);
    console.log("RACETAG_QUEUE_ENGINE_OK");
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

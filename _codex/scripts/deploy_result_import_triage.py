"""Restricted Business release. No database access, job invocation or service restart.

preflight          read-only: pinned Git vs production, protection and HTTP checks
prepare            private backups, candidate manifest and isolated native CF compile
publish DIRECTORY  install the prepared, unchanged candidates or roll back on failure
verify DIRECTORY   recheck the journal, backups, permissions, files and HTTP responses
rollback DIRECTORY restore only this release; preserve concurrent edits
"""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import shlex
import subprocess

ROOT = Path(__file__).resolve().parents[2]
COMMIT = "08170e0774d932c89265b15899fcead21a8dc5ac"
PUBLISHER = "_codex/staging/live-measurement/release-tools/publish.py"
SSH = ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10", "-o", "StrictHostKeyChecking=yes",
       "-i", "/Users/leonardosobral/.ssh/webs", "root@ssh.runnerhub.run"]
SEED = "services/queries/racetag_triage.cfm"
GUARD = "services/queries/.htaccess"
NEW = (SEED, "administracao/importacoes-resultados/includes/express-batch.cfm",
       "assets/css/result-import-express-batch.css", "assets/js/result-import-express-batch.js")
FILES = NEW + (
    "services/RaceTagCatalogMatcher.cfc",
    "services/RaceTagReviewSuggestionService.cfc",
    "services/ResultImportQueueService.cfc",
    "services/queries/result_import_context.sql",
    "assets/js/result-import-link.js",
    "assets/js/result-import-review.js",
    "administracao/importacoes-resultados/includes/backend.cfm",
    "administracao/importacoes-resultados/home.cfm",
)


def original(path):
    return subprocess.check_output(["git", "show", COMMIT + ":" + path], cwd=ROOT)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def publisher():
    # Take only the reversible publisher library from the pinned revision. No other
    # project, mutable working-tree deploy helper or arbitrary target is accepted.
    source = original(PUBLISHER).decode()
    library = source[:source.index("ROOTS = {")] + source[source.index("SHA = re.compile"):source.index("def main():")]
    library = library.replace("exactly 11 rows", "exactly 12 rows").replace("existing=9, absent=2", "existing=8, absent=4")
    assignment = '                row["publishedMetadata"] = meta'
    if library.count(assignment) != 1:
        raise SystemExit("Unknown publisher metadata format")
    library = library.replace(assignment, '''                if row["path"] == SEED:
                    meta.update(gid=CF_GID, mode=0o640)
''' + assignment)
    settings = f"""
ROOTS = {{"Business": Path("/var/www/business.roadrunners.run")}}
ORDER = {tuple(('Business', path) for path in FILES)!r}
NEW_FILES = frozenset(ORDER[:4])
GUARD_FILES = {{"Business": ("{GUARD}", "Application.cfc", "includes/backend/require_admin.cfm",
    "administracao/importacoes-resultados/index.cfm", "api/eventos/jobs/racetag-pendentes.cfm",
    "services/RaceTagQueueProcessor.cfc", "assets/js/result-import-queue.js")}}
GUARD_TREES = {{}}
SEED = {SEED!r}
GUARD = {GUARD!r}
"""
    script = library.replace("SHA = re.compile", settings + "SHA = re.compile") + REMOTE
    compile(script, "<triage>", "exec")
    return script


REMOTE = r'''
import pwd
import secrets
import subprocess

ROOT = ROOTS["Business"]
CF_GID = pwd.getpwnam("coldfusion").pw_gid
COMPILER = "/opt/coldfusion2025/cfusion/bin/cfcompile.sh"
DOMAIN = "business.roadrunners.run"
PREFIX = "/var/backups/business-result-import-triage."
FILES = [path for _, path in ORDER]
CFML = [path for path in FILES if path.endswith((".cfm", ".cfc"))]
http = {}


def probe(path, expected, sha=None):
    # No credentials or redirects. Never print response bodies, including errors.
    url = "https://" + DOMAIN + "/" + path
    if sha:
        url += "?v=" + sha[:16]
    response = subprocess.run(["curl", "-q", "--silent", "--noproxy", "*", "--max-time", "12",
        "--resolve", DOMAIN + ":443:127.0.0.1", "--write-out", "%{http_code}", url],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    body, code = response.stdout[:-3], response.stdout[-3:]
    require(response.returncode == 0 and code == str(expected).encode(), "HTTP check failed: " + path)
    if sha:
        require(hashlib.sha256(body).hexdigest() == sha, "HTTP asset differs: " + path)
    http[path] = expected


def check_routes():
    probe(SEED, 403)
    probe("services/queries/result_import_context.sql", 403)
    probe("administracao/importacoes-resultados/", 302)


class TriageRelease(Release):
    def verify_published(self):
        # The base publisher calls this inside its locked automatic rollback block.
        super().verify_published()
        check_routes()
        for row in self.state["files"]:
            if row["path"].startswith("assets/"):
                probe(row["path"], 200, row["after"])


def compile_private(release):
    with tempfile.TemporaryDirectory(prefix="business-triage-", dir="/var/tmp") as stage:
        source, output = Path(stage)/"source", Path(stage)/"compiled"
        output.mkdir()
        for path in CFML:
            dest = source/path
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(release/"candidate"/"Business"/path, dest)
        for path in [Path(stage), *Path(stage).rglob("*")]:
            os.chown(path, 0, CF_GID)
            path.chmod(0o770 if path == output else 0o750 if path.is_dir() else 0o640)
        # timeout supervises this one invocation; no system-wide process cleanup.
        run = subprocess.run(["timeout", "-k", "10s", "120s", COMPILER, "-deploy", "-cfruntimeuser", "coldfusion",
            "-webroot", str(source), "-dir", str(source), "-deploydir", str(output)],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        log = run.stdout.decode(errors="replace")
        (release/"compile.log").write_bytes(run.stdout)
        require(not run.returncode and all(re.search(label + r"\s+" + str(len(CFML)) + r"\b", log)
                for label in ("successful", "total")), "CFML compilation not confirmed; inspect private compile.log")
    require(not Path(stage).exists(), "Compile staging cleanup failed")
    (release/"compiled.json").write_text(json.dumps({"manifest": sha256(release/"runtime.tsv"),
        "log": sha256(release/"compile.log"), "files": CFML}))


def execute(request):
    mode = request["mode"]
    require(mode in ("preflight", "prepare", "publish", "verify", "rollback"), "Invalid mode")
    require(os.geteuid() == 0, "Root-owned release required")
    os.umask(0o077)
    if mode != "rollback":
        require(sha256(ROOT/GUARD) == request["guard"], "Query directory protection differs")
        check_routes()
    if mode in ("preflight", "prepare"):
        require(os.access(COMPILER, os.X_OK), "CF compiler unavailable")
        for path in FILES:
            require(current_hash(ROOT/path) == request["before"][path], "Production differs: " + path)
        if mode == "preflight":
            return {"phase": mode, "existing": 8, "absent": 4, "http": http}
        directory = PREFIX + secrets.token_hex(8)
        release = Path(directory)
        safe_path(release, absent=True)
        release.mkdir(mode=0o700)
        print("Private release: " + directory, file=sys.stderr, flush=True)
        rows = []
        for path in FILES:
            body = base64.b64decode(request["data"][path], validate=True)
            if path == SEED:
                require(body.startswith(b"<cfabort/>") and isinstance(json.loads(body[10:]), list), "Unsafe seed")
            candidate = release/"candidate"/"Business"/path
            candidate.parent.mkdir(parents=True, exist_ok=True)
            candidate.write_bytes(body)
            rows.append("\t".join(("Business", path, request["before"][path], request["after"][path])))
        (release/"runtime.tsv").write_text("\n".join(rows) + "\n")
    else:
        directory = request["directory"]
        require(re.fullmatch(re.escape(PREFIX) + r"[0-9a-f]{16}", directory), "Unexpected release directory")
        release = Path(directory)
        safe_path(release)
        require(release.stat().st_uid == 0, "Unexpected release owner")
    runner = TriageRelease(release)
    plan, manifest = runner.plan()
    for row in plan:
        require(row["before"] == request["before"][row["path"]], "Wrong baseline")
        if mode == "publish":
            require(row["after"] == request["after"][row["path"]], "Working tree changed: " + row["path"])
    if mode == "publish":
        proof = json.loads((release/"compiled.json").read_text())
        require(proof == {"manifest": manifest, "log": sha256(release/"compile.log"), "files": CFML},
                "Native compile proof differs")
    phase = runner.run(mode)
    if mode == "prepare":
        compile_private(release)
        runner.run("verify")
    return {"phase": phase, "directory": directory, "runtime": len(plan), "compiled": len(CFML),
            "manifest": manifest, "http": http, "guards": len(runner.state["guards"])}


def interrupted(number, frame):
    raise ReleaseError("Interrupted by signal " + str(number))


for number in (signal.SIGTERM, signal.SIGHUP):
    signal.signal(number, interrupted)
try:
    print(json.dumps(execute(json.load(sys.stdin))))
except (OSError, ReleaseError) as error:
    sys.exit("Stopped: " + str(error))
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("preflight", "prepare", "publish", "verify", "rollback"))
    parser.add_argument("directory", nargs="?")
    args = parser.parse_args()
    if bool(args.directory) != (args.mode in ("publish", "verify", "rollback")):
        parser.error("Only publish, verify and rollback require a private release directory")
    request = {"mode": args.mode, "directory": args.directory, "guard": digest(original(GUARD)),
               "before": {name: "ABSENT" if name in NEW else digest(original(name)) for name in FILES}}
    if args.mode in ("prepare", "publish"):
        request.update(after={}, data={})
        for name in FILES:
            path = ROOT / name
            if path.resolve() != path or not path.is_file():
                raise SystemExit("Missing or unsafe local path: " + name)
            body = path.read_bytes()
            if not body or digest(body) == request["before"][name]:
                raise SystemExit("Empty or unchanged candidate: " + name)
            if name == SEED and not body.startswith(b"<cfabort/>"):
                raise SystemExit("Seed not protected")
            request["after"][name] = digest(body)
            if args.mode == "prepare":
                request["data"][name] = base64.b64encode(body).decode()
    command = "python3 -I -B -c " + shlex.quote(publisher())
    result = subprocess.run(SSH + [command], input=json.dumps(request).encode())
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())

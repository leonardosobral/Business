"""PG_BIN=/path/to/postgres/bin python3 -B _codex/tests/account-event-mutations/check.py

Uses the same ephemeral, localhost-only PostgreSQL/Lucee harness as
account-user-mutations. The handlers and canonical account-event schema are
unmodified. All session IDs and data are scoped to this fixture.
"""
from pathlib import Path
import hashlib
import re
import secrets
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
HARNESS = HERE.parent / "account-user-mutations"
sys.path.insert(0, str(HARNESS))
from check import CLASSES, PG, REPO, free_port, serve


def prepare(work, port):
    site = work / "site"
    site.mkdir()
    for key in ("token", "secret"):
        (work / key).write_text(secrets.token_hex(32))
    for name in ("event_batch", "account_event_mutations"):
        handler = REPO / "administracao/contas/includes" / (name + ".cfm")
        print("Testing", name, hashlib.sha256(handler.read_bytes()).hexdigest(), flush=True)
        shutil.copy(handler, site)
    ddl = (REPO / "_codex/sql/ddl.sql").read_text()
    types = ("status_conta", "papel_usuario_conta", "status_usuario_conta",
             "status_conta_evento", "tipo_titular_conta")
    tables = ("tb_contas", "tb_conta_usuarios", "tb_conta_eventos")
    schema = [re.search(r"create type public\." + n + r" as enum [^;]+;", ddl)[0] for n in types]
    schema += [re.search(r"create table public\." + n + r"\s*\([^;]+;", ddl)[0] for n in tables]
    for file in [HARNESS / "Application.cfc.txt", *HERE.glob("*.txt")]:
        content = file.read_text().replace("DB_PORT",str(port))
        content = content.replace("CREATE_SCHEMA", "\n".join(schema))
        (site / file.stem).write_text(content)


def main(work):
    port = free_port()
    prepare(work, port)
    subprocess.run(["javac", "-proc:none", "-cp", CLASSES, "-d", work, HARNESS / "Serve.java"], check=True)
    subprocess.run([PG / "initdb", "-D", "data", "--auth=scram-sha-256", "--pwfile=secret",
                    "-U", "runpro_fixture", "--no-locale", "-E", "UTF8"], cwd=work, check=True)
    with serve(work, port, [PG / "postgres", "-D", "data", "-h", "127.0.0.1", "-p", str(port), "-k", ""]):
        http_port = free_port()
        with serve(work, http_port, ["java", "-cp", ".:" + CLASSES, "Serve", str(http_port)]):
            try:
                subprocess.run([sys.executable, "-E", "-u", "-B", HERE / "cases.py", str(http_port)], cwd=work, check=True)
                for log in work.rglob("business_accounts.log"):
                    if '"ERROR"' in log.read_text():
                        raise RuntimeError(log.read_text()[-1800:])
            except subprocess.CalledProcessError:
                for log in work.rglob("business_accounts.log"):
                    print(log.read_text()[-1800:])
                raise


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="runpro-event-") as directory:
        main(Path(directory))

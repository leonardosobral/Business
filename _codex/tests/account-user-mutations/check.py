"""Exercise the unmodified CFML mutation include over HTTP against a private PostgreSQL cluster.

Requires Python 3.9+, JDK 17+, CommandBox with Lucee 5.4/JDBC 42.6/Undertow,
and PostgreSQL 16 binaries. No external services or existing databases are used.

PG_BIN=/path/to/postgres/bin python3 -B _codex/tests/account-user-mutations/check.py
"""
from contextlib import contextmanager
from pathlib import Path
import hashlib
import os
import re
import secrets
import shutil
import socket
import subprocess
import sys
import tempfile
import time

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
PG = Path(os.environ["PG_BIN"]).resolve()
BOX = Path(os.environ.get("BOX_HOME", Path.home() / ".CommandBox"))
CLASSES = str(BOX.resolve() / "lib" / "*")


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def prepare(work, db_port):
    site = work / "site"
    site.mkdir()
    for key in ("token", "secret"):
        (work / key).write_text(secrets.token_hex(32))
    handler = REPO / "administracao/contas/includes/account_user_mutations.cfm"
    print("Testing", handler.name, hashlib.sha256(handler.read_bytes()).hexdigest(), flush=True)
    shutil.copy(handler, site)
    ddl = (REPO / "_codex/sql/ddl.sql").read_text()
    enums = re.findall(r"create type public\.(?:status_conta|papel_usuario_conta|status_usuario_conta) as enum [^;]+;", ddl)
    membership = re.search(r"create table public\.tb_conta_usuarios\s*\([^;]+;", ddl)
    if not membership or len(enums) != 3:
        raise RuntimeError("Missing membership table or enum in canonical DDL")
    for file in HERE.glob("*.txt"):
        content = file.read_text().replace("DB_PORT", str(db_port))
        content = content.replace("CREATE_TYPES", "\n".join(enums))
        content = content.replace("CREATE_MEMBERSHIP", membership.group())
        (site / file.stem).write_text(content)


@contextmanager
def serve(work, port, args):
    with (work / f"{port}.log").open("w") as log:
        proc = subprocess.Popen(args, cwd=work, stdout=log, stderr=subprocess.STDOUT)
        try:
            until = time.monotonic() + 90
            while True:
                if proc.poll() is not None or time.monotonic() > until:
                    raise RuntimeError(Path(log.name).read_text()[-1800:])
                try:
                    with socket.create_connection(("127.0.0.1", port), timeout=0.5):
                        break
                except OSError:
                    time.sleep(0.15)
            yield
        finally:
            proc.terminate()
            try:
                proc.wait(timeout=12)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()


def main(work):
    db_port = free_port()
    prepare(work, db_port)
    subprocess.run(["javac", "-proc:none", "-cp", CLASSES, "-d", work, HERE / "Serve.java"], check=True)
    subprocess.run([PG / "initdb", "-D", "data", "--auth=scram-sha-256", "--pwfile=secret",
                    "-U", "runpro_fixture", "--no-locale", "-E", "UTF8"], cwd=work, check=True)
    with serve(work, db_port, [PG / "postgres", "-D", "data", "-h", "127.0.0.1", "-p", str(db_port), "-k", ""]):
        http_port = free_port()
        with serve(work, http_port, ["java", "-cp", ".:" + CLASSES, "Serve", str(http_port)]):
            subprocess.run([sys.executable, "-E", "-B", HERE / "cases.py", str(http_port)], cwd=work, check=True)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="runpro-users-") as directory:
        main(Path(directory))

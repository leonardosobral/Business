"""PG_BIN=/path/to/postgres/bin python3 -B _codex/tests/account-voucher-mutations/check.py

Uses the same ephemeral, localhost-only PostgreSQL/Lucee harness as
account-user-mutations. The handlers and canonical voucher functions are
unmodified. All session IDs and data are scoped to this fixture.
"""
from pathlib import Path
import os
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
    modules = site / "administracao/contas/includes"
    modules.mkdir(parents=True)
    for name in ("voucher_create_ticket", "account_voucher_mutations", "voucher_create", "voucher_state"):
        handler = REPO / "administracao/contas/includes" / (name + ".cfm")
        print("Testing", name, hashlib.sha256(handler.read_bytes()).hexdigest(), flush=True)
        shutil.copy(handler, modules)
    # Keep original paths, guard, defaults and dispatch branch without running unrelated Ads modules.
    ads = (REPO / "ads/includes/backend.cfm").read_text()
    print("Testing Ads voucher branch", hashlib.sha256(ads.encode()).hexdigest(), flush=True)
    guard = re.search(r"<!--- Ads voucher form guard --->.*?<!--- End Ads voucher form guard --->", ads, re.S)[0]
    defaults = "\n".join(re.findall(r'<cfparam name="FORM\.voucher_.*?/>', ads))
    branch = re.search(r'<cfcase value="create_admin_voucher">.*?</cfcase>', ads, re.S)[0]
    (site / "ads/includes").mkdir(parents=True)
    (site / "ads/includes/backend.cfm").write_text(
        guard + defaults + '<cfswitch expression="#FORM.ads_v1_action#">' + branch + '</cfswitch>')
    ddl = (REPO / "_codex/sql/ddl.sql").read_text()
    types = ("status_conta", "papel_usuario_conta", "status_usuario_conta",
             "status_conta_cadastro_solicitacao", "tipo_titular_conta")
    schema = [re.search(r"create type public\." + n + r" as enum [^;]+;", ddl)[0] for n in types]
    for table in ("public.tb_contas", "public.tb_conta_usuarios", "ads.tb_ad_vouchers", "public.tb_conta_cadastro_solicitacoes"):
        schema.append(re.search(r"create table " + re.escape(table) + r"\s*\([^;]+;", ddl)[0])
    schema.append(re.search(r"create unique index uq_tb_ad_vouchers_codigo_lower[^;]+;", ddl)[0])
    ads_sql = REPO / "_codex/sql"
    global_vouchers = (ads_sql / "2026-08-24_ads_global_vouchers.sql").read_text()
    bridge = Path(os.environ.get("BRIDGE_SQL", REPO.parent / "RoadRunners/_codex/sql/2026-08-23_ads_legacy_voucher_balance_bridge.sql"))
    reserve = (ads_sql / "2026-08-24_ads_pending_onboarding.sql").read_text()
    schema.append(reserve.split("BEGIN;", 1)[1].split("CREATE TABLE IF NOT EXISTS ads.campaign_review_requests")[0])
    schema.append(global_vouchers.split("BEGIN;", 1)[1].split("CREATE OR REPLACE FUNCTION ads.create_voucher")[0])
    functions = re.findall(r"CREATE OR REPLACE FUNCTION ads\.create_voucher\(.*?\$function\$;", global_vouchers, re.S)
    functions += [re.search(r"CREATE OR REPLACE FUNCTION ads\.change_voucher_status\(.*?\$function\$;", bridge.read_text(), re.S)[0]]
    assert len(functions) == 3
    for i, function in enumerate(functions):
        (site / f"function{i}.sql").write_text(function)
    for file in HERE.glob("*.txt"):
        content = file.read_text().replace("DB_PORT", str(port))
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
                for log in work.rglob("business_*.log"):
                    if '"ERROR"' in log.read_text():
                        raise RuntimeError(log.read_text()[-1800:])
            except subprocess.CalledProcessError:
                for log in work.rglob("business_*.log"):
                    print(log.read_text()[-1800:])
                raise


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="runpro-vouchers-") as directory:
        main(Path(directory))

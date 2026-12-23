"""Test the SQL used by the dashboard and user list on a disposable PostgreSQL cluster."""
import os
import re
import signal
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[2]
source = (root / "includes/backend/business_strava_status_sql.cfm").read_text()
case = source.split("businessStravaStatusSql\">", 1)[1].split("</cfsavecontent>")[0]
without_queue = re.sub(r"<cfif .*?</cfif>", "", case, flags=re.S)
with_queue = re.sub(r"</?cfif[^>]*>", "", case)
fixtures = """
CREATE TABLE public.tb_strava_batch_attempts (id_usuario int, last_error text);
INSERT INTO public.tb_strava_batch_attempts VALUES
 (1,'strava_reconnect_required: invalid_refresh_token'),
 (2,'Falha ao consultar atividades Strava (HTTP 401).'),
 (3,'Falha ao consultar atividades Strava (HTTP 403).'),
 (4,'HTTP 429'), (5,'HTTP 502');
CREATE TEMP TABLE users AS SELECT id, id AS strava_id,
 CASE WHEN id=6 THEN 'read,profile:read_all' WHEN id=7 THEN NULL
      WHEN id=8 THEN 'read activity:read_all' ELSE 'activity:read' END AS strava_scope,
 CASE WHEN id=9 THEN ' ' ELSE 'test' END AS strava_access_token, 'test' AS strava_refresh_token
 FROM generate_series(0,9) AS id;
"""
sql = fixtures + f"""
SELECT {with_queue} FROM users usr ORDER BY id;
DROP TABLE public.tb_strava_batch_attempts;
SELECT {without_queue} FROM users usr ORDER BY id;
"""

def interrupted(*_):
    raise KeyboardInterrupt()

for sig in (signal.SIGINT, signal.SIGTERM):
    signal.signal(sig, interrupted)

with tempfile.TemporaryDirectory(prefix="rr-strava-sql-") as work:
    data = Path(work) / "data"
    ctl = ["pg_ctl", "-D", str(data), "-w"]
    def run(command, **kwargs):
        return subprocess.run(command, capture_output=True, text=True, check=True, timeout=35, **kwargs)
    run(["initdb", "-D", str(data), "--no-locale", "-E", "UTF8", "-A", "trust"])
    try:
        port = str(50000 + os.getpid() % 10000)
        run(ctl + ["-l", work+"/log", "-o", f"-h '' -k {work} -p {port}", "start"])
        pid = (data / "postmaster.pid").read_text().splitlines()
        print("Test cluster", work, "PID", pid[0], "started", pid[2], "socket port", port)
        rows = run(["psql", "-XAtq", "-h", work, "-p", port, "-d", "postgres",
                    "-v", "ON_ERROR_STOP=1"], input=sql).stdout.splitlines()
        common = ["ativo","ativo","sem_permissao","ativo","ativo","reconectar"]
        expected = ["sem_vinculo"] + ["reconectar"]*3 + common + ["sem_vinculo"] + ["ativo"]*3 + common
        assert rows == expected, rows
        print("20 Strava status cases passed")
    finally:
        if (data / "postmaster.pid").is_file():
            run(ctl + ["-m", "fast", "stop"])
        assert not (data / "postmaster.pid").exists()
        print("Test cluster stopped")

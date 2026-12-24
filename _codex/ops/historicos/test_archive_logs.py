"""Synthetic tests. Do not touch live logs, devices or mount state."""
import contextlib
import gzip
import io
import json
import os
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
import archive_logs as a


def refused(fn):
    try:
        fn()
    except (RuntimeError, OSError):
        return
    raise AssertionError("operation should have stopped")


with TemporaryDirectory(prefix="rr-logs-fixture-") as td:
    tmp = Path(td).resolve()
    a.MOUNT = tmp / "data"
    a.STORE = a.MOUNT / "private"
    a.APACHE, a.CF = tmp / "apache", tmp / "cf"
    a.SOURCES = dict(zip((a.APACHE, a.CF), a.SOURCES.values()))
    for path in (a.MOUNT, a.STORE, a.APACHE, a.CF, a.STORE / "inicial-20261224"):
        path.mkdir(mode=0o700)
    dev = tmp.stat().st_dev
    for name in ("access.log", "access.log.1", "error.log.1.gz"):
        (a.APACHE / name).write_bytes(b"keep")
    ap = a.APACHE / "access.log.2.gz"
    ap.write_bytes(gzip.compress(b"sample"))
    for n in (1, 2, 15):
        f = a.CF / f"coldfusion-out.{n}.log"
        f.write_bytes(b"sample")
        if n != 2:
            os.utime(f, (1, 1))
    refused(lambda: a.archive(dev, "--daily"))
    assert ap.exists()
    with patch.object(a, "mounted"), patch.object(a, "private"), patch.object(a, "opened", return_value=set()), \
            patch.object(a, "RESERVE", 0), contextlib.redirect_stdout(io.StringIO()):
        a.archive(dev, "--initial")
        assert not ap.exists() and not (a.CF / "coldfusion-out.15.log").exists()
        assert len(list(a.APACHE.iterdir())) == 3 and len(list(a.CF.iterdir())) == 2
        initial = next((a.STORE / "inicial-20261224").iterdir())
        assert len(json.loads((initial / "receipt.json").read_text())["files"]) == 2
        ap.write_bytes(b"not gzip")
        refused(lambda: a.archive(dev, "--daily"))
        assert ap.exists()
        ap.unlink()
        ap.symlink_to(a.APACHE / "access.log")
        refused(lambda: a.archive(dev, "--daily"))
        ap.unlink()
        ap.write_bytes(gzip.compress(b"day two"))
        with patch.object(a, "opened", return_value={a.identity(ap)[:2]}):
            a.archive(dev, "--daily")
            assert ap.exists()
        a.archive(dev, "--daily")
        daily = a.STORE / "rotacao"
        receipt = next(daily.glob("*/receipt.json"))
        a.expire(daily, dev, int(a.time.time()) + 29 * a.DAY)
        assert receipt.exists()
        a.expire(daily, dev, int(a.time.time()) + 31 * a.DAY)
        assert not receipt.exists() and (initial / "receipt.json").exists()
    print("OK: mount, active files, age, busy, symlink, CRC, retention and permanent archives")
assert not tmp.exists()

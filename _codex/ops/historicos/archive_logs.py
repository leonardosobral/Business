#!/usr/bin/python3
"""Archive closed RunnerHub logs. No active log, image or database paths."""
import fcntl
import gzip
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import sys
import tempfile
import time

MOUNT = Path("/mnt/linode-dados")
STORE = MOUNT / "runnerhub-historicos"
APACHE = Path("/var/log/apache2")
CF = Path("/opt/coldfusion2025/cfusion/logs")
SOURCES = {
    APACHE: re.compile(r"[\w.-]+\.log\.(?:[2-9]|[1-9]\d+)\.gz"),
    CF: re.compile(r"coldfusion-out\.(?:[2-9]|[1-9]\d+)\.log"),
}
DAY = 86400
RESERVE = 1536 * 1024**2


def check(value, message):
    if not value:
        raise RuntimeError(message)


def mounted(device):
    check(MOUNT.is_mount() and MOUNT.resolve() == MOUNT and
          MOUNT.stat().st_dev == device != os.stat("/").st_dev, "wrong archive mount")
    private(STORE, device)


def private(path, device):
    st = path.lstat()
    check(path.resolve() == path and stat.S_ISDIR(st.st_mode) and st.st_dev == device
          and st.st_uid == 0 and not st.st_mode & 0o077, "unsafe archive directory")


def opened():
    used = set()
    for fd in Path("/proc").glob("[0-9]*/fd/*"):
        try:
            s = fd.stat()
            used.add((s.st_dev, s.st_ino))
        except OSError:
            continue
    return used


def identity(path):
    s = path.lstat()
    check(stat.S_ISREG(s.st_mode) and s.st_nlink == 1, "not a standalone file")
    return (s.st_dev, s.st_ino, s.st_size, s.st_mtime_ns, s.st_ctime_ns, s.st_mode, s.st_uid, s.st_gid)


def digest(path, compressed=False):
    with os.fdopen(os.open(path, os.O_RDONLY | os.O_NOFOLLOW), "rb") as f:
        if compressed:
            with gzip.GzipFile(fileobj=f) as decoded:
                return hashlib.file_digest(decoded, "sha256").hexdigest()
        return hashlib.file_digest(f, "sha256").hexdigest()


def eligible(now):
    busy = opened()
    for base, pattern in SOURCES.items():
        check(base.resolve() == base, "unexpected log directory")
        for src in sorted(base.iterdir()):
            if not pattern.fullmatch(src.name):
                continue
            info = identity(src)
            if info[:2] in busy or (base == CF and info[3] / 1e9 > now - DAY):
                continue
            yield src, info


def syncdir(folder):
    fd = os.open(folder, os.O_DIRECTORY | os.O_RDONLY | os.O_NOFOLLOW)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


def stage(folder, src, info):
    compress = src.parent == CF
    dst = folder / (src.name + (".gz" if compress else ""))
    with os.fdopen(os.open(src, os.O_RDONLY | os.O_NOFOLLOW), "rb") as f, dst.open("xb") as out:
        s = os.fstat(f.fileno())
        check((s.st_dev, s.st_ino) == info[:2], "source replaced")
        if compress:
            with gzip.GzipFile(filename="", fileobj=out, mode="wb", compresslevel=4,
                               mtime=info[3] // 10**9) as gz:
                shutil.copyfileobj(f, gz, 1024**2)
        else:
            shutil.copyfileobj(f, out, 1024**2)
        out.flush()
        os.fsync(out.fileno())
    original = digest(src)
    archived = digest(dst)
    unpacked = digest(dst, compressed=True)  # Also checks gzip CRC on Apache logs.
    check(original == (unpacked if compress else archived) and identity(src) == info,
          "source changed or archive mismatch")
    return {"from": str(src), "name": dst.name, "stat": info,
            "original": original, "sha256": archived}


def expire(folder, device, now):
    # Only completed, unchanged batches in the rolling area. Never touch the initial move.
    for batch in folder.iterdir():
        if not re.fullmatch(r"logs-[0-9]{10}-[\w-]{8}", batch.name):
            continue
        private(batch, device)
        receipt = batch / "receipt.json"
        if not receipt.is_file() or receipt.is_symlink() or receipt.stat().st_mtime > now - 30 * DAY:
            continue
        record = json.loads(receipt.read_text())
        check(record["kind"] == "rolling-v1" and record["created"] <= now - 30 * DAY,
              "unexpected retention metadata")
        members = {r["name"]: r["sha256"] for r in record["files"]}
        check(all(Path(n).name == n and n.endswith(".gz") for n in members), "invalid name")
        check(set(p.name for p in batch.iterdir()) == set(members) | {"receipt.json"},
              "archive contains unexpected files")
        for name, checksum in members.items():
            identity(batch / name)
            check(digest(batch / name) == checksum, "archive checksum mismatch")
        mounted(device)
        for name in members:
            (batch / name).unlink()
        receipt.unlink()
        batch.rmdir()


def archive(device, mode):
    now = int(time.time())
    mounted(device)
    initial = mode == "--initial"
    parent = STORE / ("inicial-20261224" if initial else "rotacao")
    if mode == "--daily":
        parent.mkdir(mode=0o700, exist_ok=True)
        private(parent, device)
        expire(parent, device, now)
    files = list(eligible(now))
    size = sum(s[2] for _, s in files)
    print("closed files", len(files), "bytes", size, flush=True)
    if mode == "--check" or not files:
        return
    private(parent, device)
    check(shutil.disk_usage(parent).free > RESERVE + size, "volume reserve reached")
    folder = Path(tempfile.mkdtemp(prefix=f"logs-{now}-", dir=parent))
    rows = [stage(folder, p, s) for p, s in files]
    with (folder / "receipt.json").open("x") as out:
        json.dump({"kind": "initial" if initial else "rolling-v1",
                   "created": now, "files": rows}, out)
        out.flush()
        os.fsync(out.fileno())
    syncdir(folder)
    syncdir(parent)
    busy = opened()
    for row in rows:
        src = Path(row["from"])
        check(identity(src) == row["stat"] and row["stat"][:2] not in busy,
              "source busy or changed")
    for row in rows:
        mounted(device)
        src = Path(row["from"])
        check(digest(folder / row["name"]) == row["sha256"]
              and identity(src) == row["stat"], "verification failed")
        src.unlink()
    print("verified and moved", len(rows), "to", folder)


if __name__ == "__main__":
    check(len(sys.argv) == 2 and sys.argv[1] in ("--initial", "--daily", "--check"), "bad mode")
    os.umask(0o077)
    expected = Path("/dev/disk/by-uuid", os.environ["RR_ARCHIVE_UUID"]).stat().st_rdev
    mounted(expected)
    os.chdir(STORE)
    with (STORE / "archive.lock").open("a") as lock, Path("/var/lib/logrotate/status").open("r") as status:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        fcntl.flock(status, fcntl.LOCK_SH | fcntl.LOCK_NB)
        archive(expected, sys.argv[1])

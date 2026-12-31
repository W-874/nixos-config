"""Offline fixtures only. The real Mihomo binary runs in config-test mode."""
from contextlib import redirect_stdout
import fcntl
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest.mock import patch

import sparkle_dns as dns

domains = json.loads(sys.argv[1])
patterns = ["+." + name for name in domains]
first = [f"DOMAIN-SUFFIX,{name},real-ip" for name in domains]
root = Path(tempfile.mkdtemp())
app = root / "config.yaml"
path = root / "mihomo.yaml"
runtime = root / "work/config.yaml"
runtime.parent.mkdir()
app.write_text("controlDns: true\n")


def run(ok=True):
    result = subprocess.run(["sparkle-tailnet-dns", "sync", root], capture_output=True)
    assert (result.returncode == 0) == ok, result.stderr
    assert b"PRIVATE_FIXTURE" not in result.stderr + result.stdout


def unchanged(ok=True):
    before = path.stat()
    run(ok)
    assert before.st_ino == path.stat().st_ino
    assert before.st_mtime_ns == path.stat().st_mtime_ns


def fixture(filters, mode="blacklist"):
    config = {
        "dns": {"enable": True, "enhanced-mode": "fake-ip",
                "fake-ip-range": "192.0.2.1/24", "fake-ip-filter": filters,
                "nameserver": ["1.1.1.1"]},
        "tun": {"enable": False, "device": "mihomo"},
        "proxies": [{"name": "local", "type": "http", "server": "127.0.0.1",
                     "port": 8080, "password": "PRIVATE_FIXTURE"}],
        "rules": ["MATCH,DIRECT"],
    }
    if mode:
        config["dns"]["fake-ip-filter-mode"] = mode
    path.write_text(json.dumps(config))
    path.chmod(0o640)
    return config


run()
assert not path.exists()
for broken in ("", "dns: [PRIVATE_FIXTURE", "dns: {fake-ip-filter: invalid}"):
    path.write_text(broken)
    unchanged(False)

for old, kind, expected in [
    (["+.lan", "+.local"], None, ["+.lan", "+.local"] + patterns),
    (["+.lan", patterns[1]], "blacklist", ["+.lan", patterns[1], patterns[0], patterns[2]]),
    (["MATCH,fake-ip", first[0]], "rule", first + ["MATCH,fake-ip"]),
    (["DOMAIN-SUFFIX,example.org,real-ip", "MATCH,fake-ip"], "rule",
     first + ["DOMAIN-SUFFIX,example.org,real-ip", "MATCH,fake-ip"]),
]:
    cfg = fixture(old, kind)
    before = path.stat()
    run()
    cfg["dns"]["fake-ip-filter"] = expected
    assert dns.load(path) == cfg
    after = path.stat()
    assert (before.st_mode, before.st_uid, before.st_gid) == (after.st_mode, after.st_uid, after.st_gid)
    unchanged()
    subprocess.run(["mihomo", "-t", "-d", root, "-f", path], check=True)

fixture(patterns)
unchanged()
fixture([])
with path.open() as locked:
    fcntl.flock(locked, fcntl.LOCK_EX)
    unchanged(False)
path.write_text("dns:\n  enhanced-mode: fake-ip\n  nameserver: [1.1.1.1]\n")
run()
assert dns.load(path)["dns"]["fake-ip-filter"] == patterns
unchanged()
fixture(["+.local"], "whitelist")
unchanged()
path.write_text("dns:\n  enhanced-mode: redir-host\n")
unchanged()
fixture([])
app.write_text("controlDns: false\n")
unchanged()
app.write_text("controlDns: true\n")
runtime.write_bytes(path.read_bytes())
run()
assert dns.load(runtime)["dns"]["fake-ip-filter"] == []


def diagnose(addr, dev="eth0"):
    def command(*args):
        if args[0] == "pgrep":
            return "123"
        if args[0] == "getent":
            return f"{addr} STREAM\n2001:db8::1 STREAM"
        if args[2] == "rule":
            return '[{"priority":5270,"table":"52"}]'
        if args[3] == "show":
            return '[{"dev":"tailscale0"}]'
        assert args[-2:] == ("mark", "0x80000")
        return json.dumps([{"dev": dev}]) if args[4] == addr else ""

    out = io.StringIO()
    with patch.object(dns, "command", command), redirect_stdout(out):
        rc = dns.doctor(root, domains)
    assert "PRIVATE_FIXTURE" not in out.getvalue()
    return rc, out.getvalue()


rc, out = diagnose("203.0.113.9")
assert rc and "runtime: Fake-IP=blacklist filters=missing" in out
runtime.write_bytes(path.read_bytes())
rc, out = diagnose("192.0.2.13")
assert rc and out.count("Fake-IP conflict") == 3
assert diagnose("203.0.113.9")[0] == 0
assert diagnose("203.0.113.9", "mihomo")[0] == 1

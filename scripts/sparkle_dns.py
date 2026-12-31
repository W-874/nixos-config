"""Sparkle startup merge and read-only tailnet-doctor checks. Never log YAML."""
import fcntl
import io
import ipaddress
import json
import os
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import warnings

from ruamel.yaml import YAML

FILTER = "fake-ip-filter"


def load(path):
    data = YAML(typ="safe").load(path.read_bytes())
    if not isinstance(data, dict):
        raise ValueError
    return data


def mode(dns):
    if dns.get("enable", True) is False or dns.get("enhanced-mode") != "fake-ip":
        return "inactive"
    return dns.get("fake-ip-filter-mode", "blacklist")


def merged(dns, domains):
    old = dns.get(FILTER, [])
    if not isinstance(old, list) or not all(isinstance(x, str) for x in old):
        raise ValueError
    if mode(dns) == "blacklist":
        return old + [f"+.{d}" for d in domains if f"+.{d}" not in old]
    if mode(dns) == "rule":
        # First match wins. Move our rules ahead of even broad domain matches.
        first = [f"DOMAIN-SUFFIX,{d},real-ip" for d in domains]
        return first + [x for x in old if x not in first]
    return None


def sync(root, domains):
    if not root.is_dir():
        return
    # The directory stays locked across atomic replacement of the YAML inode.
    directory = os.open(root, os.O_DIRECTORY | os.O_RDONLY)
    try:
        fcntl.flock(directory, fcntl.LOCK_EX | fcntl.LOCK_NB)
        merge_file(root, domains, directory)
    finally:
        os.close(directory)


def merge_file(root, domains, directory):
    path = root / "mihomo.yaml"
    if not path.exists() or not (root / "config.yaml").exists():
        return
    if load(root / "config.yaml").get("controlDns", True) is not True:
        return
    if not stat.S_ISREG(path.lstat().st_mode):
        raise ValueError
    with path.open("rb") as src:
        fcntl.flock(src, fcntl.LOCK_EX | fcntl.LOCK_NB)
        before = os.fstat(src.fileno())
        if before.st_uid != os.getuid() or before.st_nlink != 1:
            raise ValueError
        yaml = YAML()
        yaml.preserve_quotes = True
        raw = src.read()
        data = yaml.load(raw)
        if not isinstance(data, dict):
            raise ValueError
        dns = data.get("dns", {})
        rules = merged(dns, domains)
        if rules is None:
            if mode(dns) != "inactive":
                print("Sparkle DNS: whitelist or unsupported mode, skipped", file=sys.stderr)
            return
        if rules == dns.get(FILTER):
            return
        dns[FILTER] = rules
        buf = io.StringIO()
        yaml.dump(data, buf)
        output = buf.getvalue().encode()
        # Refuse round trips that would alter other values, including aliases.
        safe = YAML(typ="safe")
        original = safe.load(raw)
        expected = {**original, "dns": {**original["dns"], FILTER: rules}}
        if safe.load(output) != expected:
            raise ValueError
        with tempfile.NamedTemporaryFile(dir=root, delete=False) as tmp:
            try:
                tmp.write(output)
                tmp.flush()
                os.fchown(tmp.fileno(), before.st_uid, before.st_gid)
                os.fchmod(tmp.fileno(), stat.S_IMODE(before.st_mode))
                os.fsync(tmp.fileno())
                current = path.lstat()
                if not os.path.samestat(before, current) or before.st_ctime_ns != current.st_ctime_ns:
                    raise ValueError
                os.replace(tmp.name, path)
                os.fsync(directory)
            finally:
                Path(tmp.name).unlink(missing_ok=True)


def command(*args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=6, check=False).stdout
    except subprocess.TimeoutExpired:
        return ""


def report(label, dns, domains):
    kind = mode(dns)
    rules = merged(dns, domains)
    state = kind if kind in ("blacklist", "rule", "whitelist", "inactive") else "unknown"
    status = "skipped" if rules is None else "OK" if rules == dns.get(FILTER) else "missing/priority"
    print(f"{label}: Fake-IP={state} filters={status}")
    return status == "missing/priority"


def doctor(root, domains):
    running = bool(command("pgrep", "-x", "mihomo|mihomo-alpha|sparkle-mihomo"))
    print("Mihomo:", "running" if running else "not detected")
    if not (root / "config.yaml").exists():
        print("Sparkle: not initialized")
        return 0
    app = load(root / "config.yaml")
    controlled = app.get("controlDns", True) is True
    print("Sparkle controlDns:", controlled)
    problem = False
    persisted = root / "mihomo.yaml"
    if persisted.exists():
        problem = report("persistent", load(persisted).get("dns", {}), domains) and controlled
    else:
        print("persistent: missing")
    work = root / "work"
    if app.get("diffWorkDir"):
        profile = load(root / "profile.yaml").get("current") or "default"
        if Path(profile).name != profile or profile == "..":
            raise ValueError
        work /= profile
    if not (work / "config.yaml").exists():
        print("runtime: not generated")
        return int(problem or running)
    runtime = load(work / "config.yaml")
    dns = runtime.get("dns", {})
    problem |= report("runtime", dns, domains) and controlled
    if not running:
        print("Runtime file may be stale")
    pools = []
    if mode(dns) != "inactive":
        for cidr in (dns.get("fake-ip-range", "198.18.0.1/16"), dns.get("fake-ip-range6")):
            if cidr:
                pools.append(ipaddress.ip_network(cidr, strict=False))
    tun = runtime.get("tun", {}).get("device") or "mihomo"
    table = json.loads(command("ip", "-j", "route", "show", "table", "52") or "[]")
    conflict = any(route.get("dev") == tun for route in table)
    rules = json.loads(command("ip", "-j", "rule", "show") or "[]")
    mihomo_table = runtime.get("tun", {}).get("iproute2-table-index", 2022)
    for number in (52, mihomo_table):
        priorities = [r["priority"] for r in rules if str(r.get("table")) == str(number)]
        if priorities:
            print(f"table {number}: first priority {min(priorities)}")
    print("Tailscale table 52:", "TUN conflict" if conflict else "present" if table else "empty")
    problem |= conflict
    for prefix in ("controlplane", "login", "log"):
        host = f"{prefix}.tailscale.com"
        addresses = {ipaddress.ip_address(line.split()[0])
                     for line in command("getent", "ahosts", host).splitlines() if line.strip()}
        if not addresses:
            print(host, "DNS unavailable")
            problem = True
            continue
        fake = any(addr in pool for addr in addresses for pool in pools)
        devices = set()
        for addr in addresses:
            result = command("ip", "-j", "route", "get", str(addr), "mark", "0x80000")
            for route in json.loads(result or "[]"):
                if route.get("dev"):
                    devices.add(route["dev"])
        # A dual-stack answer is usable on an IPv4-only uplink.
        print(host, "Fake-IP conflict" if fake else "outside Fake-IP pool",
              "mark=0x80000 dev=" + (",".join(sorted(devices)) or "unreachable"))
        problem |= fake or not devices or bool(devices & {tun, "tailscale0"})
    if problem:
        print("Check controlDns and fake-ip-filter. Fully quit and reopen Sparkle; "
              "verify runtime DNS and fwmark routes before retrying Tailscale.")
    return int(problem)


if __name__ == "__main__":
    warnings.filterwarnings("error")
    try:
        domains = json.loads(sys.argv[1])
        if sys.argv[2] == "sync":
            sync(Path(sys.argv[3]), domains)
        elif sys.argv[2] == "doctor":
            base = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config")
            sys.exit(doctor(base / "sparkle", domains))
        else:
            sys.exit(2)
    except Exception:
        # YAML and subprocess exceptions may include private configuration data.
        sys.exit("Sparkle DNS: invalid YAML, file conflict or diagnostic failure; check locally")

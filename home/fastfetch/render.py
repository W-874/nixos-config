"""Render Fastfetch JSON alongside the SES Braille snowflake."""
import getpass
import json
import re
import shutil
import socket
import sys
from pathlib import Path

from wcwidth import wcwidth, wcswidth


def color(rgb):
    return f"\033[38;2;{rgb}m"


BLUE, WHITE, GREY, TRACK, RED = map(color, (
    "125;207;255", "229;229;229", "162;162;162", "50;50;50", "247;118;142"
))
RESET = "\033[0m"


def clean(value):
    return "".join(c for c in str(value or "") if c.isprintable()).strip()


def clip(value, width):
    if wcswidth(value) <= width:
        return value
    remaining = width - 1
    for i, char in enumerate(value):
        remaining -= max(0, wcwidth(char))
        if remaining < 0:
            return value[:i] + "…"
    return value


def pair(left, right, width, tint=WHITE, right_limit=None):
    right = clip(right, right_limit or width // 2)
    left = clip(left, width - wcswidth(right) - 1)
    gap = " " * (width - wcswidth(left) - wcswidth(right))
    return tint + left + gap + GREY + right


def meter(key, percent, note, width):
    percent = min(100, max(0, round(percent)))
    length = min(20, width - 27)
    filled = round(length * percent / 100)
    tint = RED if key == "BAT" and percent <= 20 else BLUE
    bar = tint + "━" * filled + TRACK + "━" * (length - filled)
    tail = pair(f"{percent:3}%", note, width - length - 6, tint, width - length - 11)
    return f"{GREY}{key}  {bar} {tail}"


def rows(data, nerd, width):
    def pick(name, field=None, target=None):
        items = data.get(name) or []
        if isinstance(items, dict):
            return items
        return next((i for i in items if i.get(field) == target), items[0] if items else {})

    def version(name):
        obj = pick(name)
        return " ".join(filter(None, (clean(obj.get("prettyName") or obj.get("processName")),
                                      clean(obj.get("version"))))) or "—"

    user, host = clean(getpass.getuser()), clean(socket.gethostname())
    os = pick("os")
    distro = clean(os.get("name")) + " " + clean(os.get("versionID") or os.get("version"))
    kernel = clean(pick("kernel").get("release"))
    wm = clean(pick("wm").get("prettyName"))
    protocol = clean(pick("wm").get("protocolName"))
    machine = pick("host")
    model = clean(machine.get("version") or machine.get("name"))
    cpu = pick("cpu")
    name = clean(cpu.get("cpu") or cpu.get("name"))
    name = re.sub(r"\(R\)|\(TM\)|\bCPU\b|\s*@.*", "", name).removeprefix("Intel ")
    name = " ".join(name.split()).replace("Core2 ", "Core 2 ")
    mhz = cpu.get("frequency") or {}
    freq = mhz.get("base") or mhz.get("max")
    gpu = pick("gpu", "type", "Discrete")
    graphics = clean(gpu.get("name"))
    chipset = clean(gpu.get("type"))
    if "GM965/GL960" in graphics and "ThinkPad X61" in model:
        graphics, chipset = "Intel GMA X3100", "GM965"
    screen = pick("display", "primary", True)
    mode = screen.get("output") or screen
    resolution = f"{mode['width']} × {mode['height']}" if mode.get("width") else "—"
    rate = f"{mode['refreshRate']:.0f} Hz" if mode.get("refreshRate") else ""
    memory = pick("memory")
    gib = 2**30

    if nerd:
        def entry(key, value, indent=4):
            quoted = json.dumps(value, ensure_ascii=False).replace("${", "\\${")
            return " " * indent + BLUE + key + GREY + " = " + WHITE + quoted + GREY + ";"

        yield GREY + "{"
        yield entry("user", user, 2)
        yield entry("host", host, 2)
        yield "  " + BLUE + "system" + GREY + " = {"
        yield entry("os", distro.strip())
        yield entry("kernel", kernel)
        yield entry("desktop", " / ".join(filter(None, (wm, protocol))))
        yield entry("shell", version("shell"))
        yield entry("terminal", version("terminal"))
        yield GREY + "  };"
        yield "  " + BLUE + "hardware" + GREY + " = {"
        yield entry("model", model)
        yield entry("cpu", name)
        yield entry("gpu", graphics)
        yield entry("display", resolution + (" @ " + rate if rate else ""))
        if memory.get("total"):
            yield entry("memory", f"{memory['total']/gib:.2f} GiB")
        yield GREY + "  };"
        yield GREY + "}"
        return

    minutes = int(pick("uptime").get("uptime", 0) / 60000)
    uptime = (f"{minutes//60} h " if minutes >= 60 else "") + f"{minutes%60} min"
    yield BLUE + clip(user, 16) + GREY + "@" + WHITE + clip(host, width - 17)
    rule = TRACK + "─" * width
    yield rule

    def line(icon, left, right):
        return BLUE + icon + "  " + pair(left or "—", right, width - 2 - wcswidth(icon))

    yield line("", distro.strip(), "Linux " + kernel)
    yield line("", wm, protocol)
    yield line("", version("terminal"), version("shell"))
    yield line("", uptime, "uptime")
    yield ""
    sku = clean(machine.get("name"))
    yield line("", model, sku if sku != model else "")
    yield line("", name, f"{freq/1000:.2f} GHz" if freq else "")
    yield line("󰢮", graphics, chipset)
    yield line("", resolution, rate)
    yield rule
    disk = pick("disk", "mountpoint", "/")
    for key, stats in (("RAM", memory), ("DSK", disk.get("bytes") or {})):
        total = stats.get("total")
        if total and (key == "RAM" or disk.get("mountpoint") == "/"):
            used = stats.get("used", total - stats.get("free", total))
            yield meter(key, used * 100 / total, f"{used/gib:.2f}/{total/gib:.2f} GiB", width)
    battery = pick("battery")
    if battery.get("capacity") is not None:
        yield meter("BAT", battery["capacity"], clean(battery.get("status")).split(",")[0], width)


def render(results, logo, nerd, columns):
    data = {item["type"].lower(): item.get("result") for item in results}
    width = min(49, columns - 45) if columns >= 84 else min(49, max(39, columns - 1))
    art = logo.splitlines() if columns >= 84 else []
    lines = list(rows(data, nerd, width))
    if nerd:
        longest = max(wcswidth(re.sub(r"\033\[[\d;]+m", "", line)) for line in lines)
        if longest + 45 > columns:
            art = []
    for i in range(max(len(art), len(lines))):
        left = ""
        if art:
            raw = art[i] if i < len(art) else ""
            padding = 44 - len(raw.replace("$1", "").replace("$2", ""))
            left = raw.replace("$1", BLUE).replace("$2", WHITE) + " " * padding
        yield left + (lines[i] if i < len(lines) else "") + RESET


if __name__ == "__main__":
    logo = Path(sys.argv[2]).read_text()
    for line in render(json.load(sys.stdin), logo, sys.argv[1] == "nerd", shutil.get_terminal_size().columns):
        print(line)

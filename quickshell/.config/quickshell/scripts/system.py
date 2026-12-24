#!/usr/bin/env python3
"""The numbers behind the system panel (Sys.qml).

usage: system.py watch [seconds]        a JSON line now and then: processor,
                                        memory, temperature, disk, the NVIDIA
                                        card, uptime and the apps
       system.py close <pid:start>      asks an app to close (SIGTERM)
       system.py kill <pid:start> ...   ends its processes at once (SIGKILL)

An app is a process with its helpers: every child running the same program (a
browser's tabs). `start` is when the process started: a pid that belongs to
something else by now is left alone.

An app's memory is its own (RssAnon), without what it shares with others.
Its processor share is of the whole machine: all threads busy = 100.
"""

import json
import os
import re
import signal
import subprocess
import sys
import time

TICK = os.sysconf("SC_CLK_TCK")
THREADS = os.cpu_count() or 1
ME = os.getuid()
GB = 1 << 30

# without these there's no session left to close anything in
VITAL = {"Hyprland", "start-hyprland", "uwsm", "quickshell", "qs", "systemd", "(sd-pam)", "login", "ly",
         "ly-dm", "dbus-broker", "dbus-broker-launch", "dbus-broker-lau", "dbus-daemon", "Xwayland"}
# these run something else: that is the name to show
RUNNERS = re.compile(r"^(python[\d.]*|node|electron\d*|bash|sh|zsh|perl|ruby|java|bun|deno)$")


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def number(path, default=0):
    try:
        return int(read(path))
    except ValueError:
        return default


def stat(pid):
    """(name, parent, ticks used, start) of a process, or None"""
    s = read(f"/proc/{pid}/stat")
    if not s:
        return None
    end = s.rindex(")")
    f = s[end + 2:].split()
    return s[s.index("(") + 1:end], int(f[1]), int(f[11]) + int(f[12]), int(f[19])


# ── apps ─────────────────────────────────────────────────────────────────────
known = {}                      # (pid, start) → (program, name, mine): these don't change


def describe(pid, comm):
    try:
        exe = os.readlink(f"/proc/{pid}/exe").removesuffix(" (deleted)")
    except OSError:
        exe = ""                # another user's, or a browser's locked-in tab
    try:
        mine = os.stat(f"/proc/{pid}").st_uid == ME
    except OSError:
        mine = False
    base = os.path.basename(exe)
    name = "quickshell" if comm == "qs" else comm
    if RUNNERS.match(comm) or (RUNNERS.match(base) and base.startswith(comm)):
        # its first argument that is a file: /usr/lib/slack/app.asar → slack
        for arg in read(f"/proc/{pid}/cmdline").split("\0")[1:]:
            if arg and not arg.startswith("-"):
                if "/" in arg or "." in arg:
                    path = arg.rstrip("/")
                    last = os.path.basename(path)
                    if last in ("app.asar", "app", "index.js", "main.js", "cli.js", "__main__.py"):
                        last = os.path.basename(os.path.dirname(path))
                    name = last or name
                break
    elif len(comm) == 15 and base.startswith(comm):
        name = base             # the kernel cuts names off at 15 letters
    return exe, name, mine


def apps(before, seconds):
    procs = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        pid = int(pid)
        s = stat(pid)
        if s and pid != 2 and s[1] != 2:      # (2: the kernel's own threads)
            procs[pid] = s
    for key in [k for k in known if k[0] not in procs or procs[k[0]][3] != k[1]]:
        del known[key]

    def about(pid):
        comm, _, _, start = procs[pid]
        # a program can replace itself (a shell's exec) or rename itself
        had = known.get((pid, start))
        if not had or had[0] != comm:
            known[pid, start] = had = (comm, *describe(pid, comm))
        return had[1:]

    def helper(pid):
        """does it run the same program as its parent?"""
        comm, parent = procs[pid][:2]
        if parent not in procs or parent == 1:
            return False
        exe, theirs = about(pid)[0], about(parent)[0]
        if exe and theirs:
            return exe == theirs
        return comm in (procs[parent][0], os.path.basename(theirs)[:15])

    groups, used = {}, {}
    for pid, (comm, parent, ticks, start) in procs.items():
        used[pid, start] = ticks
        root = pid
        while helper(root):
            root = procs[root][1]
        rstart = procs[root][3]
        g = groups.setdefault(root, {"id": f"{root}:{rstart}", "pids": [], "cpu": 0, "mem": 0})
        g["pids"].append(f"{pid}:{start}")
        if before is not None:
            # new since the last look: all it has used so far
            g["cpu"] += max(0, ticks - before.get((pid, start), 0 if seconds else ticks))
        m = re.search(r"^RssAnon:\s+(\d+)", read(f"/proc/{pid}/status"), re.M)
        g["mem"] += int(m[1]) * 1024 if m else 0

    out = []
    for root, g in groups.items():
        if root == os.getpid():
            continue
        g["cpu"] = round(100 * g["cpu"] / TICK / seconds / THREADS, 1) if seconds else 0
        if g["mem"] < 10 << 20 and g["cpu"] < 0.1:
            continue
        exe, g["name"], mine = about(root)
        names = {procs[root][0], os.path.basename(exe), g["name"]}
        g["can"] = mine and not names & VITAL
        out.append(g)
    return out, used


# ── the machine ──────────────────────────────────────────────────────────────
def cpu_times():
    f = [int(x) for x in read("/proc/stat").split("\n", 1)[0].split()[1:9]]
    return sum(f), f[3] + f[4]                # all, idle


def clock():
    top = 0
    for i in range(THREADS):
        top = max(top, number(f"/sys/devices/system/cpu/cpu{i}/cpufreq/scaling_cur_freq"))
    return round(top / 1e6, 1)


def memory():
    m = {k: int(v) * 1024 for k, v in re.findall(r"^(\w+):\s+(\d+)", read("/proc/meminfo"), re.M)}
    return {"total": m["MemTotal"], "used": m["MemTotal"] - m["MemAvailable"],
            "swap": m.get("SwapTotal", 0) - m.get("SwapFree", 0)}


def sensors():
    """where the processor's temperature and the fan are: {temp, fan} paths"""
    found = {}
    root = "/sys/class/hwmon"
    for h in sorted(os.listdir(root)) if os.path.isdir(root) else []:
        name = read(f"{root}/{h}/name").strip()
        if name in ("coretemp", "k10temp", "zenpower"):
            found["temp"] = f"{root}/{h}/temp1_input"
        elif "fan" not in found or name == "asus":
            if os.path.exists(f"{root}/{h}/fan1_input") and name != "acpi_fan":
                found["fan"] = f"{root}/{h}/fan1_input"
    return found


def disk():
    d = os.statvfs("/")
    return {"total": d.f_blocks * d.f_frsize, "free": d.f_bavail * d.f_frsize}


class Nvidia:
    """The NVIDIA card. Asking it anything wakes it up, and awake it costs
    battery: so it's only asked while it's awake anyway, and seldom enough
    to let it fall asleep again."""

    EVERY = 12

    def __init__(self):
        self.device = None
        self.asked = 0
        self.job = None
        self.last = None
        pci = "/sys/bus/pci/devices"
        for d in os.listdir(pci) if os.path.isdir(pci) else []:
            if read(f"{pci}/{d}/vendor").strip() == "0x10de" and read(f"{pci}/{d}/class").startswith("0x03"):
                self.device = f"{pci}/{d}"

    def state(self):
        if not self.device:
            return None
        if read(f"{self.device}/power/runtime_status").strip() == "suspended":
            self.last = None
            self.asked = 0
            return {"awake": False}
        if self.job and self.job.poll() is not None:
            f = self.job.stdout.read().strip().split(", ")
            self.job = None
            if len(f) == 3 and all(x.strip().isdigit() for x in f):
                self.last = {"load": int(f[0]), "temp": int(f[1]), "mem": int(f[2]) << 20}
        if not self.job and time.monotonic() - self.asked > self.EVERY:
            self.asked = time.monotonic()
            try:
                self.job = subprocess.Popen(
                    ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used",
                     "--format=csv,noheader,nounits"],
                    stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
            except OSError:
                pass
        return {"awake": True, **(self.last or {})}


def watch(every):
    where = sensors()
    nvidia = Nvidia()
    total, idle = cpu_times()
    _, used = apps(None, 0)
    then = time.monotonic()
    pause = 0.4                               # the first numbers come soon
    while True:
        time.sleep(pause)
        pause = every
        t, i = cpu_times()
        now = time.monotonic()
        running, used = apps(used, now - then)
        then = now
        busy = 100 * (1 - (i - idle) / (t - total)) if t > total else 0
        total, idle = t, i
        print(json.dumps({
            "cpu": round(max(0, busy), 1), "ghz": clock(), "threads": THREADS,
            "mem": memory(), "disk": disk(),
            "temp": round(number(where["temp"]) / 1000) if "temp" in where else None,
            "fan": number(where["fan"]) if "fan" in where else None,
            "gpu": nvidia.state(),
            "uptime": int(float(read("/proc/uptime").split()[0])),
            "apps": running,
        }), flush=True)


def send(targets, sig):
    for target in targets:
        pid, start = map(int, target.split(":"))
        s = stat(pid)
        if pid > 1 and s and s[3] == start:
            try:
                os.kill(pid, sig)
            except OSError:
                pass


if __name__ == "__main__":
    what, rest = (sys.argv[1:2] or [""])[0], sys.argv[2:]
    try:
        if what == "watch":
            watch(float(rest[0]) if rest else 2)
        elif what == "close" and rest:
            send(rest[:1], signal.SIGTERM)
        elif what == "kill" and rest:
            send(rest, signal.SIGKILL)
        else:
            sys.exit(__doc__)
    except (KeyboardInterrupt, BrokenPipeError):
        os._exit(0)

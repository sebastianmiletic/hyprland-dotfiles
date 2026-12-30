#!/usr/bin/env python3
"""Ultra-light resource snapshot for the bar resources hover popup."""
import os, sys, time, json

PAGE_KB = os.sysconf("SC_PAGE_SIZE") // 1024
HZ = os.sysconf("SC_CLK_TCK")
NCPU = os.cpu_count() or 1

GROUPS = {
    "isolated web co": "firefox",
    "web content": "firefox",
    "webextensions": "firefox",
    "privileged cont": "firefox",
    "rdd process": "firefox",
    "utility process": "firefox",
    "forkserver": "firefox",
    "socket process": "firefox",
    "opencode-pty": "opencode",
    "opencode serve": "opencode",
    "kitten": "kitty",
    "qs": "quickshell",
    "hyprland": "hyprland",
    "codex": "codex",
}

def read_cmdline(pid):
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            return f.read().replace(b"\0", b" ").decode(errors="ignore").strip()
    except Exception:
        return ""


def group_name(comm, cmd=""):
    key = comm.strip().lower()
    low_cmd = cmd.lower()
    if key in GROUPS:
        return GROUPS[key]
    if key.startswith("firefox"):
        return "firefox"
    if key.startswith("opencode") or "opencode" in low_cmd:
        return "opencode"
    if key.startswith("codex") or "codex" in low_cmd:
        return "codex"
    if key.startswith("blender"):
        return "blender"
    if key.startswith("steam"):
        return "steam"
    if key == "kitty" or key.startswith("kitten"):
        return "kitty"
    return comm.strip()

def read_proc(pid):
    try:
        with open(f"/proc/{pid}/stat", "rb") as f:
            raw = f.read().decode(errors="ignore")
        end = raw.rfind(")")
        start = raw.find("(") + 1
        comm = raw[start:end]
        rest = raw[end + 2:].split()
        state = rest[0]
        if state == "Z":
            return None
        utime = int(rest[11])
        stime = int(rest[12])
        rss_kb = int(rest[21]) * PAGE_KB
        pss_kb = None
        try:
            with open(f"/proc/{pid}/smaps_rollup") as f:
                for line in f:
                    if line.startswith("Pss:"):
                        pss_kb = int(line.split()[1])
                        break
        except Exception:
            pass
        cmd = ""
        if comm.strip().lower() in ("node", "bun", "nodejs", "python3", "codex", "opencode", "main"):
            cmd = read_cmdline(pid)
        return comm, utime + stime, pss_kb if pss_kb is not None else rss_kb, cmd
    except Exception:
        return None

def snapshot():
    out = {}
    for entry in os.scandir("/proc"):
        if not entry.name.isdigit():
            continue
        pid = int(entry.name)
        rec = read_proc(pid)
        if rec is None:
            continue
        comm, ticks, rss_kb, cmd = rec
        if rss_kb <= 0 and ticks == 0:
            continue
        out[pid] = (comm, ticks, rss_kb, cmd)
    return out

def gpu_stats():
    gpu = {"percent": 0, "renderer": 0, "tiler": 0, "freq_mhz": 0,
           "used_kb": 0, "total_kb": 0}
    try:
        with open("/sys/class/drm/card0/device/agx_stats") as f:
            for line in f:
                parts = line.split()
                if len(parts) != 2:
                    continue
                k, v = parts
                if k == "util_device_percent":
                    gpu["percent"] = int(float(v))
                elif k == "util_renderer_percent":
                    gpu["renderer"] = int(float(v))
                elif k == "util_tiler_percent":
                    gpu["tiler"] = int(float(v))
                elif k == "achieved_frequency_hz":
                    gpu["freq_mhz"] = int(float(v) / 1_000_000)
    except Exception:
        pass
    try:
        with open("/sys/class/drm/card0/device/gpu_memory") as f:
            for line in f:
                parts = line.split()
                if len(parts) != 2:
                    continue
                k, v = parts
                if k == "user_committed":
                    gpu["used_kb"] = int(v) // 1024
                elif k == "limit":
                    gpu["total_kb"] = int(v) // 1024
    except Exception:
        pass
    return gpu

def main():
    first = snapshot()
    t0 = time.monotonic()
    time.sleep(0.45)
    second = snapshot()
    elapsed = max(0.05, time.monotonic() - t0)
    groups = {}
    me = os.getpid()
    for pid, (comm, ticks2, rss_kb, cmd) in second.items():
        if pid == me:
            continue
        old = first.get(pid)
        ticks1 = old[1] if old else ticks2
        delta = max(0, ticks2 - ticks1)
        cpu = (delta / HZ) / elapsed * 100.0
        name = group_name(comm, cmd)
        g = groups.setdefault(name, {"name": name, "cpu": 0.0, "mem_kb": 0})
        g["cpu"] += cpu
        g["mem_kb"] += rss_kb
    procs = list(groups.values())
    top_cpu = sorted(procs, key=lambda p: (-p["cpu"], -p["mem_kb"]))[:3]
    top_mem = sorted(procs, key=lambda p: (-p["mem_kb"], -p["cpu"]))[:3]
    print(json.dumps({
        "gpu": gpu_stats(),
        "top_cpu": top_cpu,
        "top_mem": top_mem,
    }, separators=(",", ":")))

if __name__ == "__main__":
    main()

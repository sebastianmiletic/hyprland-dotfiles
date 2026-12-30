#!/usr/bin/env python3
"""Watch ~/Downloads and send a desktop notification when a download finishes.

A download is considered finished once a new regular file stops changing for a
few seconds. Temporary browser/partial suffixes are ignored until they are
renamed to their final name.
"""
import os
import subprocess
import time
from pathlib import Path

DOWNLOADS = Path.home() / "Downloads"
POLL_SECONDS = 1.5
STABLE_SECONDS = 3.0
TEMP_SUFFIXES = (
    ".part", ".crdownload", ".download", ".tmp", ".temp", ".opdownload",
    ".aria2", ".partial", ".filepart", ".dtapart",
)


def format_size(n: int) -> str:
    if n >= 1024 ** 3:
        return f"{n / (1024 ** 3):.2f} GB"
    if n >= 1024 ** 2:
        return f"{n / (1024 ** 2):.1f} MB"
    if n >= 1024:
        return f"{n / 1024:.0f} KB"
    return f"{n} B"


def is_temp(path: Path) -> bool:
    name = path.name.lower()
    return name.startswith(".") or name.endswith(TEMP_SUFFIXES) or ".part" in name


def notify_finished(path: Path) -> None:
    try:
        size = path.stat().st_size
    except OSError:
        return
    body = f"{path.name}  ·  {format_size(size)}"
    try:
        subprocess.run(
            ["notify-send", "-a", "Downloads", "-i", "folder-download",
             "-u", "normal", "Download complete", body],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
            check=False,
        )
    except Exception:
        pass


def snapshot():
    files = {}
    try:
        entries = list(DOWNLOADS.iterdir())
    except OSError:
        return files
    for entry in entries:
        try:
            if not entry.is_file() or is_temp(entry):
                continue
            st = entry.stat()
            files[str(entry)] = (st.st_size, st.st_mtime_ns)
        except OSError:
            pass
    return files


def main() -> None:
    DOWNLOADS.mkdir(parents=True, exist_ok=True)
    # Existing files are baseline and must not trigger notifications at login.
    baseline = snapshot()
    seen = {k: v for k, v in baseline.items()}
    pending = {}  # path -> (size, mtime_ns, last_change_monotonic)

    while True:
        try:
            entries = list(DOWNLOADS.iterdir())
        except OSError:
            entries = []

        current = {}
        for entry in entries:
            try:
                if not entry.is_file() or is_temp(entry):
                    continue
                st = entry.stat()
                key = str(entry)
                sig = (st.st_size, st.st_mtime_ns)
                current[key] = sig
                if key not in seen:
                    pending[key] = (sig[0], sig[1], time.monotonic())
                    seen[key] = sig
                elif seen[key] != sig:
                    pending[key] = (sig[0], sig[1], time.monotonic())
                    seen[key] = sig
                elif key in pending and pending[key][0] != sig[0]:
                    pending[key] = (sig[0], sig[1], time.monotonic())
            except OSError:
                pass

        # Drop files that disappeared (cancelled/renamed before finishing).
        for key in list(seen):
            if key not in current:
                seen.pop(key, None)
                pending.pop(key, None)

        now = time.monotonic()
        for key, (size, mtime_ns, changed_at) in list(pending.items()):
            if key not in current:
                pending.pop(key, None)
                continue
            if now - changed_at >= STABLE_SECONDS and size > 0:
                notify_finished(Path(key))
                pending.pop(key, None)

        time.sleep(POLL_SECONDS)


if __name__ == "__main__":
    main()

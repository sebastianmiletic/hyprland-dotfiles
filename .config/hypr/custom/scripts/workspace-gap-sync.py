#!/usr/bin/env python3
"""Keep single-slot empty workspaces alive for Hyprland's horizontal swipe.

Hyprland's built-in horizontal workspace swipe uses m+1/m-1, which steps between
existing (persistent) workspaces. We make:
  - a single-slot gap between two occupied workspaces with gap=1:
      occupied 1 & 3          -> workspace 2 exists, swipe 1 -> 2 -> 3
      occupied 1 & 4 (gap 2+) -> no intermediate workspace, swipe 1 -> 4
  - one empty desktop immediately to the LEFT of the leftmost occupied workspace
    (when its id > 1), so swiping left from the leftmost workspace always lands
    on an empty desktop next to it:
      occupied 2 & 3          -> workspace 1 exists, swipe 2 -> 1
"""
import fcntl
import json
import os
import subprocess
import sys

STATE = os.path.expanduser("~/.cache/hypr-workspace-gaps.json")
LOCK = "/tmp/hypr-workspace-gaps.lock"


def hypr(*args):
    try:
        return subprocess.run(["hyprctl", *args], capture_output=True, text=True, timeout=4)
    except Exception:
        return None


def main():
    with open(LOCK, "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        r = hypr("-j", "workspaces")
        if not r or r.returncode != 0:
            return
        try:
            workspaces = json.loads(r.stdout)
        except Exception:
            return

        existing = {
            w["id"]: w
            for w in workspaces
            if isinstance(w.get("id"), int) and w["id"] >= 1
        }
        occupied = sorted(i for i, w in existing.items() if w.get("windows", 0) > 0)

        desired = set()
        for a, b in zip(occupied, occupied[1:]):
            if b - a == 2:
                desired.add(a + 1)
        # Always keep one empty desktop to the left of the leftmost occupied
        # workspace so a left swipe from it has somewhere to land.
        if occupied and occupied[0] > 1:
            desired.add(occupied[0] - 1)

        try:
            managed = set(json.load(open(STATE)))
        except Exception:
            managed = set()
        # Also adopt any empty persistent numeric workspace (e.g. after restart/reload).
        for i, w in existing.items():
            if w.get("windows", 0) == 0 and w.get("ispersistent"):
                managed.add(i)
        managed.discard(-99)

        changed = False
        # Drop persistent empty workspaces that are no longer a single-slot gap.
        for i in sorted(managed - desired):
            # Replacing with persistent=true then disabling guarantees the rule exists
            # and gets turned off, which also removes the now-unused empty workspace.
            code = (
                f'local r = hl.workspace_rule({{ workspace = "{i}", persistent = true }}); '
                'r:set_enabled(false)'
            )
            res = hypr("eval", code)
            if res and res.returncode == 0:
                managed.discard(i)
                changed = True

        # Ensure single-slot gap workspaces exist and are persistent.
        for i in sorted(desired):
            w = existing.get(i)
            if w and w.get("ispersistent"):
                managed.add(i)
                continue
            code = f'hl.workspace_rule({{ workspace = "{i}", persistent = true }})'
            res = hypr("eval", code)
            if res and res.returncode == 0:
                managed.add(i)
                changed = True

        os.makedirs(os.path.dirname(STATE), exist_ok=True)
        try:
            with open(STATE, "w") as f:
                json.dump(sorted(managed), f)
        except Exception:
            pass


if __name__ == "__main__":
    main()

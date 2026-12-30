#!/bin/sh
# Pill lock action -> the active Quickshell II lock surface (our Touch ID /
# password lock), falling back to loginctl if the shell is unavailable.
qs -c ii ipc call lock activate >/dev/null 2>&1 || loginctl lock-session

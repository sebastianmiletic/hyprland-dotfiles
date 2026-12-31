#!/usr/bin/env bash
# Rebuild the runtime shader pack for SiriGlow.qml.
set -euo pipefail
cd "$(dirname "$0")"
qsb-qt6 --qt6 -o siriGlow.v3.frag.qsb siriGlow.frag
echo "built siriGlow.v3.frag.qsb"

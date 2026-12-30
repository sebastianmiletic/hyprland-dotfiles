#!/usr/bin/env bash
# Prefer IPv4 on networks where IPv6 is throttled (fixes slow Steam/Google downloads).
set -e
if [ -f /etc/gai.conf ]; then cp -n /etc/gai.conf /etc/gai.conf.bak 2>/dev/null || true; fi
cat > /etc/gai.conf <<'GAI'
# Prefer IPv4: this network throttles IPv6 to ~1 Mbit/s.
precedence ::ffff:0:0/96 100
GAI

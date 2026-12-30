#!/usr/bin/env bash
set -e
exec >/tmp/fix-lowpower.log 2>&1
cp -n /etc/aurora/power-modes.conf /etc/aurora/power-modes.conf.bak 2>/dev/null || true
if ! grep -qE '^\s*aspm\s*=\s*off\s*$' /etc/aurora/power-modes.conf; then
  printf '\n# Keep PCIe ASPM at boot default so Wi-Fi stays fast in Low Power / battery modes.\naspm = off\n' >> /etc/aurora/power-modes.conf
fi
systemctl restart aurora-power-modes
mkdir -p /etc/NetworkManager/conf.d
cat > /etc/NetworkManager/conf.d/99-wifi-powersave-off.conf <<'NGEOF'
[connection]
wifi.powersave = 2
NGEOF
iw dev wld0 set power_save off || true
echo DONE

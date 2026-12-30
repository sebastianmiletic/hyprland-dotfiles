#!/usr/bin/env bash
set -e
exec >/tmp/optimize-system-final.log 2>&1
# Memory-friendly desktop sysctls
cat > /etc/sysctl.d/90-desktop-performance.conf <<'SYSCTL'
vm.swappiness = 10
vm.vfs_cache_pressure = 50
vm.dirty_background_ratio = 5
vm.dirty_ratio = 10
SYSCTL
sysctl --system >/dev/null 2>&1 || true
# Cap journal size and vacuum old logs
mkdir -p /etc/systemd/journald.conf.d
cat > /etc/systemd/journald.conf.d/99-size.conf <<'JOURNAL'
[Journal]
SystemMaxUse=200M
RuntimeMaxUse=100M
JOURNAL
systemctl restart systemd-journald 2>/dev/null || true
journalctl --vacuum-size=150M >/dev/null 2>&1 || true
# Clean package caches
dnf clean all >/dev/null 2>&1 || true
rm -rf /var/cache/dnf /var/cache/PackageKit /var/cache/libdnf5/* /var/tmp/* 2>/dev/null || true
# Clear compressed swap after the OpenFOAM build has finished
if swapon --show=NAME --noheadings | grep -q zram0; then
    swapoff /dev/zram0 2>/dev/null && swapon /dev/zram0 2>/dev/null || true
fi
# Drop reclaimable page cache
sync
echo 3 > /proc/sys/vm/drop_caches 2>/dev/null || true
echo DONE

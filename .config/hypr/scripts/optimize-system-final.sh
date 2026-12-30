#!/usr/bin/env bash
set -e
exec >/tmp/optimize-system-final.log 2>&1
# Memory-friendly desktop sysctls: reclaim dentry/inode caches faster, low swap tendency
cat > /etc/sysctl.d/90-desktop-performance.conf <<'SYSCTL'
vm.swappiness = 10
vm.vfs_cache_pressure = 200
vm.dirty_background_ratio = 3
vm.dirty_ratio = 8
vm.dirty_expire_centisecs = 1500
vm.dirty_writeback_centisecs = 500
SYSCTL
sysctl --system >/dev/null 2>&1 || true
# Cap journal size and vacuum old logs
mkdir -p /etc/systemd/journald.conf.d
cat > /etc/systemd/journald.conf.d/99-size.conf <<'JOURNAL'
[Journal]
SystemMaxUse=100M
RuntimeMaxUse=64M
JOURNAL
systemctl restart systemd-journald 2>/dev/null || true
journalctl --vacuum-size=50M >/dev/null 2>&1 || true
# Clean package manager and crash caches
dnf clean all >/dev/null 2>&1 || true
rm -rf /var/cache/dnf /var/cache/PackageKit /var/cache/libdnf5/* /var/tmp/* /var/lib/systemd/coredump/* 2>/dev/null || true
# Reset compressed swap (clears old compile-time zram pages -> swap 0)
if swapon --show=NAME --noheadings | grep -q zram0; then
    swapoff /dev/zram0 2>/dev/null || true
    swapon /dev/zram0 2>/dev/null || true
fi
# Drop reclaimable page/dentry/inode caches
sync
echo 3 > /proc/sys/vm/drop_caches 2>/dev/null || true
echo DONE

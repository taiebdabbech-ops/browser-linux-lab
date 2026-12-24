#!/bin/bash
# Runs once, just before the snapshot: fresh login, clean logs, free memory zeroed
# (zeroed pages are skipped, so the download shrinks from about 120 MB to 64 MB).
rm -f /root/snap.sh
systemctl stop terminal; sleep 1; loginctl terminate-user student; sleep 2
rm -f /home/student/{.bash_history,.sudo_as_admin_successful} /root/.bash_history
: > /var/log/lastlog; : > /var/log/btmp; : > /var/log/wtmp

# Load what people use first, so the first command is not the slow one
python3 -c 'import json,re,socket,subprocess'
runuser -u student -- man ls >/dev/null 2>&1; rm -rf /home/student/.cache
journalctl --rotate -q; journalctl --vacuum-time=1s -q
systemctl start --no-block terminal; sleep 14

echo 3 > /proc/sys/vm/drop_caches; echo 1 > /proc/sys/vm/compact_memory
reserve=$(cat /proc/sys/vm/lowmem_reserve_ratio)
echo 0 0 0 > /proc/sys/vm/lowmem_reserve_ratio     # let the fill reach the low 16 MB too
mount -o remount,size=95% /dev/shm
free=$(awk '/MemFree/{print int($2/1024)-6}' /proc/meminfo)
dd if=/dev/zero of=/dev/shm/zero bs=1M count="$free" 2>/dev/null; rm -f /dev/shm/zero
mount -o remount,size=50% /dev/shm
echo "$reserve" > /proc/sys/vm/lowmem_reserve_ratio; sleep 1
echo SNAP >&3

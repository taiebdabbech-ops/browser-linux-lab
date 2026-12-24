#!/bin/bash
# Creates the absolute links the packages expect. Runs once, inside the VM, so a
# build never writes through a link that points outside the root filesystem.
l(){ rm -rf "${2:?}"; ln -s "$1" "$2"; }
l /etc/groff /usr/share/groff/site-tmac; l /usr/sbin/rmt /etc/rmt
l /etc/environment /usr/lib/environment.d/99-environment.conf
for f in cryptdisks x11-common cryptdisks-early sudo hwclock; do l /dev/null /usr/lib/systemd/system/$f.service; done
rm -f /etc/systemd/system-generators/systemd-gpt-auto-generator; l /usr/bin/ip /usr/sbin/ip
rm -f /usr/lib/ssl/cert.pem; for f in private openssl.cnf certs; do l /etc/ssl/$f /usr/lib/ssl/$f; done
l /usr/share/zoneinfo/Etc/UTC /etc/localtime     # the page sets the real zone
l /proc/self/mounts /etc/mtab
ln -sf /usr/lib/systemd/system/multi-user.target /etc/systemd/system/default.target

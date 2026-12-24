#!/bin/bash
# Runs in a chroot during the build: accounts, permissions, host keys.
set -e
export PATH=/usr/sbin:/usr/bin LC_ALL=C.UTF-8
ldconfig
pwconv; grpconv
useradd -m -s /bin/bash -G sudo,adm,systemd-journal student
echo 'student:student' | chpasswd; echo 'root:root' | chpasswd
chown root:shadow /etc/shadow /etc/gshadow; chmod 640 /etc/shadow /etc/gshadow
chown root:shadow /usr/bin/chage /usr/bin/expiry /usr/sbin/unix_chkpwd
chmod 2755 /usr/bin/chage /usr/bin/expiry /usr/sbin/unix_chkpwd
chgrp crontab /usr/bin/crontab /var/spool/cron/crontabs; chmod 2755 /usr/bin/crontab; chmod 1730 /var/spool/cron/crontabs
chgrp messagebus /usr/lib/dbus-1.0/dbus-daemon-launch-helper; chmod 4754 /usr/lib/dbus-1.0/dbus-daemon-launch-helper
ssh-keygen -A -q
cp -a /etc/skel/. /root/
sed -i 's/^#force_color_prompt=yes/force_color_prompt=yes/' /home/student/.bashrc /root/.bashrc
touch /var/log/{wtmp,btmp,lastlog}; chgrp adm /var/log
python3 /tmp/make-practice-files.py /home/student/practice; chown -R student:student /home/student
python3 -m compileall -q /usr/lib/python3.12 >/dev/null 2>&1 || true   # compiling at run time is slow under emulation

#!/bin/bash
# Assembles the guest's root filesystem and packs it as an initramfs. Needs root (chroot, device files).
source "$(dirname "$0")/env.sh"
R=$W/rootfs; G=$ROOT/guest
rm -rf "${W:?}/rootfs"
mkdir -p "$R"/usr/{bin,sbin,lib}
for d in bin sbin lib; do ln -s "usr/$d" "$R/$d"; done

step "Unpacking packages"
# Pulled in as dependencies but useless here: package tools without a network, full Perl, duplicate libraries
skip='^(apt|gpgv|libapt-pkg.*|libdb5\.3.*|libcurl.*|librtmp1|libldap.*|libsasl2.*|perl|perl-modules.*|libperl5.*|ubuntu-keyring|gcc-14-base|libgdbm-compat4.*)$'
mkdir -p "$R/var/lib/dpkg/info"; : > "$W/status"
for deb in "$W"/apt/archives/*.deb; do
  read -r pkg arch multi < <(dpkg-deb --show --showformat='${Package} ${Architecture} ${Multi-Arch}\n' "$deb")
  [[ $pkg =~ $skip ]] && continue
  dpkg-deb --fsys-tarfile "$deb" | tar -x --keep-directory-symlink -C "$R" 2>/dev/null || true
  name=$pkg; [ "$multi" = same ] && name=$pkg:$arch
  dpkg-deb -c "$deb" | awk '{print $6}' | sed 's#^\./#/#; s#/$##; s#^$#/.#' > "$R/var/lib/dpkg/info/$name.list"
  { dpkg-deb -f "$deb" | sed '1a Status: install ok installed'; echo; } >> "$W/status"
done

cd "${R:?}"     # every path below is relative to the guest's root
cp "$W/status" var/lib/dpkg/status

step "Trimming"
rm -rf ./usr/share/{doc,locale,info,lintian,gitweb,bug,zsh,gcc,polkit-1,common-licenses,doc-base,menu,pixmaps,fish} \
  ./usr/lib/python3.12/{test,lib2to3,idlelib,ensurepip,tkinter,turtledemo,pydoc_data} \
  ./usr/lib/{udev,apt} ./usr/lib/systemd/{catalog,ukify,boot} ./usr/lib/i386-linux-gnu/{gconv,sasl2,pkcs11} \
  ./usr/lib/systemd/systemd-{networkd,resolved,timesyncd,homed,measure} ./etc/{apt,update-motd.d,legal} \
  ./usr/share/man/man{2,3,4,9}
find ./usr/share/man -mindepth 1 -maxdepth 1 -type d ! -name 'man*' -exec rm -rf {} +
find ./usr/share/vim/vim91/doc -type f -delete
find ./usr/share/man/man1 -name 'git-*' | grep -vE 'git-(init|add|commit|status|log|diff|branch|checkout|switch|merge|remote|push|pull|clone|reset|stash|tag|show|config|rebase|restore|rm|mv)\.1' | xargs -r rm -f
find ./usr/share/man/man1 -name 'perl*' -delete
find ./usr/share/man/man5 ./usr/share/man/man7 -name 'git*' -delete
find ./usr/lib/systemd -maxdepth 1 -name 'systemd-pcr*' -delete
find ./usr/lib/git-core -maxdepth 1 \( -name git -o -name 'git-remote-*' -o -name 'git-http-*' -o -name git-imap-send -o -name git-daemon -o -name git-shell -o -name git-sh-i18n--envsubst -o -name scalar \) -delete
find ./usr/bin -maxdepth 1 \( -name scalar -o -name git-shell -o -name perl5.38.2 -o -name cvtsudoers -o -name sudoreplay -o -name varlinkctl \
  -o -name networkctl -o -name kernel-install -o -name apt -o -name 'apt-*' \) -delete
for p in repart sysext confext creds cryptenroll cryptsetup firstboot; do rm -f "./usr/bin/systemd-$p"; done
rm -f ./usr/sbin/arpd ./usr/sbin/ip
for l in libgnutls libp11-kit libnettle libhogweed libtasn1 libssh.so libbrotli libnghttp2; do
  find ./usr/lib/i386-linux-gnu -maxdepth 1 -name "$l*" -delete
done
ln -s ../../bin/git usr/lib/git-core/git

step "Adding our tools and links"
install -m755 "$W"/tools/* usr/bin/; chmod 4755 usr/bin/ping
mkdir -p usr/share/nmap
cp "$W"/src/nmap/nmap-{services,protocols,rpc,service-probes,mac-prefixes,os-db} usr/share/nmap/
cp "$W/src/nano/doc/nano.1" "$W/src/tree/doc/tree.1" "$W/src/nmap/docs/nmap.1" usr/share/man/man1/
cp "$W/src/tcpdump/tcpdump.1.in" usr/share/man/man1/tcpdump.1
gzip -9f usr/share/man/man1/{nano,tree,nmap,tcpdump}.1
link(){ ln -sfn "$1" "usr/$2"; }
link vim.tiny bin/vi; link vim.tiny bin/vim; link gawk bin/awk; link less bin/pager; link nano bin/editor; link bash bin/sh
link nc.openbsd bin/nc; link nc.openbsd bin/netcat; link inetutils-telnet bin/telnet
for t in {ip,ip6}tables{,-save,-restore}; do link xtables-legacy-multi "sbin/$t"; done
for t in traceroute nslookup whois watch xxd hexdump cal time; do
  [ -e "usr/bin/$t" ] || [ -L "usr/bin/$t" ] || [ -e "usr/sbin/$t" ] || link busybox "bin/$t"
done

step "Accounts and settings"
cp usr/share/base-passwd/passwd.master etc/passwd; cp usr/share/base-passwd/group.master etc/group
printf 'crontab:x:101:\nmessagebus:x:102:\nsystemd-journal:x:103:\n_ssh:x:104:\n' >> etc/group
printf 'messagebus:x:100:102::/nonexistent:/usr/sbin/nologin\nsshd:x:101:65534::/run/sshd:/usr/sbin/nologin\n' >> etc/passwd
cp usr/share/openssh/sshd_config etc/ssh/sshd_config
rm -f ./etc/resolv.conf ./etc/machine-id ./etc/fstab ./usr/lib/python3.12/sitecustomize.py
: > etc/machine-id; : > etc/fstab; echo > usr/lib/python3.12/sitecustomize.py
tar -C "$G/overlay" -c --owner=0 --group=0 . | tar -x --keep-directory-symlink -C .
chmod 755 usr/local/sbin/* usr/bin/apt; ln -sf apt usr/bin/apt-get
chmod 440 etc/sudoers etc/sudoers.d/student; chmod 700 root
mkdir -p etc/default var/lib/systemd/linger
cp etc/locale.conf etc/default/locale; touch var/lib/systemd/linger/student

# Services: no device manager, no timers, our own units instead
units=etc/systemd/system; mkdir -p "$units/multi-user.target.wants"
for d in "$units"/{getty,sysinit,timers}.target.wants usr/lib/systemd/system/timers.target.wants; do
  [ -d "$d" ] && find "./$d" -type l -delete
done
find ./usr/lib/systemd/system/sysinit.target.wants \( -name 'systemd-udev*' -o -name 'systemd-hwdb*' -o -name 'systemd-firstboot*' \
  -o -name 'systemd-boot*' -o -name 'systemd-pcr*' -o -name 'systemd-tpm*' \) -delete
for u in lab-host lab-net lab-web lab-ssh terminal; do ln -sf "../$u.service" "$units/multi-user.target.wants/"; done
for u in ssh cron; do ln -sf "../../../../usr/lib/systemd/system/$u.service" "$units/multi-user.target.wants/"; done

device(){ [ -e "dev/$1" ] || mknod -m "$2" "dev/$1" c "$3" "$4"; }
device null 666 1 3; device zero 666 1 5; device random 666 1 8; device urandom 666 1 9; device console 600 5 1
mkdir -p tmp; cp "$G/configure.sh" "$G/make-practice-files.py" tmp/
chroot . /bin/bash /tmp/configure.sh
rm -f ./tmp/configure.sh ./tmp/make-practice-files.py

step "Checking that no program misses a library"
missing=$(for b in usr/bin/* usr/sbin/* usr/lib/systemd/systemd; do
  [ -L "$b" ] || chroot . /usr/bin/ldd "/$b" 2>/dev/null | grep 'not found' | sed "s#^#$b:#" || true
done)
[ -z "$missing" ] || { echo "$missing"; exit 1; }

step "Packing"; du -sh .
rm -rf "${W:?}/initramfs"; I=$W/initramfs; mkdir -p "$I"/{bin,dev,proc,sys,new}
cp usr/bin/busybox "$I/bin/"; ln -s busybox "$I/bin/sh"; mknod -m 600 "$I/dev/console" c 5 1
find . | cpio -o -H newc --quiet | gzip -1 > "$I/root.cpio.gz"
install -m755 "$G/init" "$I/init"
cd "${I:?}"; find . | cpio -o -H newc --quiet > "$W/initramfs.cpio"
ls -la "$W/initramfs.cpio"

#!/bin/bash
# A small 32-bit kernel: only the hardware v86 emulates, plus netfilter, namespaces, VLAN, MPLS.
source "$(dirname "$0")/env.sh"
K=$W/linux-source-$KERNEL
if [ ! -d "$K" ]; then
  step "Unpacking the kernel"; mkdir -p "$W/kdeb"; dpkg-deb -x "$W"/src/linux-source-*.deb "$W/kdeb"
  tar xf "$W"/kdeb/usr/src/linux-source-$KERNEL/linux-source-$KERNEL.tar.bz2 -C "$W"
fi
cd "$K"; step "Configuring"
make ARCH=i386 i386_defconfig >/dev/null
scripts/kconfig/merge_config.sh -m .config "$ROOT/kernel/config.fragment" >/dev/null
make ARCH=i386 olddefconfig >/dev/null; sed -i 's/=m$/=n/' .config      # no modules: nothing to load at boot
scripts/config --set-str SYSTEM_TRUSTED_KEYS "" --set-str SYSTEM_REVOCATION_KEYS "" -d WERROR
make ARCH=i386 olddefconfig >/dev/null
step "Compiling (10 to 20 minutes)"; make -s ARCH=i386 -j"$JOBS" KCFLAGS=-Wno-error bzImage
cp arch/x86/boot/bzImage "$W/bzImage"; ls -la "$W/bzImage"

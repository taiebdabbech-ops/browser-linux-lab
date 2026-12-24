#!/bin/bash
# Downloads the guest's 32-bit packages, and the sources of what we compile ourselves.
source "$(dirname "$0")/env.sh"
A=$W/apt; mkdir -p "$A"/{lists,archives}/partial "$W/src"; : > "$A/status"
key="signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg"
for s in noble noble-updates noble-security; do
  echo "deb [arch=i386 $key] $MIRROR $s main universe"; echo "deb-src [$key] $MIRROR $s main universe"
done > "$A/sources.list"
cat > "$A/conf" <<E
APT::Architecture "i386"; APT::Architectures { "i386"; };
APT::Install-Recommends "false"; APT::Sandbox::User "root";
Dir::Etc::sourcelist "$A/sources.list"; Dir::Etc::sourceparts "-";
Dir::State::status "$A/status"; Dir::State::lists "$A/lists"; Dir::Cache::archives "$A/archives";
Dir::Cache::pkgcache ""; Dir::Cache::srcpkgcache "";
E
export APT_CONFIG=$A/conf
step "Guest packages"; apt-get update -qq
apt-get install -y -qq --download-only $(grep -v '^#' "$ROOT/guest/packages.txt") >/dev/null
ls "$A"/archives/*.deb | wc -l
step "Sources"; cd "$W/src"
apt-get source -qq --download-only nmap tcpdump libpcap nano tree curl iputils liblinear
apt-get download -qq linux-source-$KERNEL:all 2>/dev/null || apt-get download -qq linux-source-$KERNEL
ls

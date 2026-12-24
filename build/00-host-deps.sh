#!/bin/bash
# Build tools for the host: Ubuntu 24.04, as root (the CI container, or a throwaway VM).
source "$(dirname "$0")/env.sh"
export DEBIAN_FRONTEND=noninteractive
dpkg --add-architecture i386
apt-get update -qq
apt-get install -y -qq --no-install-recommends ca-certificates curl cpio zstd bc bison flex make gcc g++ gcc-multilib g++-multilib \
  xz-utils bzip2 patch python3 libelf-dev libssl-dev dpkg-dev autoconf automake libtool pkg-config file kmod rsync \
  libncurses-dev:i386 libssl-dev:i386 libpcre2-dev:i386 libcap-dev:i386

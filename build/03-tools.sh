#!/bin/bash
# Tools Ubuntu no longer ships for 32-bit (nmap, tcpdump, nano, tree, ping), and a lean curl.
source "$(dirname "$0")/env.sh"
S=$W/src; T=$W/tools; mkdir -p "$T"; cd "$S"
export CC="gcc -m32" CXX="g++ -m32" CFLAGS="-O2 -march=i686 -msse2" CXXFLAGS="-O2 -march=i686 -msse2"
H=--host=i686-linux-gnu
unpack(){ rm -rf "${S:?}/${2:?}"; mkdir "$2"; tar xf "$1"_*.orig.tar.?z* -C "$2" ${3:-}; }
quiet(){ "$@" >> "$W/tools.log" 2>&1 || { tail -30 "$W/tools.log"; exit 1; }; }
: > "$W/tools.log"

step libpcap; rm -f ./*.asc; unpack libpcap libpcap --strip=1
(cd libpcap; quiet ./configure $H --disable-shared --without-libnl --disable-dbus --disable-rdma --disable-usb --disable-bluetooth; quiet make -j"$JOBS")
step tcpdump; unpack tcpdump tcpdump --strip=1
(cd tcpdump; quiet ./configure $H --without-crypto --disable-smb; quiet make -j"$JOBS")
step nano; unpack nano nano --strip=1
(cd nano; quiet ./configure $H --disable-nls --disable-libmagic; quiet make -j"$JOBS")
step tree; unpack tree tree --strip=1
(cd tree; quiet make CC="$CC" LDFLAGS="-s -m32")
step curl; unpack curl curl --strip=1
(cd curl; export PKG_CONFIG_LIBDIR=/usr/lib/i386-linux-gnu/pkgconfig; quiet ./configure $H --with-openssl --disable-shared --disable-ldap --disable-ldaps --without-librtmp --without-libssh2 \
  --without-libssh --without-nghttp2 --without-brotli --without-zstd --without-libpsl --without-libidn2 --disable-manual --with-ca-bundle=/etc/ssl/certs/ca-certificates.crt; quiet make -j"$JOBS")
step "ping, tracepath"; unpack iputils iputils --strip=1
(cd iputils; cat > config.h <<'E'
#define _GNU_SOURCE 1
#define PACKAGE_NAME "iputils"
#define PACKAGE_VERSION "20240117"
#define IPUTILS_VERSION(f) "%s from iputils 20240117\n", f
#define IPUTILS_CONFIGS "libcap: yes"
#define HAVE_LIBCAP 1
#define HAVE_GETRANDOM 1
#define HAVE_ERROR_H 1
#define HAVE___FPENDING 1
#define USE_SYSFS 1
E
touch git-version.h; f="$CFLAGS -include config.h -I. -Iping"
quiet $CC $f ping/*.c iputils_common.c md5.c -lcap -lresolv -lm -o ping32; quiet $CC $f tracepath.c iputils_common.c -o tracepath32)
step nmap; unpack liblinear liblinear --strip=1; unpack nmap nmap
(cd liblinear; cp "$ROOT/build/blas-shim.c" .; quiet $CXX $CXXFLAGS -c linear.cpp tron.cpp; quiet $CC $CFLAGS -c blas-shim.c; ar rcs liblinear.a linear.o tron.o blas-shim.o)
(cd nmap; export CPPFLAGS="-I$S/libpcap -I$S/liblinear"
 quiet ./configure $H --without-liblua --without-zenmap --without-ndiff --without-nping --without-ncat --without-libz --without-libssh2 --without-openssl --with-libpcap="$S/libpcap" --with-liblinear="$S/liblinear" --prefix=/usr
 sed -i "s#^LIBPCAPDIR = .*#LIBPCAPDIR = $S/libpcap#; s#^LIBS = .*-lnsock.*#LIBS = -lnsock -lnbase -lpcre2-8 $S/libpcap/libpcap.a libnetutil/libnetutil.a ./libdnet-stripped/src/.libs/libdnet.a $S/liblinear/liblinear.a#" Makefile
 quiet make -j"$JOBS" nmap)
install -s nmap/nmap tcpdump/tcpdump nano/src/nano tree/tree curl/src/curl "$T/"; install -s iputils/ping32 "$T/ping"; install -s iputils/tracepath32 "$T/tracepath"
ls -la "$T"

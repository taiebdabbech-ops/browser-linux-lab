#!/bin/bash
# The BIOS images v86 boots with, from the same v86 commit as the npm package, checked by hash.
source "$(dirname "$0")/env.sh"; cd "$W"
for f in seabios vgabios; do
  [ -f "$f.bin" ] || curl -fsSL -o "$f.bin" "https://raw.githubusercontent.com/copy/v86/3d290f2/bios/$f.bin"
done
sha256sum -c <<'E'
73e3f359102e3a9982c35fce98eb7cd08f18303ac7f1ba6ebfbe6cdc1c244d98  seabios.bin
a4bc0d80cc3ca028c73dafa8fee396b8d054ce87ebd8abfbd31b06b437607880  vgabios.bin
E
touch seabios.bin vgabios.bin

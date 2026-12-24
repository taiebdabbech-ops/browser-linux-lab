#!/bin/bash
# Compresses the snapshot and puts the website together in dist/.
source "$(dirname "$0")/env.sh"
step "Compressing (1 to 2 minutes)"
zstd -q -f --ultra -20 --long=27 -T0 "$W/state.bin" -o "$W/state.zst"

step "Site"
rm -rf "${ROOT:?}/dist"; S=$ROOT/dist; M=$ROOT/node_modules
mkdir -p "$S"/{lib,machine}; cp -r "$ROOT/web/." "$S/"
cp "$M"/v86/build/{libv86.js,v86.wasm} "$M"/@xterm/xterm/{lib/xterm.js,css/xterm.css} \
  "$M/@xterm/addon-fit/lib/addon-fit.js" "$M/@xterm/addon-serialize/lib/addon-serialize.js" "$S/lib/"
cp "$ROOT/THIRD-PARTY.md" "$S/"
awk -F': ' '/^Package:/{p=$2} /^Source:/{s=" (source: " $2 ")"} /^Version:/{v=$2} /^$/{print p, v s; s=""}' "$W/status" > "$S/PACKAGES.txt"

# Several parts: real progress on screen, and a retry costs 13 MB, not everything
split -b 13M -d -a 1 --additional-suffix=.bin "$W/state.zst" "$S/machine/part"
node - "$W" "$S" <<'JS'
const fs = require('fs'), [, , W, S] = process.argv;
const id = require('crypto').createHash('sha256').update(fs.readFileSync(`${W}/state.zst`)).digest('hex').slice(0, 16);
const parts = fs.readdirSync(`${S}/machine`).sort().map(f => ({ file: `machine/${f}`, bytes: fs.statSync(`${S}/machine/${f}`).size }));
const machine = { id, parts, greeting: fs.readFileSync(`${W}/greeting.txt`, 'utf8') };
fs.writeFileSync(`${S}/machine/info.js`, `/* Which machine to download, and what its screen showed when it was saved. */\nconst MACHINE=${JSON.stringify(machine, null, 1)};\n`);
JS
du -sh "$S"; ls "$S" "$S/machine"

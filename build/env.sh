# Shared settings. Everything generated goes to $W and is safe to delete.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
W=${W:-$ROOT/work}
MIRROR=${MIRROR:-http://archive.ubuntu.com/ubuntu}
JOBS=${JOBS:-$(nproc)}
KERNEL=6.8.0
mkdir -p "$W"
step(){ printf '\n== %s\n' "$*"; }

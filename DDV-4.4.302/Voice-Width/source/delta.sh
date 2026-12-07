#!/bin/bash
set -euo pipefail
cd /work/ddv-width
mkdir -p delta
cp SHA256SUMS delta/Width.sha256
for part in boot vbmeta; do
 zstd -q -f -3 --long=30 --patch-from="/work/ddv-cvp1/$part.img" "$part.img" -o "delta/Width-$part.zst"
done
(cd delta; sha256sum Width-*.zst >Width-patches.sha256)

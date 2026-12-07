#!/bin/bash
set -euo pipefail
cd /work/ddv-cvp4
mkdir -p delta
cp SHA256SUMS delta/CVP.sha256
for part in boot vbmeta; do
 zstd -q -f -3 --long=30 --patch-from="/work/ddv-cvp1/$part.img" "$part.img" -o "delta/CVP-$part.zst"
done
(cd delta; sha256sum CVP-*.zst >CVP-patches.sha256)

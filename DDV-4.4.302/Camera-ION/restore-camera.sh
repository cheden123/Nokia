#!/bin/bash
# Run with a SingleMic vendor, the Voice-CVP v4 boot/vbmeta pair and a NEW output directory.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
single=$(realpath "$1")
cvp=$(realpath "$2")
out=$3
(cd "$single"; sha256sum -c "$here/VENDOR.sha256")
(cd "$cvp"; sha256sum -c "$here/CVP.sha256")
(cd "$here"; sha256sum -c camera-patches.sha256)
mkdir "$out"
for n in vendor vbmeta; do
 base=$cvp
 if [ "$n" = vendor ]; then base=$single; fi
 zstd -q -d --long=30 --patch-from="$base/$n.img" "$here/camera-$n.zst" -o "$out/$n.img"
done
(cd "$out"; sha256sum -c "$here/SHA256SUMS")
cp "$here/SHA256SUMS" "$out/"

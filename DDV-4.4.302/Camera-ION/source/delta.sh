#!/bin/bash
set -euo pipefail
cd /work/ddv-camera
prev=/work/ddv-cvp4
mkdir -p delta
cp "$prev/VENDOR.sha256" delta/
cp "$prev/SHA256SUMS" delta/CVP.sha256
cp SHA256SUMS restore-camera.sh delta/
for n in vendor vbmeta; do
 zstd -q -f -3 --long=30 --patch-from="$prev/$n.img" "$n.img" -o "delta/camera-$n.zst"
done
(cd delta; sha256sum camera-*.zst >camera-patches.sha256)
tmp=$(mktemp -d)
bash delta/restore-camera.sh /work/ddv-cvp1 "$prev" "$tmp/result"
for n in vendor vbmeta; do cmp "$tmp/result/$n.img" "$n.img"; done
echo 'Reconstructed vendor and vbmeta match byte for byte.'

#!/bin/bash
set -euo pipefail
base=/work/check44302
mkdir -p delta
(cd "$base"; sha256sum boot.img vendor.img vbmeta.img system.img dtbo.img) >delta/BASE.sha256
for variant in SingleMic Diagnostic Primary; do
 case $variant in
 SingleMic) src=/work/ddv-cvp1;;
 Diagnostic) src=/work/ddv-voice-diag;;
 Primary) src=/work/voice-ddv/test.9MgM;;
 esac
 (cd "$src"; sha256sum boot.img vendor.img vbmeta.img) >delta/$variant.sha256
 for part in boot vendor vbmeta; do
  if [[ "$variant" == Primary && "$part" == boot ]]; then cmp "$base/boot.img" "$src/boot.img"; continue; fi
  f=delta/$variant-$part.zst
  echo "$f"
  zstd -q -f -3 --long=30 --patch-from="$base/$part.img" "$src/$part.img" -o "$f"
  zstd -q -d --long=30 --patch-from="$base/$part.img" "$f" -c | cmp "$src/$part.img" -
  du -h "$f"
 done
done
(cd delta; sha256sum *.zst >PATCHES.sha256)

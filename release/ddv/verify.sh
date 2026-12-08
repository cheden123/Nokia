#!/bin/bash
set -euo pipefail
cd /work/ddv-final/rc
base=/work/ddv-video21
fp=android.hardware.biometrics.fingerprint-service.lineage
cmp boot.img "$base/boot.img"
cmp dtbo.img "$base/dtbo.img"
python3 "$base/tools/check-labels.py" "$base/vendor.img" vendor.img
for part in system vendor; do
 path=/system/build.prop
 if [ "$part" = vendor ]; then path=/bin/hw/$fp; fi
 for side in old new; do
  dir=.
  if [ "$side" = old ]; then dir="$base"; fi
  debugfs -R "cat $path" "$dir/$part.img" >"$part.$side"
  debugfs -R "ea_get -f $part.$side.label $path security.selinux" "$dir/$part.img"
 done
 cmp "$part.old.label" "$part.new.label"
done
cmp vendor.new ../"$fp"
grep -aFq 'DDV fingerprint HAL unavailable' vendor.new
diff <(readelf -d vendor.old|grep NEEDED) <(readelf -d vendor.new|grep NEEDED)
test -z "$(comm -13 <(nm -D --undefined-only vendor.old|sort) <(nm -D --undefined-only vendor.new|sort))"
cmp -n "$(stat -c%s system.old)" system.old system.new
grep -x 'persist.sys.pixelprops.gms=false' system.new
test "$(wc -l <SHA256SUMS)" -eq 5
sha256sum --strict -c SHA256SUMS

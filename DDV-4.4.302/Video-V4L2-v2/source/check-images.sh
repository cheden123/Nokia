#!/bin/bash
set -euo pipefail
src=$(dirname "$(realpath "${BASH_SOURCE[0]}")")
cd /work/ddv-video21
python3 "$src/check-labels.py" ../ddv-video/vendor.img vendor.img
sha256sum -c SHA256SUMS
sha256sum -c BOOT.sha256
(cd /work/ddv-video; sha256sum -c /work/ddv-video21/VIDEO-V1.sha256)
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
for a in arm arm64; do
 lib=lib
 if [ "$a" = arm64 ]; then lib=lib64; fi
 for m in libgrallocutils libOmxVdec libOmxVenc; do
  n="/$lib/$m.so"
  debugfs -R "cat $n" ../ddv-video/vendor.img 2>/dev/null >"$tmp"
  test -s "$tmp"
  debugfs -R "cat $n" vendor.img 2>/dev/null | cmp "$a/$m.so" -
  debugfs -R "stat $n" vendor.img 2>/dev/null | grep 'Mode:  0644'
  diff <(nm -D --defined-only "$tmp" | awk '{print $2,$3}' | sort) <(nm -D --defined-only "$a/$m.so" | awk '{print $2,$3}' | sort)
  diff <(readelf -d "$tmp" | grep NEEDED) <(readelf -d "$a/$m.so" | grep NEEDED)
  test -z "$(comm -13 <(nm -D --undefined-only "$tmp"|sort) <(nm -D --undefined-only "$a/$m.so"|sort))"
  sha256sum "$a/$m.so"
 done
done
echo 'Both ABIs: exports and dependencies match, no new imports. Contents, mode and SELinux labels checked.'

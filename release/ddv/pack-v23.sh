#!/bin/bash
# Run in the same WSL build environment as pack.sh after building v2.2.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
cd /work/ddv-final
mkdir rc23
debugfs -R 'cat /lib64/hw/fingerprint.sdm660.so' rc/vendor.img >rc23/original.so
python3 "$p/fix-ddv-id.py" rc23/original.so rc23/fixed.so
readelf -Wr rc23/fixed.so | grep '3d1c0 .*22379'
sed -e 's/^cd rc$/cd rc23/' \
    -e '/^replace vendor.img /a replace vendor.img /lib64/hw/fingerprint.sdm660.so fixed.so 0644 0' \
    "$p/pack.sh" >pack23.sh
grep -qx 'cd rc23' pack23.sh
bash pack23.sh
sed 's@ddv-final/rc$@ddv-final/rc23@' "$p/verify.sh" | bash
debugfs -R 'cat /lib64/hw/fingerprint.sdm660.so' rc23/vendor.img | cmp rc23/fixed.so -
cmp rc23/system.new rc/system.new
# Reuse the exact v2.2 system image, including ext4 timestamps.
mkdir rc23/matched
cd rc23/matched
for n in boot dtbo vendor; do ln -s "../$n.img" "$n.img"; done
ln -s ../../rc/system.img system.img
export PATH=/tmp/evo-out/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin
key=/tmp/evo-ddv/external/avb/test/data/testkey_rsa4096.pem
source <(sed -n '/^avbtool make_vbmeta_image/,$p' ../../pack23.sh)
sha256sum --strict -c SHA256SUMS

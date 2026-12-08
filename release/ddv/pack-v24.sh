#!/bin/bash
# Run in WSL with the verified v2.3 image set as first argument.
set -euo pipefail
export PATH=/tmp/evo-out/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin
p=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$1")
out=$2
(cd "$base"; sha256sum --strict -c "$p/SHA256SUMS-v2.3")
mkdir "$out"
cd "$out"
for n in boot dtbo system; do cp -L --reflink=auto "$base/$n.img" .; done
cp -L --reflink=auto "$base/vendor.img" .
avbtool erase_footer --image vendor.img
path=/etc/init/hw/init.qcom.usb.rc
debugfs -R "cat $path" vendor.img >original.rc
python3 "$p/usb-v24.py" original.rc init.qcom.usb.rc
debugfs -R 'cat /system/etc/selinux/plat_property_contexts' system.img >plat.context
debugfs -R 'cat /etc/selinux/vendor_property_contexts' vendor.img >vendor.context
test -s plat.context && test -s vendor.context || exit 1
host_init_verifier --property-contexts=plat.context --property-contexts=vendor.context init.qcom.usb.rc
python3 "$p/test-usb-v24.py" original.rc init.qcom.usb.rc
# Reuse the checked metadata-preserving replacement and DDV AVB parameters.
source <(sed -n '/^replace(){/,/^}/p' "$p/pack.sh")
replace vendor.img "$path" init.qcom.usb.rc 0644 0
e2fsck -fn vendor.img
key=/tmp/evo-ddv/external/avb/test/data/testkey_rsa4096.pem
source <(sed -n '/^avbtool add_hashtree_footer --image vendor.img/,$p' "$p/pack.sh")
sha256sum --strict -c SHA256SUMS
for n in boot dtbo system; do cmp "$base/$n.img" "$n.img"; done
for f in /lib64/hw/fingerprint.sdm660.so /bin/hw/android.hardware.biometrics.fingerprint-service.lineage; do
    debugfs -R "cat $f" "$base/vendor.img" >before.bin
    test -s before.bin
    debugfs -R "cat $f" vendor.img | cmp before.bin -
done

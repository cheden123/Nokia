#!/bin/bash
set -euo pipefail
export PATH=/tmp/evo-out/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin
cd /work/ddv-final
base=/work/ddv-video21
mkdir -p rc
cd rc
for n in boot dtbo system vendor; do test ! -L "$n.img"; cp -L --reflink=auto "$base/$n.img" "$n.img"; done
for n in system vendor; do avbtool erase_footer --image "$n.img"; done
fp=android.hardware.biometrics.fingerprint-service.lineage
debugfs -R 'cat /system/build.prop' system.img >build.prop
test -s build.prop
if grep -q '^persist.sys.pixelprops.gms=' build.prop; then exit 1; fi
printf '\n# DDV: keep the actual Android SDK for Google Play services.\npersist.sys.pixelprops.gms=false\n' >>build.prop
replace(){
 local img=$1 path=$2 file=$3 mode=$4 gid=$5
 : >label
 debugfs -R "ea_get -f label $path security.selinux" "$img"
 test -s label
 debugfs -R "stat $path" "$img" 2>/dev/null | grep 'Links: 1 '
 debugfs -w -R "rm $path" "$img"
 debugfs -w -R "write $file $path" "$img"
 debugfs -w -R "set_inode_field $path mode 010$mode" "$img"
 debugfs -w -R "set_inode_field $path gid $gid" "$img"
 debugfs -w -R "ea_set -f label $path security.selinux" "$img"
 : >actual
 debugfs -R "ea_get -f actual $path security.selinux" "$img"
 cmp label actual
 debugfs -R "cat $path" "$img" 2>/dev/null | cmp "$file" -
 debugfs -R "stat $path" "$img" 2>/dev/null | grep "Mode:  $mode"
 debugfs -R "stat $path" "$img" 2>/dev/null | grep -E "User: +0 +Group: +$gid "
}
replace system.img /system/build.prop build.prop 0600 0
replace vendor.img /bin/hw/$fp ../$fp 0755 2000
for n in system vendor; do e2fsck -fn "$n.img"; done
key=/tmp/evo-ddv/external/avb/test/data/testkey_rsa4096.pem
avbtool add_hashtree_footer --image system.img --partition_name system --partition_size 3221225472 --hash_algorithm sha256 --salt cfec86abd6875adcb312170b9d288b037ec9161864c5ae2b9129616804cfd96f --prop com.android.build.system.os_version:15 --prop com.android.build.system.fingerprint:Nokia/lineage_DDV/DDV:15/BP1A.250505.005/eng.androi.20261207.183455:userdebug/release-keys --prop com.android.build.system.security_patch:2026-11-01
avbtool add_hashtree_footer --image vendor.img --partition_name vendor --partition_size 805306368 --hash_algorithm sha256 --salt cfec86abd6875adcb312170b9d288b037ec9161864c5ae2b9129616804cfd96f --prop com.android.build.vendor.os_version:15 --prop com.android.build.vendor.fingerprint:Nokia/lineage_DDV/DDV:15/BP1A.250505.005/eng.androi.20261207.183455:userdebug/release-keys --prop com.android.build.vendor.security_patch:2022-10-01
avbtool make_vbmeta_image --output vbmeta.img --algorithm SHA256_RSA4096 --key "$key" --flags 3 --padding_size 4096 --include_descriptors_from_image boot.img --include_descriptors_from_image dtbo.img --include_descriptors_from_image system.img --include_descriptors_from_image vendor.img
avbtool verify_image --image vbmeta.img --key "$key"
sha256sum boot.img dtbo.img system.img vendor.img vbmeta.img >SHA256SUMS.tmp
mv SHA256SUMS.tmp SHA256SUMS

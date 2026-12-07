#!/bin/bash
set -euo pipefail
cd /work/ddv-camera
export PATH=/tmp/evo-out/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin
prev=/work/ddv-cvp4
(cd "$prev"; sha256sum -c SHA256SUMS; sha256sum -c VENDOR.sha256)
for n in boot system dtbo; do ln -sfn "$prev/$n.img" "$n.img"; done
cp --reflink=auto "$prev/vendor.img" vendor.img
avbtool erase_footer --image vendor.img
printf 'u:object_r:same_process_hal_file:s0\0' >label
for bits in 32 64; do
 a=arm; lib=lib
 if [ "$bits" = 64 ]; then a=arm64; lib=lib64; fi
 n=/$lib/hw/gralloc.sdm660.so
 f=$a/gralloc.sdm660.so
 debugfs -R "cat $n" vendor.img 2>/dev/null >"old$bits.so"
 for b in "old$bits.so" "$f"; do
  { readelf -d "$b"|grep NEEDED; nm -D --defined-only "$b"|awk '{print $2,$3}'|sort; } >"$b.abi"
 done
 diff -u "old$bits.so.abi" "$f.abi"
 grep -aq 'legacy ION cache operation' "$f"
 debugfs -w -R "rm $n" vendor.img
 debugfs -w -R "write $f $n" vendor.img
 debugfs -w -R "set_inode_field $n mode 0100644" vendor.img
 debugfs -w -R "ea_set -f label $n security.selinux" vendor.img
 debugfs -R "ea_get -f actual$bits $n security.selinux" vendor.img
 cmp label "actual$bits"
 debugfs -R "cat $n" vendor.img 2>/dev/null |cmp "$f" -
 debugfs -R "stat $n" vendor.img 2>/dev/null |grep 'security.selinux (36).*same_process_hal_file'
done
for n in /etc/selinux/precompiled_sepolicy /etc/mixer_paths.xml /etc/audio_platform_info_intcodec.xml /build.prop /lib/hw/audio.primary.sdm660.so /lib64/hw/audio.primary.sdm660.so; do
 debugfs -R "cat $n" "$prev/vendor.img" 2>/dev/null >baseline
 test -s baseline
 debugfs -R "cat $n" vendor.img 2>/dev/null |cmp baseline -
done
e2fsck -fn vendor.img
avbtool add_hashtree_footer --image vendor.img --partition_name vendor --partition_size 805306368 --hash_algorithm sha256 --salt cfec86abd6875adcb312170b9d288b037ec9161864c5ae2b9129616804cfd96f --prop com.android.build.vendor.os_version:15 --prop com.android.build.vendor.fingerprint:Nokia/lineage_DDV/DDV:15/BP1A.250505.005/eng.androi.20261207.183455:userdebug/release-keys --prop com.android.build.vendor.security_patch:2022-10-01
key=/tmp/evo-ddv/external/avb/test/data/testkey_rsa4096.pem
avbtool make_vbmeta_image --output vbmeta.img --algorithm SHA256_RSA4096 --key "$key" --flags 3 --padding_size 4096 --include_descriptors_from_image boot.img --include_descriptors_from_image dtbo.img --include_descriptors_from_image system.img --include_descriptors_from_image vendor.img
avbtool verify_image --image vbmeta.img --key "$key"
sha256sum vendor.img vbmeta.img > SHA256SUMS

for dir in "$prev" .; do avbtool info_image --image "$dir/vbmeta.img"|awk '/^    [A-Za-z].* descriptor:/{skip=0} /Partition Name: *vendor$/{skip=1} !skip && /Partition Name:|Root Digest:|Digest:|Flags:/{print}' >"$dir/camera-check.info"; done
diff -u "$prev/camera-check.info" camera-check.info
sha256sum boot.img >BOOT.sha256

#!/bin/bash
set -euo pipefail
cd /work/ddv-voice-diag
O=/tmp/evo-out
export PATH="$O/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin"
v=$O/target/product/DDV/vendor/etc/selinux
base=/work/check44302
fix=/work/voice-ddv/test.9MgM
cmp original.policy "$v/precompiled_sepolicy"
sepolicy-analyze original.policy permissive | sort > old.domains
sepolicy-analyze diagnostic.policy permissive | sort > new.domains
cmp old.domains new.domains
ln -sfn "$base/system.img" system.img
ln -sfn "$base/dtbo.img" dtbo.img
python3 - <<'PY'
import zlib,shlex,subprocess as sp
from pathlib import Path as P
def unpack(img,out):
 return shlex.split(sp.check_output(['unpack_bootimg','--boot_img',img,'--out',out,'--format=mkbootimg'],text=True))
args=unpack('/work/check44302/boot.img','origboot')
z=zlib.decompressobj(31)
z.decompress(P('origboot/kernel').read_bytes())
assert z.eof and z.unused_data.startswith(bytes.fromhex('d00dfeed'))
g=P('obj/arch/arm64/boot/Image.gz').read_bytes()
raw=zlib.decompress(g,31)
assert raw==P('obj/arch/arm64/boot/Image').read_bytes()
for x in (b'DDVVOICE-v1',b'start_timeout',b'pcm_start_result',b'ddv_voice'):
 assert x in raw,x
P('diag-kernel').write_bytes(g+z.unused_data)
args[args.index('--kernel')+1]='diag-kernel'
sp.run(['mkbootimg',*args,'--output','boot.img'],check=True)
PY
avbtool add_hash_footer --image boot.img --partition_name boot --partition_size 67108864 --hash_algorithm sha256 --salt "$(sha256sum diag-kernel | cut -d' ' -f1)" --prop com.android.build.boot.os_version:15 --prop com.android.build.boot.fingerprint:Nokia/lineage_DDV/DDV:15/BP1A.250505.005/eng.androi.20261207.183455:userdebug/release-keys
unpack_bootimg --boot_img boot.img --out checkboot --format=mkbootimg | sed s/checkboot/origboot/g > new.args
unpack_bootimg --boot_img "$base/boot.img" --out origboot --format=mkbootimg > orig.args
cmp new.args orig.args
cmp checkboot/ramdisk origboot/ramdisk
cmp checkboot/kernel diag-kernel
cp "$fix/vendor.img" vendor.img
avbtool erase_footer --image vendor.img
printf 'u:object_r:vendor_configs_file:s0\0' > label
for n in vendor_sepolicy.cil precompiled_sepolicy; do
 p=/etc/selinux/$n
 f=$n
 if [ "$n" = precompiled_sepolicy ]; then f=diagnostic.policy; fi
 debugfs -R "cat $p" vendor.img 2>/dev/null | cmp "$v/$n" -
 printf 'rm %s\nwrite %s %s\nset_inode_field %s mode 0100644\nea_set -f label %s security.selinux\n' "$p" "$f" "$p" "$p" "$p" | debugfs -w vendor.img
 debugfs -R "cat $p" vendor.img 2>/dev/null | cmp "$f" -
 debugfs -R "stat $p" vendor.img >stat.txt
 grep 'Mode: *0644' stat.txt
 grep 'User: *0 *Group: *0' stat.txt
 grep 'security.selinux .*vendor_configs_file' stat.txt
done
for p in /lib/hw/audio.primary.sdm660.so /lib64/hw/audio.primary.sdm660.so /build.prop; do
 debugfs -R "cat $p" vendor.img 2>/dev/null >checkfile
 test -s checkfile
 debugfs -R "cat $p" "$fix/vendor.img" 2>/dev/null | cmp checkfile -
 sha256sum checkfile
done
e2fsck -fn vendor.img
avbtool add_hashtree_footer --image vendor.img --partition_name vendor --partition_size 805306368 --hash_algorithm sha256 --salt cfec86abd6875adcb312170b9d288b037ec9161864c5ae2b9129616804cfd96f --prop com.android.build.vendor.os_version:15 --prop com.android.build.vendor.fingerprint:Nokia/lineage_DDV/DDV:15/BP1A.250505.005/eng.androi.20261207.183455:userdebug/release-keys --prop com.android.build.vendor.security_patch:2022-10-01
key=/tmp/evo-ddv/external/avb/test/data/testkey_rsa4096.pem
avbtool make_vbmeta_image --output vbmeta.img --algorithm SHA256_RSA4096 --key "$key" --flags 3 --padding_size 4096 --include_descriptors_from_image boot.img --include_descriptors_from_image dtbo.img --include_descriptors_from_image system.img --include_descriptors_from_image vendor.img
avbtool verify_image --image vbmeta.img --key "$key"
sha256sum boot.img vendor.img vbmeta.img > SHA256SUMS


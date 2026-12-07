#!/bin/bash
set -euo pipefail
cd /work/ddv-cvp1
O=/tmp/evo-out
export PATH="$O/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin"
v=$O/target/product/DDV/vendor/etc/selinux
base=/work/check44302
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
for x in (b'DDVVOICE-v2',b'topology_rx_tx',b'sent_channels_rx_tx',b'start_timeout',b'pcm_start_result',b'ddv_voice'):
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
echo "bb388c1400988d8d7d9679b29aadbb239dd4897fce0816c33b765b1cf477ab6b  evo.img" | sha256sum -c -
cp evo.img vendor.img
: >modules.sha256
avbtool erase_footer --image vendor.img
printf 'u:object_r:vendor_file:s0\0' > label
base=/work/ddv-cvp1/hal
for d in lib lib64; do
 n=/$d/hw/audio.primary.sdm660.so
 f=$base$n
 /usr/sbin/debugfs -R "cat $n" vendor.img 2>/dev/null > "$d.old"
 strings "$f" | grep "DDV cellular single mic"
 strings "$f" | grep "DDV primary voice capture: handset-mic"
 strings "$f" | grep 'DDV primary voice capture: rate='
 for x in "$f" "$d.old"; do
  { readelf -h "$x" | grep -E 'Class:|Machine:'; readelf -d "$x" | grep -E 'NEEDED|SONAME' | cut -c18- | sort; nm -D --defined-only "$x" | awk '{print $2,$3}' | sort; } > "$d.tmp"
  if [ "$x" = "$f" ]; then cp "$d.tmp" "$d.abi"; else diff -u "$d.abi" "$d.tmp"; fi
 done
 printf 'rm %s\nwrite %s %s\nset_inode_field %s mode 0100644\nea_set -f label %s security.selinux\n' "$n" "$f" "$n" "$n" "$n" | /usr/sbin/debugfs -w vendor.img >/dev/null 2>debug.log
 /usr/sbin/debugfs -R "cat $n" vendor.img 2>/dev/null | cmp "$f" -
 /usr/sbin/debugfs -R "stat $n" vendor.img 2>/dev/null | grep 'security.selinux (26).*vendor_file'
 sha256sum "$f" >> modules.sha256
done
/usr/sbin/debugfs -R 'cat /build.prop' vendor.img 2>/dev/null | grep -E 'compr_voip.enable|voice.path.for.pcm.voip'
for n in /etc/selinux/precompiled_sepolicy /etc/selinux/vendor_sepolicy.cil /etc/mixer_paths.xml /etc/audio_platform_info_intcodec.xml /build.prop; do
 debugfs -R "cat $n" evo.img 2>/dev/null >baseline
 test -s baseline
 debugfs -R "cat $n" vendor.img 2>/dev/null | cmp baseline -
done
for n in evo/acdbdata/MTP/*.acdb evo/acdbdata/adsp_avs_config.acdb; do
 debugfs -R "cat /etc/${n#evo/}" vendor.img 2>/dev/null | cmp "$n" -
done
e2fsck -fn vendor.img
avbtool add_hashtree_footer --image vendor.img --partition_name vendor --partition_size 805306368 --hash_algorithm sha256 --salt cfec86abd6875adcb312170b9d288b037ec9161864c5ae2b9129616804cfd96f --prop com.android.build.vendor.os_version:15 --prop com.android.build.vendor.fingerprint:Nokia/lineage_DDV/DDV:15/BP1A.250505.005/eng.androi.20261207.183455:userdebug/release-keys --prop com.android.build.vendor.security_patch:2022-10-01
key=/tmp/evo-ddv/external/avb/test/data/testkey_rsa4096.pem
avbtool make_vbmeta_image --output vbmeta.img --algorithm SHA256_RSA4096 --key "$key" --flags 3 --padding_size 4096 --include_descriptors_from_image boot.img --include_descriptors_from_image dtbo.img --include_descriptors_from_image system.img --include_descriptors_from_image vendor.img
avbtool verify_image --image vbmeta.img --key "$key"
sha256sum boot.img vendor.img vbmeta.img > SHA256SUMS


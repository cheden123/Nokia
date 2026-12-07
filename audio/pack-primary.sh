set -eu
export PATH=/tmp/evo-out/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin
cd /work/voice-ddv
t=$(mktemp -d /work/voice-ddv/test.XXXX)
echo "$t"
cd "$t"
for n in boot dtbo system; do ln -s /work/check44302/$n.img .; done
echo "69e0d18da88749176124ad9e8bc20702146e579a042c2032d190c58041fb861c  /work/voice-ddv/test.mCnT/vendor.img" | sha256sum -c -
cp /work/voice-ddv/test.mCnT/vendor.img vendor.img
avbtool erase_footer --image vendor.img
printf 'u:object_r:vendor_file:s0\0' > label
base=/tmp/evo-out/target/product/DDV/vendor
for d in lib lib64; do
 n=/$d/hw/audio.primary.sdm660.so
 f=$base$n
 /usr/sbin/debugfs -R "cat $n" vendor.img 2>/dev/null > "$d.old"
 strings "$f" | grep 'DDV primary voice capture: handset-mic'
 strings "$f" | grep 'DDV primary voice capture: rate='
 for x in "$f" "$d.old"; do
  { readelf -h "$x" | grep -E 'Class:|Machine:'; readelf -d "$x" | grep -E 'NEEDED|SONAME' | cut -c18- | sort; nm -D --defined-only "$x" | awk '{print $2,$3}' | sort; } > "$d.tmp"
  if [ "$x" = "$f" ]; then cp "$d.tmp" "$d.abi"; else diff -u "$d.abi" "$d.tmp"; fi
 done
 printf 'rm %s\nwrite %s %s\nset_inode_field %s mode 0100644\nea_set -f label %s security.selinux\n' "$n" "$f" "$n" "$n" "$n" | /usr/sbin/debugfs -w vendor.img >/dev/null 2>debug.log
 /usr/sbin/debugfs -R "cat $n" vendor.img 2>/dev/null | cmp "$f" -
 /usr/sbin/debugfs -R "stat $n" vendor.img 2>/dev/null | grep -q 'security.selinux (26).*vendor_file'
 sha256sum "$f" >> modules.sha256
done
/usr/sbin/debugfs -R 'cat /build.prop' vendor.img 2>/dev/null | grep -E 'compr_voip.enable|voice.path.for.pcm.voip'
/usr/sbin/e2fsck -fn vendor.img
avbtool add_hashtree_footer --image vendor.img --partition_name vendor --partition_size 805306368 --hash_algorithm sha256 --salt cfec86abd6875adcb312170b9d288b037ec9161864c5ae2b9129616804cfd96f --prop com.android.build.vendor.os_version:15 --prop com.android.build.vendor.fingerprint:Nokia/lineage_DDV/DDV:15/BP1A.250505.005/eng.androi.20261207.183455:userdebug/release-keys --prop com.android.build.vendor.security_patch:2022-10-01
key=/tmp/evo-ddv/external/avb/test/data/testkey_rsa4096.pem
avbtool make_vbmeta_image --output vbmeta.img --algorithm SHA256_RSA4096 --key "$key" --flags 3 --padding_size 4096 --include_descriptors_from_image boot.img --include_descriptors_from_image dtbo.img --include_descriptors_from_image system.img --include_descriptors_from_image vendor.img
avbtool verify_image --image vbmeta.img --key "$key"
sha256sum vendor.img vbmeta.img > SHA256SUMS
dest=/mnt/e/Android/EvoDDV/Artifacts/DDV-4.4.302/AudioTest-VoIP-Primary
mkdir -p "$dest"
cp /work/voice-ddv/v3/primary.patch modules.sha256 vendor.img vbmeta.img SHA256SUMS "$dest/"
cd "$dest"
sha256sum -c SHA256SUMS

#!/bin/bash
set -euo pipefail
cd /work/ddv-cvp4
O=/tmp/evo-out
export PATH="$O/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin"
prev=/work/ddv-width
ln -sfn "$prev/vendor.img" vendor.img
echo "4c51ea8d6962d0d70e510e26d21be3dff92387a784eea700efd570a591fe6a05  vendor.img" | sha256sum -c -
echo "610fd245eec523c130271b70723af0d79a697f632f2ed629ed87f8ade16be3e1  $prev/boot.img" | sha256sum -c -
base=/work/check44302
ln -sfn "$base/system.img" system.img
ln -sfn "$base/dtbo.img" dtbo.img
python3 - <<'PY'
import zlib,shlex,subprocess as sp
from pathlib import Path as P
def unpack(img,out):
 return shlex.split(sp.check_output(['unpack_bootimg','--boot_img',img,'--out',out,'--format=mkbootimg'],text=True))
args=unpack('/work/ddv-width/boot.img','origboot')
z=zlib.decompressobj(31)
z.decompress(P('origboot/kernel').read_bytes())
assert z.eof and z.unused_data.startswith(bytes.fromhex('d00dfeed'))
g=P('obj/arch/arm64/boot/Image.gz').read_bytes()
raw=zlib.decompress(g,31)
assert raw==P('obj/arch/arm64/boot/Image').read_bytes()
for x in (b'DDVVOICE-v4',b'ddv_defaults',b'cvp_bits',b'invalid_bits',b'topology_rx_tx',b'sent_channels_rx_tx',b'start_timeout',b'pcm_start_result',b'ddv_voice'):
 assert x in raw,x
P('diag-kernel').write_bytes(g+z.unused_data)
args[args.index('--kernel')+1]='diag-kernel'
sp.run(['mkbootimg',*args,'--output','boot.img'],check=True)
PY
avbtool add_hash_footer --image boot.img --partition_name boot --partition_size 67108864 --hash_algorithm sha256 --salt "$(sha256sum diag-kernel | cut -d' ' -f1)" --prop com.android.build.boot.os_version:15 --prop com.android.build.boot.fingerprint:Nokia/lineage_DDV/DDV:15/BP1A.250505.005/eng.androi.20261207.183455:userdebug/release-keys
unpack_bootimg --boot_img boot.img --out checkboot --format=mkbootimg | sed s/checkboot/origboot/g > new.args
unpack_bootimg --boot_img "$prev/boot.img" --out origboot --format=mkbootimg > orig.args
cmp new.args orig.args
cmp checkboot/ramdisk origboot/ramdisk
cmp checkboot/kernel diag-kernel
key=/tmp/evo-ddv/external/avb/test/data/testkey_rsa4096.pem
avbtool make_vbmeta_image --output vbmeta.img --algorithm SHA256_RSA4096 --key "$key" --flags 3 --padding_size 4096 --include_descriptors_from_image boot.img --include_descriptors_from_image dtbo.img --include_descriptors_from_image system.img --include_descriptors_from_image vendor.img
avbtool verify_image --image vbmeta.img --key "$key"
test "$(stat -c%s boot.img)" = 67108864
test "$(stat -c%s vbmeta.img)" = 4096
sha256sum boot.img vbmeta.img > SHA256SUMS
sha256sum vendor.img > VENDOR.sha256
cat SHA256SUMS VENDOR.sha256

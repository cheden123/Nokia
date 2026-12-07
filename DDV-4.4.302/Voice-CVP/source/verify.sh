#!/bin/bash
set -euo pipefail

r=$(realpath "$1")
cd /work/ddv-cvp4
export PATH=/tmp/evo-out/host/linux-x86/bin:/usr/sbin:/usr/bin:/bin
cmp obj/.config /work/ddv-width/obj/.config
cat obj/include/config/kernel.release
python3 test-width.py src
python3 test-route.py src
for pair in /work/nokia-ddv-kernel-4.4.302-192f8b2a:kernel.patch /work/ddv-width/src:cvp.patch; do
 base=${pair%:*}
 patch=${pair#*:}
 git -C "$base" apply --check "$PWD/$patch"
 git -C src apply --reverse --check "$PWD/$patch"
 scratch=$(mktemp -d)
 paths=(sound/soc/msm/qdsp6v2/{msm-pcm-routing-v2.c,q6voice.c,q6voice.h,msm-pcm-voice-v2.c})
 (cd "$base"; cp --parents "${paths[@]}" "$scratch/")
 (cd "$scratch"; git apply "/work/ddv-cvp4/$patch")
 for path in "${paths[@]}"; do cmp "$scratch/$path" "src/$path"; done
 echo "$patch recreates the compiled source files"
done
sha256sum -c SHA256SUMS
sha256sum -c VENDOR.sha256
for dir in /work/ddv-width /work/ddv-cvp4; do
 avbtool info_image --image "$dir/vbmeta.img" >"$(basename "$dir").info"
done
python3 - <<'PY'
import re,pathlib
def descriptors(f):
 s=pathlib.Path(f).read_text()
 assert re.search(r'Flags:\s+3\b',s)
 out={}
 for chunk in re.split(r'^    (?=\w.* descriptor:)',s,flags=re.M)[1:]:
  m=re.search(r'Partition Name:\s+(\w+)',chunk)
  if m:out[m[1]]=chunk
 assert set(out)=={'system','dtbo','boot','vendor'},out.keys()
 return out
a,b=map(descriptors,['ddv-width.info','ddv-cvp4.info'])
assert [k for k in a if a[k]!=b[k]]==['boot']
print('AVB flags 3 preserved. Only the boot descriptor changed.')
PY
cp "$r/release/restore.py" "$r/release/SingleMic.sha256" delta/
tmp=$(mktemp -d)
python3 delta/restore.py CVP /work/ddv-cvp1 delta "$tmp/result"
for n in boot vbmeta; do cmp "$tmp/result/$n.img" "$n.img"; done
test ! -e "$tmp/result/vendor.img"
echo 'Both images reconstructed byte-for-byte from SingleMic. No vendor output.'
python3 -B "$r/release/test_restore.py" >/dev/null

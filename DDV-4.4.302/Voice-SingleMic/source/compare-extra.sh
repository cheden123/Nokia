set -eu
cd /work/ddv-cvp1
for i in los evo; do
 for a in lib lib64; do
  for n in libacdbloader.so libaudcal.so libacdbrtac.so; do
   debugfs -R "cat /$a/$n" $i.img 2>/dev/null > "$i/$a-$n"
   if [ -s "$i/$a-$n" ]; then sha256sum "$i/$a-$n"; else echo "absent $i/$a-$n"; fi
  done
 done
 debugfs -R 'cat /build.prop' "$i.img" 2>/dev/null | grep -Ei 'fluence|voice.path|compr_voip' > "$i.voiceprops"
done
diff -u los.voiceprops evo.voiceprops || test $? = 1

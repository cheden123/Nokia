from pathlib import Path
import subprocess as s,shutil
b=Path('/work/ddv-final')
p=Path('hardware/lineage/interfaces/biometrics/fingerprint/aidl')
n='android.hardware.biometrics.fingerprint-service.lineage'
o=Path('/work/out-native/soong/.intermediates')/p/n/'android_vendor_arm64_armv8-a'
obj=Path('obj')/p/'service.o'
so=Path('unstripped')/n
rsp=Path(str(so)+'.rsp')
for file in ('Fingerprint.h','service.cpp'):
 shutil.copyfile(p/file,b/file)
s.run(['patch','-p1','-i','fingerprint.patch'],cwd=b,check=True)
(b/obj.parent).mkdir(parents=True,exist_ok=True)
(b/so.parent).mkdir(exist_ok=True)
r=(o/rsp).read_text()
assert str(o/obj) in r
(b/rsp).write_text(r.replace(str(o/obj),str(b/obj)))
cache=b/'commands.local'
if not cache.exists():
 cache.write_text(s.check_output(['prebuilts/build-tools/linux-x86/bin/ninja','-f','/work/out-native/combined-lineage_DDV.ninja','-t','commands','-s',o/obj,o/so,o/n],text=True))
cmds=cache.read_text().splitlines()
assert len(cmds)==3
for c in cmds:
 c=c.replace(str(o),str(b)).replace(str(p/'service.cpp'),str(b/'service.cpp')).replace(' -c ',f' -I{p} -c ',1)
 s.run(['bash','-ec',c],check=True)

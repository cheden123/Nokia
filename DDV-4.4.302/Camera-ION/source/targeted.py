"""Run in the existing DDV Android build tree with retained object and response files."""
import subprocess as sp
from pathlib import Path
b=Path('/work/ddv-camera')
g='hardware/qcom-caf/msm8998/display/gralloc'
targets=[]
dirs=[]
for a in ['arm','arm64']:
 p=Path('/work/out-native/soong/.intermediates')/g/'gralloc.sdm660'/('android_vendor_'+a+'_armv8-a_shared')
 obj=Path('obj')/g/'gr_ion_alloc.o'
 so=Path('unstripped/gralloc.sdm660.so')
 out=b/a
 (out/obj.parent).mkdir(parents=True,exist_ok=True)
 (out/so.parent).mkdir(exist_ok=True)
 rsp=Path(str(so)+'.rsp')
 contents=(p/rsp).read_text()
 assert str(p/obj) in contents
 (out/rsp).write_text(contents.replace(str(p/obj),str(out/obj)))
 targets.extend([p/obj,p/so,p/so.name])
 dirs.append((p,out))
commands=sp.check_output(['prebuilts/build-tools/linux-x86/bin/ninja','-f','/work/out-native/combined-lineage_DDV.ninja','-t','commands','-s',*targets],text=True).splitlines()
assert len(commands)==6
for i,cmd in enumerate(commands):
 p,out=dirs[i//3]
 assert str(p) in cmd
 sp.run(['bash','-ec',cmd.replace(str(p),str(out))],check=True)

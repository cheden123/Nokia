"""Rebuild only libgrallocutils from the configured DDV Android tree."""
from pathlib import Path
import shutil, subprocess as sp
b=Path('/work/ddv-video2')
g=Path('hardware/qcom-caf/msm8998/display/gralloc')
shutil.copyfile(g/'gr_utils.cpp',b/'gr_utils.cpp')
sp.run(['patch','-p1','-i','gralloc-video.patch'],cwd=b,check=True)
jobs=[]
for a in ['arm','arm64']:
    p=Path('/work/out-native/soong/.intermediates')/g/'libgrallocutils'/('android_vendor_'+a+'_armv8-a_shared')
    obj=Path('obj')/g/'gr_utils.o'
    so=Path('unstripped/libgrallocutils.so')
    out=b/a
    (out/obj.parent).mkdir(parents=True,exist_ok=True)
    (out/so.parent).mkdir(exist_ok=True)
    rsp=Path(str(so)+'.rsp')
    contents=(p/rsp).read_text()
    assert str(p/obj) in contents
    (out/rsp).write_text(contents.replace(str(p/obj),str(out/obj)))
    jobs.extend((p/f,p,out) for f in [obj,so,so.name])
cache=b/'display-commands.local'
if not cache.exists():
    cache.write_text(sp.check_output(['prebuilts/build-tools/linux-x86/bin/ninja','-f','/work/out-native/combined-lineage_DDV.ninja','-t','commands','-s',*[j[0] for j in jobs]],text=True))
commands=cache.read_text().splitlines()
assert len(commands)==len(jobs)
for cmd,(target,p,out) in zip(commands,jobs):
    cmd=cmd.replace(str(p),str(out))
    if target.suffix=='.o':
        assert str(g/'gr_utils.cpp') in cmd
        cmd=cmd.replace(str(g/'gr_utils.cpp'),str(b/'gr_utils.cpp')).replace(' -c ',f' -I{g} -c ',1)
    sp.run(['bash','-ec',cmd],check=True)
